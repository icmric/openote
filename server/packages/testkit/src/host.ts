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
  type SqlValue,
  type Updater,
} from '@openote/core';
import { NodeSql } from '../../host-node/src/sql.js';
import { TestDevice } from './client.js';
import { MemoryLive, type WsLike } from './live.js';

/** A clock that moves only when told to. */
export class FakeClock implements Clock {
  constructor(public t = 1796083200000) {} // 2026-12-01T00:00:00Z
  now(): number {
    return this.t;
  }
  advance(ms: number): void {
    this.t += ms;
  }
}

/** Keeps what was logged, for a test to read. */
export class MemoryLog implements Log {
  events: { name: string; fields: Record<string, unknown> }[] = [];
  event(name: string, fields: Record<string, unknown> = {}): void {
    this.events.push({ name, fields });
  }
}

/** Files kept in memory. */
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

interface Dump {
  tables: { name: string; sql: string; rows: Record<string, SqlValue>[] }[];
  rest: string[];
}

function dumpOf(sql: NodeSql): Dump {
  const all = sql.all<{ type: string; name: string; sql: string | null }>("SELECT type, name, sql FROM sqlite_master WHERE name NOT LIKE 'sqlite_%'");
  return {
    tables: all.filter((r) => r.type === 'table').map((r) => ({ name: r.name, sql: r.sql!, rows: sql.all(`SELECT * FROM "${r.name}"`) })),
    rest: all.filter((r) => r.type !== 'table' && r.sql).map((r) => r.sql!),
  };
}

function loadInto(sql: NodeSql, d: Dump): void {
  sql.run('PRAGMA foreign_keys = OFF');
  for (const t of d.tables) {
    sql.run(t.sql);
    for (const r of t.rows) {
      const cols = Object.keys(r);
      sql.run(`INSERT INTO "${t.name}" (${cols.map((c) => `"${c}"`).join(',')}) VALUES (${cols.map(() => '?').join(',')})`, ...cols.map((c) => r[c]!));
    }
  }
  for (const s of d.rest) sql.run(s);
  sql.run('PRAGMA foreign_keys = ON');
}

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
  /** Whether this host carries the web viewer's files; a test turns it off. */
  viewer = true;
  /** Whether class features are on; the tests keep them on, and one test turns them off. */
  classes = true;
  /** Tests only: what the host keeps as backups; set before the first request that needs them. */
  backups: ActorEnv['backups'];
  /** Tests only: the stand-in Google or Microsoft the Org actor calls; set before the first request. */
  oidc: ActorEnv['oidc'];
  /** Tests only: an actor's storage history (what Cloudflare keeps); set before the first request. */
  history: ((kind: ActorKind, id: string) => History) | undefined;
  /** Tests only: where the off-server copy's requests go instead of the network; set before the first request. */
  offsiteFetch: ActorEnv['fetch'];
  /** Tests only: this host's limits and registrations for those copies; set before the first request. */
  outgoing: ActorEnv['outgoing'];
  driveApps: ActorEnv['driveApps'];
  /** Tests only: the mail server the email alerts go to; set before the first request. */
  mailDial: ActorEnv['dial'];

  private slot(kind: ActorKind, id: string): Slot {
    const key = `${kind}:${id}`;
    let s = this.slots.get(key);
    if (!s) {
      const sql = new NodeSql();
      const scheduler = new MemoryScheduler();
      const live = kind === 'notebook' ? new MemoryLive(() => this.slots.get(key)!.actor as NotebookActor, (c) => this.handOver(c)) : null;
      const env: ActorEnv = { id, sql, clock: this.clock, log: this.log, blobs: this.blobs, secrets: this.secrets, scheduler, actors: this, live, ...(this.viewer ? { viewer: true } : {}), ...(this.classes ? { classes: true } : {}) };
      if (kind === 'org' && this.updater) env.updater = this.updater;
      if (kind === 'org' && this.backups) env.backups = this.backups;
      if (kind === 'org' && this.oidc) env.oidc = this.oidc;
      if (this.history) env.history = this.history(kind, id);
      if (this.keepsHistory) env.history = this.realHistory(key);
      if (kind === 'org' && this.offsiteFetch) env.fetch = this.offsiteFetch;
      if (kind === 'org' && this.outgoing) env.outgoing = this.outgoing;
      if (kind === 'org' && this.driveApps) env.driveApps = this.driveApps;
      if (kind === 'org' && this.mailDial) env.dial = this.mailDial;
      const actor = kind === 'org' ? new OrgActor(env) : new NotebookActor(env);
      s = { actor, sql, scheduler, env };
      this.slots.set(key, s);
    }
    return s;
  }

  /**
   * Set before the first request: every actor keeps its own history and really goes back, as on Cloudflare.
   * Each state after a request is remembered with its time; `restart` ends the run, and the next one starts
   * from the bookmark chosen, with no alarm set (whether Cloudflare puts the alarm back is not documented).
   */
  keepsHistory = false;
  /** How long after a change the history has it, as on Cloudflare (about two minutes). */
  historyLag = 0;
  /** The actor whose bookmark for a time turns out to be from before it held anything. */
  empties = '';
  /** How many more requests an actor told to restart still answers, as Cloudflare ends it a moment later. */
  restartAfter = 0;
  /** Makes a restore fail for the actors it names. */
  restoreFails: ((key: string) => boolean) | null = null;
  private readonly pasts = new Map<string, { t: number; dump: Dump }[]>();
  private readonly armed = new Map<string, string>();
  private readonly ending = new Map<string, number>();

  private remember(key: string): void {
    const s = this.slots.get(key);
    if (!this.keepsHistory || !s) return;
    const past = this.pasts.get(key) ?? [];
    this.pasts.set(key, past);
    past.push({ t: this.clock.now(), dump: dumpOf(s.env.sql as NodeSql) });
  }

  private realHistory(key: string): History {
    const day = 86_400_000;
    const now = () => {
      this.remember(key);
      return `${key}#${this.pasts.get(key)!.length - 1}`;
    };
    return {
      earliest: (t) => t - 29 * day,
      current: async () => now(),
      at: async (time) => {
        if (time < this.clock.now() - 30 * day) throw new Error('outside the history');
        const past = this.pasts.get(key) ?? [];
        let i = -1;
        while (i + 1 < past.length && past[i + 1]!.t + this.historyLag <= time) i++;
        if (this.empties === key) return `${key}#none`;
        if (i < 0) throw new Error('Requested time is before this database existed.');
        return `${key}#${i}`;
      },
      restoreOnNextStart: async (bookmark) => {
        if (this.restoreFails?.(key)) throw new Error('restore failed (test)');
        if (!bookmark.startsWith(`${key}#`)) throw new Error(`not this actor's bookmark: ${bookmark}`);
        const undo = now();
        this.armed.set(key, bookmark);
        return undo;
      },
      restart: () => void this.ending.set(key, this.restartAfter),
    };
  }

  /** Loses what an actor's history held so far. */
  forget(kind: ActorKind, id: string): void {
    this.pasts.set(`${kind}:${id}`, []);
  }

  /** Ends the run of an actor told to restart, once it has answered as many more requests as it may. */
  private endIfDue(key: string): void {
    const left = this.ending.get(key);
    if (left === undefined) return;
    if (left > 0) return void this.ending.set(key, left - 1);
    this.ending.delete(key);
    const s = this.slots.get(key)!;
    const mark = this.armed.get(key);
    this.armed.delete(key);
    if (mark) {
      s.sql = new NodeSql();
      s.env = { ...s.env, sql: s.sql };
      const past = this.pasts.get(key)![Number(mark.split('#')[1])];
      if (past) loadInto(s.sql, past.dump);
      s.scheduler.at = null;
    }
    s.actor = key.startsWith('org:') ? new OrgActor(s.env) : new NotebookActor(s.env);
  }

  /** Turns class features on or off for actors that already exist, as a host restarted with the switch changed would. */
  setClasses(on: boolean): void {
    this.classes = on;
    for (const s of this.slots.values()) {
      if (on) s.env.classes = true;
      else delete s.env.classes;
    }
  }

  /** Ends an actor's run now, as a crash would: an armed restore still happens, as on Cloudflare. */
  crash(kind: ActorKind, id: string): void {
    this.ending.set(`${kind}:${id}`, 0);
    this.endIfDue(`${kind}:${id}`);
  }

  /**
   * Like a Durable Object: one actor instance, its synchronous work never interleaved (JavaScript
   * runs one thing at a time), and a request that awaits lets others run (build plan 12 §9).
   */
  call(kind: ActorKind, id: string, request: Request): Promise<Response> {
    if (kind === 'notebook' && this.notebooksDown) return Promise.reject(new Error('notebook unreachable (test)'));
    // Like the real hosts: a notebook never made is made only by the org.
    if (!this.started(kind, id) && !mayStart(kind, request)) return Promise.resolve(notStarted(request));
    const key = `${kind}:${id}`;
    this.endIfDue(key);
    const res = this.slot(kind, id).actor.fetch(request);
    return this.keepsHistory ? res.finally(() => this.remember(key)) : res;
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
    for (const key of [...this.slots.keys()]) {
      this.endIfDue(key);
      const s = this.slots.get(key)!;
      if (s.scheduler.at !== null && s.scheduler.at <= this.clock.now()) {
        s.scheduler.at = null;
        await (s.actor as { alarm?: () => Promise<void> }).alarm?.();
        this.remember(key);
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
