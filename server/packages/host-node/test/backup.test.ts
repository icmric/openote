// Nightly backup and restore (docs/server/05 §5).
import fs from 'node:fs';
import path from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
import { DatabaseSync } from 'node:sqlite';
import { backUpNow, checkBackup, backupSettings, backupsFor, lastBackup, listBackups, restore, untilNext } from '../src/backup.js';
import { tempData } from './support.js';

const dirs: string[] = [];
afterEach(() => {
  for (const d of dirs.splice(0)) fs.rmSync(d, { recursive: true, force: true });
});
function seed() {
  const data = tempData();
  dirs.push(data);
  const id = '0123abcd-0000-4000-8000-000000000001';
  const file = path.join(data, 'notebooks', '01', `${id}.sqlite`);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  const db = new DatabaseSync(file);
  db.exec("PRAGMA journal_mode = WAL; CREATE TABLE meta (epoch TEXT); INSERT INTO meta VALUES ('old'); CREATE TABLE t (v TEXT); INSERT INTO t VALUES ('hello')");
  fs.mkdirSync(path.join(data, 'files', 'ab'), { recursive: true });
  fs.writeFileSync(path.join(data, 'files', 'ab', 'f1'), 'file one');
  fs.writeFileSync(path.join(data, 'secrets.json'), '{}');
  return { data, file, db };
}

describe('backups', () => {
  it('copies a database that is open and being written, and the files', () => {
    const { data, db } = seed();
    const r = backUpNow(data, Date.UTC(2026, 11, 22, 2, 0, 0));
    expect(r.ok).toBe(true);
    expect(listBackups(data)).toEqual(['nightly-20261222-020000']);
    const copy = new DatabaseSync(path.join(data, 'backups', r.name!, 'notebooks', '01', '0123abcd-0000-4000-8000-000000000001.sqlite'));
    expect(copy.prepare('SELECT v FROM t').get()).toEqual({ v: 'hello' });
    expect(fs.readFileSync(path.join(data, 'backups', r.name!, 'files', 'ab', 'f1'), 'utf8')).toBe('file one');
    expect(lastBackup(data)?.ok).toBe(true);
    expect(r.check).toMatchObject({ ok: true, databases: 1 });
    db.close();
  });

  it('checks a finished backup and says when a database in it is damaged', () => {
    const { data, db } = seed();
    const r = backUpNow(data, Date.UTC(2026, 11, 22, 2, 0, 0));
    expect(checkBackup(data, r.name!).ok).toBe(true);
    const copy = path.join(data, 'backups', r.name!, 'notebooks', '01', '0123abcd-0000-4000-8000-000000000001.sqlite');
    fs.writeFileSync(copy, Buffer.alloc(8192, 7));
    expect(checkBackup(data, r.name!).ok).toBe(false);
    db.close();
  });

  it('keeps only the newest few and links files it already has', () => {
    const { data, db } = seed();
    for (let d = 1; d <= 4; d++) backUpNow(data, Date.UTC(2026, 11, d, 2), 3);
    expect(listBackups(data)).toHaveLength(3);
    const a = fs.statSync(path.join(data, 'backups', listBackups(data)[0]!, 'files', 'ab', 'f1'));
    const b = fs.statSync(path.join(data, 'backups', listBackups(data)[1]!, 'files', 'ab', 'f1'));
    expect(a.ino).toBe(b.ino);
    db.close();
  });

  it('says so when it fails, and leaves no half backup', () => {
    const data = tempData();
    dirs.push(data);
    fs.writeFileSync(path.join(data, 'backups'), 'a file where the folder should be');
    const r = backUpNow(data);
    expect(r.ok).toBe(false);
    expect(lastBackup(data)).toBeNull();
  });

  it('restores, keeps what was there, and gives each notebook a new epoch', () => {
    const { data, file, db } = seed();
    const r = backUpNow(data, Date.UTC(2026, 11, 22, 2));
    db.exec("UPDATE t SET v = 'changed'");
    db.close();
    const out = restore(data, r.name!, undefined, Date.UTC(2026, 11, 22, 9));
    const back = new DatabaseSync(file);
    expect(back.prepare('SELECT v FROM t').get()).toEqual({ v: 'hello' });
    expect((back.prepare('SELECT epoch FROM meta').get() as { epoch: string }).epoch).not.toBe('old');
    back.close();
    expect(fs.existsSync(path.join(out.replaced, 'notebooks'))).toBe(true);
    expect(() => restore(data, '../x')).toThrow();
  });

  it('works out the wait until the next night', () => {
    const now = new Date(2026, 11, 22, 1, 0, 0);
    expect(untilNext('02:00', now)).toBe(3_600_000);
    expect(untilNext('00:30', now)).toBe(23.5 * 3_600_000);
  });

  it('reads the time and number kept from the organisation settings, and reports the last try', async () => {
    const { data, db } = seed();
    expect(backupSettings(data)).toEqual({ time: '02:00', keep: 14 });
    const org = path.join(data, 'org', 'org.sqlite');
    fs.mkdirSync(path.dirname(org), { recursive: true });
    const o = new DatabaseSync(org);
    o.exec("CREATE TABLE setting (key TEXT PRIMARY KEY, value TEXT NOT NULL, updated_by TEXT, updated_at INTEGER NOT NULL); INSERT INTO setting VALUES ('backup.time', '\"03:30\"', NULL, 0), ('backup.keep', '5', NULL, 0)");
    o.close();
    expect(backupSettings(data)).toEqual({ time: '03:30', keep: 5 });
    const b = backupsFor(data);
    expect(await b.last()).toBeNull();
    expect((await b.now()).ok).toBe(true);
    expect((await b.last())?.ok).toBe(true);
    db.close();
  });
});
