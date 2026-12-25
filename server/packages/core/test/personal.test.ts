// "Just me" servers and sharing a notebook (docs/server/14). Step 8a: the organisation kind, its
// settings, and the migration that makes room for it without losing what a server already holds.
import { describe, expect, it } from 'vitest';
import { NodeSql, TestServer, TEST_SECRETS } from '@openote/testkit';
import { migrate } from '@openote/core';
import { ORG_MIGRATIONS } from '../src/org/schema.js';
import { SETTINGS, setting } from '../src/org/settings.js';
import { validate } from '@openote/protocol';
import { aClass, j } from './fixtures.js';

describe('a "Just me" server (14 §3.1)', () => {
  it('is set up like any other, and its owner can keep and share their own notebooks', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp('Eric', "Eric's notebooks", 'personal');
    const wk = await j(await s.fetch('/.well-known/openote'));
    expect(wk.body.kind).toBe('personal');
    const session = await j(await admin.signIn());
    expect(session.body.org.kind).toBe('personal');
    expect(session.body.devices.max).toBe(10);
    const nb = crypto.randomUUID();
    const made = await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' });
    expect(made.status).toBe(201);
  });

  it('a person can rename themselves, and People shows the new name', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp('Razer', 'Mine', 'personal');
    await admin.signIn();
    const r = await j(await admin.req('PATCH', '/api/v1/me', { name: '  Eric ' }));
    expect(r.status).toBe(200);
    expect(r.body.name).toBe('Eric');
    const again = await j(await admin.signIn());
    expect(again.body.person.name).toBe('Eric');
    const people = await j(await admin.req('GET', '/api/v1/org/people'));
    expect(JSON.stringify(people.body)).toContain('Eric');
    expect(JSON.stringify(people.body)).not.toContain('Razer');
    // An empty name is refused, and the role cannot be changed this way.
    expect((await admin.req('PATCH', '/api/v1/me', { name: '   ' })).status).toBe(400);
  });

  it('has its own defaults: no classes, sharing on, 5 GB for each person shared with', () => {
    expect(SETTINGS['spaces.whoCreates']!.personal).toBe('admins');
    expect(SETTINGS['personal.membersMayShare']!.personal).toBe(true);
    expect(SETTINGS['storage.limit.member']!.personal).toBe(5_000_000_000);
    expect(SETTINGS['storage.limit.lead']!.personal).toBe(null);
    // Every setting has a value for every kind.
    for (const [key, v] of Object.entries(SETTINGS)) expect(Object.keys(v).filter((k) => k !== 'organisation').sort(), key).toEqual(['business', 'personal', 'school']);
  });

  it('an unknown kind from the form is an organisation, never something guessed', async () => {
    const s = new TestServer();
    const r = await s.fetch('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ code: TEST_SECRETS.SETUP_TOKEN, kind: 'club', name: 'R', timeZone: 'UTC', updatesTime: '00:00', adminName: 'A', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: 'true' }).toString(),
    });
    expect(r.status).toBe(201);
    expect((await j(await s.fetch('/.well-known/openote'))).body.kind).toBe('organisation');
  });
});

describe('setup: an organisation, apart or together', () => {
  const run = async (extra: Record<string, string>) => {
    const s = new TestServer();
    const r = await s.fetch('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ code: TEST_SECRETS.SETUP_TOKEN, kind: 'organisation', name: 'R', timeZone: 'UTC', updatesTime: '00:00', adminName: 'A', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: 'true', ...extra }).toString(),
    });
    expect(r.status).toBe(201);
    return s;
  };
  const value = (s: TestServer, key: string): unknown => {
    const sql = s.sqlOf('org', 'org');
    const row = sql.one<{ value: string }>('SELECT value FROM setting WHERE key = ?', key);
    return row ? JSON.parse(row.value) : undefined;
  };
  it('starts careful: members apart, links off', async () => {
    const s = await run({});
    // Nothing is written: the careful answers are what an organisation has by default.
    expect(value(s, 'links.allowed')).toBeUndefined();
    expect(value(s, 'spaces.membersSeeEachOther')).toBeUndefined();
  });
  it('"Together" lets members see each other and share links', async () => {
    const s = await run({ together: 'true' });
    expect(value(s, 'links.allowed')).toBe(true);
    expect(value(s, 'spaces.membersSeeEachOther')).toBe(true);
    expect(value(s, 'personal.membersMayShare')).toBe(true);
    expect(value(s, 'spaces.cursors')).toBe('everyone');
  });
});

describe('migration 4 (14 §3.1, §3.2)', () => {
  it('keeps an existing organisation, its codes and its join requests, foreign keys and all', () => {
    const sql = new NodeSql();
    expect(migrate(sql, ORG_MIGRATIONS.slice(0, 3))).toBe(3);
    sql.run("INSERT INTO org (id, name, kind, time_zone, locale, created_at, updated_at) VALUES ('o', 'Riverside', 'school', 'UTC', 'en-AU', 1, 1)");
    sql.run("INSERT INTO code (id, scope, short, token_hash, state, created_by, created_at) VALUES ('c1', 'staff', 'ABCDEFGH', x'01', 'active', 'p', 1)");
    sql.run("INSERT INTO join_request (id, code_id, device_id, public_key, name, platform, app_version, state, created_at) VALUES ('j1', 'c1', 'd', x'02', 'Sam', 'windows', '1.0.4', 'pending', 1)");

    expect(migrate(sql, ORG_MIGRATIONS)).toBe(ORG_MIGRATIONS.length);
    expect(sql.one<{ kind: string; name: string }>('SELECT kind, name FROM org')).toEqual({ kind: 'organisation', name: 'Riverside' });
    expect(sql.one<{ short: string }>("SELECT short FROM code WHERE id = 'c1'")?.short).toBe('ABCDEFGH');
    expect(sql.one<{ name: string }>("SELECT name FROM join_request WHERE id = 'j1'")?.name).toBe('Sam');
    expect(sql.all('PRAGMA foreign_key_check')).toEqual([]);

    // The new shapes are allowed, and the old rules still hold.
    sql.run("UPDATE org SET kind = 'personal'");
    sql.run("INSERT INTO code (id, scope, notebook_id, level, mode, short, token_hash, state, created_by, created_at) VALUES ('c2', 'notebook', 'n', 'read', 'approve', 'JKMNPQRS', x'03', 'active', 'p', 1)");
    // Migration 8 adds 'manage' to a code's levels; anything else still fails.
    sql.run("INSERT INTO code (id, scope, notebook_id, level, short, token_hash, state, created_by, created_at) VALUES ('c3', 'notebook', 'n', 'manage', 'TUVWXYZ2', x'04', 'active', 'p', 1)");
    expect(() => sql.run("INSERT INTO code (id, scope, notebook_id, level, short, token_hash, state, created_by, created_at) VALUES ('c4', 'notebook', 'n', 'owner', 'ABCDEFG2', x'05', 'active', 'p', 1)")).toThrow();
    expect(() => sql.run("INSERT INTO join_request (id, code_id, device_id, public_key, name, platform, app_version, state, created_at) VALUES ('j2', 'nope', 'd', x'02', 'Sam', 'w', '1', 'pending', 1)")).toThrow();
    expect(sql.all("SELECT name FROM sqlite_master WHERE name LIKE '%_v4%' OR name LIKE '%_v8%'")).toEqual([]);
  });
});

async function eric() {
  const s = new TestServer();
  const { admin } = await s.setUp('Eric', "Eric's notebooks", 'personal');
  const nb = crypto.randomUUID();
  expect((await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' })).status).toBe(201);
  const code = async (level: 'read' | 'write' | 'manage', mode?: 'approve' | 'open') => {
    const r = await j(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level, ...(mode ? { mode } : {}) }));
    expect(r.status).toBe(201);
    expect(validate('management', 'code', r.body)).toEqual([]);
    return r.body;
  };
  const ask = async (short: string, name: string) => {
    const d = await s.device();
    s.clock.advance(1);
    const r = await j(await d.join(short, name));
    return { d, r };
  };
  return { s, admin, nb, code, ask };
}

describe('sharing a notebook with a code (14 §3.2, §3.3)', () => {
  it('a code says what it shares before anything is sent, and the owner lets each person in', async () => {
    const { s, admin, nb, code, ask } = await eric();
    const c = await code('read');
    expect(c.mode).toBe('approve');
    const look = await j(await s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: c.short }) }));
    expect(look.status).toBe(200);
    expect(validate('http', 'lookup', look.body)).toEqual([]);
    expect(look.body).toMatchObject({ scope: 'notebook', org: "Eric's notebooks", notebook: { title: 'Recipes', owner: 'Eric' }, level: 'read', mode: 'approve', open: true });

    const { d: sam, r } = await ask(c.short, 'Sam');
    expect(r.body.state).toBe('pending');
    const shared = await j(await admin.req('GET', `/api/v1/notebooks/${nb}/sharing`));
    expect(validate('management', 'sharing', shared.body)).toEqual([]);
    expect(shared.body.requests.map((x: { name: string }) => x.name)).toEqual(['Sam']);
    // The owner's own request list shows it too, with what it is for.
    const listed = await j(await admin.req('GET', '/api/v1/org/requests'));
    expect(listed.body.items[0]).toMatchObject({ scope: 'notebook', notebook: nb, level: 'read' });

    expect((await admin.req('POST', `/api/v1/org/requests/${r.body.request}/approve`, {})).status).toBe(200);
    expect((await sam.signIn()).status).toBe(200);
    expect(s.accessCopy(nb).people[sam.person!.id]).toBe('read');
    s.clock.advance(1);
    const after = await j(await admin.req('GET', `/api/v1/notebooks/${nb}/sharing`));
    expect(after.body.people.map((p: { name: string; level: string; owner: boolean }) => [p.name, p.level, p.owner])).toEqual([
      ['Eric', 'manage', true],
      ['Sam', 'read', false],
    ]);
  });

  it('an open code lets people straight in; a new code stops the old one', async () => {
    const { s, nb, code, ask } = await eric();
    const first = await code('write', 'open');
    const { d: kim, r } = await ask(first.short, 'Kim');
    expect(r.body.state).toBe('approved');
    expect((await kim.signIn()).status).toBe(200);
    expect(s.accessCopy(nb).people[kim.person!.id]).toBe('write');
    await code('write', 'open');
    const late = await ask(first.short, 'Lou');
    expect(late.r.body.error).toBe('code_closed');
  });

  it('the owner changes a level, removes a person, or stops sharing, and access follows at once', async () => {
    const { s, admin, nb, code, ask } = await eric();
    const c = await code('write', 'open');
    const people = [];
    for (const name of ['Kim', 'Lou']) {
      const { d } = await ask(c.short, name);
      await d.signIn();
      people.push(d);
    }
    const [kim, lou] = people as [Awaited<ReturnType<typeof ask>>['d'], Awaited<ReturnType<typeof ask>>['d']];
    s.clock.advance(1);
    expect((await admin.req('PATCH', `/api/v1/notebooks/${nb}/people/${kim.person!.id}`, { level: 'read' })).status).toBe(200);
    expect(s.accessCopy(nb).people[kim.person!.id]).toBe('read');
    expect((await admin.req('DELETE', `/api/v1/notebooks/${nb}/people/${kim.person!.id}`)).status).toBe(200);
    expect(s.accessCopy(nb).people[kim.person!.id]).toBeUndefined();
    // Nobody may change the owner's access.
    expect((await admin.req('DELETE', `/api/v1/notebooks/${nb}/people/${admin.person!.id}`)).status).toBe(403);

    const waiting = await code('read');
    const pending = await ask(waiting.short, 'Max');
    expect(pending.r.body.state).toBe('pending');
    s.clock.advance(1);
    expect((await admin.req('POST', `/api/v1/notebooks/${nb}/stop-sharing`, {})).status).toBe(200);
    const copy = s.accessCopy(nb).people;
    expect(copy[lou.person!.id]).toBeUndefined();
    expect(copy[admin.person!.id]).toBe('manage');
    expect((await j(await pending.d.req('GET', `/api/v1/join/${pending.r.body.request}`, undefined, { session: false }))).body.state).toBe('declined');
    expect((await ask(c.short, 'Ned')).r.body.error).toBe('code_closed');
  });

  it('only the notebook\'s manager sees or changes its sharing; to others it does not exist', async () => {
    const { s, nb, code, ask } = await eric();
    const c = await code('write', 'open');
    const { d: kim } = await ask(c.short, 'Kim');
    await kim.signIn();
    s.clock.advance(1);
    expect((await kim.req('GET', `/api/v1/notebooks/${nb}/sharing`)).status).toBe(404);
    expect((await kim.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write' })).status).toBe(404);
    expect((await kim.req('POST', `/api/v1/notebooks/${nb}/stop-sharing`, {})).status).toBe(404);
    // Write is the most a share gives: manage stays the owner's alone.
    expect((await kim.req('PATCH', `/api/v1/notebooks/${nb}/people/${kim.person!.id}`, { level: 'write' })).status).toBe(404);
  });

  it('Can manage: only the owner gives it; a manager shares, but cannot give manage or touch the owner (S-R1)', async () => {
    const { s, admin, nb, code, ask } = await eric();
    const m = await code('manage', 'open');
    const { d: teacher } = await ask(m.short, 'Ms Patel');
    await teacher.signIn();
    s.clock.advance(1);
    expect(s.accessCopy(nb).people[teacher.person!.id]).toBe('manage');
    // A manager sees the sharing and makes a view code...
    expect((await teacher.req('GET', `/api/v1/notebooks/${nb}/sharing`)).status).toBe(200);
    expect((await teacher.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'read' })).status).toBe(201);
    // ...but cannot hand out manage, or change the owner.
    expect((await teacher.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'manage' })).status).toBe(403);
    expect((await teacher.req('DELETE', `/api/v1/notebooks/${nb}/people/${admin.person!.id}`)).status).toBe(403);
    expect(s.accessCopy(nb).people[admin.person!.id]).toBe('manage');
    // The owner can still take it back.
    expect((await admin.req('PATCH', `/api/v1/notebooks/${nb}/people/${teacher.person!.id}`, { level: 'write' })).status).toBe(200);
    expect(s.accessCopy(nb).people[teacher.person!.id]).toBe('write');
  });

  it('a manager cannot change who manages through the grants route either', async () => {
    const { s, admin, nb, code, ask } = await eric();
    const m = await code('manage', 'open');
    const { d: teacher } = await ask(m.short, 'Ms Patel');
    await teacher.signIn();
    s.clock.advance(1);
    const grants = (await j(await teacher.req('GET', `/api/v1/notebooks/${nb}/grants`))).body.grants as { subject: string; level: string }[];
    const without = grants.filter((g) => g.subject !== `person:${admin.person!.id}`);
    expect((await j(await teacher.req('PUT', `/api/v1/notebooks/${nb}/grants`, { grants: without }))).status).toBe(403);
    expect(s.accessCopy(nb).people[admin.person!.id]).toBe('manage');
  });

  it('someone who already has the notebook is told so, not added twice', async () => {
    const { nb, code, ask, s } = await eric();
    const c = await code('write', 'open');
    const { d: kim } = await ask(c.short, 'Kim');
    await kim.signIn();
    const viewCode = await code('read', 'open');
    s.clock.advance(1);
    const again = await j(await kim.join(viewCode.short, 'Kim'));
    expect(again.body.error).toBe('already_member');
    expect(s.accessCopy(nb).people[kim.person!.id]).toBe('write');
  });

  it('share codes are only for a "Just me" server in this round', async () => {
    const { admin } = await aClass();
    const nb = crypto.randomUUID();
    expect((await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Mine', kind: 'personal' })).status).toBe(201);
    expect((await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'read' })).status).toBe(403);
  });
});

describe('who adds notebooks to a "Just me" server (owner, 19 Dec 2026)', () => {
  it('only the owner, until the owner lets others', async () => {
    const { s, admin, code, ask } = await eric();
    const c = await code('write', 'open');
    const { d: kim } = await ask(c.short, 'Kim');
    expect((await kim.signIn()).status).toBe(200);
    const add = () => {
      s.clock.advance(1);
      return kim.req('POST', '/api/v1/notebooks', { id: crypto.randomUUID(), title: 'Kim’s notes', kind: 'personal' });
    };
    const refused = await j(await add());
    expect(refused.status).toBe(403);
    expect(refused.body.reason).toBe('owner_only');

    // The setting, as the app reads it: off by default here.
    s.clock.advance(1);
    const before = await j(await admin.req('GET', '/api/v1/org/settings'));
    expect(validate('management', 'settings', before.body)).toEqual([]);
    expect(before.body['personal.othersMayAdd']).toEqual({ value: false, default: false, changed: false, editable: true });

    s.clock.advance(1);
    const on = await j(await admin.req('PATCH', '/api/v1/org/settings', { 'personal.othersMayAdd': true }));
    expect(on.status).toBe(200);
    expect(on.body['personal.othersMayAdd']).toMatchObject({ value: true, changed: true });
    expect((await add()).status).toBe(201);
  });

  it('only admins change settings, and only the ones offered, with the right kind of value', async () => {
    const { s, admin, code, ask } = await eric();
    const c = await code('write', 'open');
    const { d: kim } = await ask(c.short, 'Kim');
    expect((await kim.signIn()).status).toBe(200);
    s.clock.advance(1);
    expect((await kim.req('GET', '/api/v1/org/settings')).status).toBe(403);
    s.clock.advance(1);
    expect((await kim.req('PATCH', '/api/v1/org/settings', { 'personal.othersMayAdd': true })).status).toBe(403);
    s.clock.advance(1);
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'personal.othersMayAdd': 'yes' })).status).toBe(400);
    s.clock.advance(1);
    // One wrong key changes nothing, not even the right one beside it.
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'personal.othersMayAdd': true, 'devices.max': 50 })).status).toBe(400);
    s.clock.advance(1);
    const now = await j(await admin.req('GET', '/api/v1/org/settings'));
    expect(now.body['personal.othersMayAdd'].value).toBe(false);
  });

  it('school and business servers are not changed by it', () => {
    expect(SETTINGS['personal.othersMayAdd']).toEqual({ school: true, business: true, personal: false });
  });
});

describe('private or discoverable notebooks (owner, 19 Dec 2026; 14 §3.6)', () => {
  async function withKim() {
    const e = await eric();
    const c = await e.code('read', 'open');
    const { d: kim } = await e.ask(c.short, 'Kim');
    expect((await kim.signIn()).status).toBe(200);
    const second = crypto.randomUUID();
    e.s.clock.advance(1);
    expect((await e.admin.req('POST', '/api/v1/notebooks', { id: second, title: 'Holidays', kind: 'personal' })).status).toBe(201);
    const as = async (dev: typeof kim, method: string, path: string, body?: unknown) => {
      e.s.clock.advance(1);
      return j(await dev.req(method, path, body));
    };
    return { ...e, kim, second, as };
  }

  it('a new notebook is private: nobody else sees it, or can join it', async () => {
    const { kim, admin, second, as } = await withKim();
    expect((await as(kim, 'GET', '/api/v1/discover')).body.items).toEqual([]);
    expect((await as(kim, 'POST', `/api/v1/notebooks/${second}/join`, {})).status).toBe(404);
    expect((await as(admin, 'GET', `/api/v1/notebooks/${second}/sharing`)).body.discover).toBe(null);
  });

  it('discoverable, asking the owner: listed, the person waits, the owner lets them in', async () => {
    const { s, kim, admin, second, as } = await withKim();
    const put = await as(admin, 'PUT', `/api/v1/notebooks/${second}/discover`, { discoverable: true, level: 'write', mode: 'approve' });
    expect(put.body.discover).toEqual({ level: 'write', mode: 'approve' });
    const shared = await as(admin, 'GET', `/api/v1/notebooks/${second}/sharing`);
    expect(validate('management', 'sharing', shared.body)).toEqual([]);
    // The discover code is never shown as a share code.
    expect(shared.body.codes).toEqual([]);

    const list = await as(kim, 'GET', '/api/v1/discover');
    expect(list.body.items).toEqual([{ id: second, title: 'Holidays', owner: 'Eric', level: 'write', mode: 'approve', have: null, waiting: false }]);
    const asked = await as(kim, 'POST', `/api/v1/notebooks/${second}/join`, {});
    expect(asked.status).toBe(201);
    expect(asked.body.state).toBe('pending');
    expect((await as(kim, 'GET', '/api/v1/discover')).body.items[0].waiting).toBe(true);
    // Asking twice is the same request.
    expect((await as(kim, 'POST', `/api/v1/notebooks/${second}/join`, {})).body.request).toBe(asked.body.request);

    const reqs = await as(admin, 'GET', `/api/v1/notebooks/${second}/sharing`);
    expect(reqs.body.requests.map((r: { name: string }) => r.name)).toEqual(['Kim']);
    expect((await as(admin, 'POST', `/api/v1/org/requests/${asked.body.request}/approve`, {})).status).toBe(200);
    expect(s.accessCopy(second).people[kim.person!.id]).toBe('write');
    const after = await as(kim, 'GET', '/api/v1/discover');
    expect(after.body.items[0]).toMatchObject({ have: 'write', waiting: false });
    expect((await as(kim, 'POST', `/api/v1/notebooks/${second}/join`, {})).body.error).toBe('already_member');
  });

  it('discoverable and open: anyone on the server is in at once', async () => {
    const { s, kim, admin, second, as } = await withKim();
    await as(admin, 'PUT', `/api/v1/notebooks/${second}/discover`, { discoverable: true, level: 'read', mode: 'open' });
    const r = await as(kim, 'POST', `/api/v1/notebooks/${second}/join`, {});
    expect(r.body.state).toBe('approved');
    expect(s.accessCopy(second).people[kim.person!.id]).toBe('read');
  });

  it('back to private: no longer listed or joinable, and those in keep it', async () => {
    const { s, kim, admin, second, as } = await withKim();
    await as(admin, 'PUT', `/api/v1/notebooks/${second}/discover`, { discoverable: true, level: 'read', mode: 'open' });
    await as(kim, 'POST', `/api/v1/notebooks/${second}/join`, {});
    expect((await as(admin, 'PUT', `/api/v1/notebooks/${second}/discover`, { discoverable: false })).body.discover).toBe(null);
    expect((await as(kim, 'GET', '/api/v1/discover')).body.items).toEqual([]);
    expect(s.accessCopy(second).people[kim.person!.id]).toBe('read');
  });

  it('only the notebook’s manager changes it, and its code cannot be typed or linked', async () => {
    const { s, kim, admin, second, as } = await withKim();
    expect((await as(kim, 'PUT', `/api/v1/notebooks/${second}/discover`, { discoverable: true })).status).toBe(404);
    await as(admin, 'PUT', `/api/v1/notebooks/${second}/discover`, { discoverable: true, level: 'read', mode: 'open' });
    const row = s.sqlOf('org', 'org').one<{ short: string }>("SELECT short FROM code WHERE discover = 1 AND state = 'active'");
    expect(row).toBeTruthy();
    const look = await s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: row!.short }) });
    expect(look.status).toBe(404);
    // Stop sharing ends it too.
    await as(admin, 'POST', `/api/v1/notebooks/${second}/stop-sharing`, {});
    expect((await as(kim, 'GET', '/api/v1/discover')).body.items).toEqual([]);
  });
});

describe('how many devices one person may use (owner, 19 Dec 2026)', () => {
  it('ten on a "Just me" server, and its owner can change it', async () => {
    const { s, admin } = await eric();
    s.clock.advance(1);
    const got = await j(await admin.req('GET', '/api/v1/org/settings'));
    expect(got.body['devices.max']).toMatchObject({ value: 10, default: 10, editable: true });
    s.clock.advance(1);
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'devices.max': 0 })).status).toBe(400);
    s.clock.advance(1);
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'devices.max': 2.5 })).status).toBe(400);
    s.clock.advance(1);
    const set = await j(await admin.req('PATCH', '/api/v1/org/settings', { 'devices.max': 3 }));
    expect(set.body['devices.max']).toMatchObject({ value: 3, changed: true });
    s.clock.advance(1);
    expect((await j(await admin.req('GET', '/api/v1/me/devices'))).body.max).toBe(3);
  });
});

describe('a device names itself when it joins (owner, 19 Dec 2026)', () => {
  it('Your devices shows the name it gave, or its platform when it gave none', async () => {
    const { s, admin } = await eric();
    s.clock.advance(1);
    const code = await j(await admin.req('POST', '/api/v1/me/devices'));
    const laptop = await s.device();
    s.clock.advance(1);
    expect((await j(await laptop.join(code.body.code, 'Eric', { label: 'Uni laptop' }))).body.state).toBe('approved');
    expect((await laptop.signIn()).status).toBe(200);
    s.clock.advance(1);
    const mine = await j(await laptop.req('GET', '/api/v1/me/devices'));
    const labels = mine.body.items.map((d: { label: string; this: boolean }) => [d.label, d.this]);
    expect(labels).toContainEqual(['Uni laptop', true]);
    expect(labels.filter((x: [string, boolean]) => !x[1]).length).toBe(1);
  });
});

describe('the limit for people a Just me server is shared with (owner, 22 Dec 2026)', () => {
  const put = (s: TestServer, who: string, bytes: number) => s.sqlOf('org', 'org').run('UPDATE person SET storage_limit = ? WHERE id = ?', bytes, who);

  it('applies to a shared person at 5 GB, never to the owner, and an admin can change it', async () => {
    const { s, admin, nb, code, ask } = await eric();
    const c = await code('write', 'open');
    const { d: sam } = await ask(c.short, 'Sam');
    await sam.signIn();
    const q = async (who: string) => (await j(await s.call('org', 'org', new Request(`https://internal/api/v1/org/_quota?person=${who}`, { headers: { 'Openote-Internal-caller': 'notebook' } })))).body;
    expect((await q(sam.person!.id)).limit).toBe(5_000_000_000);
    expect((await q(admin.person!.id)).limit).toBe(null);
    const set = await admin.req('PATCH', '/api/v1/org/settings', { 'storage.limit.member': 2_000_000 });
    expect(set.status).toBe(200);
    expect((await q(sam.person!.id)).limit).toBe(2_000_000);
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'storage.limit.member': 10 })).status).toBe(400);
    void nb;
  });

  it('someone already over it keeps everything they have: only new writing is refused, and a resend is still answered', async () => {
    const { s, admin, nb, code, ask } = await eric();
    const c = await code('write', 'open');
    const { d: sam } = await ask(c.short, 'Sam');
    await sam.signIn();
    const body = new TextEncoder().encode('{"a":1}\n');
    expect((await j(await sam.push(nb, body, { firstSeq: 1 }))).body.t).toBe('ack');
    put(s, sam.person!.id, 1_000_000);
    s.sqlOf('org', 'org').run('INSERT INTO usage (person_id, notebook_id, log_bytes, file_bytes) VALUES (?, ?, ?, 0) ON CONFLICT DO NOTHING', sam.person!.id, nb, 9_000_000);
    s.clock.advance(120_000);
    const more = new TextEncoder().encode('{"a":2}\n');
    expect((await j(await sam.push(nb, more, { firstSeq: 2 }))).body).toMatchObject({ t: 'nack', error: 'over_limit' });
    expect((await j(await sam.push(nb, body, { firstSeq: 1 }))).body.t).toBe('ack');
    const seen = await sam.since(nb);
    expect(seen.frames.some((f) => f.header.t === 'batch')).toBe(true);
    // The owner can still write.
    expect((await j(await admin.push(nb, body, { firstSeq: 1 }))).body.t).toBe('ack');
  });
});

describe('migration 15: one kind of organisation', () => {
  const run = (kind: string) => {
    const sql = new NodeSql();
    expect(migrate(sql, ORG_MIGRATIONS.slice(0, 14))).toBe(14);
    sql.run(`INSERT INTO org (id, name, kind, time_zone, locale, created_at, updated_at) VALUES ('o', 'X', '${kind}', 'UTC', 'en-AU', 1, 1)`);
    expect(migrate(sql, ORG_MIGRATIONS)).toBe(ORG_MIGRATIONS.length);
    expect(sql.all('PRAGMA foreign_key_check')).toEqual([]);
    return sql;
  };
  it('a business server keeps every answer it had', () => {
    const sql = run('business');
    expect(sql.one<{ kind: string }>('SELECT kind FROM org')?.kind).toBe('organisation');
    for (const k of ['spaces.membersSeeEachOther', 'personal.membersMayShare', 'links.allowed']) expect(setting<boolean>(sql, 'organisation', k), k).toBe(true);
    expect(setting<string>(sql, 'organisation', 'spaces.cursors')).toBe('everyone');
    expect(setting<boolean>(sql, 'organisation', 'spaces.submitting')).toBe(false);
  });
  it('a school server keeps its 1 GB and its other answers, and an admin change survives', () => {
    const sql = new NodeSql();
    migrate(sql, ORG_MIGRATIONS.slice(0, 14));
    sql.run("INSERT INTO org (id, name, kind, time_zone, locale, created_at, updated_at) VALUES ('o', 'X', 'school', 'UTC', 'en-AU', 1, 1)");
    sql.run("INSERT INTO setting (key, value, updated_by, updated_at) VALUES ('links.allowed', 'true', 'a', 5)");
    migrate(sql, ORG_MIGRATIONS);
    expect(setting<number>(sql, 'organisation', 'storage.limit.member')).toBe(1_000_000_000);
    expect(setting<boolean>(sql, 'organisation', 'links.allowed')).toBe(true);
    expect(setting<boolean>(sql, 'organisation', 'spaces.membersSeeEachOther')).toBe(false);
  });
  it('a new organisation starts careful: members apart, links off, 5 GB', () => {
    const sql = run('school');
    sql.run('DELETE FROM setting');
    expect(setting<boolean>(sql, 'organisation', 'links.allowed')).toBe(false);
    expect(setting<boolean>(sql, 'organisation', 'spaces.membersSeeEachOther')).toBe(false);
    expect(setting<number>(sql, 'organisation', 'storage.limit.member')).toBe(5_000_000_000);
  });
});
