// Adding someone who is already on the server (owner, 26 Dec 2026): found by what the person types, only
// among those the searcher may see, added at once, logged, and never a way to read the whole list.
import { describe, expect, it } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';
import { putSetting } from '../src/org/settings.js';
import { j } from './fixtures.js';

async function make(s: TestServer, owner: TestDevice, title: string) {
  const id = crypto.randomUUID();
  expect((await owner.req('POST', '/api/v1/notebooks', { id, title, kind: 'personal' })).status).toBe(201);
  return id;
}

async function joinBy(s: TestServer, owner: TestDevice, nb: string, name: string) {
  const c = (await j(await owner.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'read', mode: 'open' }))).body;
  s.clock.advance(1);
  const d = await s.device();
  const r = await j(await d.join(c.short, name));
  expect(r.body.state).toBe('approved');
  expect((await d.signIn()).status).toBe(200);
  return d;
}

async function personal() {
  const s = new TestServer();
  const { admin } = await s.setUp('Eric', "Eric's notebooks", 'personal');
  const a = await make(s, admin, 'Recipes');
  const b = await make(s, admin, 'Garden');
  const maya = await joinBy(s, admin, a, 'Maya Patel');
  const sam = await joinBy(s, admin, b, 'Sam Nguyen');
  const sami = await joinBy(s, admin, b, 'Samira Khan');
  const find = async (nb: string, q: string) => {
    s.clock.advance(1);
    return j(await admin.req('GET', `/api/v1/notebooks/${nb}/people/find?q=${encodeURIComponent(q)}`));
  };
  return { s, admin, a, b, maya, sam, sami, find };
}

describe('finding someone on a personal server', () => {
  it('matches a name in any part, from two letters, and not someone already in the notebook', async () => {
    const { a, find, maya, sam } = await personal();
    const r = await find(a, 'sam');
    expect(r.status).toBe(200);
    expect((r.body.people as { name: string }[]).map((p) => p.name).sort()).toEqual(['Sam Nguyen', 'Samira Khan']);
    expect((await find(a, 'nguy')).body.people[0].person).toBe(sam.person!.id);
    // Maya is already in Recipes.
    expect((await find(a, 'maya')).body.people).toEqual([]);
    expect(maya.person!.id).toBeTruthy();
    // One letter is not a search.
    expect((await find(a, 's')).body.people).toEqual([]);
  });

  it('an email address or member id matches only when typed in full, and an address is never shown whole', async () => {
    const { s, admin, a } = await personal();
    // Give Sam an address to find by (set by an admin, as a person's details are).
    s.sqlOf('org', 'org').run("UPDATE person SET email = 'sam@school.example', member_id = 'S1001' WHERE name = 'Sam Nguyen'");
    const ask = async (q: string) => {
      s.clock.advance(1);
      return (await j(await admin.req('GET', `/api/v1/notebooks/${a}/people/find?q=${encodeURIComponent(q)}`))).body.people as { name: string; hint: string | null }[];
    };
    const full = await ask('Sam@School.example');
    expect(full.map((p) => p.name)).toEqual(['Sam Nguyen']);
    expect(full[0]!.hint).toBe('s***@school.example');
    expect(await ask('sam@school')).toEqual([]);
    expect(await ask('school.example')).toEqual([]);
    expect((await ask('s1001')).map((p) => p.name)).toEqual(['Sam Nguyen']);
    expect(await ask('S10')).toEqual([]);
  });

  it('adds them at once, to view or to edit, and the notebook is theirs to open', async () => {
    const { s, admin, a, sam, find } = await personal();
    const id = (await find(a, 'sam')).body.people.find((p: { name: string }) => p.name === 'Sam Nguyen').person;
    s.clock.advance(1);
    const r = await j(await admin.req('POST', `/api/v1/notebooks/${a}/people`, { person: id, level: 'write' }));
    expect(r.status).toBe(200);
    expect(r.body.people.find((p: { person: string }) => p.person === id).level).toBe('write');
    const mine = (await j(await sam.signIn())).body.notebooks as { id: string; level: string }[];
    expect(mine.find((n) => n.id === a)?.level).toBe('write');
    // Now in, so no longer offered.
    expect((await find(a, 'nguyen')).body.people).toEqual([]);
    // The log says who added whom.
    const log = (await j(await admin.req('GET', '/api/v1/org/audit?action=notebook.share.add'))).body;
    expect(JSON.stringify(log)).toContain(id);
    // By name too: an app knows only the first page of a school's people.
    expect(log.items.find((e: { action: string }) => e.action === 'notebook.share.add').names).toEqual({ [id]: 'Sam Nguyen' });
  });

  it('refuses the right to share, a level that does not exist, and someone who is not there', async () => {
    const { s, admin, a, sam, find } = await personal();
    const id = (await find(a, 'sam')).body.people[0].person;
    const post = async (body: Record<string, unknown>) => {
      s.clock.advance(1);
      return j(await admin.req('POST', `/api/v1/notebooks/${a}/people`, body));
    };
    expect((await post({ person: id, level: 'manage' })).status).toBe(400);
    expect((await post({ person: id })).status).toBe(400);
    expect((await post({ person: 'nobody', level: 'read' })).status).toBe(404);
    expect(sam.person!.id).toBeTruthy();
  });

  it('only someone who manages the notebook can search or add, and searches are limited', async () => {
    const { s, admin, a, b, maya, find } = await personal();
    s.clock.advance(1);
    // Maya reads Recipes but does not manage it: it is not there for her to share.
    expect((await maya.req('GET', `/api/v1/notebooks/${a}/people/find?q=sam`)).status).toBe(404);
    s.clock.advance(1);
    expect((await maya.req('POST', `/api/v1/notebooks/${a}/people`, { person: 'x', level: 'read' })).status).toBe(404);
    // Close to the limit (set directly: five thousand real calls would only be slow).
    const org = s.sqlOf('org', 'org');
    const me = org.one<{ id: string }>("SELECT id FROM person WHERE name = 'Eric'")!.id;
    org.run('INSERT OR REPLACE INTO rate_limit (key, window_start, count) VALUES (?, ?, ?)', `find:${me}`, s.clock.now(), 4998);
    let limited = 0;
    for (let i = 0; i < 4; i++) {
      s.clock.advance(1);
      const r = await admin.req('GET', `/api/v1/notebooks/${b}/people/find?q=${i}x`);
      if (r.status === 429) limited++;
    }
    expect(limited).toBeGreaterThan(0);
    expect((await find(a, 'sam')).status).toBe(429);
  });
});

describe('who may find whom on a server shared by an organisation', () => {
  async function school(together: boolean) {
    const s = new TestServer();
    const { admin } = await s.setUp('Alex Admin', 'Riverside', 'school');
    if (together) putSetting(s.sqlOf('org', 'org'), 'spaces.membersSeeEachOther', true, null, s.clock.now());
    const staffCode = async () => (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.short as string;
    const teacher = async (name: string) => {
      const d = await s.device();
      s.clock.advance(1);
      const asked = await j(await d.join(await staffCode(), name));
      await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
      await d.signIn();
      return d;
    };
    const klass = async (t: TestDevice, name: string, kids: string[]) => {
      const sp = await j(await t.req('POST', '/api/v1/spaces', { name, color: 'teal', layout: 'class' }));
      for (const k of kids) {
        const d = await s.device();
        s.clock.advance(1);
        const r = await j(await d.join(sp.body.code.short, k));
        s.clock.advance(1);
        await t.req('POST', `/api/v1/org/requests/${r.body.request}/approve`, {});
        await d.signIn();
      }
      return sp.body;
    };
    const t1 = await teacher('Ms Patel');
    const t2 = await teacher('Mr Okafor');
    await klass(t1, 'Year 10', ['Mia Lopez']);
    await klass(t2, 'Year 9', ['Mikael Berg']);
    const nb = async (d: TestDevice) => make(s, d, 'Notes');
    const find = async (d: TestDevice, id: string, q: string) => {
      s.clock.advance(1);
      return j(await d.req('GET', `/api/v1/notebooks/${id}/people/find?q=${q}`));
    };
    return { s, admin, t1, t2, nb, find };
  }

  it('a team lead finds only the people in the teams they lead; an admin finds everyone', async () => {
    const { admin, t1, nb, find } = await school(false);
    const mine = await nb(t1);
    expect(((await find(t1, mine, 'mi')).body.people as { name: string }[]).map((p) => p.name)).toEqual(['Mia Lopez']);
    const theirs = await nb(admin);
    expect(((await find(admin, theirs, 'mi')).body.people as { name: string }[]).map((p) => p.name).sort()).toEqual(['Mia Lopez', 'Mikael Berg']);
  });

  it('where members see each other, a lead finds everyone', async () => {
    const { t1, nb, find } = await school(true);
    const mine = await nb(t1);
    const names = ((await find(t1, mine, 'mi')).body.people as { name: string }[]).map((p) => p.name);
    expect(names).toEqual(expect.arrayContaining(['Mia Lopez', 'Mikael Berg']));
  });
});
