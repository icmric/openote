// One Node process of the Openote Server (docs/server/18 §1): the HTTP server, the front, and the
// actors this process owns. `router.ts` puts several of these together to use every core.
import crypto from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import path from 'node:path';
import { handleFront, type ActorHost, type ActorKind, type Log, type Secrets } from '@openote/core';
import { LocalActors } from './actors.js';
import { FolderBlobs } from './blobs.js';
import { clientAddress, plainRefusal, refuseUpgrade, sendResponse, toRequest, type PeerRule } from './http.js';
import { UPGRADED, Upgrades } from './live.js';
import { secretsFile } from './paths.js';

export interface NodeOptions {
  /** The data folder (`OPENOTE_DATA`). */
  data: string;
  /** The public address, used in links (`OPENOTE_ADDRESS`), e.g. https://notes.example.org. */
  address: string;
  /** Where to listen: a TCP port, or a local socket path (several processes). */
  listen: { port: number; host?: string } | { socket: string };
  trustProxy?: boolean;
  /** Behind this host's own router: the header carrying the client's address. */
  peerHeader?: string;
  /** The host fact `timeZone`, only when the person running it set one (never guessed). */
  timeZone?: string;
  maxOpenNotebooks?: number;
  log?: Log;
  /** For several processes: which actors this one owns, and how to reach the others. */
  owns?: (kind: ActorKind, id: string) => boolean;
  remote?: (kind: ActorKind, id: string, request: Request) => Promise<Response>;
  /** Secrets as the environment gives them; otherwise kept in the data folder. */
  env?: Record<string, string | undefined>;
}

export interface RunningNode {
  port: number;
  secrets: Secrets;
  actors: LocalActors;
  blobs: FolderBlobs;
  /** Answers one request as the front would, for internal calls and tests. */
  front: (r: Request, ip?: string) => Promise<Response>;
  stop: () => Promise<void>;
}

export const stdoutLog: Log = {
  event(name, fields = {}) {
    process.stdout.write(JSON.stringify({ t: new Date().toISOString(), event: name, ...fields }) + '\n');
  },
};

/** The session key and setup code: from the environment, or made once and kept in `secrets.json`. */
export function loadSecrets(data: string, env: Record<string, string | undefined> = {}): { SESSION_KEY: string; SETUP_TOKEN: string } {
  const file = secretsFile(data);
  let saved: { SESSION_KEY?: string; SETUP_TOKEN?: string } = {};
  if (fs.existsSync(file)) saved = JSON.parse(fs.readFileSync(file, 'utf8')) as typeof saved;
  const made = {
    SESSION_KEY: saved.SESSION_KEY ?? `k1:${crypto.randomBytes(32).toString('base64url')}`,
    SETUP_TOKEN: saved.SETUP_TOKEN ?? crypto.randomBytes(24).toString('base64url'),
  };
  if (!saved.SESSION_KEY || !saved.SETUP_TOKEN) {
    fs.mkdirSync(data, { recursive: true });
    // Written to a new file and renamed, so two processes starting at once never see half of it.
    const tmp = `${file}.${process.pid}.tmp`;
    fs.writeFileSync(tmp, JSON.stringify(made, null, 2) + '\n', { mode: 0o600 });
    try {
      fs.linkSync(tmp, file); // fails if another process made it first; then theirs is used
    } catch {
      /* made by another process */
    }
    fs.rmSync(tmp, { force: true });
    Object.assign(made, JSON.parse(fs.readFileSync(file, 'utf8')));
  }
  return {
    SESSION_KEY: env.OPENOTE_SESSION_KEY || made.SESSION_KEY,
    SETUP_TOKEN: env.OPENOTE_SETUP_TOKEN || made.SETUP_TOKEN,
  };
}

/** Notebooks held open at once, from the memory this machine has: about 2 MB each (09 §2.1). */
export function defaultMaxOpen(): number {
  return Math.max(50, Math.floor((os.totalmem() * 0.5) / (2 * 1024 * 1024)));
}

export async function startNode(o: NodeOptions): Promise<RunningNode> {
  const log = o.log ?? stdoutLog;
  fs.mkdirSync(o.data, { recursive: true, mode: 0o700 });
  const keys = loadSecrets(o.data, o.env ?? {});
  const secrets: Secrets = { get: async (n) => keys[n] };
  const clock = { now: () => Date.now() };
  const blobs = new FolderBlobs(o.data);
  const upgrades = new Upgrades();
  const owns = o.owns ?? (() => true);
  let routed: ActorHost;
  const actors = new LocalActors({
    data: o.data,
    clock,
    log,
    blobs,
    secrets,
    upgrades,
    owns,
    route: () => routed,
    maxOpenNotebooks: o.maxOpenNotebooks ?? defaultMaxOpen(),
  });
  routed = {
    call: (kind, id, request) => (owns(kind, id) || !o.remote ? actors.call(kind, id, request) : o.remote(kind, id, request)),
  };
  const origin = new URL(o.address).origin;
  const peer: PeerRule = { trustProxy: o.trustProxy ?? false, ...(o.peerHeader ? { peerHeader: o.peerHeader } : {}) };
  const drop = o.peerHeader ? [o.peerHeader] : [];
  const front = (r: Request, ip?: string) =>
    handleFront({ clock, log, secrets, actors: routed, blobs }, r, { ...(ip ? { ip } : {}), ...(o.timeZone ? { timeZone: o.timeZone } : {}) });

  const server = http.createServer({ requestTimeout: 15 * 60_000, headersTimeout: 30_000, keepAliveTimeout: 65_000 }, (req, res) => {
    void (async () => {
      const r = toRequest(req, origin, drop);
      if (!r) {
        res.writeHead(400).end();
        return;
      }
      let answer: Response;
      try {
        answer = await front(r, clientAddress(req, peer));
      } catch (e) {
        log.event('host.error', { error: String(e) });
        answer = Response.json({ error: { code: 'busy', message: 'try again' } }, { status: 503, headers: { 'Retry-After': '5' } });
      }
      await sendResponse(res, answer, req.method === 'HEAD');
    })();
  });

  server.on('upgrade', (req, socket, head) => {
    void (async () => {
      const key = req.headers['sec-websocket-key'];
      const r = toRequest(req, origin, drop);
      if (typeof key !== 'string' || !r || upgrades.parked.has(key)) return plainRefusal(socket, 400, 'bad upgrade');
      upgrades.park(key, { req, socket, head });
      try {
        const answer = await front(r, clientAddress(req, peer));
        const p = upgrades.release(key);
        if (answer.headers.get(UPGRADED)) return;
        if (p && !p.taken) await refuseUpgrade(socket, answer);
      } catch (e) {
        log.event('host.error', { error: String(e) });
        const p = upgrades.release(key);
        if (p && !p.taken) plainRefusal(socket, 503, 'try again');
      }
    })();
  });

  if ('socket' in o.listen) {
    fs.mkdirSync(path.dirname(o.listen.socket), { recursive: true, mode: 0o700 });
    fs.rmSync(o.listen.socket, { force: true });
  }
  await new Promise<void>((resolve, reject) => {
    server.once('error', reject);
    if ('socket' in o.listen) server.listen(o.listen.socket, resolve);
    else server.listen(o.listen.port, o.listen.host ?? '0.0.0.0', resolve);
  });
  const addr = server.address();
  const port = addr && typeof addr === 'object' ? addr.port : 0;

  actors.start();
  void blobs.tidy().catch(() => undefined);
  const tidy = setInterval(() => void blobs.tidy().catch(() => undefined), 3600_000);
  tidy.unref();

  return {
    port,
    secrets,
    actors,
    blobs,
    front,
    stop: async () => {
      clearInterval(tidy);
      actors.stop();
      const closed = new Promise<void>((resolve) => server.close(() => resolve()));
      server.closeAllConnections();
      await closed;
    },
  };
}

/** While the server waits to be set up, the one line that says how (05 §3). */
export async function setupLine(node: RunningNode, address: string): Promise<string | null> {
  const res = await node.front(new Request(new URL('/.well-known/openote', address)));
  if (!res.ok) return null;
  const about = (await res.json()) as { state?: string };
  if (about.state !== 'setup') return null;
  const code = await node.secrets.get('SETUP_TOKEN');
  return `Open ${new URL('/setup', address).toString()}?code=${code} to finish setting up.`;
}
