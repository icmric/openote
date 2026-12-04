// The test host: every port in memory, in one Node process, with a fake clock. The core must pass
// the same tests here and on Cloudflare (09 §1.4).
import {
  handleFront,
  NotebookActor,
  OrgActor,
  type ActorEnv,
  type ActorHost,
  type ActorKind,
  type BlobBody,
  type BlobHead,
  type Blobs,
  type Clock,
  type Log,
  type Scheduler,
  type Secrets,
} from '@openote/core';
import { NodeSql } from './sqlite.js';

export class FakeClock implements Clock {
  constructor(public t = 1796083200000) {} // 2026-12-01T00:00:00Z
  now(): number {
    return this.t;
  }
  advance(ms: number): void {
    this.t += ms;
  }
}

export class MemoryLog implements Log {
  events: { name: string; fields: Record<string, unknown> }[] = [];
  event(name: string, fields: Record<string, unknown> = {}): void {
    this.events.push({ name, fields });
  }
}

export class MemoryBlobs implements Blobs {
  readonly items = new Map<string, Uint8Array>();
  private async bytes(body: Uint8Array | ReadableStream<Uint8Array>): Promise<Uint8Array> {
    if (body instanceof Uint8Array) return body;
    return new Uint8Array(await new Response(body).arrayBuffer());
  }
  private static etag(b: Uint8Array): Promise<string> {
    return crypto.subtle.digest('SHA-256', new Uint8Array(b)).then((d) => Buffer.from(d).toString('hex'));
  }
  async put(key: string, body: Uint8Array | ReadableStream<Uint8Array>, _size: number): Promise<BlobHead> {
    const b = await this.bytes(body);
    this.items.set(key, b);
    return { size: b.byteLength, etag: await MemoryBlobs.etag(b) };
  }
  async get(key: string, range?: { offset: number; length: number }): Promise<BlobBody | null> {
    const b = this.items.get(key);
    if (!b) return null;
    const part = range ? b.subarray(range.offset, range.offset + range.length) : b;
    return { size: b.byteLength, etag: await MemoryBlobs.etag(b), body: new Response(new Uint8Array(part)).body! };
  }
  async head(key: string): Promise<BlobHead | null> {
    const b = this.items.get(key);
    return b ? { size: b.byteLength, etag: await MemoryBlobs.etag(b) } : null;
  }
  async delete(keys: string[]): Promise<void> {
    for (const k of keys) this.items.delete(k);
  }
  async list(prefix: string): Promise<{ keys: string[]; cursor: string | null }> {
    return { keys: [...this.items.keys()].filter((k) => k.startsWith(prefix)).sort(), cursor: null };
  }
}

class MemoryScheduler implements Scheduler {
  at: number | null = null;
  async setAlarm(at: number) {
    this.at = at;
  }
  async getAlarm() {
    return this.at;
  }
  async deleteAlarm() {
    this.at = null;
  }
}

interface Slot {
  actor: OrgActor | NotebookActor;
  sql: NodeSql;
  scheduler: MemoryScheduler;
  queue: Promise<unknown>;
}

export const TEST_SECRETS = {
  SESSION_KEY: 'k1:' + 'A'.repeat(43),
  SETUP_TOKEN: 'test-setup-token-not-secret',
};

/** One whole server in memory. `fetch` is what a client calls. */
export class TestServer implements ActorHost {
  readonly clock = new FakeClock();
  readonly log = new MemoryLog();
  readonly blobs = new MemoryBlobs();
  readonly secrets: Secrets = { get: async (n) => TEST_SECRETS[n] };
  private readonly slots = new Map<string, Slot>();
  readonly origin = 'https://notes.test.example';

  private slot(kind: ActorKind, id: string): Slot {
    const key = `${kind}:${id}`;
    let s = this.slots.get(key);
    if (!s) {
      const sql = new NodeSql();
      const scheduler = new MemoryScheduler();
      const env: ActorEnv = { id, sql, clock: this.clock, log: this.log, blobs: this.blobs, secrets: this.secrets, scheduler, actors: this, live: null };
      const actor = kind === 'org' ? new OrgActor(env) : new NotebookActor(env);
      s = { actor, sql, scheduler, queue: Promise.resolve() };
      this.slots.set(key, s);
    }
    return s;
  }

  /** One request at a time per actor, as a Durable Object runs them. */
  call(kind: ActorKind, id: string, request: Request): Promise<Response> {
    const s = this.slot(kind, id);
    const run = s.queue.then(() => s.actor.fetch(request));
    s.queue = run.catch(() => undefined);
    return run;
  }

  fetch(path: string, init?: RequestInit): Promise<Response> {
    return handleFront({ clock: this.clock, log: this.log, secrets: this.secrets, actors: this, blobs: this.blobs }, new Request(this.origin + path, init));
  }

  /** For tests that look inside an actor's database. */
  sqlOf(kind: ActorKind, id: string): NodeSql {
    return this.slot(kind, id).sql;
  }
}
