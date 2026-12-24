// The test host: every port in memory, in one Node process, with a fake clock. The core must pass
// the same tests here and on Cloudflare (09 §1.4).
import {
  handleFront,
  mayStart,
  notStarted,
  NotebookActor,
  OrgActor,
  type ActorEnv,
  type ActorHost,
  type ActorKind,
  type BlobBody,
  type BlobHead,
  type Blobs,
  type Clock,
  type History,
  type Log,
  type Scheduler,
  type Secrets,
  type Updater,
} from '@openote/core';
import { NodeSql } from '../../host-node/src/sql.js';
import { TestDevice } from './client.js';
import { MemoryLive, type WsLike } from './live.js';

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
  /** Makes the next call of this kind fail, as an unreachable store would. */
  failNext: 'put' | 'head' | 'get' | null = null;
  private trip(kind: 'put' | 'head' | 'get'): void {
    if (this.failNext === kind) {
      this.failNext = null;
      throw new Error(`file store unreachable (test, ${kind})`);
    }
  }
  private async bytes(body: Uint8Array | ReadableStream<Uint8Array>): Promise<Uint8Array> {
    if (body instanceof Uint8Array) return body;
    return new Uint8Array(await new Response(body).arrayBuffer());
  }
  private static etag(b: Uint8Array): Promise<string> {
    return crypto.subtle.digest('SHA-256', new Uint8Array(b)).then((d) => Buffer.from(d).toString('hex'));
  }
  async put(key: string, body: Uint8Array | ReadableStream<Uint8Array>, _size: number): Promise<BlobHead> {
    this.trip('put');
    const b = await this.bytes(body);
    this.items.set(key, b);
    return { size: b.byteLength, etag: await MemoryBlobs.etag(b) };
  }
  async get(key: string, range?: { offset: number; length: number }): Promise<BlobBody | null> {
    this.trip('get');
    const b = this.items.get(key);
    if (!b) return null;
    const part = range ? b.subarray(range.offset, range.offset + range.length) : b;
    return { size: b.byteLength, etag: await MemoryBlobs.etag(b), body: new Response(new Uint8Array(part)).body! };
  }
  async head(key: string): Promise<BlobHead | null> {
    this.trip('head');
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
  env: ActorEnv;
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
  /** The Org actor's Updater, for update tests; set before the first request. */
  updater: Updater | undefined;
  /** Tests only: the stand-in Google or Microsoft the Org actor calls; set before the first request. */
  oidc: ActorEnv['oidc'];
  /** Tests only: an actor's storage history (what Cloudflare keeps); set before the first request. */
  history: ((kind: ActorKind, id: string) => History) | undefined;
  /** Tests only: where the off-server copy's requests go instead of the network; set before the first request. */
  offsiteFetch: ActorEnv['fetch'];
  /** Tests only: the mail server the email alerts go to; set before the first request. */
  mailDial: ActorEnv['dial'];

  private slot(kind: ActorKind, id: string): Slot {
    const key = `${kind}:${id}`;
    let s = this.slots.get(key);
    if (!s) {
      const sql = new NodeSql();
      const scheduler = new MemoryScheduler();
      const live = kind === 'notebook' ? new MemoryLive(() => this.slots.get(key)!.actor as NotebookActor, (c) => this.handOver(c)) : null;
      const env: ActorEnv = { id, sql, clock: this.clock, log: this.log, blobs: this.blobs, secrets: this.secrets, scheduler, actors: this, live };
      if (kind === 'org' && this.updater) env.updater = this.updater;
      if (kind === 'org' && this.oidc) env.oidc = this.oidc;
      if (this.history) env.history = this.history(kind, id);
      if (kind === 'org' && this.offsiteFetch) env.fetch = this.offsiteFetch;
      if (kind === 'org' && this.mailDial) env.dial = this.mailDial;
      const actor = kind === 'org' ? new OrgActor(env) : new NotebookActor(env);
      s = { actor, sql, scheduler, env };
      this.slots.set(key, s);
    }
    return s;
  }

  /**
   * Like a Durable Object: one actor instance, its synchronous work never interleaved (JavaScript
   * runs one thing at a time), and a request that awaits lets others run (build plan 12 §9).
   */
  call(kind: ActorKind, id: string, request: Request): Promise<Response> {
    if (kind === 'notebook' && this.notebooksDown) return Promise.reject(new Error('notebook unreachable (test)'));
    // Like the real hosts: a notebook never made is made only by the org.
    if (!this.started(kind, id) && !mayStart(kind, request)) return Promise.resolve(notStarted(request));
    return this.slot(kind, id).actor.fetch(request);
  }

  private readonly tickets = new Map<string, WsLike>();
  private handOver(client: WsLike): string {
    const id = crypto.randomUUID();
    this.tickets.set(id, client);
    return id;
  }
  /** The client end of a socket the test host accepted (see MemoryLive). */
  takeSocket(res: Response): WsLike | null {
    const id = res.headers.get('openote-test-socket');
    const ws = id ? this.tickets.get(id) : undefined;
    if (id) this.tickets.delete(id);
    return ws ?? null;
  }

  /** Whether an actor has been built, so has storage. */
  started(kind: ActorKind, id: string): boolean {
    return this.slots.has(`${kind}:${id}`);
  }

  /** Drops an actor's memory and builds it again from its database, like a Durable Object waking. */
  sleep(kind: ActorKind, id: string): void {
    const s = this.slot(kind, id);
    s.actor = kind === 'org' ? new OrgActor(s.env) : new NotebookActor(s.env);
  }

  /** Makes every notebook actor unreachable, to test retries. */
  notebooksDown = false;

  /** A notebook's access copy as it stands: person -> level, and its devices. */
  accessCopy(notebookId: string): { version: number; people: Record<string, string>; devices: string[] } {
    const sql = this.sqlOf('notebook', notebookId);
    const meta = sql.one<{ acl_version: number }>('SELECT acl_version FROM meta');
    return {
      version: meta ? Number(meta.acl_version) : 0,
      people: Object.fromEntries(sql.all<{ person_id: string; level: string }>('SELECT person_id, level FROM access').map((r) => [r.person_id, r.level])),
      devices: sql.all<{ device_id: string }>('SELECT device_id FROM access_device ORDER BY device_id').map((r) => r.device_id),
    };
  }

  /** A client's request. `ip` is the address the host would report. */
  fetch(path: string, init?: RequestInit & { ip?: string }): Promise<Response> {
    const { ip = '203.0.113.7', ...rest } = init ?? {};
    return handleFront({ clock: this.clock, log: this.log, secrets: this.secrets, actors: this, blobs: this.blobs }, new Request(this.origin + path, rest), { ip });
  }

  /** A new device for this server, on its fake clock. */
  device(id?: string): Promise<TestDevice> {
    return TestDevice.make((path, init) => this.fetch(path, init), this.origin, { now: () => this.clock.now(), socketOf: (r) => this.takeSocket(r), ...(id ? { id } : {}) });
  }

  /** Finishes setup and joins the first admin's device. */
  async setUp(adminName = 'Alex Admin', orgName = 'Riverside High School', kind: 'school' | 'business' | 'personal' = 'school'): Promise<{ admin: TestDevice; recoveryCode: string }> {
    const recoveryCode = 'ABCD-EFGH-JKMN-PQRS-TUVW-XYZ2';
    const res = await this.fetch('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, kind, name: orgName, timeZone: 'Australia/Sydney', locale: 'en-AU', updatesAuto: true, updatesTime: '00:00', adminName, recoveryCode, saved: true }),
    });
    if (res.status !== 201) throw new Error(`setup failed: ${res.status} ${await res.text()}`);
    const { code } = (await res.json()) as { code: string };
    const admin = await this.device();
    const j = await admin.join(code, adminName);
    if (j.status !== 200) throw new Error(`admin join failed: ${j.status} ${await j.text()}`);
    const s = await admin.signIn();
    if (s.status !== 200) throw new Error(`admin sign-in failed: ${s.status} ${await s.text()}`);
    return { admin, recoveryCode };
  }

  /** Runs every actor alarm that is due at the fake clock's time. */
  async runAlarms(): Promise<void> {
    for (const s of this.slots.values()) {
      if (s.scheduler.at !== null && s.scheduler.at <= this.clock.now()) {
        s.scheduler.at = null;
        await (s.actor as { alarm?: () => Promise<void> }).alarm?.();
      }
    }
  }

  /** For tests that drive an actor directly (sealing at a chosen stopping point). */
  actorOf(kind: ActorKind, id: string): OrgActor | NotebookActor {
    return this.slot(kind, id).actor;
  }

  /** For tests that look inside an actor's database. */
  sqlOf(kind: ActorKind, id: string): NodeSql {
    return this.slot(kind, id).sql;
  }
}

/** A stand-in for Cloudflare's history: remembers what it was asked and sets nothing back by itself. */
export class FakeHistory implements History {
  readonly calls: string[] = [];
  restarted = 0;
  constructor(private readonly clock: Clock, readonly name: string) {}
  earliest(now: number): number {
    return now - 30 * 86_400_000;
  }
  async current(): Promise<string> {
    return `${this.name}@now`;
  }
  async at(time: number): Promise<string> {
    this.calls.push(`at:${time}`);
    if (time < this.earliest(this.clock.now())) throw new Error('outside the history');
    return `${this.name}@${time}`;
  }
  async restoreOnNextStart(bookmark: string): Promise<string> {
    this.calls.push(`restore:${bookmark}`);
    return `${this.name}@undo${this.calls.length}`;
  }
  restart(): void {
    this.restarted++;
  }
}
