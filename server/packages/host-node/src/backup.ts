// Nightly backups and restore for the Docker server (docs/server/05-operations.md §5).
//
//   /data/backups/nightly-<date>-<time>/   org/, notebooks/, files/, alarms.sqlite, secrets.json, backup.json
//   /data/backups/last.json                when the last try was, whether it worked, how big it is
//
// Every database is copied with SQLite's own `VACUUM INTO`, which is consistent while the server
// runs. Files never change once stored, so a night links the files the night before already had
// (a copy when the disk does not allow a link) and copies only what is new. A backup is written
// under a name ending `.part` and renamed when whole, so a half-made one is never taken for good.
// Restoring gives every notebook a new epoch, so devices send again whatever the restore lost.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import type { Backups, Log } from '@openote/core';
import { alarmsFile, filesDir, secretsFile } from './paths.js';
import { backupsDir } from './update.js';

const NAME = /^nightly-\d{8}-\d{6}$/;
const lastFile = (data: string) => path.join(backupsDir(data), 'last.json');

export interface BackupResult {
  ok: boolean;
  at: number;
  name?: string;
  bytes?: number;
  error?: string;
}

const stamp = (t: number) => new Date(t).toISOString().replace(/[-:]/g, '').replace('T', '-').slice(0, 15);

/** The backups there are, newest first. */
export function listBackups(data: string): string[] {
  try {
    return fs
      .readdirSync(backupsDir(data))
      .filter((n) => NAME.test(n))
      .sort()
      .reverse();
  } catch {
    return [];
  }
}

function sqliteFiles(dir: string): string[] {
  const out: string[] = [];
  const walk = (d: string) => {
    for (const e of fs.readdirSync(d, { withFileTypes: true })) {
      const p = path.join(d, e.name);
      if (e.isDirectory()) walk(p);
      else if (e.name.endsWith('.sqlite')) out.push(p);
    }
  };
  if (fs.existsSync(dir)) walk(dir);
  return out;
}

function copyDatabase(from: string, to: string): void {
  fs.mkdirSync(path.dirname(to), { recursive: true, mode: 0o700 });
  const db = new DatabaseSync(from);
  try {
    db.exec('PRAGMA busy_timeout = 10000');
    db.exec(`VACUUM INTO '${to.replace(/'/g, "''")}'`);
  } finally {
    db.close();
  }
}

function sizeOf(dir: string): number {
  let n = 0;
  for (const e of fs.readdirSync(dir, { withFileTypes: true })) {
    const p = path.join(dir, e.name);
    n += e.isDirectory() ? sizeOf(p) : fs.statSync(p).size;
  }
  return n;
}

/** Makes one backup now. Never throws: the answer says whether it worked, and is kept in `last.json`. */
export function backUpNow(data: string, now = Date.now(), keep = 14): BackupResult {
  const name = `nightly-${stamp(now)}`;
  const root = backupsDir(data);
  const part = path.join(root, `${name}.part`);
  let result: BackupResult;
  try {
    fs.mkdirSync(root, { recursive: true, mode: 0o700 });
    fs.rmSync(part, { recursive: true, force: true });
    fs.mkdirSync(part, { mode: 0o700 });
    for (const dir of ['org', 'notebooks']) {
      for (const f of sqliteFiles(path.join(data, dir))) copyDatabase(f, path.join(part, path.relative(data, f)));
    }
    if (fs.existsSync(alarmsFile(data))) copyDatabase(alarmsFile(data), path.join(part, path.basename(alarmsFile(data))));
    if (fs.existsSync(secretsFile(data))) fs.copyFileSync(secretsFile(data), path.join(part, path.basename(secretsFile(data))));
    const previous = listBackups(data)[0];
    const copyFiles = (from: string, to: string, before: string | null) => {
      for (const e of fs.readdirSync(from, { withFileTypes: true })) {
        const src = path.join(from, e.name);
        const dst = path.join(to, e.name);
        if (e.isDirectory()) {
          fs.mkdirSync(dst, { recursive: true, mode: 0o700 });
          copyFiles(src, dst, before ? path.join(before, e.name) : null);
        } else if (!e.name.endsWith('.tmp')) {
          const had = before && fs.existsSync(path.join(before, e.name)) ? path.join(before, e.name) : null;
          try {
            if (had) fs.linkSync(had, dst);
            else fs.copyFileSync(src, dst);
          } catch {
            fs.copyFileSync(src, dst);
          }
        }
      }
    };
    if (fs.existsSync(filesDir(data))) {
      fs.mkdirSync(path.join(part, 'files'), { mode: 0o700 });
      copyFiles(filesDir(data), path.join(part, 'files'), previous ? path.join(root, previous, 'files') : null);
    }
    fs.writeFileSync(path.join(part, 'backup.json'), JSON.stringify({ format: 1, at: now }) + '\n');
    fs.renameSync(part, path.join(root, name));
    for (const old of listBackups(data).slice(Math.max(1, keep))) fs.rmSync(path.join(root, old), { recursive: true, force: true });
    result = { ok: true, at: now, name, bytes: sizeOf(path.join(root, name)) };
  } catch (e) {
    try {
      fs.rmSync(part, { recursive: true, force: true });
    } catch {
      /* nothing to clean */
    }
    result = { ok: false, at: now, error: e instanceof Error ? e.message : String(e) };
  }
  try {
    fs.writeFileSync(lastFile(data), JSON.stringify(result) + '\n', { mode: 0o600 });
  } catch {
    /* the log line below still says it */
  }
  return result;
}

/** What the last try was, or null before any. */
export function lastBackup(data: string): BackupResult | null {
  try {
    return JSON.parse(fs.readFileSync(lastFile(data), 'utf8')) as BackupResult;
  } catch {
    return null;
  }
}

/** Milliseconds until the next `HH:MM` on the server's clock. */
export function untilNext(time: string, now = new Date()): number {
  const m = /^(\d{1,2}):(\d{2})$/.exec(time);
  const at = new Date(now);
  at.setHours(m ? Math.min(23, Number(m[1])) : 2, m ? Math.min(59, Number(m[2])) : 0, 0, 0);
  if (at.getTime() <= now.getTime()) at.setDate(at.getDate() + 1);
  return at.getTime() - now.getTime();
}

/** What the organisation's settings say about backups (05 §5): read from its database, so a change applies the next night. */
export function backupSettings(data: string, env: Record<string, string | undefined> = {}): { time: string; keep: number } {
  let time = env.OPENOTE_BACKUP_TIME || '02:00';
  let keep = Number(env.OPENOTE_BACKUP_KEEP) || 14;
  const file = path.join(data, 'org', 'org.sqlite');
  if (fs.existsSync(file)) {
    let db: DatabaseSync | null = null;
    try {
      db = new DatabaseSync(file, { readOnly: true });
      db.exec('PRAGMA busy_timeout = 2000');
      const get = (k: string) => (db!.prepare('SELECT value FROM setting WHERE key = ?').get(k) as { value: string } | undefined)?.value;
      const t = get('backup.time');
      const k = get('backup.keep');
      if (t) time = JSON.parse(t) as string;
      if (k) keep = JSON.parse(k) as number;
    } catch {
      /* no settings yet: the defaults */
    } finally {
      db?.close();
    }
  }
  return { time, keep };
}

/** The host's backups, as the core's Organisation window asks for them. */
export function backupsFor(data: string, env: Record<string, string | undefined> = {}): Backups {
  return {
    last: async () => lastBackup(data),
    now: async () => backUpNow(data, Date.now(), backupSettings(data, env).keep),
  };
}

/** Backs up every night at the time the settings give; returns the stop. Runs in one process only (the router). */
export function scheduleBackups(data: string, env: Record<string, string | undefined>, log: Log): () => void {
  let timer: NodeJS.Timeout;
  const arm = () => {
    timer = setTimeout(() => {
      const { keep } = backupSettings(data, env);
      const r = backUpNow(data, Date.now(), keep);
      log.event(r.ok ? 'backup.done' : 'backup.failed', { name: r.name, bytes: r.bytes, error: r.error });
      arm();
    }, untilNext(backupSettings(data, env).time));
    timer.unref();
  };
  arm();
  return () => clearTimeout(timer);
}

/**
 * Puts backup `name` back, while the server is stopped. What is there now is moved aside to
 * `backups/replaced-<time>` first, never deleted. Every notebook gets a new epoch.
 */
export function restore(data: string, name: string, now = Date.now()): { replaced: string } {
  if (!NAME.test(name)) throw new Error(`"${name}" is not a backup name (they look like nightly-20261222-020000).`);
  const from = path.join(backupsDir(data), name);
  if (!fs.existsSync(path.join(from, 'backup.json'))) throw new Error(`There is no complete backup called ${name}.`);
  const aside = path.join(backupsDir(data), `replaced-${stamp(now)}`);
  fs.mkdirSync(aside, { recursive: true, mode: 0o700 });
  for (const item of ['org', 'notebooks', 'files', 'alarms.sqlite', 'alarms.sqlite-wal', 'alarms.sqlite-shm']) {
    const p = path.join(data, item);
    if (fs.existsSync(p)) fs.renameSync(p, path.join(aside, item));
  }
  for (const item of ['org', 'notebooks', 'files', 'alarms.sqlite']) {
    const p = path.join(from, item);
    if (fs.existsSync(p)) fs.cpSync(p, path.join(data, item), { recursive: true });
  }
  if (!fs.existsSync(secretsFile(data)) && fs.existsSync(path.join(from, 'secrets.json'))) fs.copyFileSync(path.join(from, 'secrets.json'), secretsFile(data));
  for (const f of sqliteFiles(path.join(data, 'notebooks'))) {
    const db = new DatabaseSync(f);
    try {
      db.prepare('UPDATE meta SET epoch = ?').run(crypto.randomUUID());
    } finally {
      db.close();
    }
  }
  return { replaced: aside };
}
