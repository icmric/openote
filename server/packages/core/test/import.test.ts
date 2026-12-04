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
});
