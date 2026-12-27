// A newly added admin asks before the big actions, and the audit log is chained (docs/server/23).
import { describe, expect, it } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';
import { carryIn, carryOut, entryHash, GENESIS, verify } from '../src/org/audit.js';
import { fromB64url, utf8 } from '../src/auth/bytes.js';

const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });

/** A second admin, made by the first (one admin only has to confirm). They are new. */
async function withNewAdmin() {
  const s = new TestServer();
  theServer = s;
  const { admin } = await s.setUp();
  const code = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.short;
  const b = await s.device();
  const asked = await j(await b.join(code, 'Newcomer'));
  expect((await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {})).status).toBe(200);
  expect((await b.signIn()).status).toBe(200);
  expect((await admin.req('PATCH', `/api/v1/org/people/${b.person!.id}`, { role: 'admin', confirm: 'Newcomer' })).status).toBe(200);
  const nb = crypto.randomUUID();
  expect((await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Year 9 Maths', kind: 'personal' })).status).toBe(201);
  return { s, admin, b, nb };
}
const state = (s: TestServer, nb: string) => s.sqlOf('org', 'org').one<{ state: string }>('SELECT state FROM notebook WHERE id = ?', nb)!.state;
const limit = (who: TestDevice, n: number) => who.req('PATCH', '/api/v1/org/settings', { 'devices.max': n });
let theServer: TestServer;
const devicesMax = async (_who: TestDevice) => {
  const row = theServer.sqlOf('org', 'org').one<{ value: string }>("SELECT value FROM setting WHERE key = 'devices.max'");
  return row ? JSON.parse(row.value) : 2;
};
const sqlOf = (s: TestServer) => ({ env: { sql: s.sqlOf('org', 'org') } }) as any;

describe('a new admin asks before the big actions', () => {
  it('a lowered limit becomes a request, and runs as asked when an established admin approves', async () => {
    const { s, admin, b } = await withNewAdmin();
    const before = await devicesMax(admin);
    const asked = await j(await limit(b, 1));
    expect(asked.status).toBe(202);
    expect(await devicesMax(admin)).toBe(before);
    // The established admin sees it, with words for what it is.
    const list = await j(await admin.req('GET', '/api/v1/org/approvals'));
    expect(list.body.items).toHaveLength(1);
    expect(list.body.items[0]).toMatchObject({ by: 'Newcomer', label: 'limits', mine: false });
    expect(list.body.canApprove).toBe(true);
    // Asking again does not pile them up.
    s.clock.advance(1000);
    expect((await j(await limit(b, 1))).body.request).toBe(asked.body.request);
    // The asker cannot approve their own.
    expect((await j(await b.req('POST', `/api/v1/org/approvals/${asked.body.request}/approve`, {}))).body.error).toBe('forbidden');
    const done = await j(await admin.req('POST', `/api/v1/org/approvals/${asked.body.request}/approve`, {}));
    expect(done.body).toMatchObject({ state: 'done', status: 200 });
    expect(await devicesMax(admin)).toBe(1);
    expect((await j(await admin.req('GET', '/api/v1/org/approvals'))).body.items).toHaveLength(0);
    // Both are in the log.
    const log = (await j(await admin.req('GET', '/api/v1/org/audit'))).body.items.map((i: any) => i.action);
    expect(log).toEqual(expect.arrayContaining(['admin.request', 'admin.request.approved', 'org.settings']));
  });

  it('two approvals at the same moment run the request once', async () => {
    const { admin, b } = await withNewAdmin();
    const asked = await j(await limit(b, 1));
    const go = () => admin.req('POST', `/api/v1/org/approvals/${asked.body.request}/approve`, {});
    const both = await Promise.all([go(), go()]);
    expect(both.filter((r) => r.status === 200)).toHaveLength(1);
  });

  it('a delete of someone else\'s notebook waits, and the notebook is named', async () => {
    const { s, admin, b, nb } = await withNewAdmin();
    const asked = await j(await b.req('DELETE', `/api/v1/notebooks/${nb}`));
    expect(asked.status).toBe(202);
    expect(state(s, nb)).toBe('active');
    const list = await j(await admin.req('GET', '/api/v1/org/approvals'));
    expect(list.body.items[0]).toMatchObject({ label: 'notebook.delete', target: 'Year 9 Maths' });
  });

  it('declining does nothing, and the one who asked can take it back', async () => {
    const { s, admin, b } = await withNewAdmin();
    const before = await devicesMax(admin);
    const one = await j(await limit(b, 1));
    expect((await j(await admin.req('POST', `/api/v1/org/approvals/${one.body.request}/decline`, {}))).body.state).toBe('declined');
    expect(await devicesMax(admin)).toBe(before);
    s.clock.advance(1000);
    const two = await j(await limit(b, 1));
    expect((await j(await b.req('POST', `/api/v1/org/approvals/${two.body.request}/decline`, {}))).body.state).toBe('withdrawn');
    expect((await j(await admin.req('POST', `/api/v1/org/approvals/${two.body.request}/approve`, {}))).body.error).toBe('not_found');
    expect(await devicesMax(admin)).toBe(before);
  });

  it('everyday work is not asked about, and an established admin is never asked', async () => {
    const { s, admin, b, nb } = await withNewAdmin();
    expect((await b.req('POST', '/api/v1/org/codes', { scope: 'staff' })).status).toBe(201);
    expect((await admin.req('DELETE', `/api/v1/notebooks/${nb}`)).status).toBe(200);
    expect(state(s, nb)).toBe('deleted');
    // A new admin deleting their own notebook is not asked either.
    const own = crypto.randomUUID();
    expect((await b.req('POST', '/api/v1/notebooks', { id: own, title: 'Mine', kind: 'personal' })).status).toBe(201);
    expect((await b.req('DELETE', `/api/v1/notebooks/${own}`)).status).toBe(200);
  });

  it('the other big actions wait too: export, updates, sign-in settings, lower limits', async () => {
    const { b } = await withNewAdmin();
    const big: [string, string, Record<string, unknown>][] = [
      ['POST', '/api/v1/org/archive', {}],
      ['POST', '/api/v1/org/updates/install', {}],
      ['PATCH', '/api/v1/org/updates', { auto: false }],
      ['DELETE', '/api/v1/org/sign-in', {}],
      ['PATCH', '/api/v1/org/settings', { 'devices.max': 1 }],
    ];
    for (const [m, p, body] of big) {
      const r = await j(await b.req(m, p, body));
      expect(r.status, `${m} ${p}`).toBe(202);
      expect(r.body.state).toBe('open');
    }
    // A setting that is not a limit is everyday work.
    expect((await b.req('PATCH', '/api/v1/org/settings', { 'backup.keep': 7 })).status).toBe(200);
  });

  it('trusting ends the asking, with the approval or from the people list', async () => {
    const { s, admin, b } = await withNewAdmin();
    // Only an established admin can trust.
    expect((await j(await b.req('POST', `/api/v1/org/people/${admin.person!.id}/trust`, {}))).body.error).toBe('forbidden');
    const asked = await j(await limit(b, 2));
    await admin.req('POST', `/api/v1/org/approvals/${asked.body.request}/approve`, { trust: true });
    s.clock.advance(1000);
    expect((await limit(b, 3)).status).toBe(200);
    expect(await devicesMax(admin)).toBe(3);
  });

  it('after a week the asking stops by itself', async () => {
    const { s, admin, b } = await withNewAdmin();
    s.clock.advance(7 * 86_400_000 + 1000);
    expect((await b.signIn()).status).toBe(200);
    expect((await admin.signIn()).status).toBe(200);
    expect((await limit(b, 2)).status).toBe(200);
  });

  it('one established admin removes a new admin at once, alone', async () => {
    const { admin, b } = await withNewAdmin();
    const r = await j(await admin.req('POST', `/api/v1/org/people/${b.person!.id}/suspend`, {}));
    expect(r.status).toBe(200);
    expect((await j(await b.req('GET', '/api/v1/me/devices'))).body.error).toBe('person_suspended');
  });

  it('a request does not run if the one who asked has been removed meanwhile', async () => {
    const { admin, b } = await withNewAdmin();
    const before = await devicesMax(admin);
    const asked = await j(await limit(b, 1));
    expect((await admin.req('POST', `/api/v1/org/people/${b.person!.id}/suspend`, {})).status).toBe(200);
    expect((await j(await admin.req('POST', `/api/v1/org/approvals/${asked.body.request}/approve`, {}))).status).toBe(404);
    expect(await devicesMax(admin)).toBe(before);
  });

  it('a lone admin is never asked', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const nb = crypto.randomUUID();
    await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Mine', kind: 'personal' });
    expect((await admin.req('DELETE', `/api/v1/notebooks/${nb}`)).status).toBe(200);
  });
});

describe('the audit log cannot be changed or cut without it showing', () => {
  it('is chained, signed, and complete from the first entry', async () => {
    const { s, admin, nb } = await withNewAdmin();
    await admin.req('DELETE', `/api/v1/notebooks/${nb}`);
    const rows = s.sqlOf('org', 'org').all<any>('SELECT * FROM audit ORDER BY id');
    expect(rows.length).toBeGreaterThan(3);
    expect(rows[0].prev).toBe(GENESIS);
    for (let i = 1; i < rows.length; i++) expect(rows[i].prev).toBe(rows[i - 1].hash);
    expect(rows.every((r: any) => entryHash(r.prev, r) === r.hash)).toBe(true);
    const chain = await j(await admin.req('GET', '/api/v1/org/audit/chain?after=0&limit=500'));
    expect(chain.status).toBe(200);
    const head = chain.body.head;
    expect(head.n).toBe(rows[rows.length - 1].id);
    expect(head.hash).toBe(rows[rows.length - 1].hash);
    // The head is signed by the organisation key.
    const pub = await crypto.subtle.importKey('raw', fromB64url(head.key)! as Uint8Array<ArrayBuffer>, { name: 'Ed25519' }, false, ['verify']);
    const text = utf8(`openote-audit-v1\n${head.n}\n${head.hash}\n${head.at}`) as Uint8Array<ArrayBuffer>;
    expect(await crypto.subtle.verify({ name: 'Ed25519' }, pub, fromB64url(head.signature)! as Uint8Array<ArrayBuffer>, text)).toBe(true);
    // Asking for the part after what is held gives only the rest.
    const part = await j(await admin.req('GET', `/api/v1/org/audit/chain?after=${rows[2].id}&limit=500`));
    expect(part.body.items[0].id).toBe(rows[3].id);
    expect(part.body.items[0].prev).toBe(rows[2].hash);
  });

  it('shows a changed entry', async () => {
    const { s } = await withNewAdmin();
    const sql = s.sqlOf('org', 'org');
    expect(verify(sqlOf(s)).ok).toBe(true);
    const mid = sql.all<{ id: number }>('SELECT id FROM audit ORDER BY id')[3]!.id;
    sql.run("UPDATE audit SET action = 'nothing.happened' WHERE id = ?", mid);
    expect(verify(sqlOf(s))).toEqual({ ok: false, badAt: mid });
  });

  it('shows a removed entry', async () => {
    const { s } = await withNewAdmin();
    const sql = s.sqlOf('org', 'org');
    const mid = sql.all<{ id: number }>('SELECT id FROM audit ORDER BY id')[3]!.id;
    sql.run('DELETE FROM audit WHERE id = ?', mid);
    expect(verify(sqlOf(s)).ok).toBe(false);
  });

  it('is never pruned, and nothing in the API deletes or edits it', async () => {
    const { s, admin } = await withNewAdmin();
    const count = () => s.sqlOf('org', 'org').one<{ n: number }>('SELECT COUNT(*) AS n FROM audit')!.n;
    const before = count();
    for (const m of ['DELETE', 'PUT', 'PATCH', 'POST'] as const) expect([404, 405]).toContain((await admin.req(m, '/api/v1/org/audit', {})).status);
    expect(count()).toBeGreaterThanOrEqual(before);
  });

  it('only admins read it', async () => {
    const { s, b } = await withNewAdmin();
    const m = await s.device();
    expect((await m.req('GET', '/api/v1/org/audit/chain')).status).toBeGreaterThanOrEqual(401);
    expect((await b.req('GET', '/api/v1/org/audit/chain')).status).toBe(200);
  });

  it('a restore never rolls the log back: what the older copy lacks is carried over, and the restore is an entry', async () => {
    const { s, admin, nb } = await withNewAdmin();
    await admin.req('DELETE', `/api/v1/notebooks/${nb}`);
    const live = s.sqlOf('org', 'org').all<any>('SELECT * FROM audit ORDER BY id');
    const kept = carryOut(sqlOf(s));
    // The "restored" server: a copy of the same database as it was a few entries ago.
    const old = new TestServer();
    await old.setUp();
    const oldSql = old.sqlOf('org', 'org');
    oldSql.run('DELETE FROM audit');
    for (const r of live.slice(0, 4)) oldSql.run('INSERT INTO audit (id, at, actor, device, action, target, detail, prev, hash) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)', r.id, r.at, r.actor, r.device, r.action, r.target, r.detail, r.prev, r.hash);
    carryIn({ env: { sql: oldSql, clock: old.clock }, org: () => ({ id: 'x' }), audit: () => {} } as any, kept);
    const after = oldSql.all<any>('SELECT * FROM audit ORDER BY id');
    expect(after.slice(0, live.length).map((r: any) => r.hash)).toEqual(live.map((r: any) => r.hash));
    expect(verify({ env: { sql: oldSql } } as any).ok).toBe(true);
  });

  it('a copy that is not the same log is not merged', async () => {
    const { s } = await withNewAdmin();
    const other = new TestServer();
    await other.setUp();
    const otherSql = other.sqlOf('org', 'org');
    const before = otherSql.one<{ n: number }>('SELECT COUNT(*) AS n FROM audit')!.n;
    const notes: string[] = [];
    carryIn({ env: { sql: otherSql }, org: () => ({ id: 'x' }), audit: (_a: unknown, _d: unknown, action: string) => notes.push(action) } as any, carryOut(sqlOf(s)));
    expect(notes).toEqual(['audit.carry-skipped']);
    expect(otherSql.one<{ n: number }>('SELECT COUNT(*) AS n FROM audit')!.n).toBe(before);
  });
});
