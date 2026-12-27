// One Node process of the Openote Server (docs/server/18 §1): the HTTP server, the front, and the
// actors this process owns. `router.ts` puts several of these together to use every core.
import { webFolder } from './web.js';
import crypto from 'node:crypto';
import fs from 'node:fs';
import http from 'node:http';
import os from 'node:os';
import { handleFront, type ActorHost, type Log, type Secrets, type Updater, type Backups } from '@openote/core';
import { LocalActors } from './actors.js';
import { PEER_HEADER, listenLocal, passUpgrade, serveActors, type Role } from './cluster.js';
import { FolderBlobs } from './blobs.js';
import { setDurability } from './sql.js';
import { clientAddress, plainRefusal, refuseUpgrade, SERVED_METHODS, sendResponse, toRequest, type PeerRule } from './http.js';
import { UPGRADED, Upgrades } from './live.js';
import { secretsFile } from './paths.js';

export interface NodeOptions {
  /** The data folder (`OPENOTE_DATA`). */
  data: string;
  /** The public address, used in links (`OPENOTE_ADDRESS`), e.g. https://notes.example.org. */
  address: string;
  /** Where to listen (the router, or a single process). */
  listen: { port: number; host?: string };
  /** Waited for before people are let in: the router's notebook processes. */
  ready?: Promise<unknown>;
  trustProxy?: boolean;
  /** The host fact `timeZone`, only when the person running it set one (never guessed). */
  timeZone?: string;
  maxOpenNotebooks?: number;
  log?: Log;
  /** One of several processes (cluster.ts): which actors it owns, and how to reach the others. */
  role?: Role | null;
  /** Secrets as the environment gives them; otherwise kept in the data folder. */
  env?: Record<string, string | undefined>;
  /** How the server installs its own update (the process that holds the organisation). */
  updater?: Updater;
  backups?: Backups;
  /** The folder holding the web viewer's files (`OPENOTE_WEB`); none means this server carries no viewer. */
  web?: string;
  /** Class features on (`OPENOTE_CLASS_FEATURES`). Off by default, which is how releases ship. */
  classes?: boolean;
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
export function defaultMaxOpen(memory = os.totalmem()): number {
  return Math.max(50, Math.floor((memory * 0.5) / (2 * 1024 * 1024)));
}

/**
 * The data folder holds every notebook, so only this account may enter it. A folder that already
 * existed (a Docker volume, or one made by hand) keeps the mode it had unless it is closed here.
 */
export function keepPrivate(data: string, log: { event(name: string, d?: Record<string, unknown>): void } = { event() {} }): void {
  if (process.platform === 'win32') return;
  try {
    if ((fs.statSync(data).mode & 0o077) !== 0) fs.chmodSync(data, 0o700);
  } catch (e) {
    log.event('host.data-folder-open', { error: String(e) });
  }
}

/** Starts a server on this machine. */
export async function startNode(o: NodeOptions): Promise<RunningNode> {
  setDurability(o.env?.OPENOTE_DURABILITY);
  const log = o.log ?? stdoutLog;
  fs.mkdirSync(o.data, { recursive: true, mode: 0o700 });
  keepPrivate(o.data, log);
  const keys = loadSecrets(o.data, o.env ?? {});
  const secrets: Secrets = { get: async (n) => keys[n] };
  const clock = { now: () => Date.now() };
  const blobs = new FolderBlobs(o.data);
  const upgrades = new Upgrades();
  const role = o.role ?? null;
  const owns = role?.owns ?? (() => true);
  let routed: ActorHost;
  const actors = new LocalActors({
    ...(webFolder(o.web) ? { viewer: true } : {}),
    ...(o.classes ? { classes: true } : {}),
    data: o.data,
    clock,
    log,
    blobs,
    secrets,
    upgrades,
    owns,
    route: () => routed,
    maxOpenNotebooks: o.maxOpenNotebooks ?? defaultMaxOpen(),
    ...(o.updater ? { updater: o.updater } : {}),
    ...(o.backups ? { backups: o.backups } : {}),
    ...(o.env?.OPENOTE_OFFSITE_PRIVATE === '1' ? { allowPrivateOffsite: true } : {}),
  });
  routed = {
    call: (kind, id, request) => (owns(kind, id) || !role ? actors.call(kind, id, request) : role.remote(kind, id, request)),
  };
  const web = webFolder(o.web);
  const origin = new URL(o.address).origin;
  // A worker hears only the router, which says who the client is; the router drops any such header a client sends.
  const peer: PeerRule = role?.worker ? { trustProxy: false, peerHeader: PEER_HEADER } : { trustProxy: o.trustProxy ?? false };
  const drop = [PEER_HEADER];
  const front = (r: Request, ip?: string) =>
    handleFront({ clock, log, secrets, actors: routed, blobs, ...(web ? { web } : {}) }, r, { ...(ip ? { ip } : {}), ...(o.timeZone ? { timeZone: o.timeZone } : {}) });

  const server = http.createServer({ requestTimeout: 15 * 60_000, headersTimeout: 30_000, keepAliveTimeout: 65_000 }, (req, res) => {
    void (async () => {
      if (!SERVED_METHODS.has(req.method ?? 'GET')) {
        res.writeHead(405, { Allow: [...SERVED_METHODS].join(', ') }).end();
        return;
      }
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
      const elsewhere = role?.passUpgradeTo?.(new URL(req.url ?? '/', 'http://x').pathname);
      if (elsewhere) return passUpgrade(elsewhere, req, socket, head, clientAddress(req, peer));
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

  const inner = role ? await serveActors(role.actorSocket, (kind, id, r) => actors.call(kind, id, r), log) : null;
  if (role?.worker) await listenLocal(server, role.worker.socket);
  else {
    const { port, host } = o.listen;
    await o.ready;
    await new Promise<void>((resolve, reject) => {
      server.once('error', reject);
      server.listen(port, host ?? '0.0.0.0', resolve);
    });
  }
  const addr = server.address();
  const port = addr && typeof addr === 'object' ? addr.port : 0;

  actors.start();
  // One process tidies the shared file store.
  const tidy = role?.worker ? null : setInterval(() => void blobs.tidy().catch(() => undefined), 3600_000);
  if (tidy) {
    tidy.unref();
    void blobs.tidy().catch(() => undefined);
  }

  let stopped: Promise<void> | null = null;
  return {
    port,
    secrets,
    actors,
    blobs,
    front,
    stop: () => (stopped ??= stopAll()),
  };
  async function stopAll(): Promise<void> {
    if (tidy) clearInterval(tidy);
    actors.stop();
    await Promise.all(
      [server, inner].map((s) => {
        if (!s) return undefined;
        const closed = new Promise<void>((resolve) => s.close(() => resolve()));
        s.closeAllConnections();
        return closed;
      }),
    );
  }
}

/** While the server waits to be set up, the one line that says how (05 §3). */
export async function setupLine(node: RunningNode, address: string, given = false): Promise<string | null> {
  const res = await node.front(new Request(new URL('/.well-known/openote', address)));
  if (!res.ok) return null;
  const about = (await res.json()) as { state?: string };
  if (about.state !== 'setup') return null;
  const setup = new URL('/setup', address).toString();
  // Whoever chose the code has it (the app does). Then it is not left where everyone who may read the logs sees it.
  if (given) return `Open ${setup} and give the setup code you chose (OPENOTE_SETUP_TOKEN) to finish setting up.`;
  return `Open ${setup}?code=${await node.secrets.get('SETUP_TOKEN')} to finish setting up.`;
}
