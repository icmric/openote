import { expect, it } from 'vitest';
import { SIDES, TABLES, undecidedSettings } from '../src/org/kept-rules.js';
import { SETTINGS } from '../src/org/settings.js';
import { TestDevice, TestServer } from '@openote/testkit';
import { j } from './fixtures.js';
const DAY = 86_400_000;
async function mk() {
  const s = new TestServer(); s.keepsHistory = true;
  const { admin, recoveryCode } = await s.setUp('Alex', 'Notes') as any;
  s.clock.advance(15 * 60_000); await admin.signIn();
  const ask = async (d: TestDevice, m: string, p: string, b?: unknown) => (s.clock.advance(1), j(await d.req(m, p, b)));
  const member = async (name: string, role = 'lead') => {
    await admin.signIn();
    const c = await ask(admin, 'POST', '/api/v1/org/codes', { scope: 'staff' });
    const d = await s.device(); const r = await j(await d.join(c.body.short, name));
    await ask(admin, 'POST', `/api/v1/org/requests/${r.body.request}/approve`, {});
    await d.signIn();
    if (role !== 'lead') { const q = await ask(admin, 'PATCH', `/api/v1/org/people/${d.person!.id}`, { role, confirm: name }); if (q.status !== 200) console.log('role', q); }
    return d; };
  const sql = () => s.sqlOf('org', 'org');
  const settle = async () => { for (let i = 0; i < 80; i++) { await s.fetch('/.well-known/openote'); if (!s.blobs.items.has('org/rollback/pending')) return; s.clock.advance(1000); await s.runAlarms(); } throw new Error('never finished'); };
  const back = async (by: TestDevice, to: number) => { s.clock.advance(1); await by.signIn(); const r = await ask(by, 'POST', '/api/v1/org/rollback', { at: to, confirm: 'Notes' }); if (r.status !== 202) console.log('back', r); await settle(); return r; };
  const nb = async (d: TestDevice, title: string) => { await d.signIn(); const nid = crypto.randomUUID(); const r = await ask(d, 'POST', '/api/v1/notebooks', { id: nid, title, kind: 'personal' }); const i = nid ?? r.body.notebook?.id ?? r.body.notebook; if (!i) console.log('nb', JSON.stringify(r)); return i; };
  const mark = async () => { s.clock.advance(1); await admin.signIn(); await ask(admin, 'PATCH', '/api/v1/me', { name: 'Alex' }); s.clock.advance(DAY); const t = s.clock.now(); s.clock.advance(DAY); await admin.signIn(); await ask(admin, 'PATCH', '/api/v1/me', { name: 'Alex' }); return t; };
  const signsIn = async (d: TestDevice) => (s.clock.advance(1), (await d.signIn()).status === 200);
  return { s, admin, recoveryCode, ask, member, sql, back, nb, mark, signsIn };
}
const people = (x: any) => x.sql().all('SELECT name, role, status, trusted FROM person');

const put = (x: any, key: string, v: unknown) => x.sql().run('INSERT OR REPLACE INTO setting (key, value, updated_by, updated_at) VALUES (?, ?, NULL, ?)', key, JSON.stringify(v), x.s.clock.now());
const get = (x: any, key: string) => { const r = x.sql().one("SELECT value FROM setting WHERE key = ?", key); return r ? JSON.parse(r.value) : undefined; };
const count = (x: any, t: string) => (x.sql().all(`SELECT 1 FROM ${t}`) as unknown[]).length;

it('every setting and every table has been decided: what is held, or why there is nothing to hold', async () => {
  const x = await mk();
  expect(undecidedSettings()).toEqual([]);
  expect(Object.keys(SIDES).filter((k) => !(k in SETTINGS))).toEqual([]);
  const tables = (x.sql().all("SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'") as { name: string }[]).map((r) => r.name).sort();
  expect(tables.filter((t) => !(t in TABLES))).toEqual([]);
  expect(Object.keys(TABLES).filter((t) => !tables.includes(t))).toEqual([]);
});

it('ways to sign in that were turned off or tightened stay that way, and ones added since are gone', async () => {
  const x = await mk(); const q = () => x.sql();
  q().run("INSERT INTO signin_config (id, provider, tenant, client_id, client_secret, domains, required, updated_at) VALUES (1, 'google', '', 'c1', 's', '[\"a.edu\",\"b.edu\"]', 0, 1)");
  q().run("INSERT INTO signin_custom (id, issuer, client_id, label, domains, updated_at) VALUES (1, 'https://i', 'c', 'L', '[\"a.edu\"]', 1)");
  q().run("INSERT INTO signin_org (provider, tenant, added_at) VALUES ('microsoft', 't1', 1), ('microsoft', 't2', 1)");
  const r = crypto.randomUUID();
  q().run("INSERT INTO role (id, name, can, created_at, updated_at) VALUES (?, 'Aide', '[\"a\",\"b\"]', 1, 1)", r);
  q().run('INSERT INTO role_domain (domain, role_id, added_by, added_at) VALUES (?, ?, ?, 1), (?, ?, ?, 1)', 'a.edu', r, 'x', 'b.edu', r, 'x');
  const t = await x.mark();
  // After: one email ending dropped, the custom sign-in off, one tenant gone, the other role's rule replaced, a tick taken off.
  q().run("UPDATE signin_config SET domains = '[\"a.edu\"]'"); q().run('DELETE FROM signin_custom'); q().run("DELETE FROM signin_org WHERE tenant = 't1'");
  q().run('DELETE FROM role_domain WHERE domain = ?', 'b.edu'); q().run("UPDATE role SET can = '[\"a\"]'");
  await x.back(x.admin, t);
  expect(JSON.parse(q().one<any>('SELECT domains FROM signin_config').domains)).toEqual(['a.edu']);
  expect(count(x, 'signin_custom')).toBe(0);
  expect(q().all<any>('SELECT tenant FROM signin_org').map((v: any) => v.tenant)).toEqual(['t2']);
  expect(q().all<any>('SELECT domain FROM role_domain').map((v: any) => v.domain)).toEqual(['a.edu']);
  expect(JSON.parse(q().one<any>('SELECT can FROM role').can)).toEqual(['a']);
  const l = JSON.parse(q().one<any>("SELECT detail FROM audit WHERE action = 'server.rollback-kept' ORDER BY id DESC").detail);
  expect(l.rules).toBe(5);
});

it('a sign-in that is gone, or for another provider, does not come back; one turned on since is not carried', async () => {
  const x = await mk(); const q = () => x.sql();
  q().run("INSERT INTO signin_config (id, provider, tenant, client_id, client_secret, domains, required, updated_at) VALUES (1, 'google', '', 'c1', 's', '[]', 0, 1)");
  const t = await x.mark();
  q().run("UPDATE signin_config SET provider = 'microsoft', client_id = 'other', required = 1, domains = '[\"z.edu\"]'");
  await x.back(x.admin, t);
  expect(count(x, 'signin_config')).toBe(0);
  // The other way: nothing then, a sign-in set up since: it is in the later state only.
  const y = await mk(); const t2 = await y.mark();
  y.sql().run("INSERT INTO signin_config (id, provider, tenant, client_id, client_secret, domains, required, updated_at) VALUES (1, 'google', '', 'c1', 's', '[]', 1, 1)");
  await y.back(y.admin, t2);
  expect(count(y, 'signin_config')).toBe(0);
});

it('required sign-in is never turned on by going back, and one that would shut the admins out is not tightened', async () => {
  const x = await mk(); const q = () => x.sql(); const admin = q().one<any>("SELECT id FROM person WHERE role = 'admin'").id;
  q().run("INSERT INTO identity (provider, subject, person_id, email, created_at) VALUES ('google', 's', ?, 'alex@a.edu', 1)", admin);
  q().run("INSERT INTO signin_config (id, provider, tenant, client_id, client_secret, domains, required, updated_at) VALUES (1, 'google', '', 'c1', 's', '[\"a.edu\",\"b.edu\"]', 1, 1)");
  const t = await x.mark();
  q().run("UPDATE signin_config SET domains = '[\"b.edu\"]'");
  await x.back(x.admin, t);
  expect(JSON.parse(q().one<any>('SELECT domains FROM signin_config').domains)).toEqual(['a.edu', 'b.edu']);
  expect(JSON.parse(JSON.stringify(q().one<any>("SELECT detail FROM audit WHERE action = 'server.rollback-kept' ORDER BY id DESC").detail))).toContain('notCarriedRules');
  expect(await x.signsIn(x.admin)).toBe(true);
  // Off then, turned on since: it is off.
  const y = await mk(); y.sql().run("INSERT INTO signin_config (id, provider, tenant, client_id, client_secret, domains, required, updated_at) VALUES (1, 'google', '', 'c1', 's', '[\"a.edu\"]', 0, 1)");
  const t2 = await y.mark(); y.sql().run('UPDATE signin_config SET required = 1');
  await y.back(y.admin, t2);
  expect(y.sql().one<any>('SELECT required FROM signin_config').required).toBe(0);
});

it('settings keep the stricter of the two values, and a setting changed to the looser stays as it was', async () => {
  const x = await mk();
  put(x, 'web.allowed', true); put(x, 'panel.allowed', true); put(x, 'join.staffApproval', false); put(x, 'devices.max', 2); put(x, 'storage.limit.member', 5_000_000_000); put(x, 'spaces.cursors', 'everyone');
  const t = await x.mark();
  put(x, 'web.allowed', false); put(x, 'panel.allowed', false); put(x, 'join.staffApproval', true); put(x, 'devices.max', 1); put(x, 'storage.limit.member', 2_000_000_000); put(x, 'spaces.cursors', 'leads');
  put(x, 'links.allowed', false); put(x, 'devices.selfAdd', true);
  await x.back(x.admin, t);
  expect([get(x, 'web.allowed'), get(x, 'panel.allowed'), get(x, 'join.staffApproval'), get(x, 'devices.max'), get(x, 'storage.limit.member'), get(x, 'spaces.cursors')]).toEqual([false, false, true, 1, 2_000_000_000, 'leads']);
  // Loosened since, and stricter then: back to the strict value. Off then and on since: off.
  const y = await mk(); put(y, 'web.allowed', false); put(y, 'join.staffApproval', true); const t2 = await y.mark(); put(y, 'web.allowed', true); put(y, 'join.staffApproval', false);
  await y.back(y.admin, t2);
  expect([get(y, 'web.allowed'), get(y, 'join.staffApproval')]).toEqual([false, true]);
});

it('what new people get is the stricter role, and a role made since is not used', async () => {
  const x = await mk(); const r = crypto.randomUUID();
  x.sql().run("INSERT INTO role (id, name, can, created_at, updated_at) VALUES (?, 'Aide', '[]', 1, 1)", r);
  put(x, 'roles.default', 'lead'); const t = await x.mark(); put(x, 'roles.default', 'member');
  await x.back(x.admin, t);
  expect(get(x, 'roles.default')).toBe('member');
  const y = await mk(); put(y, 'roles.default', 'member'); const t2 = await y.mark();
  const r2 = crypto.randomUUID(); y.sql().run("INSERT INTO role (id, name, can, created_at, updated_at) VALUES (?, 'New', '[]', 1, 1)", r2); put(y, 'roles.default', r2);
  await y.back(y.admin, t2);
  expect(get(y, 'roles.default')).toBe('member');
});

it('what a role opens, taken away since, stays taken away', async () => {
  const x = await mk(); const r = crypto.randomUUID(); const c = crypto.randomUUID(); const c2 = crypto.randomUUID();
  x.sql().run("INSERT INTO role (id, name, can, created_at, updated_at) VALUES (?, 'Aide', NULL, 1, 1)", r);
  x.sql().run("INSERT INTO collection (id, name, created_by, created_at, updated_at) VALUES (?, 'A', 'x', 1, 1), (?, 'B', 'x', 1, 1)", c, c2);
  x.sql().run("INSERT INTO role_collection (collection_id, role_id, level, given_by, given_at) VALUES (?, ?, 'write', 'x', 1), (?, ?, 'write', 'x', 1)", c, r, c2, r);
  const t = await x.mark();
  x.sql().run('DELETE FROM role_collection WHERE collection_id = ?', c); x.sql().run("UPDATE role_collection SET level = 'read' WHERE collection_id = ?", c2);
  await x.back(x.admin, t);
  expect(x.sql().all<any>('SELECT collection_id, level FROM role_collection')).toEqual([{ collection_id: c2, level: 'read' }]);
});
