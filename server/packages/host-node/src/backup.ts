// Nightly backups and restore for the Docker server (docs/server/05-operations.md §5).
//
//   /data/backups/nightly-<date>-<time>/   org/, notebooks/, files/, alarms.sqlite, secrets.json, backup.json
//   /data/backups/last.json                when the last try was, whether it worked, how big it is
//
// Every database is copied with SQLite's own `VACUUM INTO`, which is consistent while the server
// runs. A stored file is a small note (`<hash>.json`) naming a version (`<hash>.<version>`), and a version
// never changes, so a night links the versions the night before already had (a copy when the disk does not
// allow a link) and copies only what is new. A backup is written under a name ending `.part` and renamed when
// whole and safely on the disk, so a half-made one is never taken for good. It is opened and checked before
// any older one is removed.
// Restoring gives every notebook a new epoch, so devices send again whatever the restore lost. The swap can
// be cut off at any point (a power cut) and is finished, or put back, at the next start.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { DatabaseSync } from 'node:sqlite';
import type { Backups, Log } from '@openote/core';
import { alarmsFile, filesDir, secretsFile } from './paths.js';
import { createHash } from 'node:crypto';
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
  writeWhole(keyPath(data), JSON.stringify(k) + '\n');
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

/** The backup is not a locked one. */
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

/** Makes sure a file, or a folder's list of names, is on the disk and not only on its way there. */
function settle(p: string): void {
  let fd: number | null = null;
  try {
    fd = fs.openSync(p, 'r');
    fs.fsyncSync(fd);
  } catch (e) {
    // Some systems cannot do this for a folder; the files in it are what matters.
    if (fs.existsSync(p) && !fs.statSync(p).isDirectory()) throw e;
  } finally {
    if (fd !== null) fs.closeSync(fd);
  }
}

/** Writes a small file whole or not at all. */
function writeWhole(file: string, text: string): void {
  const tmp = `${file}.new`;
  fs.writeFileSync(tmp, text, { mode: 0o600, flush: true });
  fs.renameSync(tmp, file);
  settle(path.dirname(file));
}

const gone = (e: unknown): boolean => (e as NodeJS.ErrnoException).code === 'ENOENT';

/** What `backup.json` says about a backup. */
interface Note {
  /** 3: a stored file's note is always this night's own. Before, it could be the night before's. */
  format: number;
  at: number;
  encrypted: boolean;
  /** The check after it was made found something wrong. */
  bad?: boolean;
}
function noteOf(dir: string): Note | null {
  try {
    return JSON.parse(fs.readFileSync(path.join(dir, 'backup.json'), 'utf8')) as Note;
  } catch {
    return null;
  }
}

interface Stored {
  ver: string;
  size: number;
  etag: string;
}
const VERSION = /^[0-9a-f]+\.[0-9a-f]{8}-[0-9a-f-]{27}$/;

function copyDatabase(from: string, to: string, dk: Buffer | null): void {
  fs.mkdirSync(path.dirname(to), { recursive: true, mode: 0o700 });
  // Locked backups never hold a readable copy on disk for longer than it takes to lock it.
  const plain = dk ? `${to}.plain` : to;
  // Read only, so one removed just now is an error and never made again empty.
  const db = new DatabaseSync(from, { readOnly: true });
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
  settle(to);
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
    // Files linked from an earlier night were checked then. A share of them is read again each night, so in
    // two weeks a disk that quietly loses data has been found out.
    const turn = Math.floor((noteOf(dir)?.at ?? 0) / 86_400_000) % 14;
    const whole = (p: string, etag: string | null) => {
      if (dk) return verifyFile(p, dk);
      if (etag === null) return;
      const h = createHash('sha256');
      const fd = fs.openSync(p, 'r');
      try {
        const buf = Buffer.alloc(1024 * 1024);
        for (let n; (n = fs.readSync(fd, buf, 0, buf.length, null)) > 0; ) h.update(buf.subarray(0, n));
      } finally {
        fs.closeSync(fd);
      }
      if (h.digest('hex') !== etag) throw new Error(`${path.relative(dir, p)} is damaged.`);
    };
    const walk = (d: string) => {
      for (const e of fs.readdirSync(d, { withFileTypes: true })) {
        const p = path.join(d, e.name);
        if (e.isDirectory()) {
          walk(p);
          continue;
        }
        const due = fs.statSync(p).nlink === 1 || createHash('sha256').update(e.name.split('.')[0]!).digest()[0]! % 14 === turn;
        if (!e.name.endsWith('.json')) {
          if (due && !VERSION.test(e.name)) whole(p, null);
          if (!VERSION.test(e.name)) out.files++;
          continue;
        }
        let note = p;
        if (dk) {
          note = path.join(tmp, 'note.json');
          decryptFile(p, note, dk);
        }
        const m = JSON.parse(fs.readFileSync(note, 'utf8')) as Stored;
        const bytes = p.slice(0, -'json'.length) + m.ver;
        if (!fs.existsSync(bytes)) throw new Error(`${path.relative(dir, bytes)} is missing.`);
        if (!dk && fs.statSync(bytes).size !== m.size) throw new Error(`${path.relative(dir, bytes)} is damaged.`);
        if (due || fs.statSync(bytes).nlink === 1) whole(bytes, m.etag);
        out.files++;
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

/** Another backup is being made or opened. */
export class Busy extends Error {}

/** Whether another process is making or opening a backup. */
function atWork(data: string): boolean {
  const f = path.join(backupsDir(data), 'busy.json');
  try {
    const { pid, at, began } = JSON.parse(fs.readFileSync(f, 'utf8')) as { pid: number; at: number; began: string | null };
    // In a container another program soon has the same number again, so when it began must match too.
    return pid !== process.pid && isRunning(pid) && startOf(pid) === began && Date.now() - at < 12 * 3_600_000;
  } catch {
    return false; // no note, or half of one
  }
}

/** One backup, or the opening of one, at a time, whichever process it is in. Returns what lets the next one in. */
function only(data: string): () => void {
  const f = path.join(backupsDir(data), 'busy.json');
  fs.mkdirSync(backupsDir(data), { recursive: true, mode: 0o700 });
  if (atWork(data)) throw new Busy('A backup is already being made or opened.');
  fs.writeFileSync(f, JSON.stringify({ pid: process.pid, at: Date.now(), began: startOf(process.pid) }), { mode: 0o600 });
  return () => fs.rmSync(f, { force: true });
}

function isRunning(pid: number): boolean {
  try {
    process.kill(pid, 0); // asks only whether it is there
    return true;
  } catch (e) {
    return (e as NodeJS.ErrnoException).code === 'EPERM';
  }
}

/** When a process began, in the kernel's own count and with the machine's start; null where that cannot be read. */
export function startOf(pid: number): string | null {
  try {
    const stat = fs.readFileSync(`/proc/${pid}/stat`, 'utf8');
    return `${fs.readFileSync('/proc/sys/kernel/random/boot_id', 'utf8').trim()}:${stat.slice(stat.lastIndexOf(')') + 2).split(' ')[19]}`;
  } catch {
    return null;
  }
}

/** Removes what a backup or a restore that was cut off left behind. Only while nothing else is at work here. */
function clearLeftovers(data: string): void {
  const root = backupsDir(data);
  const p = readPending(data);
  for (const dir of [root, data]) {
    for (const n of fs.existsSync(dir) ? fs.readdirSync(dir) : []) {
      const ours = dir === root ? /^nightly-\d{8}-\d{6}\.(part|check)$|^restoring-\d{8}-\d{6}$/ : /^restoring-\d{8}-\d{6}$/;
      if (ours.test(n) && path.join(dir, n) !== p?.staged) fs.rmSync(path.join(dir, n), { recursive: true, force: true });
    }
  }
}

/** Copies the stored files into `to`, linking what the night before (`before`) already has. */
function copyStored(from: string, to: string, before: { dir: string; notes: boolean } | null, dk: Buffer | null): void {
  const put = (src: string, dst: string, had: string | null) => {
    if (fs.existsSync(dst)) return;
    if (had && fs.existsSync(had)) {
      try {
        return fs.linkSync(had, dst);
      } catch {
        /* another disk, or one that has no links: a copy */
      }
    }
    if (dk) encryptFile(src, dst, dk);
    else fs.copyFileSync(src, dst);
    settle(dst);
  };
  for (const e of fs.readdirSync(from, { withFileTypes: true })) {
    const src = path.join(from, e.name);
    const dst = path.join(to, e.name);
    const had = before && path.join(before.dir, e.name);
    if (e.isDirectory()) {
      fs.mkdirSync(dst, { recursive: true, mode: 0o700 });
      copyStored(src, dst, before && { ...before, dir: had! }, dk);
      settle(dst);
      continue;
    }
    // A version is copied for the note that names it, below.
    if (e.name.includes('.tmp') || VERSION.test(e.name)) continue;
    if (!e.name.endsWith('.json')) {
      put(src, dst, had);
      continue;
    }
    // The server goes on meanwhile: the note can change, and the version it named goes. Then it is read again.
    for (let i = 0; ; i++) {
      try {
        const note = fs.readFileSync(src);
        const ver = `${e.name.slice(0, -'json'.length)}${(JSON.parse(note.toString('utf8')) as Stored).ver}`;
        const hadVer = before && fs.existsSync(path.join(before.dir, ver)) ? path.join(before.dir, ver) : null;
        put(path.join(from, ver), path.join(to, ver), hadVer);
        if (hadVer && before!.notes) put(src, dst, had);
        else {
          const plain = `${dst}.plain`;
          fs.writeFileSync(plain, note, { mode: 0o600 });
          put(plain, dst, null);
          fs.rmSync(plain, { force: true });
        }
        break;
      } catch (err) {
        if (!gone(err)) throw err;
        if (!fs.existsSync(src)) break; // removed from the server: not part of tonight
        if (i >= 5) throw err;
      }
    }
  }
}

/** Makes one backup now. Never throws: the answer says whether it worked, and is kept in `last.json`. */
export function backUpNow(data: string, now = Date.now(), keep = 14): BackupResult {
  const name = `nightly-${stamp(now)}`;
  const root = backupsDir(data);
  const part = path.join(root, `${name}.part`);
  let result: BackupResult;
  let free: (() => void) | null = null;
  try {
    free = only(data);
    clearLeftovers(data);
    fs.mkdirSync(part, { mode: 0o700 });
    const keyFile = readKeyFile(data);
    const dk = keyFile ? Buffer.from(keyFile.dk, 'base64') : null;
    if (keyFile) fs.writeFileSync(path.join(part, 'key.json'), JSON.stringify(backupKeyFile(keyFile)) + '\n', { flush: true });
    for (const dir of ['org', 'notebooks']) {
      for (const f of sqliteFiles(path.join(data, dir))) {
        try {
          copyDatabase(f, path.join(part, path.relative(data, f)), dk);
        } catch (e) {
          if (fs.existsSync(f)) throw e;
        }
      }
    }
    if (fs.existsSync(alarmsFile(data))) copyDatabase(alarmsFile(data), path.join(part, path.basename(alarmsFile(data))), dk);
    if (fs.existsSync(secretsFile(data))) {
      const to = path.join(part, path.basename(secretsFile(data)));
      if (dk) encryptFile(secretsFile(data), to, dk);
      else fs.copyFileSync(secretsFile(data), to);
      settle(to);
    }
    // The newest that was found whole, and only when both are locked the same way.
    const last = listBackups(data).find((n) => noteOf(path.join(root, n))?.bad !== true);
    const previous = last && isEncrypted(path.join(root, last)) === !!dk ? path.join(root, last) : null;
    if (fs.existsSync(filesDir(data))) {
      fs.mkdirSync(path.join(part, 'files'), { mode: 0o700 });
      copyStored(filesDir(data), path.join(part, 'files'), previous ? { dir: path.join(previous, 'files'), notes: (noteOf(previous)?.format ?? 0) >= 3 } : null, dk);
    }
    const note: Note = { format: 3, at: now, encrypted: !!dk };
    fs.writeFileSync(path.join(part, 'backup.json'), JSON.stringify(note) + '\n', { flush: true });
    settle(part);
    fs.renameSync(part, path.join(root, name));
    settle(root);
    result = { ok: true, at: now, name, bytes: sizeOf(path.join(root, name)) };
    result.check = checkBackup(data, name);
    if (result.check.ok) {
      for (const old of listBackups(data).slice(Math.max(1, keep))) fs.rmSync(path.join(root, old), { recursive: true, force: true });
    } else {
      // Nothing older goes while the newest is in doubt, and the next night takes nothing from this one.
      writeWhole(path.join(root, name, 'backup.json'), JSON.stringify({ ...note, bad: true }) + '\n');
    }
  } catch (e) {
    if (free) {
      try {
        fs.rmSync(part, { recursive: true, force: true });
      } catch {
        /* the next one clears it */
      }
    }
    result = { ok: false, at: now, error: e instanceof Error ? e.message : String(e) };
    if (e instanceof Busy) return result; // the one at work says how it went
  }
  try {
    writeWhole(lastFile(data), JSON.stringify(result) + '\n');
  } catch {
    /* the log line below still says it */
  }
  free?.();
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

/** When a backup was last due: the latest `HH:MM` on the server's clock that is not in the future. */
export function lastDue(time: string, now = new Date()): number {
  const m = /^(\d{1,2}):(\d{2})$/.exec(time);
  const at = new Date(now);
  at.setHours(m ? Math.min(23, Number(m[1])) : 2, m ? Math.min(59, Number(m[2])) : 0, 0, 0);
  if (at.getTime() > now.getTime()) at.setDate(at.getDate() - 1);
  return at.getTime();
}

/** Tried again this long after one that failed. */
const RETRY_MS = 3_600_000;

/** Whether a backup is due now: none since the last due time (the machine may have been off then), or the last one failed. */
export function backupDue(data: string, time: string, now = Date.now()): boolean {
  if (!fs.existsSync(path.join(data, 'org', 'org.sqlite'))) return false; // nothing to back up yet
  const last = lastBackup(data);
  if (!last || last.at > now) return listBackups(data).length === 0 || lastDue(time, new Date(now)) > (noteOf(path.join(backupsDir(data), listBackups(data)[0]!))?.at ?? 0);
  if (!last.ok) return now - last.at >= RETRY_MS;
  return last.at < lastDue(time, new Date(now));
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
export function backupsFor(data: string, env: Record<string, string | undefined> = {}, restartToRestore: () => boolean = () => false, work: Work = inline(data, env)): Backups {
  return {
    list: async () =>
      listBackups(data).map((name) => {
        // A backup folder without its note is not offered.
        const note = noteOf(backupDir(data, name));
        return { name, at: note?.at ?? 0, encrypted: isEncrypted(backupDir(data, name)), ...(note?.bad ? { bad: true } : {}) };
      }).filter((b) => b.at > 0),
    restore: async (name, key) => {
      if (!NAME.test(name)) return { ok: false, problem: 'backup', message: 'There is no such backup.' };
      const r = await work.open(name, key);
      if (!r.ok) return r;
      // Asked for only now, by the server itself: one stopped while the backup was being opened starts as it was.
      writePending(data, r.pending);
      return { ok: true, restarting: restartToRestore() };
    },
    keepAudit: async (json) => {
      if (json) fs.writeFileSync(path.join(data, 'audit-carry.json'), json, { mode: 0o600 });
      else fs.rmSync(path.join(data, 'audit-carry.json'), { force: true });
    },
    takeAudit: () => {
      const f = path.join(data, 'audit-carry.json');
      if (!fs.existsSync(f)) return null;
      return fs.readFileSync(f, 'utf8');
    },
    clearAudit: () => fs.rmSync(path.join(data, 'audit-carry.json'), { force: true }),
    last: async () => lastBackup(data),
    now: () => work.backup(),
    busy: async () => atWork(data),
    restoreProblem: async () => lastRestoreProblem(data),
    key: async () => keyState(data),
    makeKey: async () => makeBackupKey(data),
  };
}

export type Opened = { ok: true; pending: Pending } | { ok: false; problem: 'key' | 'backup'; message: string };
/** The two long jobs. The server hands them to a process of their own (main.ts), so nobody's typing waits for a backup. */
export interface Work {
  backup(): Promise<BackupResult>;
  open(name: string, key: string | undefined): Promise<Opened>;
}

/** Opens a backup, saying what is wrong instead of throwing. */
export function openForRestore(data: string, name: string, key: string | undefined): Opened {
  try {
    return { ok: true, pending: openBackup(data, name, key, Date.now(), false) };
  } catch (e) {
    return { ok: false, problem: e instanceof WrongKey ? 'key' : 'backup', message: e instanceof Error ? e.message : String(e) };
  }
}

/** Both jobs done here and now (tests, and a host with one process). */
export const inline = (data: string, env: Record<string, string | undefined>): Work => ({
  backup: async () => backUpNow(data, Date.now(), backupSettings(data, env).keep),
  open: async (name, key) => openForRestore(data, name, key),
});

/**
 * Backs up every night at the time the settings give; returns the stop. Looks every few minutes rather than
 * sleeping until then, so a machine that was off or asleep at that time backs up soon after it is on again.
 * Runs in one process only (the router).
 */
export function scheduleBackups(data: string, env: Record<string, string | undefined>, log: Log, work: Work = inline(data, env), every = 5 * 60_000): () => void {
  let busy = false;
  const timer = setInterval(() => {
    if (busy || !backupDue(data, backupSettings(data, env).time)) return;
    busy = true;
    work
      .backup()
      .then((r) => log.event(r.ok ? 'backup.done' : 'backup.failed', { name: r.name, bytes: r.bytes, error: r.error, ...(r.check && !r.check.ok ? { check: r.check.error } : {}) }))
      .catch((e: unknown) => log.event('backup.failed', { error: String(e) }))
      .finally(() => (busy = false));
  }, every);
  timer.unref();
  return () => clearInterval(timer);
}

/** Copies a folder tree, opening each file when the backup is locked. */
function copyTree(from: string, to: string, dk: Buffer | null): void {
  fs.mkdirSync(to, { recursive: true, mode: 0o700 });
  for (const e of fs.readdirSync(from, { withFileTypes: true })) {
    const src = path.join(from, e.name);
    const dst = path.join(to, e.name);
    if (e.isDirectory()) copyTree(src, dst, dk);
    else {
      if (dk) decryptFile(src, dst, dk);
      else fs.copyFileSync(src, dst);
      settle(dst);
    }
  }
  settle(to);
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
  requestRestore(data, name, key, now, allowUnlocked);
  return finishRestore(data)!;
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
  const root = sameDisk(data);
  const staged = path.join(root, `restoring-${stamp(now)}`);
  fs.rmSync(staged, { recursive: true, force: true });
  const room = fs.statfsSync(root);
  if (room.bavail * room.bsize < sizeOf(from) * 1.05) throw new Error('There is not enough room on the server to open this backup.');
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
      settle(path.join(staged, item));
    }
    if (!fs.existsSync(path.join(staged, 'org', 'org.sqlite'))) throw new Error('The backup has no server in it.');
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
    evenAccess(staged, now);
    settle(staged);
  } catch (e) {
    fs.rmSync(staged, { recursive: true, force: true });
    throw e;
  }
  return { dir: staged, lock: dk && lock ? { dk: dk.toString('base64'), pub: lock.pub, wrapped: lock.wrapped } : null };
}

/**
 * The organisation is copied a little before its notebooks, so a notebook's list of who may use it can carry a
 * later number than the organisation knows of, and would then ignore the organisation's next changes: someone
 * removed after a restore would stay. The organisation is put ahead of every one, and sends them all again at
 * its first wake-up, which is set for the start.
 */
function evenAccess(staged: string, now: number): void {
  const org = new DatabaseSync(path.join(staged, 'org', 'org.sqlite'));
  try {
    if (!org.prepare("SELECT 1 FROM sqlite_master WHERE name = 'notebook'").get()) return;
    const set = org.prepare('UPDATE notebook SET access_version = MAX(access_version, ?) + 1 WHERE id = ?');
    for (const f of sqliteFiles(path.join(staged, 'notebooks'))) {
      const db = new DatabaseSync(f, { readOnly: true });
      try {
        const m = db.prepare('SELECT acl_version FROM meta').get() as { acl_version: number } | undefined;
        if (m) set.run(m.acl_version, path.basename(f, '.sqlite'));
      } finally {
        db.close();
      }
    }
  } finally {
    org.close();
  }
  const alarms = path.join(staged, 'alarms.sqlite');
  if (!fs.existsSync(alarms)) return;
  const db = new DatabaseSync(alarms);
  try {
    db.prepare("INSERT INTO alarm (kind, id, at) VALUES ('org', 'org', ?) ON CONFLICT (kind, id) DO UPDATE SET at = excluded.at").run(now);
  } finally {
    db.close();
  }
}

/** Where an opened backup and what it replaces go: with the backups, unless those are on another disk, from which nothing can be moved in one step. */
function sameDisk(data: string): string {
  const root = backupsDir(data);
  fs.mkdirSync(root, { recursive: true, mode: 0o700 });
  return fs.statSync(root).dev === fs.statSync(data).dev ? root : data;
}

const pendingFile = (data: string) => path.join(backupsDir(data), 'restore-pending.json');
const problemFile = (data: string) => path.join(backupsDir(data), 'restore-problem.json');

/** The restore under way. Everything needed to finish it, or put it back, whenever it is cut off. */
interface Pending {
  format: 2;
  name: string;
  staged: string;
  aside: string;
  /** What the backup holds, so what has been moved can be told from what was never there. */
  items: string[];
  lock: Staged['lock'];
  at: number;
  /** Set when it could not be done and what was there is being put back. */
  back?: string;
}

function readPending(data: string): Pending | null {
  try {
    const p = JSON.parse(fs.readFileSync(pendingFile(data), 'utf8')) as Pending;
    return p.format === 2 ? p : null;
  } catch (e) {
    if (gone(e)) return null;
    throw e;
  }
}

/** Why the last restore did not go in, until one does. */
function lastRestoreProblem(data: string): { at: number; name: string } | null {
  try {
    return JSON.parse(fs.readFileSync(problemFile(data), 'utf8')) as { at: number; name: string };
  } catch {
    return null;
  }
}

/** Everything a restore replaces. The databases' side files go with them. */
const PARTS = ['org', 'notebooks', 'files', 'alarms.sqlite', 'alarms.sqlite-wal', 'alarms.sqlite-shm', 'secrets.json'];

/**
 * Restoring from the Organisation window: the backup is opened and checked into a side folder while
 * the server runs, and a note says to swap it in. The swap itself happens when the server next starts
 * (`applyPendingRestore`), before anything is opened, because a running server holds its databases.
 */
export function requestRestore(data: string, name: string, key: string | undefined, now = Date.now(), allowUnlocked = false): void {
  writePending(data, openBackup(data, name, key, now, allowUnlocked));
}

/** From here on the next start swaps it in. */
const writePending = (data: string, p: Pending) => writeWhole(pendingFile(data), JSON.stringify(p));

function openBackup(data: string, name: string, key: string | undefined, now: number, allowUnlocked: boolean): Pending {
  const free = only(data);
  try {
    // One asked for before and not swapped in yet is replaced by this one.
    fs.rmSync(pendingFile(data), { force: true });
    clearLeftovers(data);
    const st = stageRestore(data, name, key, now, allowUnlocked);
    return { format: 2, name, staged: st.dir, aside: path.join(sameDisk(data), `replaced-${stamp(now)}`), items: PARTS.filter((i) => fs.existsSync(path.join(st.dir, i))), lock: st.lock, at: now };
  } finally {
    free();
  }
}

/**
 * Swaps an opened backup in, or finishes a swap that was cut off. What was there is moved aside, never
 * deleted. Each part is moved in one step, and where it is says how far it got, so this can be stopped at any
 * point and run again. When a part cannot be moved, everything is put back; when even that fails, it throws,
 * and the server does not start on half a set of data.
 */
function finishRestore(data: string): { replaced: string } | null {
  const p = readPending(data);
  if (!p) return null;
  const at = (dir: string, item: string) => path.join(dir, item);
  // In place when it was in the backup and is no longer beside it.
  const swapped = (item: string) => p.items.includes(item) && !fs.existsSync(at(p.staged, item));
  // The server being replaced keeps its own secrets when the backup holds none.
  const mine = PARTS.filter((i) => i !== 'secrets.json' || p.items.includes(i));
  const move = (from: string, to: string) => {
    fs.renameSync(from, to);
    settle(path.dirname(from));
    settle(path.dirname(to));
  };
  // The opened backup's folder stays until the end, even with everything moved out of it.
  const there = fs.existsSync(p.staged);
  let failed: unknown = p.back ?? (there ? undefined : 'the opened backup is gone');
  if (!failed) {
    try {
      fs.mkdirSync(p.aside, { recursive: true, mode: 0o700 });
      for (const item of mine) {
        if (swapped(item)) continue;
        if (fs.existsSync(at(data, item))) move(at(data, item), at(p.aside, item));
        if (p.items.includes(item)) move(at(p.staged, item), at(data, item));
      }
      // A locked backup carries its data key: the restored server keeps locking its backups for the same key.
      if (p.lock) writeKeyFile(data, { format: 1, dk: p.lock.dk, pub: p.lock.pub, wrapped: p.lock.wrapped, createdAt: p.at });
      fs.rmSync(problemFile(data), { force: true });
      fs.rmSync(pendingFile(data), { force: true });
      fs.rmSync(p.staged, { recursive: true, force: true });
      return { replaced: p.aside };
    } catch (e) {
      failed = e;
      writePending(data, { ...p, back: String(e) });
    }
  }
  for (const item of [...mine].reverse()) {
    // Taken out again first, or a part of the backup would stand where nothing was before.
    if (there && swapped(item) && fs.existsSync(at(data, item))) move(at(data, item), at(p.staged, item));
    if (fs.existsSync(at(p.aside, item)) && !fs.existsSync(at(data, item))) move(at(p.aside, item), at(data, item));
  }
  writeWhole(problemFile(data), JSON.stringify({ at: p.at, name: p.name }));
  fs.rmSync(pendingFile(data), { force: true });
  fs.rmSync(p.staged, { recursive: true, force: true });
  try {
    fs.rmdirSync(p.aside); // empty now, or it stays
  } catch {
    /* never made, or something is in it */
  }
  throw new Error(`The restore could not be put in place, so the server is as it was. ${String(failed)}`);
}

/** At start-up, before anything is opened: swaps in a restore the Organisation window asked for. */
export function applyPendingRestore(data: string, log: Log): void {
  let name: string | undefined;
  try {
    name = readPending(data)?.name;
    const r = finishRestore(data);
    if (r) log.event('backup.restored', { name, replaced: r.replaced });
  } catch (e) {
    log.event('backup.restore-failed', { name, error: String(e) });
    // Put back: carry on as before. Still pending: some of the data is in the wrong place, so do not start on it.
    if (fs.existsSync(pendingFile(data))) throw e;
  }
}
