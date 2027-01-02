// Several processes, one server (docs/server/18 §2): process 0, the router, owns the organisation and
// takes every connection; notebooks are spread over the other processes by a stable hash of their
// id, so each notebook has one process and its SQLite file one writer. Requests for a notebook run
// the front in the router, then go to the owner's actor over a private local socket; a live
// connection to a notebook is passed through to the owner whole. Only processes of this server can
// reach those sockets: they sit in the data folder's `run/`, which only its user can open.
import crypto from 'node:crypto';
import fs from 'node:fs';
import http, { type IncomingMessage } from 'node:http';
import net from 'node:net';
import path from 'node:path';
import { Readable, type Duplex } from 'node:stream';
import { notebookOf, type ActorKind, type Log } from '@openote/core';
import { plainRefusal, sendResponse } from './http.js';
import { runDir } from './paths.js';

/** The client's address, as only the router sets it on a live connection it passes on. */
export const PEER_HEADER = 'x-openote-peer';
const KIND = 'x-openote-actor-kind';
const ID = 'x-openote-actor-id';
const TARGET = 'x-openote-actor-url';
/** Headers about one connection, not the request; never passed on. */
const HOP = new Set(['connection', 'keep-alive', 'transfer-encoding', 'upgrade', 'host', 'proxy-connection', 'te', 'trailer']);

/** Which process owns an actor: the router (0) the organisation, a stable share of notebooks each other one. */
export function ownerOf(kind: ActorKind, id: string, processes: number): number {
  if (kind === 'org' || processes <= 1) return 0;
  const h = crypto.createHash('sha256').update(id).digest().readUInt32BE(0);
  return 1 + (h % (processes - 1));
}

/** Where process `i` takes live connections the router passes on. */
export const publicSocket = (data: string, i: number) => path.join(runDir(data), `p${i}.sock`);
/** Where process `i` takes calls for the actors it owns. */
export const actorSocket = (data: string, i: number) => path.join(runDir(data), `a${i}.sock`);

/** How long a full local socket is tried again. */
const LOCAL_WAIT_MS = 15_000;

/**
 * Connects to another process of this server. A local socket whose queue is full refuses at once (`EAGAIN`) where
 * one on the network would wait, so the wait is here: a school coming back in the same second is let in a little
 * later and not turned away.
 */
function connectLocal(socketPath: string, done: (e: Error | null, s?: net.Socket) => void, until = Date.now() + LOCAL_WAIT_MS): void {
  const s = net.connect(socketPath);
  const failed = (e: NodeJS.ErrnoException) => {
    if (e.code === 'EAGAIN' && Date.now() < until) setTimeout(() => connectLocal(socketPath, done, until), 20 + Math.random() * 80);
    else done(e);
  };
  s.once('error', failed);
  s.once('connect', () => {
    s.off('error', failed);
    done(null, s);
  });
}

/** A call to an actor in another process of this server, the request and the answer streamed. */
export function callActor(socketPath: string, kind: ActorKind, id: string, request: Request): Promise<Response> {
  return new Promise((resolve, reject) => {
    const headers: Record<string, string> = {};
    request.headers.forEach((v, k) => {
      if (!HOP.has(k)) headers[k] = v;
    });
    headers[KIND] = kind;
    headers[ID] = id;
    headers[TARGET] = request.url;
    const out = http.request({ socketPath, method: request.method, path: '/', headers, createConnection: (_o, done) => void connectLocal(socketPath, done as never) }, (res) => {
      const h = new Headers();
      for (let i = 0; i < res.rawHeaders.length; i += 2) {
        const k = res.rawHeaders[i]!;
        if (!HOP.has(k.toLowerCase())) h.append(k, res.rawHeaders[i + 1]!);
      }
      const status = res.statusCode ?? 502;
      const none = status === 204 || status === 304 || request.method === 'HEAD';
      if (none) res.resume();
      resolve(new Response(none ? null : (Readable.toWeb(res) as unknown as ReadableStream<Uint8Array>), { status, headers: h }));
    });
    out.on('error', reject);
    if (request.body) {
      const body = Readable.fromWeb(request.body as never);
      body.on('error', (e) => out.destroy(e));
      body.pipe(out);
    } else out.end();
  });
}

/** Listens on a local socket, readable only by this user. */
export async function listenLocal(server: http.Server, socketPath: string): Promise<void> {
  fs.mkdirSync(path.dirname(socketPath), { recursive: true, mode: 0o700 });
  fs.rmSync(socketPath, { force: true });
  await new Promise<void>((resolve, reject) => {
    server.once('error', reject);
    server.listen({ path: socketPath, backlog: 4096 }, () => resolve());
  });
  fs.chmodSync(socketPath, 0o600);
}

/** Answers calls from the other processes for the actors this one owns. */
export async function serveActors(socketPath: string, call: (kind: ActorKind, id: string, r: Request) => Promise<Response>, log: Log): Promise<http.Server> {
  const server = http.createServer({ requestTimeout: 15 * 60_000 }, (req, res) => {
    void (async () => {
      const kind = req.headers[KIND];
      const id = req.headers[ID];
      const target = req.headers[TARGET];
      if ((kind !== 'org' && kind !== 'notebook') || typeof id !== 'string' || typeof target !== 'string') {
        res.writeHead(400).end();
        return;
      }
      const headers = new Headers();
      for (let i = 0; i < req.rawHeaders.length; i += 2) {
        const k = req.rawHeaders[i]!.toLowerCase();
        if (!HOP.has(k) && k !== KIND && k !== ID && k !== TARGET) headers.append(req.rawHeaders[i]!, req.rawHeaders[i + 1]!);
      }
      const method = req.method ?? 'GET';
      const hasBody = method !== 'GET' && method !== 'HEAD';
      let answer: Response;
      try {
        const r = new Request(target, { method, headers, ...(hasBody ? { body: Readable.toWeb(req), duplex: 'half' } : {}) } as RequestInit);
        answer = await call(kind, id, r);
      } catch (e) {
        log.event('host.error', { error: String(e) });
        answer = Response.json({ error: { code: 'busy', message: 'try again' } }, { status: 503, headers: { 'Retry-After': '5' } });
      }
      await sendResponse(res, answer, method === 'HEAD');
    })();
  });
  await listenLocal(server, socketPath);
  return server;
}

/** Passes a live connection to the process that owns its notebook, with the client's address. */
export function passUpgrade(socketPath: string, req: IncomingMessage, socket: Duplex, head: Buffer, peer: string | undefined): void {
  const lines = [`${req.method ?? 'GET'} ${req.url ?? '/'} HTTP/1.1`];
  for (let i = 0; i < req.rawHeaders.length; i += 2) {
    if (req.rawHeaders[i]!.toLowerCase() !== PEER_HEADER) lines.push(`${req.rawHeaders[i]}: ${req.rawHeaders[i + 1]}`);
  }
  if (peer) lines.push(`${PEER_HEADER}: ${peer}`);
  // Gone before it was passed on: nothing to pass.
  socket.on('error', () => socket.destroy());
  connectLocal(socketPath, (_e, up) => {
    if (!up) return plainRefusal(socket, 503, 'try again');
    if (socket.destroyed) return void up.destroy();
    up.on('error', () => socket.destroy());
    up.on('close', () => socket.destroy());
    socket.on('close', () => up.destroy());
    up.write(lines.join('\r\n') + '\r\n\r\n');
    if (head.length) up.write(head);
    socket.pipe(up);
    up.pipe(socket);
  });
}

/** What process `i` of `n` needs on top of the server's own settings. */
export interface Role {
  owns: (kind: ActorKind, id: string) => boolean;
  remote: (kind: ActorKind, id: string, r: Request) => Promise<Response>;
  actorSocket: string;
  /** Router only: where a live connection to this path goes, when another process owns it. */
  passUpgradeTo?: (pathname: string) => string | null;
  /** Not the router: it takes only what the router passes on, from a local socket. */
  worker?: { socket: string };
}

/** What process `i` of `n` looks after; null when there is only one. */
export function roleOf(data: string, i: number, n: number): Role | null {
  if (n <= 1) return null;
  const role: Role = {
    owns: (kind, id) => ownerOf(kind, id, n) === i,
    remote: (kind, id, r) => callActor(actorSocket(data, ownerOf(kind, id, n)), kind, id, r),
    actorSocket: actorSocket(data, i),
  };
  if (i === 0) {
    role.passUpgradeTo = (pathname) => {
      const nb = notebookOf(pathname);
      return nb ? publicSocket(data, ownerOf('notebook', nb, n)) : null;
    };
  } else role.worker = { socket: publicSocket(data, i) };
  return role;
}
