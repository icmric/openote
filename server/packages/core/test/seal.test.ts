// Step 4b: sealing into segment files (spec 15 §8; build plan 12 §13).
import { afterEach, beforeEach, describe, expect, it } from 'vitest';
import { SEAL, sealOnce, type NotebookActor } from '@openote/core';
import type { TestDevice, TestServer } from '@openote/testkit';
import { aClass, j, notebooks } from './fixtures.js';

const saved = { ...SEAL };
beforeEach(() => Object.assign(SEAL, { above: 1000, keepNewest: 200, maxSegment: 600, least: 1, delay: 1000 }));
afterEach(() => Object.assign(SEAL, saved));

const idOf = async (d: TestDevice, kind: string) => (await notebooks(d)).find((n) => n.kind === kind)!.id;
const body = (tag: string, n: number) => new TextEncoder().encode(`{"t":"${tag}","x":"${'y'.repeat(n)}"}\n`);
const text = (b: Uint8Array) => new TextDecoder().decode(b);
const rows = (s: TestServer, nb: string) => s.sqlOf('notebook', nb).all<{ pos: number; segment_id: string | null; has: number }>('SELECT pos, segment_id, bytes IS NOT NULL AS has FROM batch ORDER BY pos');

async function filled(count = 10, size = 100) {
  const c = await aClass();
  const sam = await c.student('Sam Lee');
  const part = await idOf(sam, 'part');
  for (let i = 1; i <= count; i++) expect((await j(await sam.push(part, body(`b${i}`, size), { firstSeq: i }))).body.pos).toBe(i);
  return { ...c, sam, part, actor: () => c.s.actorOf('notebook', part) as NotebookActor };
}

describe('sealing (spec §8)', () => {
  it('seals old batches after a push, keeps the newest of the log, and reads back the same', async () => {
    SEAL.above = 300;
    const { s, sam, part, teacher } = await filled();
    const before = await teacher.readAll(part);
    s.clock.advance(SEAL.delay);
    await s.runAlarms();
    const r = rows(s, part);
    const sealed = r.filter((x) => x.segment_id !== null);
    expect(sealed.length).toBeGreaterThan(0);
    expect(sealed.every((x) => x.has === 0)).toBe(true);
    // The newest 200 bytes of Sam's log (the last two batches of about 110 bytes) are never sealed.
    expect(r.slice(-2).every((x) => x.segment_id === null)).toBe(true);
    // Segments are at most 600 bytes of batches: more than one was made.
    expect(new Set(sealed.map((x) => x.segment_id)).size).toBeGreaterThan(1);
    const after = await teacher.readAll(part);
    expect(after.batches.map((b) => [b.pos, b.firstSeq, text(b.body)])).toEqual(before.batches.map((b) => [b.pos, b.firstSeq, text(b.body)]));
    expect((await sam.readAll(part)).batches).toHaveLength(10);
  });

  it('a since from inside a segment gets the whole segment, then the rest', async () => {
    const { s, part, teacher } = await filled();
    s.clock.advance(SEAL.delay);
    await s.runAlarms();
    const got = await teacher.since(part, 2);
    const kinds = got.frames.slice(1).map((f) => f.header.t);
    expect(kinds[0]).toBe('segment');
    expect(got.frames[1]!.header).toMatchObject({ firstPos: 1 });
    expect(kinds.at(-1)).toBe('caughtUp');
    expect(got.frames.at(-1)!.header.pos).toBe(10);
  });

  it('a segment is served immutable, and unknown ids are not found', async () => {
    const { s, part, teacher } = await filled();
    s.clock.advance(SEAL.delay);
    await s.runAlarms();
    const seg = (await teacher.since(part)).frames[1]!.header as { url: string; bytes: number };
    const res = await teacher.nb('GET', seg.url);
    expect(res.status).toBe(200);
    expect(res.headers.get('Cache-Control')).toBe('private, max-age=31536000, immutable');
    expect(Number(res.headers.get('Content-Length'))).toBe(seg.bytes);
    expect((await teacher.nb('GET', `/api/v1/n/${part}/seg/${'0'.repeat(64)}`)).status).toBe(404);
  });

  it('stopping before the file, or after it, loses nothing and the next run finishes', async () => {
    const { s, part, teacher, actor } = await filled();
    const before = (await teacher.readAll(part)).batches.map((b) => text(b.body));
    expect(await sealOnce(actor(), 'beforeFile')).toBe(false);
    expect(s.blobs.items.size).toBe(0);
    expect(await sealOnce(actor(), 'afterFile')).toBe(false);
    expect(s.blobs.items.size).toBe(1);
    expect(rows(s, part).every((r) => r.segment_id === null && r.has === 1)).toBe(true);
    expect((await teacher.readAll(part)).batches.map((b) => text(b.body))).toEqual(before);
    // The same rows make the same file: finishing reuses it.
    expect(await sealOnce(actor())).toBe(true);
    expect(s.blobs.items.size).toBe(1);
    expect((await teacher.readAll(part)).batches.map((b) => text(b.body))).toEqual(before);
  });

  it('a file store that cannot be reached leaves everything as it was and tries again later', async () => {
    const { s, part, teacher } = await filled();
    s.blobs.failNext = 'put';
    s.clock.advance(SEAL.delay);
    await s.runAlarms();
    expect(rows(s, part).every((r) => r.segment_id === null)).toBe(true);
    expect(s.log.events.some((e) => e.name === 'notebook.seal-failed')).toBe(true);
    s.clock.advance(SEAL.retry);
    await s.runAlarms();
    expect(rows(s, part).some((r) => r.segment_id !== null)).toBe(true);
    expect((await teacher.readAll(part)).batches).toHaveLength(10);
  });

  it('an unreachable store while serving a segment is busy, not a gap', async () => {
    const { s, part, teacher } = await filled();
    s.clock.advance(SEAL.delay);
    await s.runAlarms();
    const seg = (await teacher.since(part)).frames[1]!.header as { url: string };
    s.blobs.failNext = 'get';
    const res = await teacher.nb('GET', seg.url);
    expect(res.status).toBe(503);
  });

  it('live catch-up sends the segment message', async () => {
    const { s, part, teacher } = await filled();
    s.clock.advance(SEAL.delay);
    await s.runAlarms();
    const c = await teacher.live(part);
    c.json({ t: 'hello', have: 0, epoch: null, live: false });
    const got = await c.until('caughtUp');
    expect(got[1]).toMatchObject({ t: 'segment', firstPos: 1 });
    expect(got.at(-1)).toEqual({ t: 'caughtUp', pos: 10 });
  });
});

describe('a notebook with many writers', () => {
  it('goes on being sealed after someone who wrote a little, long ago', async () => {
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    const shared = await idOf(c.teacher, 'shared');
    for (let i = 1; i <= 6; i++) await sam.push(shared, body(`a${i}`, 100), { firstSeq: i });
    await c.teacher.push(shared, body('once', 10), { firstSeq: 1 }); // pos 7: the newest of the teacher's log for good
    for (let i = 7; i <= 40; i++) {
      c.s.clock.advance(500);
      await sam.push(shared, body(`a${i}`, 100), { firstSeq: i });
    }
    const before = (await c.teacher.readAll(shared)).batches.map((b) => text(b.body));
    const actor = c.s.actorOf('notebook', shared) as NotebookActor;
    while (await sealOnce(actor));
    const left = rows(c.s, shared).filter((r) => r.segment_id === null).map((r) => r.pos);
    expect(left).toEqual([7, 40, 41]);
    expect((await c.teacher.readAll(shared)).batches.map((b) => text(b.body))).toEqual(before);
    expect((await sam.readAll(shared)).batches).toHaveLength(41);
  });

  it('makes no small files', async () => {
    const { actor } = await filled();
    SEAL.least = 2000;
    expect(await sealOnce(actor())).toBe(false);
  });

  it('a device document stored in the middle of a long sealed stretch still arrives', async () => {
    SEAL.maxSegment = 1_000_000;
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    const part = await idOf(sam, 'part');
    const push = async (from: number, to: number) => {
      for (let i = from; i <= to; i++) {
        c.s.clock.advance(500);
        expect((await sam.push(part, body(`b${i}`, 10), { firstSeq: i })).status).toBe(200);
      }
    };
    await push(1, 600);
    expect((await sam.nb('PUT', `/api/v1/n/${part}/device`, { doc: { label: 'Sam' } })).status).toBe(200);
    await push(601, 700);
    await sealOnce(c.s.actorOf('notebook', part) as NotebookActor);
    const kinds: string[] = [];
    let have = 0;
    for (let last = 1; have < last; ) {
      const r = await c.teacher.since(part, have);
      kinds.push(...r.frames.map((f) => String(f.header.t)));
      last = Number(r.frames[0]!.header.lastPos);
      have = Number(r.frames.at(-1)!.header.pos);
    }
    expect(kinds).toContain('segment');
    expect(kinds).toContain('device');
  });
});

describe('1,000 random interleavings never lose or reorder a batch (build plan 12 §1, step 4)', () => {
  it('pushes, resends and seals from three devices', async () => {
    const c = await aClass();
    const devices = [c.teacher, await c.student('Sam Lee'), await c.student('Kim Ng')];
    const shared = await idOf(c.teacher, 'shared');
    const seq = new Map<string, number>();
    const last = new Map<string, { body: Uint8Array; seq: number; pos: number }>();
    const expected: { pos: number; device: string; seq: number; text: string }[] = [];
    // mulberry32: small, repeatable, and its low bits are not periodic like a plain LCG's.
    let seed = 7;
    const rand = (n: number) => {
      seed = (seed + 0x6d2b79f5) | 0;
      let t = Math.imul(seed ^ (seed >>> 15), 1 | seed);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) % n;
    };
    for (let op = 0; op < 1000; op++) {
      c.s.clock.advance(500); // a device sends at a human pace; plain HTTP is paced
      const d = devices[rand(3)]!;
      const kind = rand(10);
      if (kind < 7) {
        const n = (seq.get(d.id) ?? 0) + 1;
        const b = body(`${d.id.slice(0, 4)}-${n}`, rand(300));
        const r = await j(await d.push(shared, b, { firstSeq: n }));
        expect(r.body.t).toBe('ack');
        seq.set(d.id, n);
        last.set(d.id, { body: b, seq: n, pos: r.body.pos });
        expected.push({ pos: r.body.pos, device: d.id, seq: n, text: text(b) });
      } else if (kind < 9) {
        const l = last.get(d.id);
        if (!l) continue;
        const r = await j(await d.push(shared, l.body, { firstSeq: l.seq }));
        expect(r.body).toMatchObject({ t: 'ack', pos: l.pos });
      } else {
        c.s.clock.advance(SEAL.delay);
        await c.s.runAlarms();
      }
      if (op % 250 === 249) {
        const got = await devices[rand(3)]!.readAll(shared);
        expect(got.batches.map((b) => [b.pos, b.device, b.firstSeq, text(b.body)])).toEqual(expected.map((e) => [e.pos, e.device, e.seq, e.text]));
      }
    }
    expect(rows(c.s, shared).some((r) => r.segment_id !== null)).toBe(true);
    const got = await c.teacher.readAll(shared);
    expect(got.batches.map((b) => [b.pos, b.device, b.firstSeq, text(b.body)])).toEqual(expected.map((e) => [e.pos, e.device, e.seq, e.text]));
  });
});
