// Roles an organisation makes itself (docs/server/30-roles.md): what is ticked, what they open, who gets them,
// and everything that must be refused.
import { describe, expect, it } from 'vitest';
import { NodeSql, TestServer, StandInProvider, type TestDevice } from '@openote/testkit';
import { validate } from '@openote/protocol';
import type { OrgActor } from '../src/org/actor.js';
import { notebooksOfPerson, resolve, type NotebookRow } from '../src/org/access.js';
import { PERMISSIONS } from '../src/org/permissions.js';
import { ORG_MIGRATIONS } from '../src/org/schema.js';
import { migrate } from '../src/util/migrate.js';
import { j } from './fixtures.js';

type Level = 'read' | 'write' | 'manage';
const actorOf = (s: TestServer) => (s as unknown as { slots: Map<string, { actor: OrgActor }> }).slots.get('org:org')!.actor;

async function org(kind: 'school' | 'business' | 'personal' = 'school') {
  const s = new TestServer();
  s.classes = false;
  const { admin } = await s.setUp('Alex Admin', 'Riverside', kind);
  const as = async (d: TestDevice, method: string, path: string, body?: unknown) => {
    s.clock.advance(1);
    return j(await d.req(method, path, body));
  };
  const ok = async (d: TestDevice, method: string, path: string, body?: unknown) => {
    const r = await as(d, method, path, body);
    expect(r.status, `${method} ${path} ${JSON.stringify(r.body)}`).toBeLessThan(202);
    return r.body;
  };
  const team = async (name: string, by = admin) => {
    const sp = await ok(by, 'POST', '/api/v1/spaces', { name, color: 'teal', layout: 'team', joinMode: 'open' });
    return { id: sp.id as string, code: sp.code.short as string };
  };
  const into = async (code: string, name: string) => {
    const d = await s.device();
    expect((await j(await d.join(code, name))).body.state).toBe('approved');
    expect((await d.signIn()).status).toBe(200);
    return d;
  };
  const role = async (name: string, can: string[] = [], opens: { collection: string; level: 'read' | 'write' }[] = []) => (await ok(admin, 'POST', '/api/v1/org/roles', { name, can, opens })).id as string;
  const give = (d: TestDevice, ...roles: string[]) => ok(admin, 'PUT', `/api/v1/org/people/${d.person!.id}/roles`, { roles });
  const collection = async (name: string, parent?: string) => (await ok(admin, 'POST', '/api/v1/collections', { name, ...(parent ? { parent } : {}) })).id as string;
  const notebook = async (d: TestDevice, title = 'Mine') => {
    const id = crypto.randomUUID();
    await ok(d, 'POST', '/api/v1/notebooks', { id, title, kind: 'personal' });
    return id;
  };
  const session = async (d: TestDevice) => (await j(await d.signIn())).body;
  const books = async (d: TestDevice) => Object.fromEntries(((await session(d)).notebooks as { id: string; level: Level }[]).map((n) => [n.id, n.level]));
  const teamBook = async (spaceId: string, kind: 'material' | 'shared') => s.sqlOf('org', 'org').one<{ id: string }>('SELECT id FROM notebook WHERE space_id = ? AND kind = ?', spaceId, kind)!.id;
  if (kind === 'business') await ok(admin, 'PATCH', '/api/v1/org/roles/member', { can: ['notebooks.make', 'notebooks.share', 'people.see'] });
  return { s, admin, as, ok, team, into, role, give, collection, notebook, session, books, teamBook };
}

/** Every notebook was told exactly what is so now, and every person's list would show all they can open. */
function settled(s: TestServer): void {
  const a = actorOf(s);
  const sql = s.sqlOf('org', 'org');
  const people = sql.all<{ id: string }>('SELECT id FROM person').map((p) => p.id);
  const reach = new Map(people.map((p) => [p, new Set(notebooksOfPerson(a, p))]));
  for (const nb of sql.all<NotebookRow>('SELECT * FROM notebook')) {
    const now = resolve(a, nb);
    expect(s.accessCopy(nb.id).people, `${nb.title} (${nb.kind})`).toEqual(Object.fromEntries(now));
    for (const p of people) {
      expect(resolve(a, nb, p).get(p), 'the same answer for one person as among everyone').toBe(now.get(p));
      if (now.has(p)) expect(reach.get(p)!.has(nb.id)).toBe(true);
    }
  }
}

describe('the roles a server starts with', () => {
  it('lists five with Admin fixed, and says what each does now', async () => {
    const { admin, ok } = await org();
    const r = await ok(admin, 'GET', '/api/v1/org/roles');
    for (const item of r.items) expect(validate('management', 'role', item)).toEqual([]);
    const can = Object.fromEntries(r.items.map((x: any) => [x.id, x.can]));
    expect(Object.keys(can)).toEqual(['manager', 'lead', 'member', 'guest']);
    expect(can.guest).toEqual([]);
    expect(can.lead.sort()).toEqual(['notebooks.make', 'notebooks.share', 'teams.make']);
    expect(can.member).toEqual(['notebooks.make']); // a school starts with members apart
    expect(can.manager).not.toContain('members.edit');
    expect(r.default).toBe('member');
    expect(r.admins).toBe(1);
    expect(r.permissions).not.toContain('members.edit'); // parked with the class features
    expect(r.items.filter((x: any) => !x.removable).map((x: any) => x.id)).toEqual(['lead', 'member']);
  });

  it('a session says the person’s roles and what they can do', async () => {
    const { admin, team, into, session } = await org();
    const kim = await into((await team('Maths')).code, 'Kim');
    expect((await session(admin)).person).toMatchObject({ role: 'admin', roles: ['admin'], can: [...PERMISSIONS] });
    expect((await session(kim)).person).toMatchObject({ role: 'member', roles: ['member'], can: ['notebooks.make'] });
  });

  it('a personal server has none: every route refuses, and nobody’s access changes', async () => {
    const { admin, as } = await org('personal');
    for (const [m, p, b] of [
      ['GET', '/api/v1/org/roles'], ['POST', '/api/v1/org/roles', { name: 'X' }], ['PATCH', '/api/v1/org/roles/member', { can: [] }],
      ['DELETE', '/api/v1/org/roles/guest'], ['PUT', '/api/v1/org/roles/default', { role: 'guest' }], ['GET', '/api/v1/org/sign-in/rules'],
      ['PUT', '/api/v1/org/sign-in/rules', { items: [] }], ['PUT', `/api/v1/org/people/${admin.person!.id}/roles`, { roles: [] }],
    ] as const) expect((await as(admin, m, p, b)).body, `${m} ${p}`).toMatchObject({ error: 'forbidden', reason: 'personal' });
    const id = crypto.randomUUID();
    await as(admin, 'POST', '/api/v1/notebooks', { id, title: 'Mine', kind: 'personal' });
    expect((await as(admin, 'PUT', `/api/v1/notebooks/${id}/grants`, { grants: [{ subject: `person:${admin.person!.id}`, level: 'manage' }, { subject: 'role:member', level: 'read' }] })).status).toBe(403);
  });
});

describe('ticks', () => {
  it('each one lets a person do its thing, and nobody without it', async () => {
    const { s, admin, as, team, into, role, give } = await org();
    const t = await team('Maths');
    const other = await team('Art');
    const kim = await into(t.code, 'Kim');
    const lee = await into(other.code, 'Lee');
    const col = (await as(admin, 'POST', '/api/v1/collections', { name: 'Loose' })).body.id;
    const tries: Record<string, () => Promise<{ status: number; body: any }>> = {
      'teams.make': () => as(kim, 'POST', '/api/v1/spaces', { name: 'New', color: 'red', layout: 'team' }),
      'teams.run': () => as(kim, 'PATCH', `/api/v1/spaces/${other.id}`, { name: 'Art 2' }),
      'collections.arrange': () => as(kim, 'PUT', `/api/v1/spaces/${other.id}/collection`, { collection: col }),
      'layouts.shared': () => as(kim, 'POST', '/api/v1/layouts', { name: 'L', kind: 'notebook', sections: ['A'], shared: true }),
      'people.letIn': () => as(kim, 'POST', '/api/v1/org/codes', { scope: 'space', space: other.id }),
      'people.manage': () => as(kim, 'GET', '/api/v1/org/people'),
      'activity.see': () => as(kim, 'GET', '/api/v1/org/audit'),
      'notebooks.make': () => as(kim, 'POST', '/api/v1/notebooks', { id: crypto.randomUUID(), title: 'N', kind: 'personal' }),
      'notebooks.share': async () => {
        const mine = s.sqlOf('org', 'org').one<{ id: string }>("SELECT id FROM notebook WHERE owner_id = ? AND kind = 'personal'", kim.person!.id)!.id;
        return as(kim, 'PUT', `/api/v1/notebooks/${mine}/grants`, { grants: [{ subject: `person:${kim.person!.id}`, level: 'manage' }, { subject: `person:${lee.person!.id}`, level: 'read' }] });
      },
    };
    // Something of Kim's own to share, made while they could.
    await as(kim, 'POST', '/api/v1/notebooks', { id: crypto.randomUUID(), title: 'N', kind: 'personal' });
    await give(kim, 'guest');
    for (const [tick, go] of Object.entries(tries)) expect((await go()).status, `without ${tick}`).toBe(403);
    for (const [tick, go] of Object.entries(tries)) {
      const only = await role(`Only ${tick}`, [tick]);
      await give(kim, only);
      expect((await go()).status, `with ${tick}`).toBeLessThan(300);
      // and with that one alone, none of the others (running a team includes its join code)
      for (const [o, again] of Object.entries(tries)) if (o !== tick && !(tick === 'teams.run' && o === 'people.letIn')) expect((await again()).status, `${o} with only ${tick}`).toBe(403);
    }
    await give(kim, 'guest');
    for (const [tick, go] of Object.entries(tries)) expect((await go()).status, `${tick} taken away again`).toBe(403);
    settled(s);
  });

  it('several roles add up, and taking one away leaves the rest', async () => {
    const { team, into, role, give, session } = await org();
    const kim = await into((await team('Maths')).code, 'Kim');
    const a = await role('A', ['activity.see']);
    const b = await role('B', ['collections.arrange']);
    await give(kim, a, b);
    expect((await session(kim)).person.can.sort()).toEqual(['activity.see', 'collections.arrange']);
    await give(kim, b);
    expect((await session(kim)).person.can).toEqual(['collections.arrange']);
    // None at all is an ordinary member, never nothing.
    await give(kim);
    expect((await session(kim)).person).toMatchObject({ roles: ['member'], can: ['notebooks.make'] });
  });

  it('a change is in force for the next request of everyone who holds it, without signing in again', async () => {
    const { admin, as, ok, team, into, role, give } = await org();
    const kim = await into((await team('Maths')).code, 'Kim');
    const r = await role('Log', ['activity.see']);
    await give(kim, r);
    expect((await as(kim, 'GET', '/api/v1/org/audit')).status).toBe(200);
    await ok(admin, 'PATCH', `/api/v1/org/roles/${r}`, { can: [] });
    expect((await as(kim, 'GET', '/api/v1/org/audit')).status).toBe(403);
  });

  it('changing Member changes everyone with no other role, and keeps the settings it stands for the same', async () => {
    const { s, admin, as, ok, team, into, session } = await org();
    const kim = await into((await team('Maths')).code, 'Kim');
    await ok(admin, 'PATCH', '/api/v1/org/roles/member', { can: ['people.see', 'notebooks.share'] });
    expect((await session(kim)).person.can.sort()).toEqual(['notebooks.share', 'people.see']);
    const set = await ok(admin, 'GET', '/api/v1/org/settings');
    expect(set['spaces.membersSeeEachOther'].value).toBe(true);
    expect(set['personal.membersMayShare'].value).toBe(true);
    expect((await as(kim, 'POST', '/api/v1/notebooks', { id: crypto.randomUUID(), title: 'N', kind: 'personal' })).status).toBe(403);
    // Team leads were not touched.
    expect((await ok(admin, 'GET', '/api/v1/org/roles')).items.find((r: any) => r.id === 'lead').can).toContain('teams.make');
    settled(s);
  });

  it('the old switch for leads on members’ pages and the Team lead role say the same', async () => {
    const { admin, ok } = await org();
    const lead = async () => (await ok(admin, 'GET', '/api/v1/org/roles')).items.find((r: any) => r.id === 'lead').can as string[];
    await ok(admin, 'PATCH', '/api/v1/org/roles/lead', { can: ['teams.make', 'members.edit'] });
    expect((await ok(admin, 'GET', '/api/v1/org/settings'))['permissions.lead.editMemberPages'].value).toBe(true);
    await ok(admin, 'PATCH', '/api/v1/org/settings', { 'permissions.lead.editMemberPages': false });
    expect(await lead()).toEqual(['teams.make']);
    await ok(admin, 'PATCH', '/api/v1/org/settings', { 'permissions.lead.editMemberPages': true });
    expect((await lead()).sort()).toEqual(['members.edit', 'teams.make']);
  });

  it('refuses a tick it does not know, and one already stored gives nothing', async () => {
    const { s, admin, as, team, into, role, give, session } = await org();
    expect((await as(admin, 'POST', '/api/v1/org/roles', { name: 'X', can: ['everything'] })).status).toBe(400);
    const kim = await into((await team('Maths')).code, 'Kim');
    const r = await role('Later', ['activity.see']);
    await give(kim, r);
    s.sqlOf('org', 'org').run('UPDATE role SET can = ? WHERE id = ?', '["activity.see","admin","fly"]', r);
    expect((await session(kim)).person.can).toEqual(['activity.see']);
  });
});

describe('only admins make and give roles', () => {
  it('not even someone with every tick there is', async () => {
    const { s, admin, as, team, into, role, give } = await org();
    const t = await team('Maths');
    const kim = await into(t.code, 'Kim');
    const all = await role('Everything', [...PERMISSIONS]);
    await give(kim, all);
    const before = s.sqlOf('org', 'org').all('SELECT * FROM role');
    for (const [m, p, b] of [
      ['POST', '/api/v1/org/roles', { name: 'Mine' }], ['PATCH', `/api/v1/org/roles/${all}`, { opens: [] }], ['DELETE', `/api/v1/org/roles/${all}`],
      ['PUT', '/api/v1/org/roles/default', { role: all }], ['PUT', `/api/v1/org/people/${kim.person!.id}/roles`, { roles: [all] }],
      ['GET', '/api/v1/org/sign-in/rules'], ['PUT', '/api/v1/org/sign-in/rules', { items: [] }],
      ['PATCH', `/api/v1/org/people/${kim.person!.id}`, { role: 'admin', confirm: 'Kim' }], ['PATCH', '/api/v1/org/settings', { 'devices.max': 5 }], ['GET', '/api/v1/org/settings'],
      ['POST', '/api/v1/org/codes', { scope: 'staff' }], ['POST', '/api/v1/org/archive', {}], ['GET', '/api/v1/org/backups'], ['GET', '/api/v1/org/updates'],
      ['POST', '/api/v1/org/sessions/end-all', { confirm: 'Riverside' }], ['GET', '/api/v1/org/mail'], ['GET', '/api/v1/org/rollback'], ['GET', '/api/v1/org/approvals'], ['GET', '/api/v1/org/proposals'],
    ] as const) expect((await as(kim, m, p, b)).status, `${m} ${p}`).toBe(403);
    expect(s.sqlOf('org', 'org').all('SELECT * FROM role')).toEqual(before);
    // An admin may not use these to make an admin either.
    expect((await as(admin, 'PUT', `/api/v1/org/people/${kim.person!.id}/roles`, { roles: ['admin'] })).body).toMatchObject({ error: 'bad_request', reason: 'admin' });
    expect((await as(admin, 'PATCH', '/api/v1/org/roles/admin', { can: [] })).status).toBe(403);
    expect((await as(admin, 'PUT', '/api/v1/org/roles/default', { role: 'admin' })).status).toBe(400);
  });

  it('a new admin’s change to roles waits for an established one', async () => {
    const { s, admin, as, into, team } = await org();
    const sql = s.sqlOf('org', 'org');
    const kim = await into((await team('Maths')).code, 'Kim');
    sql.run("UPDATE person SET role = 'admin', admin_since = ?, trusted = 0 WHERE id = ?", s.clock.now(), kim.person!.id);
    const r = await as(kim, 'POST', '/api/v1/org/roles', { name: 'Sneaky', can: [...PERMISSIONS] });
    expect(r.status).toBe(202);
    expect(sql.one("SELECT 1 FROM role WHERE name = 'Sneaky'")).toBeUndefined();
    expect((await as(admin, 'POST', `/api/v1/org/approvals/${r.body.request}/approve`, {})).body.state).toBe('done');
    expect(sql.one("SELECT 1 FROM role WHERE name = 'Sneaky'")).toBeDefined();
  });
});

describe('nobody acts on someone who can do more than they can', () => {
  it('suspend, sign out a device and a sign-in code are refused on an admin and on anyone with a tick you lack', async () => {
    const { s, admin, as, team, into, role, give } = await org();
    const t = await team('Maths');
    const kim = await into(t.code, 'Kim');
    const lee = await into(t.code, 'Lee');
    const weak = await into(t.code, 'Weak');
    await give(kim, await role('Helper', ['people.manage', 'notebooks.make']));
    await give(lee, await role('Log', ['activity.see']));
    for (const d of [admin, lee]) {
      const id = d.person!.id;
      for (const [m, p] of [['POST', `suspend`], ['POST', 'resume'], ['DELETE', `devices/${d.id}`], ['POST', 'sign-in-code']] as const)
        expect((await as(kim, m, `/api/v1/org/people/${id}/${p}`, { confirm: d.person!.name })).body, `${p} on ${d.person!.name}`).toMatchObject({ error: 'forbidden', reason: 'outranked' });
    }
    const id = weak.person!.id;
    expect((await as(kim, 'POST', `/api/v1/org/people/${id}/sign-in-code`)).status).toBe(201);
    expect((await as(kim, 'DELETE', `/api/v1/org/people/${id}/devices/${weak.id}`)).status).toBe(200);
    expect((await as(kim, 'POST', `/api/v1/org/people/${id}/suspend`)).status).toBe(200);
    settled(s);
  });

  it('nor on someone whose role opens notebooks theirs does not', async () => {
    const { as, team, into, role, give, collection } = await org();
    const t = await team('Maths');
    const kim = await into(t.code, 'Kim');
    const lee = await into(t.code, 'Lee');
    const c = await collection('Reports');
    const helper = await role('Helper', ['people.manage', 'notebooks.make']);
    await give(kim, helper);
    await give(lee, await role('Readers', [], [{ collection: c, level: 'read' }]));
    expect((await as(kim, 'POST', `/api/v1/org/people/${lee.person!.id}/sign-in-code`)).body).toMatchObject({ reason: 'outranked' });
    // Given the same, they may.
    await give(kim, helper, await role('Readers too', [], [{ collection: c, level: 'write' }]));
    expect((await as(kim, 'POST', `/api/v1/org/people/${lee.person!.id}/sign-in-code`)).status).toBe(201);
  });

  it('a team lead’s sign-in code for a member stops working once that member can do more', async () => {
    const { s, admin, as, ok, team, into, role, give } = await org();
    const t = await team('Maths');
    const teacher = await into(t.code, 'Teacher');
    await ok(admin, 'PATCH', `/api/v1/org/people/${teacher.person!.id}`, { role: 'lead' });
    await ok(admin, 'PATCH', `/api/v1/spaces/${t.id}/members/${teacher.person!.id}`, { spaceRole: 'lead' });
    const kim = await into(t.code, 'Kim');
    expect((await as(teacher, 'POST', `/api/v1/org/people/${kim.person!.id}/sign-in-code`)).status).toBe(201);
    await give(kim, 'member', await role('Log', ['activity.see']));
    expect(s.sqlOf('org', 'org').one<{ role: string }>('SELECT role FROM person WHERE id = ?', kim.person!.id)!.role).toBe('member');
    expect((await as(teacher, 'POST', `/api/v1/org/people/${kim.person!.id}/sign-in-code`)).body).toMatchObject({ reason: 'outranked' });
  });

  it('a sign-in code made before someone could do more does not open what they can do now', async () => {
    const { s, admin, ok, team, into, role, give } = await org();
    const t = await team('Maths');
    const kim = await into(t.code, 'Kim');
    await give(kim, await role('Helper', ['people.manage', 'notebooks.make']));
    const log = await role('Log', ['activity.see']);
    const use = async (by: TestDevice, name: string, then: (id: string) => Promise<unknown>) => {
      const id = (await into(t.code, name)).person!.id;
      const { code } = await ok(by, 'POST', `/api/v1/org/people/${id}/sign-in-code`);
      await then(id);
      return j(await (await s.device()).join(code, name));
    };
    expect((await use(kim, 'Ann', async () => {})).body.state).toBe('approved');
    expect((await use(kim, 'Bob', (id) => ok(admin, 'PUT', `/api/v1/org/people/${id}/roles`, { roles: [log] }))).body).toMatchObject({ error: 'code_closed' });
    expect((await use(kim, 'Cat', (id) => ok(admin, 'PATCH', `/api/v1/org/people/${id}`, { role: 'admin', confirm: 'Cat' }))).body).toMatchObject({ error: 'code_closed' });
    // Nor once whoever made it may no longer look after people.
    expect((await use(kim, 'Dan', () => give(kim, 'member'))).body).toMatchObject({ error: 'code_closed' });
  });

  it('running every team does not let someone put themselves in one, take it over or delete it', async () => {
    const { s, as, team, into, role, give, books } = await org();
    const t = await team('Maths');
    const art = await team('Art');
    const kim = await into(t.code, 'Kim');
    await give(kim, await role('Runs teams', ['teams.run', 'people.letIn']));
    const me = kim.person!.id;
    expect((await as(kim, 'POST', `/api/v1/spaces/${art.id}/members`, { person: me, spaceRole: 'member' })).status).toBe(403);
    expect((await as(kim, 'POST', `/api/v1/spaces/${art.id}/handover`, { to: me, confirm: 'Art' })).status).toBe(403);
    expect((await as(kim, 'PATCH', `/api/v1/spaces/${t.id}/members/${me}`, { spaceRole: 'lead' })).status).toBe(403);
    expect((await as(kim, 'DELETE', `/api/v1/spaces/${art.id}`)).status).toBe(403);
    // Nor by opening it to everyone and using its code: they wait, where someone with no say in teams is let in.
    await as(kim, 'PATCH', `/api/v1/spaces/${art.id}`, { joinMode: 'open' });
    const code = (await as(kim, 'POST', '/api/v1/org/codes', { scope: 'space', space: art.id })).body.short;
    expect((await j(await kim.join(code, 'Kim'))).body.state).toBe('pending');
    const lee = await into(t.code, 'Lee');
    expect((await j(await lee.join(code, 'Lee'))).body.state).toBe('approved');
    // Their own request to join is somebody else's to answer.
    await as(kim, 'PATCH', `/api/v1/spaces/${art.id}`, { joinMode: 'approve' });
    const wait = (await as(kim, 'GET', '/api/v1/org/requests')).body.items[0];
    expect((await as(kim, 'POST', `/api/v1/org/requests/${wait.id}/approve`)).status).toBe(403);
    expect(Object.keys(await books(kim))).not.toContain(s.sqlOf('org', 'org').one<{ id: string }>("SELECT id FROM notebook WHERE space_id = ? AND kind = 'shared'", art.id)!.id);
  });
});

describe('what a role opens', () => {
  it('a team’s notebooks in the collection, at the level given, with no membership; gone when the role goes', async () => {
    const { s, admin, as, ok, team, into, role, give, collection, books, teamBook } = await org();
    const t = await team('Maths');
    const art = await team('Art');
    const kim = await into(art.code, 'Kim');
    const year = await collection('Year 9');
    const sci = await collection('Science', year);
    const r = await role('Year 9 staff', [], [{ collection: year, level: 'read' }]);
    await give(kim, 'member', r);
    const [material, shared] = [await teamBook(t.id, 'material'), await teamBook(t.id, 'shared')];
    expect(await books(kim)).not.toHaveProperty(shared);
    // Inside a collection that sits in the one the role opens.
    await ok(admin, 'PUT', `/api/v1/spaces/${t.id}/collection`, { collection: sci });
    expect(await books(kim)).toMatchObject({ [material]: 'read', [shared]: 'read' });
    expect((await kim.since(shared)).status).toBe(200);
    await ok(admin, 'PATCH', `/api/v1/org/roles/${r}`, { opens: [{ collection: year, level: 'write' }] });
    expect(await books(kim)).toMatchObject({ [material]: 'write', [shared]: 'write' });
    expect((await as(kim, 'GET', `/api/v1/notebooks/${shared}/grants`)).status).toBe(403); // never manage
    expect((await as(kim, 'GET', `/api/v1/spaces/${t.id}/members`)).status).toBe(404); // the notebooks, not the team
    settled(s);
    // Each way of ending it ends it at the notebook too.
    await ok(admin, 'PATCH', `/api/v1/collections/${sci}`, { parent: null });
    expect(await books(kim)).not.toHaveProperty(shared);
    settled(s);
    await ok(admin, 'PATCH', `/api/v1/collections/${sci}`, { parent: year });
    expect(await books(kim)).toHaveProperty(shared);
    await ok(admin, 'DELETE', `/api/v1/collections/${year}`);
    expect(await books(kim)).not.toHaveProperty(shared);
    settled(s);
    await ok(admin, 'PATCH', `/api/v1/org/roles/${r}`, { opens: [{ collection: sci, level: 'write' }] });
    expect(await books(kim)).toHaveProperty(shared);
    await ok(admin, 'DELETE', `/api/v1/org/roles/${r}`);
    expect(await books(kim)).not.toHaveProperty(shared);
    expect((await kim.since(shared)).status).not.toBe(200);
    settled(s);
  });

  it('never a member’s own pages, feedback or held work', async () => {
    const { s, admin, ok, team, into, role, give, collection, books } = await org();
    const t = await team('Maths');
    const sam = await into(t.code, 'Sam');
    const kim = await into((await team('Art')).code, 'Kim');
    const a = actorOf(s);
    const sql = s.sqlOf('org', 'org');
    const { createNotebook } = await import('../src/org/spaces.js');
    const c = await collection('Year 9');
    await ok(admin, 'PUT', `/api/v1/spaces/${t.id}/collection`, { collection: c });
    const part = crypto.randomUUID();
    const group = crypto.randomUUID();
    createNotebook(a, part, 'Sam', 'part', t.id, sam.person!.id, 'x');
    createNotebook(a, group, 'Feedback', 'group', t.id, sam.person!.id, 'x');
    // Even where a row in the database says otherwise.
    for (const nb of [part, group]) {
      sql.run('UPDATE notebook SET collection_id = ? WHERE id = ?', c, nb);
      sql.run("INSERT INTO access_grant (notebook_id, subject, level, granted_by, granted_at) VALUES (?, 'role:member', 'manage', 'x', 1)", nb);
    }
    await give(kim, 'member', await role('Year 9 staff', [], [{ collection: c, level: 'write' }]));
    const got = await books(kim);
    expect(got).not.toHaveProperty(part);
    expect(got).not.toHaveProperty(group);
    expect(Object.keys(got).length).toBeGreaterThan(2);
  });

  it('someone’s own notebook only once its owner agrees, no further than they agreed, and not after it moves', async () => {
    const { s, admin, as, ok, team, into, role, give, collection, notebook, books, session } = await org();
    const t = await team('Maths');
    const owner = await into(t.code, 'Owner');
    const kim = await into(t.code, 'Kim');
    const c = await collection('Year 9');
    const other = await collection('Other');
    const nb = await notebook(owner);
    const r = await role('Staff', [], [{ collection: c, level: 'read' }, { collection: other, level: 'read' }]);
    await give(kim, 'member', r);
    await ok(admin, 'PUT', `/api/v1/notebooks/${nb}/collection`, { collection: c });
    const asks = async () => (await session(owner)).notebooks.find((n: any) => n.id === nb).asks;
    expect(await books(kim)).not.toHaveProperty(nb);
    expect(await asks()).toEqual([{ role: r, name: 'Staff', level: 'read' }]);
    // Nobody but the owner agrees, not even an admin.
    const agree = (level: string) => ({ roles: [{ role: r, level }] });
    for (const d of [kim, admin]) expect((await as(d, 'PUT', `/api/v1/notebooks/${nb}/collection/agree`, agree('read'))).status).toBe(404);
    await ok(owner, 'PUT', `/api/v1/notebooks/${nb}/collection/agree`, agree('read'));
    expect((await books(kim))[nb]).toBe('read');
    expect(await asks()).toBeUndefined();
    // Widened since: still what they agreed to, and it asks again.
    await ok(admin, 'PATCH', `/api/v1/org/roles/${r}`, { opens: [{ collection: c, level: 'write' }, { collection: other, level: 'read' }] });
    expect((await books(kim))[nb]).toBe('read');
    expect(await asks()).toEqual([{ role: r, name: 'Staff', level: 'write' }]);
    await ok(owner, 'PUT', `/api/v1/notebooks/${nb}/collection/agree`, agree('write'));
    expect((await books(kim))[nb]).toBe('write');
    settled(s);
    await ok(admin, 'PUT', `/api/v1/notebooks/${nb}/collection`, { collection: other });
    expect(await books(kim)).not.toHaveProperty(nb);
    await ok(owner, 'PUT', `/api/v1/notebooks/${nb}/collection/agree`, agree('read'));
    expect(await books(kim)).toHaveProperty(nb);
    await ok(owner, 'PUT', `/api/v1/notebooks/${nb}/collection/agree`, { roles: [] });
    expect(await books(kim)).not.toHaveProperty(nb);
    // Nor to more than it opens now.
    expect((await as(owner, 'PUT', `/api/v1/notebooks/${nb}/collection/agree`, agree('write'))).status).toBe(400);
    // A role that does not open it cannot be agreed to ahead of time.
    expect((await as(owner, 'PUT', `/api/v1/notebooks/${nb}/collection/agree`, { roles: [{ role: 'member', level: 'write' }] })).status).toBe(400);
    settled(s);
  });

  it('whoever arranges collections cannot use one to open a notebook to a role', async () => {
    const { admin, as, ok, team, into, role, give, collection } = await org();
    const t = await team('Maths');
    const kim = await into(t.code, 'Kim');
    const open = await collection('Opened');
    const inner = await collection('Inner', open);
    const plain = await collection('Plain');
    await give(kim, await role('Arranger', ['collections.arrange'], [{ collection: open, level: 'write' }]));
    for (const [p, b] of [[`/api/v1/spaces/${t.id}/collection`, { collection: open }], [`/api/v1/spaces/${t.id}/collection`, { collection: inner }]] as const) expect((await as(kim, 'PUT', p, b)).body).toMatchObject({ reason: 'role_opens' });
    expect((await as(kim, 'PATCH', `/api/v1/collections/${plain}`, { parent: open })).body).toMatchObject({ reason: 'role_opens' });
    expect((await as(kim, 'PUT', `/api/v1/spaces/${t.id}/collection`, { collection: plain })).status).toBe(200);
    await ok(admin, 'PUT', `/api/v1/spaces/${t.id}/collection`, { collection: open });
    // Taking something out only ever closes it.
    expect((await as(kim, 'PUT', `/api/v1/spaces/${t.id}/collection`, { collection: null })).status).toBe(200);
  });
});

describe('sharing a notebook with a role', () => {
  it('everyone who holds it has the notebook, whoever gets the role later too', async () => {
    const { s, admin, as, ok, team, into, role, give, notebook, books } = await org('business');
    const t = await team('Maths');
    const [owner, kim, lee] = [await into(t.code, 'Owner'), await into(t.code, 'Kim'), await into(t.code, 'Lee')];
    const r = await role('Maths staff');
    await give(kim, 'member', r);
    const nb = await notebook(owner);
    const me = { subject: `person:${owner.person!.id}`, level: 'manage' };
    const put = (level: string, id = r) => as(owner, 'PUT', `/api/v1/notebooks/${nb}/grants`, { grants: [me, { subject: `role:${id}`, level }] });
    expect((await put('manage')).status).toBe(403);
    expect((await put('read', crypto.randomUUID())).status).toBe(403);
    expect((await put('read', 'admin')).status).toBe(400);
    expect((await put('write')).status).toBe(200);
    expect((await books(kim))[nb]).toBe('write');
    expect(await books(lee)).not.toHaveProperty(nb);
    await give(lee, r);
    expect((await books(lee))[nb]).toBe('write');
    expect((await ok(owner, 'GET', `/api/v1/notebooks/${nb}/sharing`)).roles).toEqual([{ role: r, name: 'Maths staff', level: 'write', agreed: 'write', via: 'share', collection: null, people: 2 }]);
    await give(kim, 'member');
    expect(await books(kim)).not.toHaveProperty(nb);
    await ok(admin, 'DELETE', `/api/v1/org/roles/${r}`);
    expect(await books(lee)).not.toHaveProperty(nb);
    expect((await ok(owner, 'GET', `/api/v1/notebooks/${nb}/sharing`)).roles).toEqual([]);
    settled(s);
  });

  it('the Share window adds, changes and removes a person or a role by name, and Stop sharing takes back every role', async () => {
    const { s, admin, as, ok, team, into, role, give, collection, notebook, books } = await org('business');
    const t = await team('Team');
    const [kim, lou, mo] = [await into(t.code, 'Kim'), await into(t.code, 'Lou'), await into(t.code, 'Mo')];
    const maths = await role('Maths staff');
    await give(lou, maths);
    const nb = await notebook(kim);
    const at = (x = '') => `/api/v1/notebooks/${nb}/people${x}`;
    expect((await as(mo, 'POST', at(), { role: maths, level: 'write' })).status).toBe(404);
    expect((await as(kim, 'POST', at(), { role: 'admin', level: 'read' })).status).toBe(404);
    expect((await as(kim, 'POST', at(), { role: 'nope', level: 'read' })).status).toBe(404);
    expect((await as(kim, 'POST', at(), { role: maths, level: 'manage' })).status).toBe(400);
    await ok(kim, 'POST', at(), { role: maths, level: 'read' });
    await ok(kim, 'POST', at(), { person: mo.person!.id, level: 'read' });
    expect((await books(lou))[nb]).toBe('read');
    expect((await books(mo))[nb]).toBe('read');
    await ok(kim, 'PATCH', at(`/${encodeURIComponent(`role:${maths}`)}`), { level: 'write' });
    expect((await books(lou))[nb]).toBe('write');
    expect((await as(kim, 'PATCH', at(`/role:${maths}`), { level: 'manage' })).status).toBe(403);
    await ok(kim, 'DELETE', at(`/role:${maths}`));
    expect((await books(lou))[nb]).toBeUndefined();

    // Stop sharing also takes back what the owner agreed to for the collection it is in.
    const c = await collection('Resources');
    await ok(admin, 'PATCH', `/api/v1/org/roles/${maths}`, { opens: [{ collection: c, level: 'read' }] });
    await ok(admin, 'PUT', `/api/v1/notebooks/${nb}/collection`, { collection: c });
    await ok(kim, 'PUT', `/api/v1/notebooks/${nb}/collection/agree`, { roles: [{ role: maths, level: 'read' }] });
    expect((await books(lou))[nb]).toBe('read');
    await ok(kim, 'POST', `/api/v1/notebooks/${nb}/stop-sharing`, {});
    expect((await books(lou))[nb]).toBeUndefined();
    expect((await books(mo))[nb]).toBeUndefined();

    // Once its owner may not share, nobody can do it for them, and links stay with personal servers. Less is still fine.
    await ok(kim, 'POST', at(), { person: mo.person!.id, level: 'write' });
    await ok(admin, 'PATCH', '/api/v1/org/roles/member', { can: ['notebooks.make'] });
    expect((await as(kim, 'POST', at(), { role: maths, level: 'read' })).status).toBe(403);
    await ok(kim, 'PATCH', at(`/${mo.person!.id}`), { level: 'read' });
    expect((await as(kim, 'PATCH', at(`/${mo.person!.id}`), { level: 'write' })).status).toBe(403);
    expect((await as(kim, 'POST', `/api/v1/notebooks/${nb}/codes`, { level: 'read' })).status).toBe(403);
    settled(s);
  });

  it('with Member reaches everyone who has no other role, and never whoever holds a share link', async () => {
    const { s, admin, ok, team, into, role, give, notebook, books } = await org('business');
    const t = await team('Maths');
    const [owner, kim, lee] = [await into(t.code, 'Owner'), await into(t.code, 'Kim'), await into(t.code, 'Lee')];
    await give(lee, await role('Other', ['activity.see']));
    const sql = s.sqlOf('org', 'org');
    sql.run("INSERT INTO person (id, name, role, status, member_id, created_at, updated_at) VALUES ('g', 'Guest', 'member', 'active', 'link:c', 1, 1)");
    const nb = await notebook(owner);
    await ok(owner, 'PUT', `/api/v1/notebooks/${nb}/grants`, { grants: [{ subject: `person:${owner.person!.id}`, level: 'manage' }, { subject: 'role:member', level: 'read' }] });
    expect((await books(kim))[nb]).toBe('read');
    expect(await books(lee)).not.toHaveProperty(nb);
    expect(s.accessCopy(nb).people).not.toHaveProperty('g');
    expect(Object.keys(await books(admin))).not.toContain(nb);
    settled(s);
  });
});

describe('older apps and builds', () => {
  const roleOf = (s: TestServer, d: TestDevice) => s.sqlOf('org', 'org').one<{ role: string }>('SELECT role FROM person WHERE id = ?', d.person!.id)!.role;

  it('someone whose roles make or run teams is a lead to them, and follows the role when it changes', async () => {
    const { s, admin, ok, team, into, role, give } = await org();
    const kim = await into((await team('Maths')).code, 'Kim');
    const r = await role('Heads', ['teams.make', 'activity.see']);
    await give(kim, r);
    expect(roleOf(s, kim)).toBe('lead');
    await ok(admin, 'PATCH', `/api/v1/org/roles/${r}`, { can: ['activity.see'] });
    expect(roleOf(s, kim)).toBe('member');
    expect((await ok(admin, 'GET', `/api/v1/org/people/${kim.person!.id}`)).roles).toEqual([r]);
    await ok(admin, 'PATCH', `/api/v1/org/roles/${r}`, { can: ['teams.run'] });
    expect(roleOf(s, kim)).toBe('lead');
    expect((await ok(admin, 'GET', `/api/v1/org/people/${kim.person!.id}`)).roles).toEqual([r]);
    await ok(admin, 'DELETE', `/api/v1/org/roles/${r}`);
    expect(roleOf(s, kim)).toBe('member');
  });

  it('an older app’s change of role replaces the roles they had', async () => {
    const { admin, ok, team, into, role, give, session } = await org();
    const kim = await into((await team('Maths')).code, 'Kim');
    await give(kim, await role('Log', ['activity.see']));
    await ok(admin, 'PATCH', `/api/v1/org/people/${kim.person!.id}`, { role: 'lead' });
    expect((await session(kim)).person.roles).toEqual(['lead']);
  });

  it('what an older build wrote while it was in charge stands over roles given before', async () => {
    const { s, team, into, role, give, session } = await org();
    const kim = await into((await team('Maths')).code, 'Kim');
    await give(kim, await role('Heads', ['teams.make', 'activity.see', 'people.manage']));
    // That build knows nothing of role_person, and takes Kim down to a member.
    s.sqlOf('org', 'org').run("UPDATE person SET role = 'member' WHERE id = ?", kim.person!.id);
    expect((await session(kim)).person).toMatchObject({ roles: ['member'], can: ['notebooks.make'] });
  });

  it('a staff code keeps the roles someone had and adds Team lead', async () => {
    const { admin, ok, team, into, role, give, session } = await org();
    const kim = await into((await team('Maths')).code, 'Kim');
    const r = await role('Log', ['activity.see']);
    await give(kim, r);
    const code = (await ok(admin, 'POST', '/api/v1/org/codes', { scope: 'staff' })).short;
    const waiting = (await j(await kim.join(code, 'Kim'))).body;
    if (waiting.state !== 'approved') await ok(admin, 'POST', `/api/v1/org/requests/${waiting.request}/approve`);
    expect((await session(kim)).person.roles.sort()).toEqual([r, 'lead'].sort());
  });

  it('the step is additive and keeps everyone as they were', () => {
    expect(ORG_MIGRATIONS[2]).toMatch(/^\s*-- additive/);
    const sql = new NodeSql();
    migrate(sql, ORG_MIGRATIONS.slice(0, 2));
    for (const r of ['admin', 'lead', 'member']) sql.run('INSERT INTO person (id, name, role, status, created_at, updated_at) VALUES (?, ?, ?, ?, 1, 1)', r, r, r, 'active');
    const before = sql.all('SELECT * FROM person');
    migrate(sql, ORG_MIGRATIONS);
    expect(sql.all('SELECT * FROM person')).toEqual(before);
    expect(sql.all('SELECT * FROM role')).toEqual([]);
  });
});

describe('the role new people get', () => {
  it('is the one an admin chose, and a role in use for that cannot be removed', async () => {
    const { admin, as, ok, team, into, role, session } = await org();
    const t = await team('Maths');
    const r = await role('Starter', ['activity.see']);
    await ok(admin, 'PUT', '/api/v1/org/roles/default', { role: r });
    const kim = await into(t.code, 'Kim');
    expect((await session(kim)).person.roles).toEqual([r]);
    expect((await as(admin, 'DELETE', `/api/v1/org/roles/${r}`)).body).toMatchObject({ reason: 'in_use' });
    for (const id of ['lead', 'member']) expect((await as(admin, 'DELETE', `/api/v1/org/roles/${id}`)).status).toBe(403);
    await ok(admin, 'PUT', '/api/v1/org/roles/default', { role: 'guest' });
    await ok(admin, 'DELETE', `/api/v1/org/roles/${r}`);
    expect((await session(kim)).person.roles).toEqual(['member']);
    expect((await session(await into(t.code, 'Lee'))).person).toMatchObject({ roles: ['guest'], can: [] });
  });

  const CLIENT = 'openote-app-client-id';
  const TENANT = '11111111-2222-4333-8444-555555555555';
  async function withSignIn() {
    const w = await org();
    const idp = await StandInProvider.create(() => w.s.clock.now());
    w.s.oidc = { ...idp.oidc(), builtIn: { microsoft: CLIENT } };
    // The sign-in is set before the server's first request elsewhere; here it is added to the running one.
    (actorOf(w.s).env as { oidc?: unknown }).oidc = w.s.oidc;
    await w.ok(w.admin, 'PUT', '/api/v1/org/sign-in/orgs', { provider: 'microsoft', orgs: [{ tenant: TENANT, label: 'Riverside' }] });
    const signIn = async (sub: string, email: string, claims: Record<string, unknown> = { preferred_username: email }) => {
      const d = await w.s.device();
      const st = (await j(await d.req('POST', '/api/v1/signin/app/start', { device: d.id, publicKey: d.publicKey, platform: 'linux', appVersion: '1.1.0' }, { session: false }))).body;
      const idToken = await idp.idTokenFor({ sub, email, name: sub, tid: TENANT, claims }, { nonce: st.nonce, clientId: CLIENT });
      const done = (await j(await d.req('POST', '/api/v1/signin/app/finish', { id: st.id, provider: 'microsoft', idToken }, { session: false }))).body;
      expect(done.state).toBe('done');
      await d.join(done.code, sub);
      return { d, person: (await w.session(d)).person as { id: string; roles: string[] } };
    };
    return { ...w, signIn };
  }

  it('comes from the exact end of a vouched-for address, and only the first time', async () => {
    const { admin, as, ok, signIn, give, role } = await withSignIn();
    const staff = await role('Staff', ['teams.make']);
    await ok(admin, 'PUT', '/api/v1/org/roles/default', { role: 'guest' });
    await ok(admin, 'PUT', '/api/v1/org/sign-in/rules', { items: [{ domain: '@Riverside.test', role: staff }, { domain: 'student.riverside.test', role: 'member' }] });
    expect((await ok(admin, 'GET', '/api/v1/org/sign-in/rules')).items).toEqual([{ domain: 'riverside.test', role: staff }, { domain: 'student.riverside.test', role: 'member' }]);
    expect((await signIn('a', 'a@riverside.test')).person.roles).toEqual([staff]);
    expect((await signIn('b', 'B@Student.Riverside.test')).person.roles).toEqual(['member']);
    for (const [sub, email] of [['c', 'c@other.riverside.test'], ['d', 'd@evilriverside.test'], ['e', 'riverside.test@evil.test'], ['f', 'x@riverside.test.evil.test']] as const) expect((await signIn(sub, email)).person.roles, email).toEqual(['guest']);
    // An admin's later change is never undone by signing in again.
    const g = await signIn('g', 'g@riverside.test');
    await give(g.d, 'guest');
    expect((await signIn('g', 'g@riverside.test')).person).toMatchObject({ id: g.person.id, roles: ['guest'] });
    // Never admin, and a role in a rule stays.
    expect((await as(admin, 'PUT', '/api/v1/org/sign-in/rules', { items: [{ domain: 'x.test', role: 'admin' }] })).status).toBe(400);
    expect((await as(admin, 'PUT', '/api/v1/org/sign-in/rules', { items: [{ domain: 'riverside', role: 'guest' }] })).status).toBe(400);
    expect((await as(admin, 'DELETE', `/api/v1/org/roles/${staff}`)).body).toMatchObject({ reason: 'in_use' });
  });

  it('not from the address a Microsoft account merely says it has, a guest of the directory, or one typed when joining', async () => {
    const { s, admin, ok, signIn, role, team, session } = await withSignIn();
    const staff = await role('Staff', ['teams.make']);
    await ok(admin, 'PUT', '/api/v1/org/sign-in/rules', { items: [{ domain: 'riverside.test', role: staff }] });
    expect((await signIn('a', 'boss@riverside.test', { preferred_username: 'a@elsewhere.test' })).person.roles).toEqual(['member']);
    expect((await signIn('b', 'boss@riverside.test', { preferred_username: 'b_gmail.test#EXT#@riverside.test' })).person.roles).toEqual(['member']);
    expect((await signIn('c', 'boss@riverside.test', {})).person.roles).toEqual(['member']);
    const d = await s.device();
    await d.join((await team('Maths')).code, 'Kim', { email: 'kim@riverside.test' });
    expect((await session(d)).person.roles).toEqual(['member']);
  });
});

describe('a big school', () => {
  it('2,000 people and 300 notebooks: a role everyone holds, and one person’s change, stay quick', async () => {
    const { s, admin, ok, team, into, role, give, collection, books } = await org();
    const sql = s.sqlOf('org', 'org');
    const t = await team('Maths');
    const kim = await into(t.code, 'Kim');
    const c = await collection('Library');
    const key = new Uint8Array(32);
    sql.tx(() => {
      for (let i = 0; i < 2000; i++) {
        sql.run("INSERT INTO person (id, name, role, status, created_at, updated_at) VALUES (?, ?, 'member', 'active', 1, 1)", `p${i}`, `Person ${i}`);
        sql.run("INSERT INTO device (id, person_id, public_key, label, platform, app_version, protocol, created_at, last_seen_at, updated_at) VALUES (?, ?, ?, 'd', 'linux', '1', 1, 1, 1, 1)", `d${i}`, `p${i}`, key);
      }
      for (let i = 0; i < 300; i++) {
        sql.run("INSERT INTO space (id, name, color, layout, join_mode, state, created_by, created_at, updated_at, collection_id) VALUES (?, ?, 'teal', 'team', 'open', 'active', 'x', 1, 1, ?)", `s${i}`, `S${i}`, c);
        sql.run("INSERT INTO notebook (id, title, kind, space_id, state, created_by, created_at, updated_at) VALUES (?, ?, 'shared', ?, 'active', 'x', 1, 1)", `n${i}`, `N${i}`, `s${i}`);
      }
    });
    const timed = async (what: string, max: number, go: () => Promise<unknown>) => {
      const t0 = performance.now();
      await go();
      const ms = performance.now() - t0;
      if (process.env.ROLES_TIMES) console.log(`${what}: ${Math.round(ms)} ms`);
      expect(ms, what).toBeLessThan(max);
    };
    const r = await role('Librarians', [], [{ collection: c, level: 'read' }]);
    await timed('one person given a role that opens 300', 5000, () => give(kim, 'member', r));
    await timed('their list', 2000, async () => expect(Object.keys(await books(kim)).length).toBe(302));
    await timed('the People page', 2000, () => ok(admin, 'GET', '/api/v1/org/people'));
    await timed('the Roles page', 2000, () => ok(admin, 'GET', '/api/v1/org/roles'));
    sql.run('UPDATE notebook SET state = ? WHERE id NOT IN (SELECT id FROM notebook WHERE id LIKE ? LIMIT 5) AND id LIKE ?', 'deleted', 'n%', 'n%');
    await timed('five notebooks opened to everyone', 5000, () => ok(admin, 'PATCH', '/api/v1/org/roles/member', { opens: [{ collection: c, level: 'read' }] }));
    expect(Object.keys(s.accessCopy('n0').people).length).toBe(2001);
  }, 60_000);
});

describe('every change reaches every notebook', () => {
  // Random changes of every kind, and after each the notebooks' own copies must be what a fresh look gives; the
  // expected level is worked out here from the plain tables, without the code under test.
  const expected = (s: TestServer) => {
    const sql = s.sqlOf('org', 'org');
    const rank = { read: 1, write: 2, manage: 3 } as const;
    const best = (x: Level | undefined, y: Level) => (x && rank[x] >= rank[y] ? x : y);
    const people = sql.all<any>("SELECT * FROM person WHERE status = 'active'");
    const given = sql.all<any>('SELECT * FROM role_person');
    const holds = (p: any, role: string) => {
      const mine = given.filter((g) => g.person_id === p.id);
      return mine.length ? mine.some((g) => g.role_id === role) : p.role === role;
    };
    const cols = new Map(sql.all<any>('SELECT * FROM collection').map((c) => [c.id, c.parent_id]));
    const opens = sql.all<any>('SELECT * FROM role_collection');
    const spaces = new Map(sql.all<any>('SELECT * FROM space').map((x) => [x.id, x]));
    const out: Record<string, Record<string, Level>> = {};
    for (const nb of sql.all<any>('SELECT * FROM notebook')) {
      const got: Record<string, Level> = (out[nb.id] = {});
      if (nb.state === 'deleted') continue;
      const at = nb.space_id ? spaces.get(nb.space_id).collection_id : nb.collection_id;
      const chain = at ? [at, cols.get(at)].filter(Boolean) : [];
      for (const p of people) {
        let l: Level | undefined;
        for (const g of sql.all<any>('SELECT * FROM access_grant WHERE notebook_id = ?', nb.id)) {
          if (g.subject === `person:${p.id}`) l = best(l, g.level);
          if (g.subject.startsWith('role:') && holds(p, g.subject.slice(5))) l = best(l, g.level);
          const m = sql.one<any>('SELECT space_role FROM space_member WHERE space_id = ? AND person_id = ? AND ended_at IS NULL', nb.space_id, p.id);
          if (m && g.subject === `space:${nb.space_id}:${m.space_role}`) l = best(l, g.level);
        }
        for (const o of opens) {
          if (!chain.includes(o.collection_id) || !holds(p, o.role_id)) continue;
          const agreed = nb.kind === 'personal' ? sql.one<any>('SELECT level FROM role_agreed WHERE notebook_id = ? AND role_id = ?', nb.id, o.role_id)?.level : o.level;
          // A role that opens it from two collections counts at the higher of the two, no further than agreed.
          if (agreed) l = best(l, rank[agreed as Level] < rank[o.level as Level] ? agreed : o.level);
        }
        if (l) got[p.id] = l;
      }
    }
    return out;
  };

  it('after 250 random ones', async () => {
    const { s, admin, as, team, into, role, collection, notebook } = await org('business');
    let seed = 20270102;
    const rnd = (n: number) => ((seed = (Math.imul(seed, 1103515245) + 12345) >>> 0) >>> 8) % n;
    const pick = <T,>(x: readonly T[]): T => x[rnd(x.length)]!;
    const teams = [await team('T1'), await team('T2'), await team('T3')];
    const people: TestDevice[] = [];
    for (let i = 0; i < 6; i++) people.push(await into(pick(teams).code, `P${i}`));
    const books: { id: string; by: TestDevice }[] = [];
    for (let i = 0; i < 5; i++) books.push({ id: await notebook(people[i]!, `N${i}`), by: people[i]! });
    const top = [await collection('C1'), await collection('C2')];
    const cols = [...top, await collection('C3', top[0]), await collection('C4', top[1]), await collection('C5')];
    const roles = ['member', 'lead', 'guest', 'manager', await role('R1'), await role('R2', ['teams.make']), await role('R3')];
    const level = () => pick(['read', 'write'] as const);
    const some = <T,>(x: readonly T[], max: number) => [...new Set(Array.from({ length: rnd(max + 1) }, () => pick(x)))];
    const acts: (() => Promise<{ status: number }>)[] = [
      () => as(admin, 'PUT', `/api/v1/org/people/${pick(people).person!.id}/roles`, { roles: some(roles, 3) }),
      () => as(admin, 'PATCH', `/api/v1/org/roles/${pick(roles)}`, { opens: some(cols, 3).map((collection) => ({ collection, level: level() })) }),
      () => as(admin, 'PATCH', `/api/v1/org/roles/${pick(roles)}`, { can: some(PERMISSIONS, 5) }),
      () => as(admin, 'PUT', `/api/v1/notebooks/${pick(books).id}/collection`, { collection: pick([null, ...cols]) }),
      () => as(admin, 'PUT', `/api/v1/spaces/${pick(teams).id}/collection`, { collection: pick([null, ...cols]) }),
      () => as(admin, 'PATCH', `/api/v1/collections/${pick(cols)}`, { parent: pick([null, ...cols]) }),
      () => as(admin, 'PATCH', `/api/v1/org/people/${pick(people).person!.id}`, { role: pick(['lead', 'member']) }),
      () => as(admin, 'POST', `/api/v1/spaces/${pick(teams).id}/members`, { person: pick(people).person!.id, spaceRole: 'member' }),
      () => as(admin, 'DELETE', `/api/v1/spaces/${pick(teams).id}/members/${pick(people).person!.id}`),
      async () => {
        const b = pick(books);
        const open = ((await j(await b.by.signIn())).body.notebooks as any[]).find((n) => n.id === b.id)?.asks ?? [];
        return as(b.by, 'PUT', `/api/v1/notebooks/${b.id}/collection/agree`, { roles: open.map((o: any) => ({ role: o.role, level: pick(['read', o.level]) })) });
      },
      () => {
        const b = pick(books);
        return as(b.by, 'PUT', `/api/v1/notebooks/${b.id}/grants`, { grants: [{ subject: `person:${b.by.person!.id}`, level: 'manage' }, ...some(roles, 2).map((r) => ({ subject: `role:${r}`, level: level() }))] });
      },
      async () => {
        const c = pick(cols);
        const r = await as(admin, 'DELETE', `/api/v1/collections/${c}`);
        cols.splice(cols.indexOf(c), 1, await collection(`C${s.clock.now()}`));
        return r;
      },
    ];
    let did = 0;
    for (let i = 0; i < 250; i++) {
      if ((await pick(acts)()).status < 300) did++;
      const want = expected(s);
      for (const [id, people] of Object.entries(want)) expect(s.accessCopy(id).people, `step ${i}`).toEqual(people);
    }
    expect(did).toBeGreaterThan(120);
    settled(s);
  }, 60_000);
});
