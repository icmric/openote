// Who is told that someone is waiting to be let in, and what it costs to look. An open app looks every few minutes all
// day, so looking writes nothing, and a device with nothing to answer does not look at all.
import { describe, expect, it } from 'vitest';
import type { OrgActor } from '@openote/core';
import { aClass, j } from './fixtures.js';
import { TestServer, type TestDevice } from '@openote/testkit';

const answers = async (d: TestDevice) => (await j(await d.signIn())).body.person.answers as boolean;
const mark = async (d: TestDevice) => {
  const r = await j(await d.req('GET', '/api/v1/org/waiting', undefined, { sign: false }));
  expect(r.status).toBe(200);
  return r.body.mark as string;
};

describe('who looks for people waiting', () => {
  it('an admin and a team lead do, a student does not', async () => {
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    expect(await answers(c.admin)).toBe(true);
    expect(await answers(c.teacher)).toBe(true);
    expect(await answers(sam)).toBe(false);
  });

  it('a member looks once they share a notebook that asks first, and is told of its requests only', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp('Eric', "Eric's notebooks", 'personal');
    const link = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
    const kim = await s.device();
    const asked = await j(await kim.join(link.body.short, 'Kim'));
    if (asked.body.state === 'pending') await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'personal.othersMayAdd': true })).status).toBe(200);
    expect(await answers(kim)).toBe(false);
    const nb = '0e0f7b66-3a51-4b0c-9a53-5a8b6f1f2a77';
    expect((await j(await kim.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' }))).status).toBe(201);
    expect(await answers(kim)).toBe(false);
    const code = await j(await kim.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'read', mode: 'approve' }));
    expect(code.status).toBe(201);
    expect(await answers(kim)).toBe(true);

    expect(await mark(kim)).toBe('');
    const lee = await s.device();
    expect((await j(await lee.join(code.body.short, 'Lee'))).body.state).toBe('pending');
    expect(await mark(kim)).not.toBe('');
    // A share code's request is its notebook's business, and nobody else's.
    const sam = await s.device();
    const asked2 = await j(await sam.join(link.body.short, 'Sam'));
    if (asked2.body.state === 'pending') await admin.req('POST', `/api/v1/org/requests/${asked2.body.request}/approve`, {});
    await sam.signIn();
    expect(await mark(sam)).toBe('');
  });
});

describe('looking for people waiting', () => {
  it('the mark changes when someone asks and when they are answered, and matches the list', async () => {
    const c = await aClass();
    const none = await mark(c.teacher);
    expect(none).toBe('');
    const marks = [none];
    const ids: string[] = [];
    for (const n of ['Ana', 'Ben']) {
      const d = await c.s.device();
      ids.push((await j(await d.join(c.space.code.short, n))).body.request);
      c.s.clock.advance(1);
      marks.push(await mark(c.teacher));
    }
    expect((await j(await c.teacher.req('GET', '/api/v1/org/requests'))).body.items.map((r: { id: string }) => r.id)).toEqual(ids);
    await c.teacher.req('POST', `/api/v1/org/requests/${ids[0]}/approve`, {});
    marks.push(await mark(c.teacher));
    expect(new Set(marks).size).toBe(marks.length);
    await c.teacher.req('POST', `/api/v1/org/requests/${ids[1]}/decline`, {});
    expect(await mark(c.teacher)).toBe('');
  });

  it('writes nothing, and needs a session', async () => {
    const c = await aClass();
    const org = c.s.actorOf('org', 'org') as OrgActor;
    const before = org.env.sql.one<{ n: number }>('SELECT total_changes() AS n')!.n;
    for (let i = 0; i < 5; i++) await mark(c.admin);
    expect(org.env.sql.one<{ n: number }>('SELECT total_changes() AS n')!.n).toBe(before);
    expect((await c.admin.req('GET', '/api/v1/org/waiting', undefined, { sign: false, session: false })).status).toBe(401);
  });
});
