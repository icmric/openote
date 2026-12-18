// Step 4e: bringing an existing notebook onto the server (spec 15 §11; build plan 12 §13).
import { describe, expect, it } from 'vitest';
import { aClass, j } from './fixtures.js';

const line = (s: string) => new TextEncoder().encode(`{"op":"${s}"}\n`);
const DEV = '0198f3c2-0000-7000-8000-00000000d001';

async function setUp() {
  const c = await aClass();
  const id = crypto.randomUUID();
  c.s.clock.advance(1);
  expect((await c.teacher.req('POST', '/api/v1/notebooks', { id, title: 'My notes', kind: 'personal' })).status).toBe(201);
  const sam = await c.student('Sam Lee');
  c.s.clock.advance(1);
  expect((await c.teacher.req('PUT', `/api/v1/notebooks/${id}/grants`, { grants: [{ subject: `person:${c.teacher.person!.id}`, level: 'manage' }, { subject: `person:${sam.person!.id}`, level: 'read' }] })).status).toBe(200);
  return { ...c, id, sam };
}

describe('import (spec §11)', () => {
  it('opens on an empty personal notebook, takes any log with holes, and closes with a new epoch', async () => {
    const { s, teacher, sam, id } = await setUp();
    const before = (await teacher.since(id)).frames[0]!.header.epoch;
    s.clock.advance(1);
    expect((await j(await teacher.req('POST', `/api/v1/n/${id}/import`, {}))).body).toEqual({ importing: true });
    // Others wait while it is open.
    expect((await sam.since(id)).status).toBe(503);
    expect((await j(await teacher.push(id, line('a'), { log: DEV, firstSeq: 5, lastSeq: 7, import: true }))).body).toMatchObject({ t: 'ack', pos: 1 });
    expect((await j(await teacher.push(id, line('b'), { log: `${DEV} (1)`, firstSeq: 1, import: true }))).body).toMatchObject({ t: 'ack', pos: 2 });
    // Holes are fine; going back is not.
    expect((await j(await teacher.push(id, line('c'), { log: DEV, firstSeq: 12, import: true }))).body).toMatchObject({ t: 'ack', pos: 3 });
    expect((await j(await teacher.push(id, line('d'), { log: DEV, firstSeq: 9, import: true }))).body).toMatchObject({ error: 'seq_conflict', lastSeq: 12 });
    // The importing device may also write to its own log meanwhile.
    expect((await j(await teacher.push(id, line('e'), { log: teacher.id, firstSeq: 1 }))).body.t).toBe('ack');
    s.clock.advance(1);
    const done = await j(await teacher.req('POST', `/api/v1/n/${id}/import/done`, {}));
    expect(done.body.lastPos).toBe(4);
    expect(done.body.epoch).not.toBe(before);
    // Everyone starts again from 0 under the new epoch, and sees the imported logs.
    const got = await sam.since(id, 4, `&epoch=${before}`);
    expect(got.frames[0]!.header.epoch).toBe(done.body.epoch);
    expect(got.frames.slice(1).filter((f) => f.header.t === 'batch').map((f) => [f.header.log, f.header.device, f.header.firstSeq])).toEqual([
      [DEV, DEV, 5],
      [`${DEV} (1)`, DEV, 1],
      [DEV, DEV, 12],
      [teacher.id, teacher.id, 1],
    ]);
    // The welcome says which logs were imported, so a client knows whose holes are permanent (§7.6).
    const logs = got.frames[0]!.header.logs as { log: string; imported?: boolean }[];
    expect(Object.fromEntries(logs.map((l) => [l.log, l.imported ?? false]))).toEqual({ [DEV]: true, [`${DEV} (1)`]: true, [teacher.id]: false });
  });

  it('import pushes need an open import, by the device that opened it', async () => {
    const { teacher, id } = await setUp();
    expect((await j(await teacher.push(id, line('a'), { log: DEV, firstSeq: 1, import: true }))).body.error).toBe('forbidden');
  });

  it('only an empty personal notebook, only with manage, and signed', async () => {
    const { s, teacher, sam, id } = await setUp();
    s.clock.advance(1);
    expect((await j(await sam.req('POST', `/api/v1/n/${id}/import`, {}))).body.error).toBe('forbidden');
    expect((await j(await teacher.req('POST', `/api/v1/n/${id}/import`, {}, { sign: false }))).body.error).toBe('bad_signature');
    await teacher.push(id, line('x'), { firstSeq: 1 });
    s.clock.advance(1);
    expect((await j(await teacher.req('POST', `/api/v1/n/${id}/import`, {}))).body.error).toBe('forbidden');
  });

  it('a live socket is told to wait while an import is open', async () => {
    const { s, teacher, sam, id } = await setUp();
    s.clock.advance(1);
    await teacher.req('POST', `/api/v1/n/${id}/import`, {});
    const c = await sam.live(id);
    expect(await c.next()).toEqual({ t: 'bye', reason: 'busy', retryAfter: 60 });
  });
  it("a device whose log came in by import carries it on from its next seq: its own person's devices only, never a gap", async () => {
    const { s, teacher, sam, id } = await setUp();
    // The teacher's other device: its log is in the cloud folder the teacher moves from.
    const add = await j(await teacher.req('POST', '/api/v1/me/devices', {}));
    const laptop = await s.device(DEV);
    expect((await j(await laptop.join(add.body.code, 'x'))).body.state).toBe('approved');
    expect((await laptop.signIn()).status).toBe(200);
    s.clock.advance(1);
    await teacher.req('POST', `/api/v1/n/${id}/import`, {});
    await teacher.push(id, line('a'), { log: DEV, firstSeq: 1, lastSeq: 3, import: true });
    await teacher.push(id, line('b'), { log: DEV, firstSeq: 4, lastSeq: 4, import: true });
    await teacher.push(id, line('c'), { log: `${DEV} (1)`, firstSeq: 1, import: true });
    // Others wait while the import is open.
    expect((await j(await laptop.push(id, line('x'), { firstSeq: 5 }))).body.error).toBe('busy');
    s.clock.advance(1);
    await teacher.req('POST', `/api/v1/n/${id}/import/done`, {});
    // The welcome tells that device, and only it, that the log is its to carry on.
    const logsFor = async (d: typeof teacher) => (await d.since(id)).frames[0]!.header.logs as { log: string; carryOn?: boolean }[];
    expect((await logsFor(laptop)).filter((l) => l.carryOn).map((l) => l.log)).toEqual([DEV]);
    expect((await logsFor(teacher)).some((l) => l.carryOn)).toBe(false);
    // From the next seq only.
    expect((await j(await laptop.push(id, line('x'), { firstSeq: 4 }))).body).toMatchObject({ error: 'seq_conflict', lastSeq: 4 });
    expect((await j(await laptop.push(id, line('x'), { firstSeq: 6 }))).body).toMatchObject({ error: 'seq_conflict', lastSeq: 4 });
    expect((await j(await laptop.push(id, line('x'), { firstSeq: 5 }))).body.t).toBe('ack');
    expect((await j(await laptop.push(id, line('y'), { firstSeq: 6, lastSeq: 7 }))).body.t).toBe('ack');
    // A conflict copy stays closed, and nobody else writes it.
    expect((await j(await laptop.push(id, line('z'), { log: `${DEV} (1)`, firstSeq: 2 }))).body.error).toBe('forbidden');
    expect((await j(await sam.push(id, line('z'), { log: DEV, firstSeq: 8 }))).body.error).toBe('forbidden');
    // Everyone reads one log, in order.
    const got = await sam.since(id);
    expect(got.frames.filter((f) => f.header.t === 'batch' && f.header.log === DEV).map((f) => [f.header.firstSeq, f.header.lastSeq])).toEqual([[1, 3], [4, 4], [5, 5], [6, 7]]);
  });

  it('an imported log with a gap, or imported by someone else, stays closed to the device it names', async () => {
    const { s, teacher, id } = await setUp();
    const add = await j(await teacher.req('POST', '/api/v1/me/devices', {}));
    const laptop = await s.device(DEV);
    await laptop.join(add.body.code, 'x');
    await laptop.signIn();
    s.clock.advance(1);
    await teacher.req('POST', `/api/v1/n/${id}/import`, {});
    await teacher.push(id, line('a'), { log: DEV, firstSeq: 1, lastSeq: 2, import: true });
    await teacher.push(id, line('b'), { log: DEV, firstSeq: 5, import: true });
    s.clock.advance(1);
    await teacher.req('POST', `/api/v1/n/${id}/import/done`, {});
    const logs = (await laptop.since(id)).frames[0]!.header.logs as { log: string; carryOn?: boolean }[];
    expect(logs.some((l) => l.carryOn)).toBe(false);
    expect((await j(await laptop.push(id, line('x'), { firstSeq: 6 }))).body.error).toBe('forbidden');

    // Another person's device, whose id a log was imported under.
    const c2 = await setUp();
    const other = await c2.student('Kim Ng');
    c2.s.clock.advance(1);
    await c2.teacher.req('PUT', `/api/v1/notebooks/${c2.id}/grants`, { grants: [{ subject: `person:${c2.teacher.person!.id}`, level: 'manage' }, { subject: `person:${other.person!.id}`, level: 'write' }] });
    await c2.teacher.req('POST', `/api/v1/n/${c2.id}/import`, {});
    await c2.teacher.push(c2.id, line('a'), { log: other.id, firstSeq: 1, import: true });
    c2.s.clock.advance(1);
    await c2.teacher.req('POST', `/api/v1/n/${c2.id}/import/done`, {});
    expect((await j(await other.push(c2.id, line('x'), { firstSeq: 2 }))).body.error).toBe('forbidden');
  });
});
