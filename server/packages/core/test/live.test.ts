// Step 5: live connections (spec 15 §6, §10; build plan 12 §12).
import { describe, expect, it } from 'vitest';
import { validate } from '@openote/protocol';
import type { LiveClient, TestDevice } from '@openote/testkit';
import { aClass, notebooks } from './fixtures.js';

const P1 = '0198f3c2-0000-7000-8000-0000000000a1';
const P9 = '0198f3c2-0000-7000-8000-0000000000a9';
const lines = (...ops: string[]) => new TextEncoder().encode(ops.map((o) => `{"op":"${o}"}\n`).join(''));
const idOf = async (d: TestDevice, kind: string) => (await notebooks(d)).find((n) => n.kind === kind)!.id;

async function digest(body: Uint8Array): Promise<string> {
  return Buffer.from(await crypto.subtle.digest('SHA-256', body)).toString('base64url');
}
async function push(c: LiveClient, d: TestDevice, body: Uint8Array, firstSeq: number, ref = firstSeq, lastSeq = firstSeq) {
  c.frame({ t: 'push', ref, log: d.id, firstSeq, lastSeq, size: body.length, codec: 'jsonl', digest: await digest(body), refs: [], keyId: null, nonce: null, import: false }, body);
}
async function joined(d: TestDevice, nb: string, have = 0, live = false) {
  const c = await d.live(nb);
  c.json({ t: 'hello', have, epoch: null, live });
  const got = await c.until('caughtUp');
  return { c, got };
}

describe('opening (spec §6.2)', () => {
  it('welcome, catch-up, caughtUp; every message matches the schema', async () => {
    const { student, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    await sam.push(part, lines('a'), { firstSeq: 1 });
    await sam.nb('PUT', `/api/v1/n/${part}/device`, { doc: { formats: [3] } });
    const { got } = await joined(teacher, part);
    expect(got.map((m) => m.t)).toEqual(['welcome', 'batch', 'device', 'caughtUp']);
    expect(validate('live', 'welcome', got[0])).toEqual([]);
    const { body, ...batch } = got[1]!;
    expect(validate('live', 'batch', batch)).toEqual([]);
    expect(new TextDecoder().decode(body)).toBe('{"op":"a"}\n');
    expect(validate('live', 'device', got[2])).toEqual([]);
    expect(got[3]).toEqual({ t: 'caughtUp', pos: 2 });
  });

  it('refuses a bad token (4401), no access (4404), a foreign origin (4403)', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const kim = await student('Kim Ng');
    const kimPart = await idOf(kim, 'part');
    expect(await (await sam.live(kimPart, { token: 'v1.nope.nope' })).closedWith()).toMatchObject({ code: 4401 });
    expect(await (await sam.live(kimPart)).closedWith()).toMatchObject({ code: 4404 });
    expect(await (await kim.live(kimPart, { origin: 'https://evil.example' })).closedWith()).toMatchObject({ code: 4403 });
  });

  it('ends a connection that sends more than any message can be, and takes the largest that can', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const { c } = await joined(sam, part);
    const most = new TextEncoder().encode('{"op":"' + 'x'.repeat(1024 * 1024 - 10) + '"}\n');
    await push(c, sam, most, 1);
    expect((await c.until('ack')).at(-1)).toMatchObject({ ref: 1 });
    c.json({ t: 'here', page: 'x'.repeat(5_000_000) });
    expect(await c.closedWith()).toMatchObject({ code: 1009 });
    const { c: d } = await joined(sam, part, 1);
    await push(d, sam, new Uint8Array(1_100_000).fill(97), 2);
    expect(await d.closedWith()).toMatchObject({ code: 1009 });
  });

  it('keeps a device to a few live connections: a new one closes the oldest', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const all: LiveClient[] = [];
    for (let i = 0; i < 7; i++) {
      const c = await sam.live(part);
      c.json({ t: 'hello', have: 0, epoch: null, live: false });
      await c.until('caughtUp');
      all.push(c);
    }
    await new Promise((r) => setTimeout(r, 50));
    expect(all.filter((c) => c.closed === null)).toHaveLength(4);
    expect(all.slice(-4).every((c) => c.closed === null)).toBe(true);
  });

  it('counts per notebook: one device with every notebook open keeps them all', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const mine = await notebooks(sam);
    const open: LiveClient[] = [];
    // Two rounds, as a reconnecting app does: no notebook's connection may close another's.
    for (let round = 0; round < 2; round++) for (const n of mine) open.push((await joined(sam, n.id)).c);
    await new Promise((r) => setTimeout(r, 50));
    const perNotebook = mine.length;
    expect(open.slice(-perNotebook).every((c) => c.closed === null)).toBe(true);
  });

  it('refuses a plain batch that is not lines of JSON, and takes the next good one', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const j = async (r: Response) => ((await r.json()) as { t: string; error?: string });
    const enc = (t: string) => new TextEncoder().encode(t);
    for (const junk of ['not json\n', '{"op":"a"}\n{oops\n', '\n', '{"op":"a"']) expect(await j(await sam.push(part, enc(junk), { firstSeq: 1 }))).toMatchObject({ error: 'bad_request' });
    expect(await j(await sam.push(part, new Uint8Array([0xff, 0xfe, 0x0a]), { firstSeq: 1 }))).toMatchObject({ error: 'bad_request' });
    expect((await j(await sam.push(part, lines('a'), { firstSeq: 1 }))).t).toBe('ack');
  });

  it('answers a notebook that exists and one that does not the same way when no token is sent', async () => {
    const { s, student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const fake = '0198f3c2-0000-7000-8000-00000000dead';
    const ask = async (id: string, path: string) => {
      const r = await s.fetch(`/api/v1/n/${id}${path}`);
      return { status: r.status, body: await r.text() };
    };
    for (const path of ['/since?pos=0', '/files/a.bin', '/seg/1']) expect(await ask(part, path)).toEqual(await ask(fake, path));
    expect((await ask(part, '/since?pos=0')).status).toBe(401);
  });

  it('answers ping, ignores unknown types, refuses a push before hello', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const c = await sam.live(part);
    c.json({ t: 'nonsense' });
    c.json({ t: 'ping' });
    expect(await c.next()).toEqual({ t: 'pong' });
    await push(c, sam, lines('a'), 1);
    expect(await c.next()).toEqual({ t: 'error', error: 'bad_request' });
  });
});

describe('pushing live (spec §7.2, §7.3)', () => {
  it('two devices see each other’s batches; a resend relays nothing; HTTP pushes reach sockets too', async () => {
    const { student, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const s = (await joined(sam, part)).c;
    const t = (await joined(teacher, part)).c;
    await push(s, sam, lines('a'), 1, 9);
    expect(await s.next()).toEqual({ t: 'ack', ref: 9, pos: 1 });
    const seen = await t.next();
    expect(seen).toMatchObject({ t: 'batch', pos: 1, device: sam.id, firstSeq: 1 });
    await push(s, sam, lines('a'), 1, 10);
    expect(await s.next()).toEqual({ t: 'ack', ref: 10, pos: 1 });
    expect(await t.quiet()).toBe(true);
    // Over HTTP, from the teacher's other route: still relayed to the student's socket.
    await teacher.nb('PUT', `/api/v1/n/${part}/device`, { doc: { v: 1 } });
    expect(await s.next()).toMatchObject({ t: 'device', device: teacher.id, doc: { v: 1 }, pos: 2 });
  });

  it('a conflict is a nack with the stored last seq', async () => {
    const { student } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const { c } = await joined(sam, part);
    await push(c, sam, lines('a'), 4);
    const m = await c.next();
    expect(m).toEqual({ t: 'nack', ref: 4, error: 'seq_conflict', lastSeq: 0 });
    expect(validate('live', 'nack', m)).toEqual([]);
  });

  it('pace: more than 5 pushes in 2 seconds is rate_limited, without closing', async () => {
    const { student, s: server } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const { c } = await joined(sam, part);
    for (let i = 1; i <= 6; i++) await push(c, sam, lines(`x${i}`), i);
    const answers = [];
    for (let i = 0; i < 6; i++) answers.push(await c.next());
    expect(answers.slice(0, 5).every((m) => m.t === 'ack')).toBe(true);
    expect(answers[5]).toMatchObject({ t: 'nack', error: 'rate_limited', retryAfter: 2 });
    server.clock.advance(2000);
    await push(c, sam, lines('x6'), 6);
    expect(await c.next()).toMatchObject({ t: 'ack', pos: 6 });
  });

  it('device.put live is acked and relayed', async () => {
    const { student, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const s = (await joined(sam, part)).c;
    const t = (await joined(teacher, part)).c;
    s.json({ t: 'device.put', ref: 3, doc: { formats: [3] } });
    expect(await s.next()).toEqual({ t: 'ack', ref: 3, pos: 1 });
    expect(await t.next()).toEqual({ t: 'device', device: sam.id, doc: { formats: [3] }, pos: 1 });
  });

  it('a socket keeps working after the actor sleeps and wakes', async () => {
    const { student, teacher, s: server } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const s = (await joined(sam, part)).c;
    const t = (await joined(teacher, part)).c;
    server.sleep('notebook', part);
    await push(s, sam, lines('a'), 1);
    expect(await s.next()).toMatchObject({ t: 'ack', pos: 1 });
    expect(await t.next()).toMatchObject({ t: 'batch', pos: 1 });
  });
});

describe('access changes reach sockets (build plan 12 §12)', () => {
  it('a revoked device is closed at once with access none', async () => {
    const { student, admin } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const { c } = await joined(sam, part);
    expect((await admin.req('DELETE', `/api/v1/org/people/${sam.person!.id}/devices/${sam.id}`, {})).status).toBe(200);
    expect(await c.next()).toEqual({ t: 'access', level: 'none' });
    expect((await c.closedWith()).code).toBe(4403);
  });

  it('sign everyone out closes sockets with bye revoked', async () => {
    const { student, admin, s: server } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const { c } = await joined(sam, part);
    server.clock.advance(1);
    expect((await admin.req('POST', '/api/v1/org/sessions/end-all', { confirm: 'Riverside High School' })).status).toBe(200);
    expect(await c.next()).toEqual({ t: 'bye', reason: 'revoked' });
    expect((await c.closedWith()).code).toBe(4401);
  });

  it('archiving the space tells sockets the new level', async () => {
    const { student, teacher, space, s: server } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const { c } = await joined(sam, part);
    server.clock.advance(1);
    expect((await teacher.req('POST', `/api/v1/spaces/${space.id}/archive`, { confirm: space.name })).status).toBe(200);
    expect(await c.next()).toEqual({ t: 'access', level: 'read' });
  });
});

describe('presence (spec §10)', () => {
  it('goes to those allowed to see it, and gone follows a close', async () => {
    const { student, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const kim = await student('Kim Ng');
    const shared = await idOf(sam, 'shared');
    const s = (await joined(sam, shared, 0, true)).c;
    const k = (await joined(kim, shared, 0, true)).c;
    const t = (await joined(teacher, shared, 0, true)).c;
    const here = { t: 'here', page: P1, box: null, x: 0.5, y: 0.25, sharing: true };
    s.json(here);
    const atTeacher = await t.next();
    expect(atTeacher).toEqual({ ...here, device: sam.id, name: 'Sam Lee' });
    expect(validate('live', 'hereDown', atTeacher)).toEqual([]);
    // Kim has not written in Shared, nor has Sam: classmates do not see each other (04 §4).
    expect(await k.quiet()).toBe(true);
    s.close();
    expect(await t.next()).toEqual({ t: 'gone', device: sam.id });
  });

  it('gone after 30 seconds of silence', async () => {
    const { student, teacher, s: server } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const s = (await joined(sam, part, 0, true)).c;
    const t = (await joined(teacher, part, 0, true)).c;
    s.json({ t: 'here', page: P1, box: null, x: 0.1, y: 0.1, sharing: true });
    await t.next();
    server.clock.advance(15_000);
    await server.runAlarms();
    expect(await t.quiet()).toBe(true);
    server.clock.advance(15_000);
    await server.runAlarms();
    expect(await t.next()).toEqual({ t: 'gone', device: sam.id });
  });

  it('a caret in a box and a pointer on the page are passed on in page units', async () => {
    const { student, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const s = (await joined(sam, part, 0, true)).c;
    const t = (await joined(teacher, part, 0, true)).c;
    const caret = { t: 'here', page: P1, box: P9, x: 0.2, y: 0.3, sharing: true, bx: 41.5, by: 22, h: 19 };
    s.json(caret);
    const got = await t.next();
    expect(got).toEqual({ ...caret, device: sam.id, name: 'Sam Lee' });
    expect(validate('live', 'hereDown', got)).toEqual([]);
    // A pointer with no box gives its place on the page.
    s.json({ t: 'here', page: P1, box: null, x: 0.2, y: 0.3, sharing: true, px: 300, py: 120 });
    expect(await t.next()).toEqual({ t: 'here', page: P1, box: null, x: 0.2, y: 0.3, sharing: true, px: 300, py: 120, device: sam.id, name: 'Sam Lee' });
  });

  it('someone joining sees who is already here', async () => {
    const { student, teacher } = await aClass();
    const sam = await student('Sam Lee');
    const part = await idOf(sam, 'part');
    const t = (await joined(teacher, part, 0, true)).c;
    t.json({ t: 'here', page: P9, box: null, x: 0, y: 0, sharing: true });
    await new Promise((r) => setTimeout(r, 20));
    const s = await sam.live(part);
    s.json({ t: 'hello', have: 0, epoch: null, live: true });
    await s.until('caughtUp');
    expect(await s.next()).toMatchObject({ t: 'here', page: P9, device: teacher.id });
  });
});
