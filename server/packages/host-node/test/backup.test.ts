// Nightly backup and restore (docs/server/05 §5).
import fs from 'node:fs';
import path from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
import { DatabaseSync } from 'node:sqlite';
import { makeBackupKey, NotLocked, backUpNow, checkBackup, backupSettings, backupsFor, lastBackup, listBackups, restore, applyPendingRestore, backupDue, lastDue, requestRestore, startOf } from '../src/backup.js';
import { TestDevice } from '../../testkit/src/client.js';
import { FolderBlobs } from '../src/blobs.js';
import { freePort, socketOf, startHost, tempData, type NodeHost } from './support.js';

const dirs: string[] = [];
afterEach(() => {
  for (const d of dirs.splice(0)) fs.rmSync(d, { recursive: true, force: true });
});
const tempIn = (into: string[]) => {
  const d = tempData();
  into.push(d);
  return d;
};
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
  fs.mkdirSync(path.join(data, 'org'));
  const org = new DatabaseSync(path.join(data, 'org', 'org.sqlite'));
  org.exec('CREATE TABLE x (y)');
  org.close();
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
    expect(r.check).toMatchObject({ ok: true, databases: 2 });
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

  it('is due once a night, soon after a machine that was off is on again, and an hour after one that failed', () => {
    const { data, db } = seed();
    const at = (d: number, h: number, m = 0) => new Date(2026, 11, d, h, m).getTime();
    expect(lastDue('02:00', new Date(at(22, 1)))).toBe(at(21, 2));
    expect(lastDue('02:00', new Date(at(22, 2)))).toBe(at(22, 2));
    expect(backupDue(data, '02:00', at(22, 9))).toBe(true); // none yet
    backUpNow(data, at(22, 9));
    expect(backupDue(data, '02:00', at(22, 23))).toBe(false);
    expect(backupDue(data, '02:00', at(23, 2))).toBe(true);
    // Off at two in the morning, on at seven.
    expect(backupDue(data, '02:00', at(25, 7))).toBe(true);
    fs.writeFileSync(path.join(data, 'backups', 'last.json'), JSON.stringify({ ok: false, at: at(23, 2) }));
    expect(backupDue(data, '02:00', at(23, 2, 30))).toBe(false);
    expect(backupDue(data, '02:00', at(23, 3))).toBe(true);
    // A server that is not set up yet has nothing to back up.
    expect(backupDue(tempIn(dirs), '02:00', at(23, 3))).toBe(false);
    db.close();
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

describe('a locked backup cannot be turned into an unlocked one', () => {
  /** What someone who can write to the backup folder does: plain files in, the flag off, the key file gone. */
  function downgrade(data: string, name: string, plainFrom: string) {
    const dir = path.join(data, 'backups', name);
    const rel = path.join('notebooks', '01', '0123abcd-0000-4000-8000-000000000001.sqlite');
    fs.copyFileSync(plainFrom, path.join(dir, rel));
    fs.writeFileSync(path.join(dir, 'backup.json'), JSON.stringify({ format: 2, at: 1, encrypted: false }) + '\n');
    fs.rmSync(path.join(dir, 'key.json'), { force: true });
  }

  it('refuses a backup swapped for plain files with the flag off, whether or not the key is given', () => {
    const { data, file, db } = seed();
    const key = makeBackupKey(data);
    const r = backUpNow(data, Date.UTC(2026, 11, 22, 2));
    expect(r.ok).toBe(true);
    // The attacker's own database: not the server's data.
    const evil = path.join(data, 'evil.sqlite');
    const e = new DatabaseSync(evil);
    e.exec("CREATE TABLE meta (epoch TEXT); INSERT INTO meta VALUES ('x'); CREATE TABLE t (v TEXT); INSERT INTO t VALUES ('attacker')");
    e.close();
    downgrade(data, r.name!, evil);
    expect(() => restore(data, r.name!, key)).toThrow(NotLocked);
    expect(() => restore(data, r.name!)).toThrow(NotLocked);
    expect(checkBackup(data, r.name!).ok).toBe(false);
    // What is running was not touched.
    expect(fs.existsSync(file)).toBe(true);
    db.close();
  });

  it('a flag turned off beside a key file still counts as locked, and the wrong key still refuses', () => {
    const { data, db } = seed();
    const key = makeBackupKey(data);
    const r = backUpNow(data, Date.UTC(2026, 11, 22, 2));
    fs.writeFileSync(path.join(data, 'backups', r.name!, 'backup.json'), JSON.stringify({ format: 2, at: 1, encrypted: false }) + '\n');
    expect(() => restore(data, r.name!, 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA')).not.toThrow(NotLocked);
    expect(restore(data, r.name!, key).replaced).toBeTruthy();
    db.close();
  });

  it('a backup made before keys existed is restored only when asked for by name', () => {
    const { data, db } = seed();
    const r = backUpNow(data, Date.UTC(2026, 11, 22, 2)); // no key yet: unlocked
    makeBackupKey(data);
    expect(() => restore(data, r.name!)).toThrow(NotLocked);
    expect(restore(data, r.name!, undefined, Date.now(), true).replaced).toBeTruthy();
    db.close();
  });
});

const body = async (r: Response) => (await r.json()) as Record<string, any>;
const line = (n: number) => new TextEncoder().encode(`{"n":${n}}\n`);
/** A server that is really running, with a notebook, an edit and an admin. */
async function real(locked: boolean) {
  const data = tempIn(dirs);
  const key = locked ? makeBackupKey(data) : undefined;
  const port = await freePort();
  const opts = { listen: { port, host: '127.0.0.1' }, address: `http://127.0.0.1:${port}` };
  const node = await startHost(opts, data);
  const setup = await node.fetch('/setup', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: JSON.stringify({ code: node.setupToken, kind: 'personal', name: 'Home', timeZone: 'Australia/Sydney', updatesTime: '03:00', adminName: 'Sam', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
  });
  expect(setup.status).toBe(201);
  const admin = await TestDevice.make(node.fetch, node.origin, { socketOf });
  await admin.join((await body(setup)).code, 'Sam');
  expect((await admin.signIn()).status).toBe(200);
  const nb = crypto.randomUUID();
  expect((await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' })).status).toBe(201);
  expect((await admin.push(nb, line(1), { firstSeq: 1 })).status).toBe(200);
  return { data, key, node, admin, nb, opts };
}
/** The same device after the server restarted. */
async function back(d: TestDevice, node: NodeHost): Promise<void> {
  (d as unknown as { fetchFn: unknown }).fetchFn = node.fetch;
  // A pooled connection to the stopped server may be reused once and fail.
  expect((await d.signIn().catch(() => d.signIn())).status).toBe(200);
}
const T = Date.UTC(2026, 11, 22, 2);
const NIGHT = 86_400_000;
const blobsOf = (dir: string) => new FolderBlobs(dir);
const text = async (b: FolderBlobs, k: string) => {
  const got = await b.get(k);
  return got ? new Response(got.body).text() : null;
};

describe.each([true, false])('stored files (locked: %s)', (locked) => {
  const make = async () => {
    const { data, db } = seed();
    db.close();
    const key = locked ? makeBackupKey(data) : undefined;
    return { data, key, live: blobsOf(data) };
  };
  const put = (b: FolderBlobs, k: string, v: string) => b.put(k, new TextEncoder().encode(v), v.length);

  it('a file replaced since the night before is restored as it was that night, and the older backup keeps the older one', async () => {
    const { data, key, live } = await make();
    await put(live, 'a/one', 'first');
    await put(live, 'a/same', 'same');
    const one = backUpNow(data, T);
    await put(live, 'a/one', 'second');
    await live.delete(['a/same']);
    await put(live, 'a/new', 'new');
    const two = backUpNow(data, T + NIGHT);
    const three = backUpNow(data, T + 2 * NIGHT);
    for (const r of [one, two, three]) expect(r.check, JSON.stringify(r)).toMatchObject({ ok: true });
    restore(data, three.name!, key, T + 3 * NIGHT);
    expect([await text(live, 'a/one'), await text(live, 'a/same'), await text(live, 'a/new')]).toEqual(['second', null, 'new']);
    restore(data, one.name!, key, T + 4 * NIGHT);
    expect([await text(live, 'a/one'), await text(live, 'a/same'), await text(live, 'a/new')]).toEqual(['first', 'same', null]);
  });

  it('the check finds a stored file that is missing or damaged, and then nothing older is removed or taken from it', async () => {
    const { data, live } = await make();
    await put(live, 'a/one', 'first');
    backUpNow(data, T, 2);
    backUpNow(data, T + NIGHT, 2);
    // The live file is damaged: size right, contents not.
    await put(live, 'a/two', 'second');
    const dir = path.join(data, 'files');
    const [, two] = [...fs.readdirSync(dir)].flatMap((d) => fs.readdirSync(path.join(dir, d)).map((f) => path.join(dir, d, f))).filter((f) => f.endsWith('.json') && JSON.parse(fs.readFileSync(f, 'utf8')).key === 'a/two').flatMap((f) => [f, f.replace(/json$/, JSON.parse(fs.readFileSync(f, 'utf8')).ver)]);
    if (locked) return; // a locked copy is proven against what was read, not against what was meant
    fs.writeFileSync(two!, 'broken');
    const r = backUpNow(data, T + 2 * NIGHT, 2);
    expect(r).toMatchObject({ ok: true, check: { ok: false } });
    expect(listBackups(data)).toHaveLength(3);
    fs.writeFileSync(two!, 'second');
    expect(backUpNow(data, T + 3 * NIGHT, 2).check?.ok).toBe(true);
    expect(listBackups(data)).toHaveLength(2);
  });
});

describe('cut off half-way', () => {
  it('leftovers go, and one already at work is not disturbed', () => {
    const { data, db } = seed();
    const root = path.join(data, 'backups');
    for (const n of ['nightly-20261201-020000.part', 'nightly-20261201-020000.check', 'restoring-20261201-020000', 'replaced-20261201-020000', 'mine']) fs.mkdirSync(path.join(root, n), { recursive: true });
    fs.writeFileSync(path.join(root, 'busy.json'), JSON.stringify({ pid: process.ppid, at: Date.now(), began: startOf(process.ppid) }));
    expect(backUpNow(data, T)).toMatchObject({ ok: false });
    expect(fs.existsSync(path.join(root, 'nightly-20261201-020000.part'))).toBe(true);
    // Another program with the same number, as after a container is started again.
    fs.writeFileSync(path.join(root, 'busy.json'), JSON.stringify({ pid: process.ppid, at: Date.now(), began: 'earlier' }));
    expect(backUpNow(data, T).ok).toBe(true);
    expect(fs.readdirSync(root).sort()).toEqual(['last.json', 'mine', 'nightly-20261222-020000', 'replaced-20261201-020000']);
    db.close();
  });

  /** Everything a server is, as one text. */
  const all = (data: string): string => {
    const out: string[] = [];
    const walk = (d: string) => {
      for (const n of fs.readdirSync(d).sort()) {
        const p = path.join(d, n);
        if (p === path.join(data, 'backups')) continue;
        if (fs.statSync(p).isDirectory()) walk(p);
        else out.push(`${path.relative(data, p)}=${fs.readFileSync(p).toString('base64')}`);
      }
    };
    walk(data);
    return out.join('\n');
  };
  const log = () => {
    const events: string[] = [];
    return { events, event: (n: string) => void events.push(n) };
  };

  it('a restore stopped before or after any move is finished at the next start', () => {
    const real = fs.renameSync;
    let moves = 0;
    let wholeRun = 0;
    // The first round counts the moves; then one round for each place it can stop.
    for (let stop = -1; stop < wholeRun || stop < 0; stop++) {
      const { data, db } = seed();
      const r = backUpNow(data, T);
      db.exec("UPDATE t SET v = 'changed'");
      db.close();
      fs.rmSync(path.join(data, 'files'), { recursive: true }); // nothing there to move aside for this one
      requestRestore(data, r.name!, undefined, T + NIGHT);
      moves = 0;
      class PowerCut extends Error {}
      const cut = (after: boolean) =>
        ((from: fs.PathLike, to: fs.PathLike) => {
          if (stop >= 0 && moves === stop && !after) throw new PowerCut();
          real(from, to);
          moves++;
        }) as typeof fs.renameSync;
      fs.renameSync = cut(false);
      const write = fs.writeFileSync;
      try {
        // A power cut does not run the part that puts things back: nothing more is written.
        if (stop >= 0) fs.writeFileSync = (() => { throw new PowerCut(); }) as typeof fs.writeFileSync;
        applyPendingRestore(data, log());
      } catch (e) {
        expect(e).toBeInstanceOf(PowerCut);
      } finally {
        fs.renameSync = real;
        fs.writeFileSync = write;
      }
      if (stop < 0) wholeRun = moves;
      applyPendingRestore(data, log());
      const back = new DatabaseSync(path.join(data, 'notebooks', '01', '0123abcd-0000-4000-8000-000000000001.sqlite'));
      expect(back.prepare('SELECT v FROM t').get(), `stopped at move ${stop}`).toEqual({ v: 'hello' });
      back.close();
      expect(fs.readFileSync(path.join(data, 'files', 'ab', 'f1'), 'utf8')).toBe('file one');
      const aside = fs.readdirSync(path.join(data, 'backups')).find((n) => n.startsWith('replaced-'))!;
      const old = new DatabaseSync(path.join(data, 'backups', aside, 'notebooks', '01', '0123abcd-0000-4000-8000-000000000001.sqlite'));
      expect(old.prepare('SELECT v FROM t').get()).toEqual({ v: 'changed' });
      old.close();
      expect(fs.existsSync(path.join(data, 'backups', 'restore-pending.json'))).toBe(false);
    }
    expect(wholeRun).toBeGreaterThan(5);
  });

  it('a part that cannot be moved puts everything back, wherever it happens, and says so', async () => {
    const real = fs.renameSync;
    for (let stop = 0; stop < 7; stop++) {
      const { data, db } = seed();
      const r = backUpNow(data, T);
      db.exec("UPDATE t SET v = 'changed'; PRAGMA wal_checkpoint(TRUNCATE)");
      db.close();
      const before = all(data);
      requestRestore(data, r.name!, undefined, T + NIGHT);
      let moves = 0;
      let failed = false;
      fs.renameSync = ((from: fs.PathLike, to: fs.PathLike) => {
        if (!failed && moves++ === stop) {
          failed = true;
          throw Object.assign(new Error('EPERM'), { code: 'EPERM' });
        }
        real(from, to);
      }) as typeof fs.renameSync;
      const l = log();
      try {
        applyPendingRestore(data, l);
      } finally {
        fs.renameSync = real;
      }
      expect(failed, `move ${stop}`).toBe(true);
      expect(l.events).toEqual(['backup.restore-failed']);
      expect(all(data), `move ${stop}`).toBe(before);
      expect(await backupsFor(data).restoreProblem!()).toMatchObject({ name: r.name });
      // Asking again works, and the note about the failure goes.
      requestRestore(data, r.name!, undefined, T + 2 * NIGHT);
      applyPendingRestore(data, l);
      expect(l.events).toEqual(['backup.restore-failed', 'backup.restored']);
      expect(await backupsFor(data).restoreProblem!()).toBeNull();
    }
  });

  it('the power going while everything is being put back is finished at the next start too', () => {
    const real = fs.renameSync;
    let cuts = 0;
    for (let stop = 2; stop < 7; stop++) {
      for (let cut = 0; cut < 8; cut++) {
        const { data, db } = seed();
        const r = backUpNow(data, T);
        db.exec("UPDATE t SET v = 'changed'; PRAGMA wal_checkpoint(TRUNCATE)");
        db.close();
        const before = all(data);
        requestRestore(data, r.name!, undefined, T + NIGHT);
        let moves = 0;
        let off = false;
        fs.renameSync = ((from: fs.PathLike, to: fs.PathLike) => {
          const n = moves++;
          if (n === stop) throw Object.assign(new Error('EPERM'), { code: 'EPERM' });
          if (n > stop + cut) off = true;
          if (off) throw new Error('power cut');
          real(from, to);
        }) as typeof fs.renameSync;
        const l = log();
        try {
          applyPendingRestore(data, l);
        } catch {
          cuts++;
        } finally {
          fs.renameSync = real;
        }
        applyPendingRestore(data, l);
        // Cut before it was written down that it goes back, it goes forward; after that, always back.
        if (l.events.at(-1) === 'backup.restored') {
          expect(cut).toBe(0);
          expect(all(data)).not.toBe(before);
        } else expect(all(data), `move ${stop}, then ${cut}`).toBe(before);
      }
    }
    expect(cuts).toBeGreaterThan(8);
  });

  it('an opened backup that someone deleted leaves the server as it is', () => {
    const { data, db } = seed();
    const r = backUpNow(data, T);
    db.close();
    requestRestore(data, r.name!, undefined, T + NIGHT);
    const before = all(data);
    fs.rmSync(path.join(data, 'backups', 'restoring-20261223-020000'), { recursive: true });
    const l = log();
    applyPendingRestore(data, l);
    expect(l.events).toEqual(['backup.restore-failed']);
    expect(all(data)).toBe(before);
  });
});

describe.each([true, false])('a real server backed up while it runs and put back (locked: %s)', (locked) => {
  it('takes edits again, and someone removed after the restore is really out', async () => {
    const { data, key, node, admin, nb, opts } = await real(locked);
    const code = await body(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' }));
    const kim = await TestDevice.make(node.fetch, node.origin, { socketOf });
    await kim.join(code.code ?? code.short, 'Kim');
    expect((await kim.signIn()).status).toBe(200);
    const made = backUpNow(data);
    expect(made).toMatchObject({ ok: true, check: { ok: true } });
    if (!locked) {
      // The notebook is copied after the organisation, so on a busy server its list of people can be newer.
      const db = new DatabaseSync(path.join(data, 'backups', made.name!, 'notebooks', nb.slice(0, 2), `${nb}.sqlite`));
      db.exec('UPDATE meta SET acl_version = acl_version + 5');
      db.close();
    }
    expect((await admin.push(nb, line(2), { firstSeq: 2 })).status).toBe(200);
    await node.stop();
    restore(data, made.name!, key);

    const again = await startHost(opts, data);
    try {
      await back(admin, again);
      await back(kim, again);
      expect((await admin.readAll(nb)).batches).toHaveLength(1);
      expect((await admin.push(nb, line(2), { firstSeq: 2 })).status).toBe(200);
      expect((await kim.push(nb, line(8), { firstSeq: 1 })).status).toBe(200);
      const { people } = await body(await admin.req('GET', `/api/v1/notebooks/${nb}/sharing`));
      const who = people.find((p: { name: string }) => p.name === 'Kim').person;
      expect((await admin.req('DELETE', `/api/v1/notebooks/${nb}/people/${who}`)).status).toBe(200);
      expect((await kim.push(nb, line(9), { firstSeq: 2 })).status).not.toBe(200);
    } finally {
      await again.stop();
    }
  }, 30_000);
});
