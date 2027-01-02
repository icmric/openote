// The Cloudflare host: the Worker (front) and the Durable Objects (actors). Ports only; every rule is in core.
import { DurableObject } from 'cloudflare:workers';
import {
  handleFront,
  INTERNAL_PREFIX,
  NotebookActor,
  OrgActor,
  type ActorEnv,
  type ActorHost,
  type ActorKind,
  type Blobs,
  type History,
  type Live,
  type LiveSocket,
  type Log,
  type Secrets,
  type Updater,
  type WebFiles,
  KEEP_MS,
  mayStart,
  notStarted,
  driveAppsFrom,
} from '@openote/core';
import { cloudflareDial } from './dial.js';
import { DurableSql } from './sql.js';
import { NoBlobs, R2Blobs } from './r2.js';
import { FileObject, ObjectBlobs } from './objects.js';
import { CloudflareUpdater, type CloudflareUpdateEnv } from './update.js';
export { FileObject };

export interface Env extends CloudflareUpdateEnv {
  ORG: DurableObjectNamespace<OrgObject>;
  NOTEBOOK: DurableObjectNamespace<NotebookObject>;
  FILES?: R2Bucket;
  /** The No card store's file objects. */
  FILESTORE?: DurableObjectNamespace<FileObject>;
  /** "r2" or "objects" (the No card store), chosen at setup. */
  FILE_STORE?: string;
  /** The web viewer's files, uploaded with the Worker at setup (docs/server/27). Absent when none were. */
  ASSETS?: { fetch(request: Request): Promise<Response> };
  /** "1" turns on hand-outs, marking, feedback and class teams. Off by default (parked for launch). */
  OPENOTE_CLASS_FEATURES?: string;
  SESSION_KEY?: string;
  SETUP_TOKEN?: string;
  /** "1" only in `npm run local -- --lan`: plain http from private network addresses. */
  LAN_TEST?: string;
  /** The owner's own registrations for copies to Google Drive (`id secret`) and OneDrive (the id), if any. */
  GOOGLE_DRIVE_APP?: string;
  ONEDRIVE_APP?: string;
}

/** The free plan allows 50 calls out and little processor time in one run. */
const OUTGOING = { calls: 40, pages: 4 };
const ID_HEADER = `${INTERNAL_PREFIX}actor-id`;
const clock = { now: () => Date.now() };
const log: Log = {
  event(name, fields = {}) {
    console.log(JSON.stringify({ event: name, ...fields }));
  },
};
const secretsOf = (env: Env): Secrets => ({ get: async (n) => env[n] });
/** R2 when chosen at setup and bound; otherwise the No card store; nothing silently goes nowhere. */
const blobsOf = (env: Env): Blobs =>
  env.FILE_STORE === 'r2' && env.FILES ? new R2Blobs(env.FILES) : env.FILE_STORE !== 'r2' && env.FILESTORE ? new ObjectBlobs({ FILESTORE: env.FILESTORE }) : new NoBlobs();

/**
 * The viewer's files as the front reads them: by path, from the Worker's own static assets. Nothing is
 * served from here directly; the front checks the path first and adds the security headers.
 */
function webOf(env: Env): WebFiles | undefined {
  const assets = env.ASSETS;
  if (!assets) return undefined;
  return {
    async get(path, opts) {
      // The assets service keeps each file's tag and answers 304 itself; Cloudflare compresses what leaves this Worker.
      const res = await assets.fetch(new Request(`https://assets.invalid/${path.split('/').map(encodeURIComponent).join('/')}`, opts?.ifNoneMatch ? { headers: { 'If-None-Match': opts.ifNoneMatch } } : {}));
      const etag = res.headers.get('ETag') ?? undefined;
      if (res.status === 304 && etag) return { notModified: true as const, etag };
      if (res.status !== 200) return null;
      return { body: new Uint8Array(await res.arrayBuffer()), type: res.headers.get('Content-Type') ?? 'application/octet-stream', ...(etag ? { etag } : {}) };
    },
  };
}

function actorsOf(env: Env): ActorHost {
  return {
    call(kind: ActorKind, id: string, request: Request): Promise<Response> {
      const ns = kind === 'org' ? env.ORG : env.NOTEBOOK;
      const stub = ns.get(ns.idFromName(kind === 'org' ? 'org' : id));
      const headers = new Headers(request.headers);
      headers.set(ID_HEADER, id);
      return stub.fetch(new Request(request, { headers }));
    },
  };
}

/** A hibernating WebSocket as the core sees it: its state lives in its attachment (12 §12). */
function socketOf(ws: WebSocket): LiveSocket {
  return {
    send(data) {
      try {
        ws.send(data);
      } catch {
        /* closed; the client catches up with `have` */
      }
    },
    close(code, reason) {
      try {
        ws.close(code, reason);
      } catch {
        /* already closed */
      }
    },
    attachment: <T>() => (ws.deserializeAttachment() as T | null) ?? null,
    attach: (value) => ws.serializeAttachment(value),
    buffered: () => 0,
    drained: () => Promise.resolve(true),
  };
}

function liveOf(ctx: DurableObjectState): Live {
  return {
    accept(_request, attachment) {
      const pair = new WebSocketPair();
      const [client, server] = [pair[0], pair[1]];
      ctx.acceptWebSocket(server);
      server.serializeAttachment(attachment);
      return { response: new Response(null, { status: 101, webSocket: client, headers: { 'Sec-WebSocket-Protocol': 'openote.v1' } }), socket: socketOf(server) };
    },
    sockets: () => ctx.getWebSockets().map(socketOf),
  };
}

/** Cloudflare's point-in-time recovery of this object's own storage (30 days). */
function historyOf(ctx: DurableObjectState): History {
  const storage = ctx.storage;
  return {
    earliest: (now) => now - KEEP_MS,
    current: () => storage.getCurrentBookmark(),
    at: (time) => storage.getBookmarkForTime(time),
    restoreOnNextStart: (bookmark) => storage.onNextSessionRestoreBookmark(bookmark),
    // After the answer has gone out: ending the run is what makes the restore happen.
    restart: () => void setTimeout(() => ctx.abort('rollback'), 200),
  };
}

/** Shared by both object classes: builds the core actor once, remembering its id for alarms. */
abstract class ActorObject<A extends { fetch(r: Request): Promise<Response> }> extends DurableObject<Env> {
  private actor: A | null = null;
  protected abstract make(env: ActorEnv): A;
  protected abstract readonly kind: ActorKind;
  /** Notebooks take live sockets; the Org actor does not (yet). */
  protected readonly hasLive: boolean = false;
  /** Only the org object updates the server. */
  protected updater(): Updater | undefined {
    return undefined;
  }

  protected actorFor(id: string | null): A {
    if (this.actor) return this.actor;
    const sql = new DurableSql(this.ctx.storage);
    sql.script('CREATE TABLE IF NOT EXISTS _host (k TEXT PRIMARY KEY, v TEXT NOT NULL)');
    const saved = sql.one<{ v: string }>("SELECT v FROM _host WHERE k = 'id'")?.v;
    const actorId = saved ?? id;
    if (!actorId) throw new Error('actor id unknown');
    if (!saved) sql.run("INSERT INTO _host (k, v) VALUES ('id', ?)", actorId);
    const storage = this.ctx.storage;
    this.actor = this.make({
      id: actorId,
      sql,
      clock,
      log,
      blobs: blobsOf(this.env),
      secrets: secretsOf(this.env),
      scheduler: {
        setAlarm: (at) => storage.setAlarm(at),
        getAlarm: () => storage.getAlarm(),
        deleteAlarm: () => storage.deleteAlarm(),
      },
      actors: actorsOf(this.env),
      live: this.hasLive ? liveOf(this.ctx) : null,
      history: historyOf(this.ctx),
      ...(this.env.ASSETS ? { viewer: true } : {}),
      ...(['1', 'true', 'on'].includes((this.env.OPENOTE_CLASS_FEATURES ?? '').toLowerCase()) ? { classes: true } : {}),
      ...(this.kind === 'org' ? { dial: cloudflareDial, outgoing: OUTGOING, driveApps: driveAppsFrom(this.env.GOOGLE_DRIVE_APP, this.env.ONEDRIVE_APP) } : {}),
      ...(this.updater() ? { updater: this.updater()! } : {}),
    });
    return this.actor;
  }

  override fetch(request: Request): Promise<Response> {
    // A notebook with no storage yet is made only by the org, so a made-up id writes nothing.
    if (!this.actor && !mayStart(this.kind, request) && !this.started()) return Promise.resolve(notStarted(request));
    return this.actorFor(request.headers.get(ID_HEADER)).fetch(request);
  }

  /** Whether this object has ever been built: it then has its `_host` table. Reading writes nothing. */
  private started(): boolean {
    return this.ctx.storage.sql.exec("SELECT 1 FROM sqlite_master WHERE type = 'table' AND name = '_host'").toArray().length > 0;
  }

  override async alarm(): Promise<void> {
    const actor = this.actorFor(null) as unknown as { alarm?: () => Promise<void> };
    await actor.alarm?.();
  }
}

/** The organisation, as a Durable Object. */
export class OrgObject extends ActorObject<OrgActor> {
  protected readonly kind = 'org';
  protected override updater(): Updater {
    return new CloudflareUpdater(this.env, this.ctx.storage);
  }
  protected make(env: ActorEnv) {
    return new OrgActor(env);
  }
}

/** A notebook, as a Durable Object. */
export class NotebookObject extends ActorObject<NotebookActor> {
  protected override readonly hasLive = true;
  protected readonly kind = 'notebook';

  constructor(ctx: DurableObjectState, env: Env) {
    super(ctx, env);
    // Answered by Cloudflare without waking the object, so idle sockets cost nothing (spec §6.3).
    ctx.setWebSocketAutoResponse(new WebSocketRequestResponsePair('{"t":"ping"}', '{"t":"pong"}'));
  }

  protected make(env: ActorEnv) {
    return new NotebookActor(env);
  }

  override async webSocketMessage(ws: WebSocket, message: string | ArrayBuffer): Promise<void> {
    const actor = this.actorFor(null);
    await actor.liveMessage(socketOf(ws), typeof message === 'string' ? message : new Uint8Array(message));
  }

  override async webSocketClose(ws: WebSocket): Promise<void> {
    this.actorFor(null).liveClose(socketOf(ws));
  }

  override async webSocketError(ws: WebSocket): Promise<void> {
    this.actorFor(null).liveClose(socketOf(ws));
  }
}

export default {
  fetch(request: Request, env: Env): Promise<Response> {
    const ip = request.headers.get('CF-Connecting-IP') ?? undefined;
    const tz = (request as { cf?: { timezone?: unknown } }).cf?.timezone;
    return handleFront({ clock, log, secrets: secretsOf(env), actors: actorsOf(env), blobs: blobsOf(env), ...(env.ASSETS ? { web: webOf(env)! } : {}) }, request, {
      ...(ip ? { ip } : {}),
      ...(typeof tz === 'string' ? { timeZone: tz } : {}),
      lanTest: env.LAN_TEST === '1',
    });
  },
} satisfies ExportedHandler<Env>;
