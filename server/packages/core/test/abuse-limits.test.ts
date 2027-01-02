// What one person, or a stranger, can make a server do (security plan 10 §3, §7): limits that hold
// inside the minute the Org actor is behind, uploads that cannot pile up, and requests that cost
// nothing lasting.
import { describe, expect, it } from 'vitest';
import nodeCrypto from 'node:crypto';
import type { TestDevice, TestServer } from '@openote/testkit';
import { putSetting } from '../src/org/settings.js';
import { UPLOAD_KEEP_MS } from '../src/notebook/files.js';
import { aClass, j, notebooks } from './fixtures.js';

const idOf = async (d: TestDevice, kind: string) => (await notebooks(d)).find((n) => n.kind === kind)!.id;
const sha = (b: Uint8Array) => nodeCrypto.createHash('sha256').update(b).digest('hex');
const bytes = (n: number, seed = 1) => new Uint8Array(n).map((_, i) => (i * 7 + seed) & 255);
/** A valid batch (one JSON number per line, padded) of exactly n bytes. */
const batch = (n: number, seed = 1) => new TextEncoder().encode(" ".repeat(n - 2) + String(seed % 10) + "\n");
const setting = (s: TestServer, key: string, value: number | null) => putSetting(s.sqlOf('org', 'org'), key, value, null, s.clock.now());

async function setUp() {
  const c = await aClass();
  const sam = await c.student('Sam Lee');
  return { ...c, sam, part: await idOf(sam, 'part') };
}

describe('a limit holds before the Org actor has heard', () => {
  it('pushes made within one minute count against the limit together', async () => {
    const { s, sam, part } = await setUp();
    setting(s, 'storage.limit.member', 1000);
    expect((await j(await sam.push(part, batch(400), { firstSeq: 1 }))).body.t).toBe('ack');
    expect((await j(await sam.push(part, batch(400), { firstSeq: 2 }))).body.t).toBe('ack');
    expect((await j(await sam.push(part, batch(400), { firstSeq: 3 }))).body).toMatchObject({ t: 'nack', error: 'over_limit' });
  });

  it('files count too, and what an unfinished upload promised counts as well', async () => {
    const { s, sam, part } = await setUp();
    setting(s, 'storage.limit.member', 1000);
    const f = bytes(600, 2);
    expect((await sam.putFile(part, sha(f), f)).status).toBe(201);
    const g = bytes(600, 3);
    expect((await j(await sam.putFile(part, sha(g), g))).body.error).toBe('over_limit');
    s.clock.advance(60_000);
    await s.runAlarms();
    const start = (id: string, size: number) => sam.nb('POST', `/api/v1/n/${part}/files/${id}/upload`, { size, mime: 'image/png' }).then(j);
    expect((await start('a.bin', 300)).status).toBe(201);
    expect((await start('b.bin', 300)).body.error).toBe('over_limit');
  });
});

describe('resumable uploads', () => {
  it('only a few are open at once', async () => {
    const { sam, part } = await setUp();
    const codes: number[] = [];
    for (let i = 0; i < 10; i++) codes.push((await sam.nb('POST', `/api/v1/n/${part}/files/m${i}.bin/upload`, { size: 10, mime: 'application/octet-stream' })).status);
    expect(codes.filter((c) => c === 201)).toHaveLength(8);
    expect(codes.slice(8)).toEqual([503, 503]);
  });

  it('one nobody finished is dropped with its parts after a few days', async () => {
    const { s, sam, part } = await setUp();
    const started = await j(await sam.nb('POST', `/api/v1/n/${part}/files/m.bin/upload`, { size: 10, mime: 'application/octet-stream' }));
    expect(started.status).toBe(201);
    const upload = started.body.upload as string;
    expect((await sam.putPart(part, 'm.bin', upload, 1, bytes(10))).status).toBe(200);
    const stored = () => [...s.blobs.items.keys()].filter((k) => k.startsWith('upload/'));
    expect(stored()).toHaveLength(1);
    s.clock.advance(UPLOAD_KEEP_MS - 1000);
    await s.runAlarms();
    expect(stored()).toHaveLength(1);
    s.clock.advance(2000);
    await s.runAlarms();
    expect(stored()).toHaveLength(0);
    await sam.signIn(); // the days have passed for the token too
    expect((await sam.nb('GET', `/api/v1/n/${part}/files/m.bin/upload/${upload}`)).status).toBe(404);
  });
});

describe('device documents', () => {
  it('the same document again takes no position; many different ones are paced, even for a reader', async () => {
    const { s, sam, part } = await setUp();
    const put = async (d: TestDevice, doc: unknown) => j(await d.nb('PUT', `/api/v1/n/${part}/device`, { doc }));
    const first = await put(sam, { n: 1 });
    expect(first.status).toBe(200);
    expect((await put(sam, { n: 1 })).body.pos).toBe(first.body.pos);
    const seen: number[] = [];
    for (let i = 2; i < 12; i++) seen.push((await put(sam, { n: i })).status);
    expect(seen.filter((c) => c === 200).length).toBeLessThanOrEqual(5);
    expect(seen).toContain(429);
    s.clock.advance(11_000);
    expect((await put(sam, { n: 99 })).status).toBe(200);
  });
});

describe('pushes over plain HTTP are paced', () => {
  it('a long burst is told to wait, then goes on', async () => {
    const { s, sam, part } = await setUp();
    const codes: number[] = [];
    for (let i = 1; i <= 35; i++) codes.push((await sam.push(part, batch(5, i), { firstSeq: i, ref: i })).status);
    expect(codes.filter((c) => c === 200)).toHaveLength(30);
    expect(codes[34]).toBe(429);
    s.clock.advance(6000);
    expect((await sam.push(part, batch(5, 31), { firstSeq: 31 })).status).toBe(200);
  });
});

describe('strangers', () => {
  it('asking for sign-in challenges leaves nothing behind, and one that was used is forgotten once it has ended', async () => {
    const { s, sam } = await setUp();
    const org = s.sqlOf('org', 'org');
    const rows = () => org.one<{ n: number }>('SELECT (SELECT COUNT(*) FROM challenge) + (SELECT COUNT(*) FROM rate_limit) AS n')!.n;
    const ask = (device: string) => s.fetch('/api/v1/session/challenge', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ device }) });
    const before = rows();
    for (const device of [crypto.randomUUID(), sam.id]) for (let i = 0; i < 300; i++) expect((await ask(device)).status).toBe(200);
    expect(rows()).toBe(before);
    s.clock.advance(120_000);
    for (let i = 0; i < 3; i++) expect((await sam.signIn()).status).toBe(200);
    s.clock.advance(120_000);
    expect((await sam.signIn()).status).toBe(200);
    expect(org.one<{ n: number }>('SELECT COUNT(*) AS n FROM challenge')!.n).toBe(1);
  });

  it('a path with a broken %-escape is not found, not an error', async () => {
    const { sam } = await setUp();
    expect((await sam.fetchFn('/j/%ff')).status).toBe(404);
  });
});
