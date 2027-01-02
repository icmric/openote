// What only the Node host has to get right (docs/server/18 §4): its data folder, restarts, alarms
// across a restart, files written whole or not at all, ids and keys kept out of paths, the client's
// address, idle notebooks.
import fs from 'node:fs';
import path from 'node:path';
import http, { type IncomingMessage } from 'node:http';
import { afterEach, describe, expect, it } from 'vitest';
import { TestDevice } from '../../testkit/src/client.js';
import { FolderBlobs } from '../src/blobs.js';
import { clientAddress, toRequest } from '../src/http.js';
import { NodeSql } from '../src/sql.js';
import { BadId, actorFile, alarmsFile, blobFile, secretsFile } from '../src/paths.js';
import { IDLE_MS } from '../src/actors.js';
import { loadSecrets, setupLine } from '../src/server.js';
import { applyPendingRestore, backupsFor, listBackups, restore } from '../src/backup.js';
import { fetcher, freePort, socketOf, startHost, tempData, TEST_ENV, type NodeHost } from './support.js';

const body = async (r: Response) => (await r.json()) as Record<string, any>;
const cleanup: (() => Promise<void> | void)[] = [];
afterEach(async () => {
  for (const c of cleanup.splice(0).reverse()) await c();
});
function track(h: NodeHost): NodeHost {
  cleanup.push(() => fs.rmSync(h.data, { recursive: true, force: true }));
  cleanup.push(() => h.stop().catch(() => undefined));
  return h;
}

async function setUp(h: NodeHost) {
  const setup = await h.fetch('/setup', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: JSON.stringify({ code: h.setupToken, kind: 'personal', name: 'Eric notebooks', timeZone: 'Australia/Sydney', updatesTime: '03:00', adminName: 'Eric', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
  });
  expect(setup.status).toBe(201);
  const a = await TestDevice.make(h.fetch, h.origin, { socketOf });
  await a.join((await body(setup)).code, 'Eric');
  expect((await a.signIn()).status).toBe(200);
  const mine = crypto.randomUUID();
  expect((await a.req('POST', '/api/v1/notebooks', { id: mine, title: 'Mine', kind: 'personal' })).status).toBe(201);
  return Object.assign(a, { mine });
}

describe('Node host: its data folder', () => {
  it.skipIf(process.platform === 'win32')('is closed to other accounts, also when it was made open', async () => {
    const data = tempData();
    fs.chmodSync(data, 0o755);
    const h = track(await startHost({}, data));
    expect(fs.statSync(h.data).mode & 0o077).toBe(0);
  });

  it('keeps everything across a restart: the organisation, the device, a notebook and its batches', async () => {
    const data = tempData();
    const port = await freePort();
    const first = track(await startHost({ listen: { port, host: '127.0.0.1' }, address: `http://127.0.0.1:${port}` }, data));
    const a = await setUp(first);
    const mine = a.mine;
    expect((await body(await a.push(mine, new TextEncoder().encode('{"op":"kept"}\n'), { firstSeq: 1 }))).pos).toBe(1);
    await first.stop();
    // Let this test's own client notice its kept-alive connections were closed (a real device retries).
    await new Promise((r) => setTimeout(r, 100)); // sleep-ok: client side of the closed sockets

    const second = track(await startHost({ listen: { port, host: '127.0.0.1' }, address: `http://127.0.0.1:${port}` }, data));
    expect((await body(await second.fetch('/.well-known/openote'))).state).toBe('active');
    expect((await a.signIn()).status).toBe(200);
    const got = await a.since(mine);
    expect(new TextDecoder().decode(got.frames.find((f) => f.header.t === 'batch')!.body)).toBe('{"op":"kept"}\n');
    expect(fs.existsSync(actorFile(data, 'notebook', mine))).toBe(true);
  });

  it('makes its secrets once, readable only by itself, and keeps them', () => {
    const data = tempData();
    cleanup.push(() => fs.rmSync(data, { recursive: true, force: true }));
    const one = loadSecrets(data);
    expect(one.SESSION_KEY).toMatch(/^k1:[A-Za-z0-9_-]{43}$/);
    expect(one.SETUP_TOKEN.length).toBeGreaterThanOrEqual(32);
    expect(fs.statSync(secretsFile(data)).mode & 0o777).toBe(0o600);
    expect(loadSecrets(data)).toEqual(one);
    // The environment wins when it says.
    expect(loadSecrets(data, { OPENOTE_SETUP_TOKEN: 'given' }).SETUP_TOKEN).toBe('given');
  });

  it('says how to finish setting up while it waits, and stops saying it once set up', async () => {
    const h = track(await startHost());
    const line = await setupLine(h.node, 'https://notes.example.org');
    expect(line).toBe(`Open https://notes.example.org/setup?code=${TEST_ENV.OPENOTE_SETUP_TOKEN} to finish setting up.`);
    await setUp(h);
    expect(await setupLine(h.node, 'https://notes.example.org')).toBeNull();
  });

  it('runs an alarm that came due while it was stopped', async () => {
    const data = tempData();
    const h = track(await startHost({}, data));
    await setUp(h);
    await h.stop();
    // The organisation's daily clean-up, due an hour ago.
    const idx = new NodeSql(alarmsFile(data));
    idx.run("INSERT INTO alarm (kind, id, at) VALUES ('org', 'org', ?) ON CONFLICT (kind, id) DO UPDATE SET at = excluded.at", Date.now() - 3600_000);
    idx.close();
    const again = track(await startHost({}, data));
    for (let i = 0; i < 50; i++) {
      const at = new NodeSql(alarmsFile(data));
      const row = at.one<{ at: number }>("SELECT at FROM alarm WHERE kind = 'org'");
      at.close();
      if (row && Number(row.at) > Date.now()) break;
      await new Promise((r) => setTimeout(r, 20)); // sleep-ok: waiting on the real timer
    }
    const at = new NodeSql(alarmsFile(data));
    expect(Number(at.one<{ at: number }>("SELECT at FROM alarm WHERE kind = 'org'")!.at)).toBeGreaterThan(Date.now());
    at.close();
    expect((await again.fetch('/.well-known/openote')).status).toBe(200);
  });

  it('closes a notebook nobody is using, and opens it again when someone is', async () => {
    const h = track(await startHost());
    const a = await setUp(h);
    const mine = a.mine;
    await a.push(mine, new TextEncoder().encode('{"op":"x"}\n'), { firstSeq: 1 });
    expect(h.node.actors.openNotebooks).toBeGreaterThan(0);
    // Not while a live socket is open.
    const live = await a.live(mine);
    live.json({ t: 'hello', have: 0, epoch: null, live: false });
    await live.until('caughtUp');
    expect(h.node.actors.sweep(Date.now() + IDLE_MS + 1)).toBe(0);
    live.close();
    for (let i = 0; i < 50 && h.node.actors.sweep(Date.now() + IDLE_MS + 1) === 0; i++) await new Promise((r) => setTimeout(r, 20)); // sleep-ok: the close reaching the server
    expect(h.node.actors.openNotebooks).toBe(0);
    const got = await a.since(mine);
    expect(got.frames.map((f) => f.header.t)).toContain('batch');
  });
});

describe('Node host: files on disk', () => {
  it('never keeps half a file, and clears what a stopped write left behind', async () => {
    const data = tempData();
    cleanup.push(() => fs.rmSync(data, { recursive: true, force: true }));
    const store = new FolderBlobs(data);
    await store.put('seg/a', new Uint8Array([1, 2, 3]), 3);
    // A write that fails part-way: the old file stays, whole.
    const failing = new ReadableStream<Uint8Array>({
      start(c) {
        c.enqueue(new Uint8Array([9, 9]));
        c.error(new Error('connection lost'));
      },
    });
    await expect(store.put('seg/a', failing, 5)).rejects.toThrow();
    expect([...new Uint8Array(await new Response((await store.get('seg/a'))!.body).arrayBuffer())]).toEqual([1, 2, 3]);
    // Leftovers an hour old go; the file in use stays.
    const dir = path.dirname(blobFile(data, 'seg/a'));
    fs.writeFileSync(path.join(dir, 'x.tmp'), 'left');
    const hourAgo = (Date.now() - 2 * 3600_000) / 1000;
    fs.utimesSync(path.join(dir, 'x.tmp'), hourAgo, hourAgo);
    expect(await store.tidy()).toBe(1);
    expect((await store.head('seg/a'))?.size).toBe(3);
  });

  it('keeps every key and id out of its paths', async () => {
    const data = tempData();
    cleanup.push(() => fs.rmSync(data, { recursive: true, force: true }));
    const store = new FolderBlobs(data);
    await store.put('../../escape', new Uint8Array([1]), 1);
    expect(blobFile(data, '../../escape').startsWith(path.join(data, 'files') + path.sep)).toBe(true);
    expect(fs.existsSync(path.join(data, '..', 'escape'))).toBe(false);
    expect(() => actorFile(data, 'notebook', '../org/org')).toThrow(BadId);
    expect(() => actorFile(data, 'org', 'x')).toThrow(BadId);
  });
});

describe('Node host: HTTP', () => {
  const req = (headers: Record<string, string>, remote = '10.0.0.5', url = '/x') =>
    ({ headers, url, method: 'GET', rawHeaders: Object.entries(headers).flat(), socket: { remoteAddress: remote } }) as unknown as IncomingMessage;

  it('reads the client address from the proxy only when told to trust it', () => {
    const r = req({ 'x-forwarded-for': '198.51.100.9, 203.0.113.4' });
    expect(clientAddress(r, { trustProxy: false })).toBe('10.0.0.5');
    expect(clientAddress(r, { trustProxy: true })).toBe('203.0.113.4');
    expect(clientAddress(req({ 'x-openote-peer': '192.0.2.1', 'x-forwarded-for': '1.1.1.1' }), { trustProxy: true, peerHeader: 'x-openote-peer' })).toBe('192.0.2.1');
  });

  it('builds links from its own address, never the Host a client sent', () => {
    const r = toRequest(req({ host: 'evil.example' }), 'https://notes.example.org')!;
    expect(new URL(r.url).host).toBe('notes.example.org');
    expect(toRequest(req({}, '1', 'http://evil.example/x'), 'https://notes.example.org')).toBeNull();
  });

  it('refuses a live connection without a token with a close code, not a crash', async () => {
    const h = track(await startHost());
    const a = await setUp(h);
    const mine = a.mine;
    const live = await a.live(mine, { token: null });
    await live.until('never').catch(() => undefined);
    expect(live.closed?.code).toBe(4401);
    // The server is still fine.
    expect((await fetcher(h.origin)('/.well-known/openote')).status).toBe(200);
  });

  it('answers an odd method with 405 and keeps running', async () => {
    const h = track(await startHost());
    const status = (method: string) =>
      new Promise<number>((resolve, reject) => {
        const r = http.request({ host: '127.0.0.1', port: Number(new URL(h.origin).port), method, path: '/' }, (res) => {
          res.resume();
          resolve(res.statusCode ?? 0);
        });
        r.on('error', reject);
        r.end();
      });
    expect(await status('TRACE')).toBe(405);
    expect((await fetcher(h.origin)('/.well-known/openote')).status).toBe(200);
  });

  it('a locked backup brings a whole server back on an empty machine, from the folder and the key alone', async () => {
    const port = await freePort();
    const opts = { listen: { port, host: '127.0.0.1' }, address: `http://127.0.0.1:${port}` };
    const dataA = tempData();
    const first = await startHost({ ...opts, backups: backupsFor(dataA) }, dataA);
    const a = await setUp(first);
    const mine = a.mine;
    expect((await body(await a.push(mine, new TextEncoder().encode('{"op":"kept-in-backup"}\n'), { firstSeq: 1 }))).pos).toBe(1);
    const made = await body(await a.req('POST', '/api/v1/org/backups/key', {}));
    expect(made.key).toMatch(/^([A-Z2-9]{4}-){5}[A-Z2-9]{4}$/);
    const done = await body(await a.req('POST', '/api/v1/org/backups/now', {}));
    expect(done.last.ok).toBe(true);
    expect(done.key.set).toBe(true);
    await first.stop();

    // What a thief copying the folder gets: nothing readable.
    const folder = path.join(dataA, 'backups', listBackups(dataA)[0]!);
    const everything = (d: string): string[] => fs.readdirSync(d, { withFileTypes: true }).flatMap((e) => (e.isDirectory() ? everything(path.join(d, e.name)) : [path.join(d, e.name)]));
    for (const f of everything(folder)) {
      const raw = fs.readFileSync(f);
      expect(raw.includes('kept-in-backup') || raw.includes('SQLite format')).toBe(false);
    }

    // An empty machine: only the copied folder and the key.
    const dataB = tempData();
    const moved = path.join(tempData(), path.basename(folder));
    fs.cpSync(folder, moved, { recursive: true });
    expect(() => restore(dataB, moved)).toThrow(/locked/);
    expect(() => restore(dataB, moved, 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA')).toThrow(/does not open/);
    expect(fs.existsSync(path.join(dataB, 'org'))).toBe(false);
    const damaged = path.join(tempData(), path.basename(folder));
    fs.cpSync(folder, damaged, { recursive: true });
    const victim = everything(damaged).find((f) => f.endsWith('.sqlite'))!;
    fs.writeFileSync(victim, fs.readFileSync(victim).subarray(0, -10));
    expect(() => restore(dataB, damaged, made.key)).toThrow(/changed or cut short/);
    expect(fs.existsSync(path.join(dataB, 'org'))).toBe(false);

    restore(dataB, moved, made.key);
    const second = track(await startHost(opts, dataB));
    // The same device, on the restored server.
    (a as unknown as { fetchFn: unknown }).fetchFn = second.fetch;
    // (A pooled connection to the stopped server may be reused once and fail.)
    const signedIn = await a.signIn().catch(() => a.signIn());
    expect(signedIn.status).toBe(200);
    const all = await a.readAll(mine);
    expect(all.batches.map((b) => new TextDecoder().decode(b.body))).toEqual(['{"op":"kept-in-backup"}\n']);
    expect(all.welcome.epoch).toBeTruthy();
    expect(second.origin).toBe(first.origin);
  });

  it('restores a backup from the Organisation window: checked first, swapped in at the next start, the old data kept aside', async () => {
    const port = await freePort();
    const opts = { listen: { port, host: '127.0.0.1' }, address: `http://127.0.0.1:${port}` };
    const data = tempData();
    const first = await startHost({ ...opts, backups: backupsFor(data) }, data);
    const a = await setUp(first);
    const mine = a.mine;
    await a.push(mine, new TextEncoder().encode('{"op":"before"}\n'), { firstSeq: 1 });
    const key = (await body(await a.req('POST', '/api/v1/org/backups/key', {}))).key as string;
    // Kim is in the backup. Suspended after it, she must not come back with it.
    const share = await body(await a.req('POST', `/api/v1/notebooks/${mine}/codes`, { level: 'write', mode: 'open' }));
    const kim = await TestDevice.make(first.fetch, first.origin, { socketOf });
    await kim.join(share.short ?? share.code, 'Kim');
    expect((await kim.signIn()).status).toBe(200);
    await a.req('POST', '/api/v1/org/backups/now', {});
    await a.push(mine, new TextEncoder().encode('{"op":"after"}\n'), { firstSeq: 2 });
    expect((await a.req('POST', `/api/v1/org/people/${kim.person!.id}/suspend`, {})).status).toBe(200);
    // Browsers turned off after the backup stay off when it comes back.
    expect((await a.req('PATCH', '/api/v1/org/settings', { 'web.allowed': false })).status).toBe(200);
    const listed = await body(await a.req('GET', '/api/v1/org/backups'));
    expect(listed.list).toHaveLength(1);
    const name = listed.list[0].name as string;
    expect(listed.list[0].encrypted).toBe(true);

    // Nothing happens without the typed name, or with the wrong key.
    expect((await a.req('POST', '/api/v1/org/backups/restore', { name, key, confirm: 'Someone else' })).status).toBe(403);
    const wrong = await a.req('POST', '/api/v1/org/backups/restore', { name, key: 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA', confirm: 'Eric notebooks' });
    expect(wrong.status).toBe(400);
    expect((await wrong.json()).field).toBe('key');
    expect((await a.req('POST', '/api/v1/org/backups/restore', { name: '../../etc', key, confirm: 'Eric notebooks' })).status).toBe(400);
    expect(fs.existsSync(path.join(data, 'backups', 'restore-pending.json'))).toBe(false);

    const ok = await a.req('POST', '/api/v1/org/backups/restore', { name, key, confirm: 'Eric notebooks' });
    expect(ok.status).toBe(202);
    expect((await ok.json()).restarting).toBe(false);
    await first.stop();

    applyPendingRestore(data, { event() {} });
    expect(fs.existsSync(path.join(data, 'backups', 'restore-pending.json'))).toBe(false);
    expect(fs.readdirSync(path.join(data, 'backups')).some((n) => n.startsWith('replaced-'))).toBe(true);
    const second = track(await startHost({ ...opts, backups: backupsFor(data) }, data));
    (a as unknown as { fetchFn: unknown }).fetchFn = second.fetch;
    expect((await a.signIn().catch(() => a.signIn())).status).toBe(200);
    expect((await a.readAll(mine)).batches.map((b) => new TextDecoder().decode(b.body))).toEqual(['{"op":"before"}\n']);
    (kim as unknown as { fetchFn: unknown }).fetchFn = second.fetch;
    expect((await kim.signIn().catch(() => kim.signIn())).status).not.toBe(200);
    const settings = await body(await a.req('GET', '/api/v1/org/settings'));
    expect(settings['web.allowed'].value).toBe(false);
  });
  it('restoring an older backup and then a newer one is refused, and a newer one made after is fine', async () => {
    const port = await freePort();
    const opts = { listen: { port, host: '127.0.0.1' }, address: `http://127.0.0.1:${port}` };
    const data = tempData();
    let host = track(await startHost({ ...opts, backups: backupsFor(data) }, data));
    const a = await setUp(host);
    const key = (await body(await a.req('POST', '/api/v1/org/backups/key', {}))).key as string;
    await a.req('POST', '/api/v1/org/backups/now', {});
    await new Promise((r) => setTimeout(r, 1100));
    const share = await body(await a.req('POST', `/api/v1/notebooks/${a.mine}/codes`, { level: 'write', mode: 'open' }));
    const kim = await TestDevice.make(host.fetch, host.origin, { socketOf });
    await kim.join(share.short ?? share.code, 'Kim');
    await new Promise((r) => setTimeout(r, 1100));
    await a.req('POST', '/api/v1/org/backups/now', {});
    const names = ((await body(await a.req('GET', '/api/v1/org/backups'))).list as { name: string; at: number }[]).sort((x, y) => x.at - y.at).map((x) => x.name);
    expect(names).toHaveLength(2);
    // The older one is restored. The newer one was made in the stretch that this put aside, so it is refused with a reason.
    expect((await a.req('POST', '/api/v1/org/backups/restore', { name: names[0], key, confirm: 'Eric notebooks' })).status).toBe(202);
    await host.stop();
    applyPendingRestore(data, { event() {} });
    host = track(await startHost({ ...opts, backups: backupsFor(data) }, data));
    (a as unknown as { fetchFn: unknown }).fetchFn = host.fetch;
    expect((await a.signIn().catch(() => a.signIn())).status).toBe(200);
    const refused = await a.req('POST', '/api/v1/org/backups/restore', { name: names[1], key, confirm: 'Eric notebooks' });
    expect(refused.status).toBe(400);
    expect((await refused.json()).reason).toBe('abandoned_time');
  });
});
