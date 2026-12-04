// The eight ports (server design 09 §1.2). Everything host-specific is behind these; the core uses
// only web-standard APIs besides them. A host implements these and nothing else.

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
}
export interface Live {
  /** Accepts a WebSocket upgrade for this actor and returns the response to send. */
  accept(request: Request, attachment: unknown): { response: Response; socket: LiveSocket };
  sockets(): LiveSocket[];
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
}

/** What the front (the stateless request handler) is given. */
export interface FrontEnv {
  clock: Clock;
  log: Log;
  secrets: Secrets;
  actors: ActorHost;
  blobs: Blobs;
}
