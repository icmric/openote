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
import { backupKeyFile, decryptFile, encryptFile, verifyFile, makeKeyFile, newBackupKey, openDataKey, WrongKey, type BackupKeyFile, type KeyFile } from './backup-crypto.js';
import { backupsDir } from './update.js';

const keyPath = (data: string) => path.join(data, 'backup-key.json');

/** The key file the server keeps (never in the backups folder), or null before a key is made. */
export function readKeyFile(data: string): KeyFile | null {
  try {
    const k = JSON.parse(fs.readFileSync(keyPath(data), 'utf8')) as KeyFile;
    return k.format === 1 && typeof k.dk === 'string' ? k : null;
  } catch {
    return null;
  }
}

function writeKeyFile(data: string, k: KeyFile): void {
  fs.mkdirSync(data, { recursive: true, mode: 0o700 });
  const tmp = keyPath(data) + '.tmp';
  fs.writeFileSync(tmp, JSON.stringify(k) + '\n', { mode: 0o600 });
  fs.renameSync(tmp, keyPath(data));
}

/** Makes a new backup key and returns it, to be shown once. Only its public half is kept. Backups made from now on are locked with it. */
export function makeBackupKey(data: string, now = Date.now()): string {
  const code = newBackupKey();
  writeKeyFile(data, makeKeyFile(code, readKeyFile(data), now));
  return code;
}

/** Whether backups are locked, and since when. */
export function keyState(data: string): { set: boolean; at?: number } {
  const k = readKeyFile(data);
  return k ? { set: true, at: k.createdAt } : { set: false };
}

const NAME = /^nightly-\d{8}-\d{6}$/;
const lastFile = (data: string) => path.join(backupsDir(data), 'last.json');

export interface BackupCheck {
  /** Whether everything the check looked at opened and was whole. */
  ok: boolean;
  databases: number;
  files: number;
  error?: string;
}

export interface BackupResult {
  ok: boolean;
  at: number;
  name?: string;
  bytes?: number;
  error?: string;
  /** What opening the backup straight after making it found. The backup key itself cannot be checked here. */
  check?: BackupCheck;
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

/** Whether a backup folder is locked (a backup made before keys existed is not). */
export function isEncrypted(dir: string): boolean {
  // A key file beside the backup says it was locked whatever the flag says: the flag sits in a folder
  // anyone who can write there can change, so it can only ever add to what is believed, never take away.
  if (fs.existsSync(path.join(dir, 'key.json'))) return true;
  try {
    return (JSON.parse(fs.readFileSync(path.join(dir, 'backup.json'), 'utf8')) as { encrypted?: boolean }).encrypted === true;
  } catch {
    return false;
  }
}

export class NotLocked extends Error {}

/**
 * A server that locks its backups (it holds a key), or a person who gave a backup key, expects a locked
 * backup. One that says it is not locked is refused, however it got that way: swapping in plain files and
 * flipping the flag must not be a way to restore data the key never protected. A backup made before the
 * server had a key is restored only when the person asks for it by name (the command line, not the window).
 */
function expectLocked(data: string, dir: string, key: string | undefined, allowUnlocked: boolean): boolean {
  const locked = isEncrypted(dir);
  if (locked) return true;
  if (allowUnlocked && !key) return false;
  if (key || readKeyFile(data)) throw new NotLocked('This backup is not locked, but this server locks its backups. It was changed, or made before backups were locked, so it is not restored.');
  return false;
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

function copyDatabase(from: string, to: string, dk: Buffer | null): void {
  fs.mkdirSync(path.dirname(to), { recursive: true, mode: 0o700 });
  // Locked backups never hold a readable copy on disk for longer than it takes to lock it.
  const plain = dk ? `${to}.plain` : to;
  const db = new DatabaseSync(from);
  try {
    db.exec('PRAGMA busy_timeout = 10000');
    db.exec(`VACUUM INTO '${plain.replace(/'/g, "''")}'`);
  } finally {
    db.close();
  }
  if (dk) {
    try {
      encryptFile(plain, to, dk);
    } finally {
      fs.rmSync(plain, { force: true });
    }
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

/**
 * Opens a finished backup the way a restore would, and says what it found: every database opens and
 * passes SQLite's own check, the secrets read, and every file written this night is whole (files
 * linked from an earlier night were checked then). A locked backup is opened with the data key the
 * server holds; that the person's own backup key unlocks `key.json` is the one thing it cannot test.
 */
export function checkBackup(data: string, name: string): BackupCheck {
  const dir = path.join(backupsDir(data), name);
  const out: BackupCheck = { ok: true, databases: 0, files: 0 };
  const tmp = path.join(backupsDir(data), `${name}.check`);
  try {
    let dk: Buffer | null = null;
    if (isEncrypted(dir)) {
      const k = readKeyFile(data);
      if (!k) throw new Error('This server no longer holds the data key for a locked backup.');
      dk = Buffer.from(k.dk, 'base64');
    } else if (readKeyFile(data)) {
      throw new NotLocked('This backup is not locked, but this server locks its backups.');
    }
    fs.mkdirSync(tmp, { recursive: true, mode: 0o700 });
    const databases = [...sqliteFiles(path.join(dir, 'org')), ...sqliteFiles(path.join(dir, 'notebooks')), ...(fs.existsSync(path.join(dir, 'alarms.sqlite')) ? [path.join(dir, 'alarms.sqlite')] : [])];
    for (const f of databases) {
      let plain = f;
      if (dk) {
        plain = path.join(tmp, 'db.sqlite');
        decryptFile(f, plain, dk);
      }
      const db = new DatabaseSync(plain, { readOnly: true });
      try {
        const r = db.prepare('PRAGMA quick_check').get() as { quick_check: string };
        if (r.quick_check !== 'ok') throw new Error(`${path.relative(dir, f)} is damaged.`);
      } finally {
        db.close();
      }
      out.databases++;
    }
    const secrets = path.join(dir, 'secrets.json');
    if (fs.existsSync(secrets)) {
      if (dk) verifyFile(secrets, dk);
      else JSON.parse(fs.readFileSync(secrets, 'utf8'));
    }
    const walk = (d: string) => {
      for (const e of fs.readdirSync(d, { withFileTypes: true })) {
        const p = path.join(d, e.name);
        if (e.isDirectory()) walk(p);
        else if (fs.statSync(p).nlink === 1 || !dk) {
          // New this night (not linked from an earlier backup).
          if (dk) verifyFile(p, dk);
          out.files++;
        }
      }
    };
    if (fs.existsSync(path.join(dir, 'files'))) walk(path.join(dir, 'files'));
  } catch (e) {
    out.ok = false;
    out.error = e instanceof Error ? e.message : String(e);
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
  return out;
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
    const keyFile = readKeyFile(data);
    const dk = keyFile ? Buffer.from(keyFile.dk, 'base64') : null;
    if (keyFile) fs.writeFileSync(path.join(part, 'key.json'), JSON.stringify(backupKeyFile(keyFile)) + '\n');
    for (const dir of ['org', 'notebooks']) {
      for (const f of sqliteFiles(path.join(data, dir))) copyDatabase(f, path.join(part, path.relative(data, f)), dk);
    }
    if (fs.existsSync(alarmsFile(data))) copyDatabase(alarmsFile(data), path.join(part, path.basename(alarmsFile(data))), dk);
    if (fs.existsSync(secretsFile(data))) {
      const to = path.join(part, path.basename(secretsFile(data)));
      if (dk) encryptFile(secretsFile(data), to, dk);
      else fs.copyFileSync(secretsFile(data), to);
    }
    // A night links files the night before already holds, but only when both are locked the same way.
    const last = listBackups(data)[0];
    const previous = last && isEncrypted(path.join(root, last)) === !!dk ? last : undefined;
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
            else if (dk) encryptFile(src, dst, dk);
            else fs.copyFileSync(src, dst);
          } catch {
            if (dk) encryptFile(src, dst, dk);
            else fs.copyFileSync(src, dst);
          }
        }
      }
    };
    if (fs.existsSync(filesDir(data))) {
      fs.mkdirSync(path.join(part, 'files'), { mode: 0o700 });
      copyFiles(filesDir(data), path.join(part, 'files'), previous ? path.join(root, previous, 'files') : null);
    }
    fs.writeFileSync(path.join(part, 'backup.json'), JSON.stringify({ format: 2, at: now, encrypted: !!dk }) + '\n');
    fs.renameSync(part, path.join(root, name));
    for (const old of listBackups(data).slice(Math.max(1, keep))) fs.rmSync(path.join(root, old), { recursive: true, force: true });
    result = { ok: true, at: now, name, bytes: sizeOf(path.join(root, name)) };
    result.check = checkBackup(data, name);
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
export function backupsFor(data: string, env: Record<string, string | undefined> = {}, restartToRestore: () => boolean = () => false): Backups {
  return {
    list: async () =>
      listBackups(data).map((name) => {
        let at = 0;
        try {
          at = (JSON.parse(fs.readFileSync(path.join(backupDir(data, name), 'backup.json'), 'utf8')) as { at: number }).at;
        } catch {
          // A backup folder without its note is not offered.
        }
        return { name, at, encrypted: isEncrypted(backupDir(data, name)) };
      }).filter((b) => b.at > 0),
    restore: async (name, key) => {
      if (!NAME.test(name)) return { ok: false, problem: 'backup', message: 'There is no such backup.' };
      try {
        requestRestore(data, name, key);
      } catch (e) {
        return { ok: false, problem: e instanceof WrongKey ? 'key' : 'backup', message: e instanceof Error ? e.message : String(e) };
      }
      return { ok: true, restarting: restartToRestore() };
    },
    keepAudit: async (json) => {
      if (json) fs.writeFileSync(path.join(data, 'audit-carry.json'), json, { mode: 0o600 });
      else fs.rmSync(path.join(data, 'audit-carry.json'), { force: true });
    },
    takeAudit: () => {
      const f = path.join(data, 'audit-carry.json');
      if (!fs.existsSync(f)) return null;
      const text = fs.readFileSync(f, 'utf8');
      fs.rmSync(f, { force: true });
      return text;
    },
    last: async () => lastBackup(data),
    now: async () => backUpNow(data, Date.now(), backupSettings(data, env).keep),
    key: async () => keyState(data),
    makeKey: async () => makeBackupKey(data),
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

/** Copies a folder tree, opening each file when the backup is locked. */
function copyTree(from: string, to: string, dk: Buffer | null): void {
  fs.mkdirSync(to, { recursive: true, mode: 0o700 });
  for (const e of fs.readdirSync(from, { withFileTypes: true })) {
    const src = path.join(from, e.name);
    const dst = path.join(to, e.name);
    if (e.isDirectory()) copyTree(src, dst, dk);
    else if (dk) decryptFile(src, dst, dk);
    else fs.copyFileSync(src, dst);
  }
}

/** The backup folder for `name`: one of this server's own, or a folder copied from anywhere. */
function backupDir(data: string, name: string): string {
  if (NAME.test(name)) return path.join(backupsDir(data), name);
  const dir = path.resolve(name);
  if (NAME.test(path.basename(dir))) return dir;
  throw new Error(`"${name}" is not a backup (they look like nightly-20261222-020000).`);
}

/**
 * Puts a backup back, while the server is stopped: one of this server's own (by name), or a backup
 * folder copied from another machine (by its path), with its backup key when it is locked. What is
 * there now is moved aside to `backups/replaced-<time>`, never deleted. Every notebook gets a new
 * epoch. Everything is opened into a side folder first, so a wrong key or a damaged file stops it
 * before anything is touched.
 */
export function restore(data: string, name: string, key?: string, now = Date.now(), allowUnlocked = false): { replaced: string } {
  return swapIn(data, stageRestore(data, name, key, now, allowUnlocked), now);
}

interface Staged {
  dir: string;
  /** The data key of a locked backup, kept so the restored server locks its backups for the same key. */
  lock: { dk: string; pub: string; wrapped: BackupKeyFile['wrapped'] } | null;
}

/** Opens a backup into a side folder and checks it, touching nothing that is running. */
function stageRestore(data: string, name: string, key: string | undefined, now: number, allowUnlocked = false): Staged {
  const from = backupDir(data, name);
  if (!fs.existsSync(path.join(from, 'backup.json'))) throw new Error(`There is no complete backup at ${from}.`);
  let dk: Buffer | null = null;
  let lock: BackupKeyFile | null = null;
  if (expectLocked(data, from, key, allowUnlocked)) {
    if (!key) throw new WrongKey('This backup is locked. Give its backup key.');
    lock = JSON.parse(fs.readFileSync(path.join(from, 'key.json'), 'utf8')) as BackupKeyFile;
    dk = openDataKey(key, lock);
  }
  const staged = path.join(backupsDir(data), `restoring-${stamp(now)}`);
  fs.rmSync(staged, { recursive: true, force: true });
  fs.mkdirSync(staged, { recursive: true, mode: 0o700 });
  try {
    for (const item of ['org', 'notebooks', 'files']) {
      if (fs.existsSync(path.join(from, item))) copyTree(path.join(from, item), path.join(staged, item), dk);
    }
    for (const item of ['alarms.sqlite', 'secrets.json']) {
      const p = path.join(from, item);
      if (!fs.existsSync(p)) continue;
      if (dk) decryptFile(p, path.join(staged, item), dk);
      else fs.copyFileSync(p, path.join(staged, item));
    }
    // Every database must open before anything is replaced.
    for (const f of [...sqliteFiles(path.join(staged, 'org')), ...sqliteFiles(path.join(staged, 'notebooks'))]) {
      const db = new DatabaseSync(f);
      try {
        const ok = db.prepare('PRAGMA quick_check').get() as { quick_check: string };
        if (ok.quick_check !== 'ok') throw new Error(`${path.relative(staged, f)} is damaged in the backup.`);
        if (f.includes(`${path.sep}notebooks${path.sep}`)) db.prepare('UPDATE meta SET epoch = ?').run(crypto.randomUUID());
      } finally {
        db.close();
      }
    }
  } catch (e) {
    fs.rmSync(staged, { recursive: true, force: true });
    throw e;
  }
  return { dir: staged, lock: dk && lock ? { dk: dk.toString('base64'), pub: lock.pub, wrapped: lock.wrapped } : null };
}

/** Puts a staged restore in place of what is there, which is moved aside, never deleted. */
function swapIn(data: string, st: Staged, now: number): { replaced: string } {
  const staged = st.dir;
  const aside = path.join(backupsDir(data), `replaced-${stamp(now)}`);
  fs.mkdirSync(aside, { recursive: true, mode: 0o700 });
  for (const item of ['org', 'notebooks', 'files', 'alarms.sqlite', 'alarms.sqlite-wal', 'alarms.sqlite-shm']) {
    const p = path.join(data, item);
    if (fs.existsSync(p)) fs.renameSync(p, path.join(aside, item));
  }
  for (const item of ['org', 'notebooks', 'files', 'alarms.sqlite']) {
    const p = path.join(staged, item);
    if (fs.existsSync(p)) fs.renameSync(p, path.join(data, item));
  }
  // The secrets of the server that was backed up come with it, so people stay signed in; the
  // server being replaced keeps its own when the backup holds none.
  if (fs.existsSync(path.join(staged, 'secrets.json'))) {
    if (fs.existsSync(secretsFile(data))) fs.renameSync(secretsFile(data), path.join(aside, 'secrets.json'));
    fs.renameSync(path.join(staged, 'secrets.json'), secretsFile(data));
  }
  // A locked backup carries its data key: the restored server keeps locking its backups for the same key.
  if (st.lock) writeKeyFile(data, { format: 1, dk: st.lock.dk, pub: st.lock.pub, wrapped: st.lock.wrapped, createdAt: now });
  fs.rmSync(staged, { recursive: true, force: true });
  return { replaced: aside };
}

const pendingFile = (data: string) => path.join(backupsDir(data), 'restore-pending.json');

/**
 * Restoring from the Organisation window: the backup is opened and checked into a side folder while
 * the server runs, and a note says to swap it in. The swap itself happens when the server next starts
 * (`applyPendingRestore`), before anything is opened, because a running server holds its databases.
 */
export function requestRestore(data: string, name: string, key: string | undefined, now = Date.now()): void {
  const st = stageRestore(data, name, key, now);
  fs.writeFileSync(pendingFile(data), JSON.stringify({ format: 1, name, staged: path.basename(st.dir), lock: st.lock, at: now }), { mode: 0o600 });
}

/** At start-up, before anything is opened: swaps in a restore the Organisation window asked for. */
export function applyPendingRestore(data: string, log: Log, now = Date.now()): void {
  const f = pendingFile(data);
  if (!fs.existsSync(f)) return;
  try {
    const p = JSON.parse(fs.readFileSync(f, 'utf8')) as { name: string; staged: string; lock: Staged['lock'] };
    const dir = path.join(backupsDir(data), path.basename(p.staged));
    if (!fs.existsSync(dir)) throw new Error('the opened backup is gone');
    const r = swapIn(data, { dir, lock: p.lock }, now);
    log.event('backup.restored', { name: p.name, replaced: r.replaced });
  } catch (e) {
    log.event('backup.restore-failed', { error: String(e) });
  } finally {
    // Never twice: a restore that failed is tried again by asking again.
    fs.rmSync(f, { force: true });
  }
}
