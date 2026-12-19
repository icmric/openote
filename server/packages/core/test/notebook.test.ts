// Step 4a: the Notebook actor's sync core over HTTP (spec 15 §6.1, §6.6, §7; build plan 12 §11).
import { describe, expect, it } from 'vitest';
import { ApiError, decodeFrames, encodeFrame } from '@openote/core';
import { validate } from '@openote/protocol';
import type { TestDevice } from '@openote/testkit';
import { aClass, j, notebooks } from './fixtures.js';
import { vectors } from './vectors.js';

const fromB64 = (s: string) => new Uint8Array(Buffer.from(s, 'base64url'));
const lines = (...ops: string[]) => new TextEncoder().encode(ops.map((o) => `{"op":"${o}"}\n`).join(''));
const idOf = async (d: TestDevice, kind: string) => (await notebooks(d)).find((n) => n.kind === kind)!.id;

describe('frames (spec §6.1, vectors/15/frames.json)', () => {
  for (const c of vectors('frames.json').cases) {
    it(c.name, () => {
      const bytes = fromB64(c.frame);
      if (c.valid === false) {
        let err: unknown;
        try {
          decodeFrames(bytes);
        } catch (e) {
          err = e;
        }
        expect(err).toBeInstanceOf(ApiError);
        expect((err as ApiError).code).toBe(c.error);
        return;
      }
      const frames = decodeFrames(bytes);
      if (c.stream) {
        expect(frames.map((f) => f.header)).toEqual(c.headers);
        return;
      }
      expect(frames).toHaveLength(1);
      expect(frames[0]!.header).toEqual(c.header);
      expect(Buffer.from(frames[0]!.body).toString('base64url')).toBe(c.body ?? '');
      expect(Buffer.from(encodeFrame(c.header, fromB64(c.body ?? ''))).toString('base64url')).toBe(c.frame);
    });
  }
});

describe('push (spec §7.2)', () => {
  it('stores a batch and answers its position; a resend gets the same position', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const first = await j(await sam.push(part, lines('a', 'b'), { firstSeq: 1, lastSeq: 2, ref: 7 }));
    expect(first.body).toEqual({ t: 'ack', ref: 7, pos: 1 });
    expect(validate('live', 'ack', first.body)).toEqual([]);
    expect((await j(await sam.push(part, lines('a', 'b'), { firstSeq: 1, lastSeq: 2, ref: 8 }))).body).toEqual({ t: 'ack', ref: 8, pos: 1 });
    expect((await j(await sam.push(part, lines('c'), { firstSeq: 3 }))).body.pos).toBe(2);
  });

  it('refuses a gap or an overlap with the stored last seq', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    await sam.push(part, lines('a'), { firstSeq: 1 });
    expect((await j(await sam.push(part, lines('x'), { firstSeq: 5 }))).body).toEqual({ t: 'nack', ref: 1, error: 'seq_conflict', lastSeq: 1 });
    expect((await j(await sam.push(part, lines('y'), { firstSeq: 1 }))).body.error).toBe('seq_conflict');
    expect((await j(await sam.push(part, lines('z'), { firstSeq: 2, lastSeq: 1 }))).body.error).toBe('bad_request');
  });

  it("refuses a wrong digest, another device's log, and the reserved encrypted codec", async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    expect((await j(await sam.push(part, lines('a'), { firstSeq: 1, digest: 'A'.repeat(43) }))).body.error).toBe('digest_mismatch');
    expect((await j(await sam.push(part, lines('a'), { firstSeq: 1, log: crypto.randomUUID() }))).body.error).toBe('forbidden');
    expect((await j(await sam.push(part, lines('a'), { firstSeq: 1, codec: 'jsonl+deflate+xchacha20poly1305' }))).body.error).toBe('bad_request');
  });

  it('needs write: a student only reads Class material; the teacher writes it', async () => {
    const { student, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const material = await idOf(sam, 'material');
    expect((await j(await sam.push(material, lines('a'), { firstSeq: 1 }))).body.error).toBe('forbidden');
    expect((await j(await teacher.push(material, lines('a'), { firstSeq: 1 }))).body.pos).toBe(1);
  });

  it('a notebook not in your copy does not exist; no token is unauthorised', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const kim = await student('Kim Ng');
    const kimPart = await idOf(kim, 'part');
    expect((await j(await sam.push(kimPart, lines('a'), { firstSeq: 1 }))).body.error).toBe('not_found');
    expect((await sam.since(kimPart)).error).toBe('not_found');
    const token = sam.token;
    sam.token = null;
    expect((await sam.since(await idOf(kim, 'shared'))).status).toBe(401);
    sam.token = token;
  });

  it('a body over 1 MiB is too large', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const r = await j(await sam.push(part, new Uint8Array(1024 * 1024 + 1), { firstSeq: 1 }));
    expect(r.body.error).toBe('too_large');
  });
});

describe('since and wait (spec §6.6)', () => {
  it('a made-up notebook id is not found and builds no notebook', async () => {
    const { s, teacher } = await aClass();
    const madeUp = crypto.randomUUID();
    expect((await teacher.since(madeUp)).error).toBe('not_found');
    expect(s.started('notebook', madeUp)).toBe(false);
  });

  it('sends welcome, the batches in order, then caughtUp', async () => {
    const { student, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    await sam.push(part, lines('a', 'b'), { firstSeq: 1, lastSeq: 2 });
    await sam.push(part, lines('c'), { firstSeq: 3 });
    const all = await teacher.since(part);
    expect(all.status).toBe(200);
    const [welcome, ...rest] = all.frames;
    expect(validate('live', 'welcome', welcome!.header)).toEqual([]);
    expect(welcome!.header).toMatchObject({ level: 'manage', state: 'active', lastPos: 2, logs: [{ log: sam.id, device: sam.id, lastSeq: 3, retired: false }] });
    expect(rest.map((f) => f.header.t)).toEqual(['batch', 'batch', 'caughtUp']);
    expect(validate('live', 'batch', rest[0]!.header)).toEqual([]);
    expect(rest[0]!.header).toMatchObject({ pos: 1, log: sam.id, device: sam.id, firstSeq: 1, lastSeq: 2, codec: 'jsonl' });
    expect(new TextDecoder().decode(rest[1]!.body)).toBe('{"op":"c"}\n');
    expect(rest[2]!.header).toEqual({ t: 'caughtUp', pos: 2 });
    // From a position: only what came after.
    expect((await teacher.since(part, 1)).frames.slice(1).map((f) => f.header.pos)).toEqual([2, 2]);
    // A limit stops early, and caughtUp says how far it got.
    expect((await teacher.since(part, 0, '&limit=1')).frames.slice(1).map((f) => [f.header.t, f.header.pos])).toEqual([
      ['batch', 1],
      ['caughtUp', 1],
    ]);
  });

  it('another epoch, or a position past the end, starts again from 0 (spec §7.7)', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    await sam.push(part, lines('a'), { firstSeq: 1 });
    expect((await sam.since(part, 1, '&epoch=other')).frames.map((f) => f.header.t)).toEqual(['welcome', 'batch', 'caughtUp']);
    expect((await sam.since(part, 99)).frames.map((f) => f.header.t)).toEqual(['welcome', 'batch', 'caughtUp']);
  });

  it('wait answers at once when there is more, and after the wait when not', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    await sam.push(part, lines('a'), { firstSeq: 1 });
    expect((await j(await sam.nb('GET', `/api/v1/n/${part}/wait?pos=0`))).body).toEqual({ pos: 1 });
    expect((await j(await sam.nb('GET', `/api/v1/n/${part}/wait?pos=1&wait=0`))).body).toEqual({ pos: 1 });
  });

  it('a waiting request is woken by a push', async () => {
    const { student, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const waiting = teacher.nb('GET', `/api/v1/n/${part}/wait?pos=0&wait=20`);
    await new Promise((r) => setTimeout(r, 20));
    await sam.push(part, lines('a'), { firstSeq: 1 });
    expect((await j(await waiting)).body).toEqual({ pos: 1 });
  });
});

describe('device documents (spec §7.5)', () => {
  it('take the next position and come back in since', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const material = await idOf(sam, 'material');
    // A reader writes its own document too, so its format gate counts.
    const put = await j(await sam.nb('PUT', `/api/v1/n/${material}/device`, { doc: { formats: [3] } }));
    expect(put.body).toEqual({ t: 'ack', ref: 0, pos: 1 });
    const got = await sam.since(material);
    expect(got.frames[0]!.header.devices).toEqual([{ device: sam.id, pos: 1 }]);
    expect(got.frames[1]!.header).toEqual({ t: 'device', device: sam.id, doc: { formats: [3] }, pos: 1 });
    expect((await j(await sam.nb('PUT', `/api/v1/n/${material}/device`, { doc: { x: 'y'.repeat(70_000) } }))).body.error).toBe('too_large');
    expect((await j(await sam.nb('PUT', `/api/v1/n/${material}/device`, { doc: [1] }))).body.error).toBe('bad_request');
  });
});

describe('who a notebook names (04 §4)', () => {
  it('a student sees the teacher and themselves; others in Shared once they write there', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const kim = await student('Kim Ng');
    const shared = await idOf(sam, 'shared');
    const names = async () => ((await sam.since(shared)).frames[0]!.header.people as { name: string }[]).map((p) => p.name).sort();
    expect(await names()).toEqual(['Ms Patel', 'Sam Lee']);
    await kim.push(shared, lines('a'), { firstSeq: 1 });
    expect(await names()).toEqual(['Kim Ng', 'Ms Patel', 'Sam Lee']);
  });
});

describe('ending sessions reaches notebooks (02 §4.2)', () => {
  it('an old token stops working on a notebook once sessions are ended', async () => {
    const { student, admin, s } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    expect((await sam.since(part)).status).toBe(200);
    s.clock.advance(1);
    expect((await admin.req('POST', '/api/v1/org/sessions/end-all', { confirm: 'Riverside High School' })).status).toBe(200);
    expect((await sam.since(part)).status).toBe(401);
    s.clock.advance(1);
    await sam.signIn();
    expect((await sam.since(part)).status).toBe(200);
  });
});

describe('the notebook copy holds names and roles', () => {
  it('keeps each person’s name and role for the welcome', async () => {
    const { student, s, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const rows = s.sqlOf('notebook', part).all<{ person_id: string; name: string; role: string }>('SELECT person_id, name, role FROM access ORDER BY name');
    expect(rows.map((r) => [r.name, r.role])).toEqual([
      ['Ms Patel', 'lead'],
      ['Sam Lee', 'member'],
    ]);
    expect(rows.find((r) => r.name === 'Ms Patel')!.person_id).toBe(teacher.person!.id);
  });
});
