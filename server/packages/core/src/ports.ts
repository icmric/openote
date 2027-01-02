// The eight ports (server design 09 §1.2). Everything host-specific is behind these; the core uses
// only web-standard APIs besides them. A host implements these and nothing else.
import type { DriveApps } from './offsite/apps.js';
import type { Dial } from './mail/smtp.js';
import type { Issuers, OidcFetch } from './auth/oidc.js';
import type { ReleaseManifest } from './update/release.js';

/** A value SQLite and the hosts store as-is. Times are integers (spec 15 §2.5). */
export type SqlValue = string | number | bigint | null | Uint8Array;
export type Row = Record<string, SqlValue>;

/**
 * An actor's own database. Synchronous on purpose: Durable Object SQLite and node:sqlite are both
 * synchronous, and an actor's request then runs with no await between reading and writing, so two
 * requests can never interleave inside one rule (build plan 12 §4).
 */
export interface Sql {
  all<T extends Row = Row>(query: string, ...params: SqlValue[]): T[];
  one<T extends Row = Row>(query: string, ...params: SqlValue[]): T | undefined;
  run(query: string, ...params: SqlValue[]): { changes: number };
  /** Runs fn atomically; a throw rolls everything back. */
  tx<T>(fn: () => T): T;
  /** Runs a script of several statements (migrations only). */
  script(sql: string): void;
}

export interface BlobHead {
  size: number;
  etag: string;
}
export interface BlobBody extends BlobHead {
  body: ReadableStream<Uint8Array>;
}
export interface Blobs {
  put(key: string, body: Uint8Array | ReadableStream<Uint8Array>, size: number): Promise<BlobHead>;
  get(key: string, range?: { offset: number; length: number }): Promise<BlobBody | null>;
  head(key: string): Promise<BlobHead | null>;
  delete(keys: string[]): Promise<void>;
  list(prefix: string, cursor?: string): Promise<{ keys: string[]; cursor: string | null }>;
}

export interface Clock {
  /** Unix milliseconds. */
  now(): number;
}

export interface Log {
  event(name: string, fields?: Record<string, unknown>): void;
}

export interface Secrets {
  get(name: 'SESSION_KEY' | 'SETUP_TOKEN'): Promise<string | undefined>;
}

/** Per-actor timer: one alarm at a time, like a Durable Object alarm. */
export interface Scheduler {
  setAlarm(at: number): Promise<void>;
  getAlarm(): Promise<number | null>;
  deleteAlarm(): Promise<void>;
}

export type ActorKind = 'org' | 'notebook';

/** Finds an actor by kind and id and sends it a request. Each actor handles one request at a time. */
export interface ActorHost {
  call(kind: ActorKind, id: string, request: Request): Promise<Response>;
}

/**
 * Live connections (step 5). The host accepts the socket and hands the core a handle; on Cloudflare
 * the actor may sleep while sockets stay open, so a socket's state lives in its attachment.
 */
export interface LiveSocket {
  send(data: string | Uint8Array): void;
  close(code: number, reason: string): void;
  attachment<T>(): T | null;
  attach(value: unknown): void;
  /** Bytes queued and not yet sent, where the host can tell; 0 where it cannot. */
  buffered(): number;
  /** Waits until no more than `bytes` are queued; false when the connection closed instead. At once where the host cannot tell. */
  drained(bytes: number): Promise<boolean>;
}
export interface Live {
  /** Accepts a WebSocket upgrade for this actor and returns the response to send. */
  accept(request: Request, attachment: unknown): { response: Response; socket: LiveSocket };
  sockets(): LiveSocket[];
}

/**
 * How this host puts a new server build in place (docs/server/20-updates.md). Only the Org actor is
 * given one, and only on a host that can update itself; without it the server says it cannot.
 */
export interface Updater {
  /** Which build of a release this host runs. */
  readonly build: 'cloudflare' | 'docker';
  /** Downloads release files. */
  fetch(url: string): Promise<Response>;
  /** Tests only: other release keys and another place to look. */
  readonly keys?: readonly string[];
  readonly releases?: string;
  /** Why this server cannot install a build by itself now (a short code), or null when it can. */
  blocked(): Promise<string | null>;
  /** A reference to the build running now, to go back to; null when there is nothing to go back to. */
  current(): Promise<string | null>;
  /** Keeps a way back to the data as it is now, where the host can; returns its name, or null. */
  backup(): Promise<string | null>;
  /**
   * Puts `file` in place as the server. The running build may stop before this returns (Cloudflare
   * restarts the object; Docker restarts the process), so everything needed after it is saved first.
   */
  install(file: Uint8Array, manifest: ReleaseManifest): Promise<void>;
  /** Goes back to the build `current()` named. */
  rollback(previous: string | null): Promise<void>;
}

/** What every actor is given. */
export interface ActorEnv {
  id: string;
  sql: Sql;
  clock: Clock;
  log: Log;
  blobs: Blobs;
  secrets: Secrets;
  scheduler: Scheduler;
  actors: ActorHost;
  live: Live | null;
  /** This host carries the web viewer's files (docs/server/27). Left out means it does not: web viewing is then not offered. */
  viewer?: boolean;
  /**
   * Class features are on (hand-outs, marking, feedback, sending a page for review and new class teams). Left out means
   * off, which is how releases ship (Eric, 27 Dec 2026: parked for launch). Existing class data is never touched either way.
   */
  classes?: boolean;
  /** The Org actor only, on a host that can update itself. */
  updater?: Updater;
  /** Tests only: where Google and Microsoft sign-in calls go. Hosts leave it out and the standard `fetch` and the real providers are used. */
  oidc?: { fetch: OidcFetch; issuers: Issuers; allowHttp: boolean; builtIn?: Partial<Record<'microsoft', string>> };
  /** The Org actor only, on a host that makes its own backups (Docker). */
  backups?: Backups;
  /** On a host that keeps this actor's own history (Cloudflare: 30 days), so it can be put back to an earlier time. */
  history?: History;
  /**
   * Where the off-server copy's calls go. A host inside someone's network (Docker) gives one that refuses
   * private places by where a name really points. Cloudflare leaves it out: its own `fetch` already does.
   */
  fetch?: (url: string, init?: RequestInit) => Promise<Response>;
  /** The Org actor only: opens a connection to a mail server, for the admins' email alerts (docs/server/25). */
  dial?: Dial;
  /** The Org actor only: how much one run of this host may call out, for the off-server copy. Left out where there is no limit. */
  outgoing?: { calls: number; pages: number };
  /** The Org actor only: the owner's own registrations with Google and Microsoft, in place of Openote's. */
  driveApps?: DriveApps;
  /** Tests only: let the copy go to an http or private address. */
  allowPrivateOffsite?: boolean;
}

/**
 * An actor's own storage history (Cloudflare's point-in-time recovery). Going back is two steps so
 * the answer can be sent first: `restoreOnNextStart` says which moment to go back to and returns the
 * moment that undoes it; `restart` ends this run of the actor so the restore happens.
 */
export interface History {
  /** The oldest time that can be gone back to, in ms. */
  earliest(now: number): number;
  /** A bookmark for this moment (what is there right now). */
  current(): Promise<string>;
  /** A bookmark for an earlier time; throws when that is outside the history kept. */
  at(time: number): Promise<string>;
  /** The next start of this actor finds its storage as the bookmark had it. Returns the bookmark that undoes this. */
  restoreOnNextStart(bookmark: string): Promise<string>;
  /** Ends this run of the actor after the current answer is sent. */
  restart(): void;
}

/** What a backup try came to; kept by the host (05 §5). */
export interface BackupStatus {
  ok: boolean;
  at: number;
  bytes?: number;
  error?: string;
  /** What opening the backup straight after it was made found (the person's own backup key is not tested). */
  check?: { ok: boolean; databases: number; files: number; error?: string };
}

/** The host's nightly backups, as the Organisation window sees them. */
export interface Backups {
  /** How the last try went, or null before any. */
  last(): Promise<BackupStatus | null>;
  /** Makes one now. */
  now(): Promise<BackupStatus>;
  /** Keeps the audit log aside while a restore swaps the database, so the restore cannot roll it back (docs/server/23 §9). */
  keepAudit(json: string): Promise<void>;
  /** At start-up: what `keepAudit` kept, once, or null. */
  takeAudit(): string | null;
  /** Once what `takeAudit` gave is in the database: only then is it forgotten, so a stop in between carries it again. */
  clearAudit?(): void;
  /** Whether backups are locked with a key, and since when. */
  key(): Promise<{ set: boolean; at?: number }>;
  /** Makes a new backup key, locks backups made from now on with it, and returns it to be shown once. */
  makeKey(): Promise<string>;
  /** The backups there are, newest first. */
  list(): Promise<{ name: string; at: number; encrypted: boolean; bad?: boolean }[]>;
  /** Whether a backup is being made or opened now, the nightly one too. */
  busy?(): Promise<boolean>;
  /** The last restore that was opened but could not be put in place; what was there is still there. */
  restoreProblem?(): Promise<{ at: number; name: string } | null>;
  /**
   * Opens a backup and checks it, then arranges for it to replace everything when the server restarts
   * (the data it replaces is kept aside, not deleted). `restarting` says whether the host restarts by
   * itself; if not, the admin restarts it.
   */
  restore(name: string, key?: string): Promise<{ ok: true; restarting: boolean } | { ok: false; problem: 'key' | 'backup'; message: string }>;
}

/** What the front (the stateless request handler) is given. */
/** The web viewer's files (docs/server/27), served under /web/. A host that has none leaves it out. */
export interface WebFiles {
  /**
   * The file at [path] (no leading slash, already checked to hold no `..`), or null. [opts.accept] is the browser's
   * Accept-Encoding and [opts.ifNoneMatch] its If-None-Match: a host that knows a file's tag may answer
   * `notModified` without reading it, and may send it compressed (`encoding`) when the browser takes that.
   */
  get(path: string, opts?: { accept?: string; ifNoneMatch?: string }): Promise<{ body: Uint8Array; type: string; etag?: string; encoding?: 'br' | 'gzip' } | { notModified: true; etag: string } | null>;
}

export interface FrontEnv {
  clock: Clock;
  /** The web viewer's files, when this host carries them. */
  web?: WebFiles;
  log: Log;
  secrets: Secrets;
  actors: ActorHost;
  blobs: Blobs;
}
