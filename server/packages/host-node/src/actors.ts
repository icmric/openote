// The ActorHost and Scheduler ports for one Node process (docs/server/18 §1). Each actor is built on
// first use from its own SQLite file and handles its requests like a Durable Object: JavaScript runs
// one thing at a time, so a rule with no `await` between reading and writing is never interleaved
// (build plan 12 §9). Idle notebooks are closed and opened again when needed; alarms are kept in a
// small shared index so they survive a restart without opening every notebook.
import { nodeDial } from './dial.js';
import { guardedFetch } from './guarded-fetch.js';
import fs from 'node:fs';
import path from 'node:path';
import {
  NotebookActor,
  OrgActor,
  mayStart,
  notStarted,
  type ActorEnv,
  type ActorHost,
  type ActorKind,
  type Blobs,
  type Clock,
  type Log,
  type Scheduler,
  type Secrets,
  type Backups,
  type Updater,
  driveAppsFrom,
} from '@openote/core';
import { NodeSql } from './sql.js';
import { NodeLive, type Upgrades } from './live.js';
import { actorFile, alarmsFile } from './paths.js';

/** A notebook unused this long, with no socket open, is closed (09 §2.1). */
export const IDLE_MS = 10 * 60_000;
/** An alarm that failed is tried again this much later. */
const ALARM_RETRY_MS = 60_000;

interface Slot {
  kind: ActorKind;
  id: string;
  sql: NodeSql;
  actor: OrgActor | NotebookActor;
  live: NodeLive | null;
  busy: number;
  used: number;
}

export interface LocalActorsOptions {
  data: string;
  clock: Clock;
  log: Log;
  blobs: Blobs;
  secrets: Secrets;
  upgrades: Upgrades;
  /** Where calls for actors this process does not own go; itself when it owns everything. */
  route: () => ActorHost;
  /** Whether this process owns an actor (one process owns everything). */
  owns: (kind: ActorKind, id: string) => boolean;
  maxOpenNotebooks: number;
  /** How the server installs its own update; only the org actor uses it. */
  updater?: Updater;
  backups?: Backups;
  /** For a copy kept on this network (a MinIO or Nextcloud on http or a private address); off by default. */
  allowPrivateOffsite?: boolean;
  /** This process serves the web viewer's files (`OPENOTE_WEB`). */
  viewer?: boolean;
  /** Class features are on (`OPENOTE_CLASS_FEATURES`). Off in releases. */
  classes?: boolean;
}

/** What the off-server copy reaches the network through: never a private place, however the name is written. */
const guardedOut = guardedFetch();

const keyOf = (kind: ActorKind, id: string) => `${kind}:${id}`;

/** Keeps the actors that live in this process, and starts one when it is first asked for. */
export class LocalActors implements ActorHost {
  private readonly slots = new Map<string, Slot>();
  private readonly alarms: NodeSql;
  private timer: NodeJS.Timeout | null = null;
  private sweeper: NodeJS.Timeout | null = null;
  private stopped = false;

  constructor(private readonly o: LocalActorsOptions) {
    fs.mkdirSync(o.data, { recursive: true });
    this.alarms = new NodeSql(alarmsFile(o.data));
    this.alarms.script('CREATE TABLE IF NOT EXISTS alarm (kind TEXT NOT NULL, id TEXT NOT NULL, at INTEGER NOT NULL, PRIMARY KEY (kind, id))');
  }

  /** Starts the alarm timer and the idle sweep. */
  start(): void {
    this.arm();
    this.sweeper = setInterval(() => this.sweep(), 60_000);
    this.sweeper.unref();
  }

  get openNotebooks(): number {
    let n = 0;
    for (const s of this.slots.values()) if (s.kind === 'notebook') n++;
    return n;
  }

  private slot(kind: ActorKind, id: string): Slot {
    const key = keyOf(kind, id);
    const had = this.slots.get(key);
    if (had) return had;
    const file = actorFile(this.o.data, kind, id); // refuses an id that is not one the core makes
    fs.mkdirSync(path.dirname(file), { recursive: true });
    const sql = new NodeSql(file);
    const live = kind === 'notebook' ? new NodeLive(this.o.upgrades, () => s.actor as NotebookActor) : null;
    const env: ActorEnv = {
      id,
      sql,
      clock: this.o.clock,
      log: this.o.log,
      blobs: this.o.blobs,
      secrets: this.o.secrets,
      scheduler: this.scheduler(kind, id),
      actors: this.o.route(),
      live,
      ...(this.o.viewer ? { viewer: true } : {}),
      ...(this.o.classes ? { classes: true } : {}),
      ...(kind === 'org' && this.o.updater ? { updater: this.o.updater } : {}),
      ...(kind === 'org' && this.o.backups ? { backups: this.o.backups } : {}),
      ...(kind === 'org' && this.o.allowPrivateOffsite ? { allowPrivateOffsite: true } : { fetch: guardedOut }),
      ...(kind === 'org' ? { driveApps: driveAppsFrom(process.env.OPENOTE_GOOGLE_DRIVE_APP, process.env.OPENOTE_ONEDRIVE_APP), dial: nodeDial({ allowPrivate: this.o.allowPrivateOffsite ?? false }) } : {}),
    };
    const s: Slot = { kind, id, sql, live, busy: 0, used: this.o.clock.now(), actor: null as unknown as OrgActor };
    s.actor = kind === 'org' ? new OrgActor(env) : new NotebookActor(env);
    this.slots.set(key, s);
    this.makeRoom(s);
    return s;
  }

  call(kind: ActorKind, id: string, request: Request): Promise<Response> {
    if (this.stopped) return Promise.reject(new Error('server stopping'));
    // A notebook with no file yet is made only by the org, so a made-up id creates no file.
    if (!this.slots.has(keyOf(kind, id)) && !mayStart(kind, request) && !fs.existsSync(actorFile(this.o.data, kind, id))) return Promise.resolve(notStarted(request));
    const s = this.slot(kind, id);
    s.busy++;
    s.used = this.o.clock.now();
    return s.actor.fetch(request).finally(() => {
      s.busy--;
      s.used = this.o.clock.now();
    });
  }

  // ------------------------------------------------------------ alarms

  private scheduler(kind: ActorKind, id: string): Scheduler {
    return {
      setAlarm: async (at) => {
        this.alarms.run('INSERT INTO alarm (kind, id, at) VALUES (?, ?, ?) ON CONFLICT (kind, id) DO UPDATE SET at = excluded.at', kind, id, at);
        this.arm();
      },
      getAlarm: async () => this.alarms.one<{ at: number }>('SELECT at FROM alarm WHERE kind = ? AND id = ?', kind, id)?.at ?? null,
      deleteAlarm: async () => {
        this.alarms.run('DELETE FROM alarm WHERE kind = ? AND id = ?', kind, id);
        this.arm();
      },
    };
  }

  /** The earliest alarm of the actors this process owns. */
  private next(): number | null {
    let first: number | null = null;
    for (const r of this.alarms.all<{ kind: ActorKind; id: string; at: number }>('SELECT kind, id, at FROM alarm ORDER BY at')) {
      if (!this.o.owns(r.kind, r.id)) continue;
      first = Number(r.at);
      break;
    }
    return first;
  }

  private arm(): void {
    if (this.stopped) return;
    if (this.timer) clearTimeout(this.timer);
    const at = this.next();
    if (at === null) return;
    // setTimeout holds at most about 24 days; a later alarm is re-armed when this one fires.
    const wait = Math.min(Math.max(0, at - this.o.clock.now()), 2 ** 31 - 1);
    this.timer = setTimeout(() => void this.runDue(), wait);
  }

  /** Runs every alarm that is due, each once, as a Durable Object alarm runs. */
  async runDue(): Promise<void> {
    const now = this.o.clock.now();
    const due = this.alarms.all<{ kind: ActorKind; id: string; at: number }>('SELECT kind, id, at FROM alarm WHERE at <= ? ORDER BY at', now).filter((r) => this.o.owns(r.kind, r.id));
    for (const r of due) {
      if (this.stopped) return;
      // Cleared first: the alarm may set the next one itself.
      this.alarms.run('DELETE FROM alarm WHERE kind = ? AND id = ? AND at = ?', r.kind, r.id, r.at);
      let s: Slot;
      try {
        s = this.slot(r.kind, r.id);
      } catch (e) {
        this.o.log.event('host.alarm-skipped', { kind: r.kind, id: r.id, error: String(e) });
        continue;
      }
      s.busy++;
      try {
        await (s.actor as { alarm?: () => Promise<void> }).alarm?.();
      } catch (e) {
        this.o.log.event('host.alarm-failed', { kind: r.kind, id: r.id, error: String(e) });
        if (!this.alarms.one('SELECT 1 AS x FROM alarm WHERE kind = ? AND id = ?', r.kind, r.id)) {
          this.alarms.run('INSERT INTO alarm (kind, id, at) VALUES (?, ?, ?)', r.kind, r.id, this.o.clock.now() + ALARM_RETRY_MS);
        }
      } finally {
        s.busy--;
        s.used = this.o.clock.now();
      }
    }
    this.arm();
  }

  /** Runs one actor's alarm now, whatever time it was set for (tests; as runDurableObjectAlarm). */
  async runAlarmNow(kind: ActorKind, id: string): Promise<void> {
    this.alarms.run('DELETE FROM alarm WHERE kind = ? AND id = ?', kind, id);
    const s = this.slot(kind, id);
    s.busy++;
    try {
      await (s.actor as { alarm?: () => Promise<void> }).alarm?.();
    } finally {
      s.busy--;
    }
    this.arm();
  }

  // ------------------------------------------------------------ closing idle notebooks

  private idle(s: Slot): boolean {
    return s.kind === 'notebook' && s.busy === 0 && (s.live?.count ?? 0) === 0;
  }

  private close(s: Slot): void {
    this.slots.delete(keyOf(s.kind, s.id));
    s.sql.close();
  }

  /** Closes notebooks idle for ten minutes. */
  sweep(now = this.o.clock.now()): number {
    let closed = 0;
    for (const s of [...this.slots.values()]) {
      if (this.idle(s) && now - s.used >= IDLE_MS) {
        this.close(s);
        closed++;
      }
    }
    return closed;
  }

  /** Keeps open notebooks within the limit, closing the least recently used idle ones first. */
  private makeRoom(keep: Slot): void {
    let over = this.openNotebooks - this.o.maxOpenNotebooks;
    if (over <= 0) return;
    const idle = [...this.slots.values()].filter((s) => s !== keep && this.idle(s)).sort((a, b) => a.used - b.used);
    for (const s of idle) {
      if (over-- <= 0) break;
      this.close(s);
    }
  }

  /** Stops timers, closes every socket and database. */
  stop(): void {
    this.stopped = true;
    if (this.timer) clearTimeout(this.timer);
    if (this.sweeper) clearInterval(this.sweeper);
    for (const s of this.slots.values()) {
      s.live?.closeAll();
      s.sql.close();
    }
    this.slots.clear();
    this.alarms.close();
  }
}
