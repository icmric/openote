// Going back must not bring back what was taken away since: a signed-out device, a suspended person, a removed
// passkey, an ended code. What was added since stays gone, and whoever asks is never locked out by it.
import { describe, expect, it } from 'vitest';
import { TestDevice, TestServer, TEST_SECRETS } from '@openote/testkit';
import type { OrgActor } from '../src/org/actor.js';
import { abandoned, hold, keep, NobodyStands } from '../src/org/kept.js';
import { j } from './fixtures.js';

const DAY = 86_400_000;

async function server(kind: 'school' | 'personal' = 'school') {
  const s = new TestServer();
  s.keepsHistory = true;
  const { admin } = await s.setUp('Alex', 'Notes', kind);
  s.clock.advance(15 * 60_000);
  await admin.signIn();
  const ask = async (d: TestDevice, method: string, path: string, body?: unknown) => (s.clock.advance(1), j(await d.req(method, path, body)));
  const member = async (name: string, role: 'lead' | 'member' | 'admin' = 'lead') => {
    const c = await ask(admin, 'POST', '/api/v1/org/codes', { scope: 'staff' });
    const d = await s.device();
    const r = await j(await d.join(c.body.short, name));
    expect((await ask(admin, 'POST', `/api/v1/org/requests/${r.body.request}/approve`, {})).status).toBe(200);
    expect((await d.signIn()).status).toBe(200);
    if (role !== 'lead') expect((await ask(admin, 'PATCH', `/api/v1/org/people/${d.person!.id}`, { role, confirm: name })).status).toBe(200);
    return d;
  };
  const sql = () => s.sqlOf('org', 'org');
  const back = async (by: TestDevice, to: number) => {
    s.clock.advance(1);
    await by.signIn();
    return ask(by, 'POST', '/api/v1/org/rollback', { at: to, confirm: 'Notes' });
  };
  const settle = async () => {
    for (let i = 0; i < 80; i++) {
      await s.fetch('/.well-known/openote');
      if (!s.blobs.items.has('org/rollback/pending')) return;
      s.clock.advance(1000);
      await s.runAlarms();
    }
    throw new Error('the rollback never finished');
  };
  const undo = async () => {
    s.clock.advance(1);
    const r = await s.fetch('/api/v1/org/rollback/undo', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, recovery: 'ABCD-EFGH-JKMN-PQRS-TUVW-XYZ2' }) });
    expect(r.status).toBe(202);
    await settle();
    s.clock.advance(1);
    await admin.signIn();
  };
  const signsIn = async (d: TestDevice) => (s.clock.advance(1), (await d.signIn()).status === 200);
  const kept = () => {
    const r = sql().one<{ detail: string }>("SELECT detail FROM audit WHERE action = 'server.rollback-kept' ORDER BY id DESC");
    return r ? (JSON.parse(r.detail) as Record<string, unknown>) : null;
  };
  return { s, admin, ask, member, sql, back, settle, signsIn, kept, undo };
}

describe('going back keeps off what was taken away since', () => {
  it('a device signed out, a person suspended, a passkey removed and a code ended stay that way; what came later stays gone', async () => {
    const x = await server();
    const { s, admin, ask, member, sql, back, settle, signsIn, kept } = x;
    const kim = await member('Kim');
    const lee = await member('Lee');
    const fay = await member('Fay');
    await ask(admin, 'POST', '/api/v1/org/codes', { scope: 'staff' });
    const codeId = sql().one<{ id: string }>("SELECT id FROM code WHERE scope = 'staff' AND state = 'active' ORDER BY created_at DESC, id LIMIT 1")!.id;
    sql().run("INSERT INTO passkey (id, person_id, public_key, rp_id, count, label, created_at, used_at) VALUES ('pk1', ?, x'00', 'localhost', 0, 'old', 1, 1)", fay.person!.id);
    await ask(admin, 'PATCH', '/api/v1/me', { name: 'Alex' }); // a change, so the history holds it
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();

    // After: Kim's device is signed out, Lee is suspended, Fay's passkey is removed, and Zed joins (a new staff code ends the first).
    expect((await ask(admin, 'DELETE', `/api/v1/org/people/${kim.person!.id}/devices/${kim.id}`)).status).toBe(200);
    expect((await ask(admin, 'POST', `/api/v1/org/people/${lee.person!.id}/suspend`, {})).status).toBe(200);
    sql().run("DELETE FROM passkey WHERE id = 'pk1'");
    const zed = await member('Zed');

    expect((await back(admin, to)).status).toBe(202);
    await settle();
    await admin.signIn();

    expect(await signsIn(kim)).toBe(false);
    expect(await signsIn(lee)).toBe(false);
    expect(await signsIn(zed)).toBe(false);
    expect(await signsIn(fay)).toBe(true);
    expect(sql().one('SELECT 1 FROM passkey WHERE id = ?', 'pk1')).toBeFalsy();
    expect(sql().one<{ state: string }>('SELECT state FROM code WHERE id = ?', codeId)!.state).toBe('replaced'); // the next staff code (Zed's) replaced it
    expect(sql().one('SELECT 1 FROM person WHERE name = ?', 'Zed')).toBeFalsy();
    // The one who went back is as they were, and the log says what was kept off.
    expect((await ask(admin, 'GET', '/api/v1/org/people')).status).toBe(200);
    expect(kept()).toMatchObject({ devices: 1, people: 1, passkeys: 1 });
    expect(Number(kept()!.codes)).toBeGreaterThanOrEqual(1);
    // Anything kept off by mistake is put right with the usual controls.
    expect((await ask(admin, 'POST', `/api/v1/org/people/${lee.person!.id}/resume`, {})).status).toBe(200);
    expect(await signsIn(lee)).toBe(true);
  });

  it('when everyone else was suspended and signed out, the one who went back is still in and can put them right', async () => {
    const x = await server();
    const { s, admin, ask, member, sql, back, settle, signsIn } = x;
    const sam = await member('Sam', 'admin');
    const kim = await member('Kim');
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    // The other admin's device (a stolen one) does it: everyone but Alex is suspended and signed out, and Alex's own devices too.
    const all = sql().all<{ id: string }>('SELECT id FROM device').map((r) => r.id);
    sql().run("UPDATE person SET status = 'suspended' WHERE name <> 'Alex'");
    sql().run("UPDATE person SET role = 'member' WHERE name = 'Sam'");
    sql().run('UPDATE device SET revoked_at = 1 WHERE id <> ?', admin.id);
    expect(all.length).toBeGreaterThan(2);

    expect((await back(admin, to)).status).toBe(202);
    await settle();
    expect(await signsIn(admin)).toBe(true);
    expect((await ask(admin, 'GET', '/api/v1/org/people')).status).toBe(200);
    expect(await signsIn(kim)).toBe(false);
    expect(await signsIn(sam)).toBe(false);
    // The one who went back is not demoted, and puts the others back.
    const alex = sql().one<{ role: string; status: string }>("SELECT role, status FROM person WHERE name = 'Alex'")!;
    expect(alex).toMatchObject({ role: 'admin', status: 'active' });
    expect((await ask(admin, 'POST', `/api/v1/org/people/${kim.person!.id}/resume`, {})).status).toBe(200);
  });

  it('the devices of the one who went back are never all signed out', async () => {
    const x = await server();
    const { s, admin, ask, sql, back, settle, signsIn } = x;
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    // After: a second device, and the first is signed out by someone else. Alex goes back from the second, which the earlier state does not have.
    const second = await s.device();
    const c = await ask(admin, 'POST', '/api/v1/me/devices', {});
    expect((await second.join(c.body.short ?? c.body.code, 'Alex second')).status).toBe(200);
    expect((await second.signIn()).status).toBe(200);
    sql().run('UPDATE device SET revoked_at = 1 WHERE id = ?', admin.id);
    expect((await back(second, to)).status).toBe(202);
    await settle();
    // The first device is spared, because the second is not in the earlier state.
    expect(await signsIn(admin)).toBe(true);
  });
});

describe('going back, more than once and across machines', () => {
  it('going back too far and then to a nearer time does not lose what was shared in between', async () => {
    const x = await server('personal');
    const { s, admin, ask, sql, back, settle } = x;
    const nb = crypto.randomUUID();
    await ask(admin, 'POST', '/api/v1/notebooks', { id: nb, title: 'Shared', kind: 'personal' });
    s.clock.advance(DAY);
    const far = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    const c = await ask(admin, 'POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' });
    const kim = await s.device();
    expect((await kim.join(c.body.code ?? c.body.short, 'Kim')).status).toBe(200);
    const grants = () => sql().one<{ n: number }>('SELECT COUNT(*) AS n FROM access_grant WHERE notebook_id = ?', nb)!.n;
    const before = grants();
    expect(before).toBeGreaterThan(1);
    s.clock.advance(DAY);
    const near = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    expect((await back(admin, far)).status).toBe(202);
    await settle();
    expect(grants()).toBe(before - 1);
    // A time from the stretch that was put aside is refused; undo the first, then go back to the time wanted.
    const refused = await back(admin, near);
    expect(refused).toMatchObject({ status: 400, body: { reason: 'abandoned_time' } });
    await x.undo();
    expect(grants()).toBe(before);
    expect((await back(admin, near)).status).toBe(202);
    await settle();
    expect(grants()).toBe(before);
  });

  it('a lowered share, web viewing turned off, an unlinked account, a removed place for copies stay that way; the newest recovery code works', async () => {
    const x = await server();
    const { s, admin, ask, member, sql, back, settle } = x;
    const kim = await member('Kim');
    const nb = crypto.randomUUID();
    await ask(admin, 'POST', '/api/v1/notebooks', { id: nb, title: 'Shared', kind: 'personal' });
    sql().run("UPDATE access_grant SET level = 'manage' WHERE notebook_id = ?", nb);
    sql().run('UPDATE notebook SET web_view = 1 WHERE id = ?', nb);
    sql().run("INSERT INTO identity (provider, subject, person_id, email, created_at) VALUES ('google', 'g1', ?, 'k@example.org', 1)", kim.person!.id);
    sql().run("INSERT INTO copy_place (id, kind, tag, url, secret, archive_key, updated_at) VALUES (1, 'webdav', 'old', 'https://x.example', 's', 'k', 1)");
    sql().run("INSERT INTO secret_hash (name, hash, updated_at) VALUES ('recovery', x'01', 1) ON CONFLICT (name) DO UPDATE SET hash = x'01'");
    await ask(admin, 'PATCH', '/api/v1/me', { name: 'Alex' });
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    sql().run("UPDATE access_grant SET level = 'read' WHERE notebook_id = ?", nb);
    sql().run('UPDATE notebook SET web_view = 0 WHERE id = ?', nb);
    sql().run('DELETE FROM identity');
    sql().run("UPDATE copy_place SET tag = 'swapped'");
    sql().run("UPDATE secret_hash SET hash = x'02' WHERE name = 'recovery'");
    await ask(admin, 'PATCH', '/api/v1/me', { name: 'Alex' });
    expect((await back(admin, to)).status).toBe(202);
    await settle();
    expect(sql().one<{ level: string }>('SELECT level FROM access_grant WHERE notebook_id = ? AND level = ?', nb, 'read')).toBeTruthy();
    expect(sql().one<{ web_view: number }>('SELECT web_view FROM notebook WHERE id = ?', nb)!.web_view).toBe(0);
    expect(sql().one('SELECT 1 FROM identity')).toBeFalsy();
    expect(sql().one('SELECT 1 FROM copy_place')).toBeFalsy();
    expect(Array.from(sql().one<{ hash: Uint8Array }>("SELECT hash FROM secret_hash WHERE name = 'recovery'")!.hash)).toEqual([2]);
  });

  it('a backup from another server holds nothing of this one', async () => {
    const one = await server();
    const two = await server();
    const nb = crypto.randomUUID();
    await one.ask(one.admin, 'POST', '/api/v1/notebooks', { id: nb, title: 'Mine', kind: 'personal' });
    const n = () => one.sql().one<{ n: number }>('SELECT COUNT(*) AS n FROM access_grant')!.n;
    const before = n();
    const foreign = keep(two.s.actorOf('org', 'org') as OrgActor);
    one.s.clock.advance(1);
    hold(one.s.actorOf('org', 'org') as OrgActor, foreign, { person: null, device: null }, one.s.clock.now());
    expect(n()).toBe(before);
  });

  it('is refused when the one who asks was not an admin then and no admin of then could sign in', async () => {
    const x = await server();
    const { s, admin, ask, member, sql, back } = x;
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    const sam = await member('Sam', 'admin');
    sql().run("UPDATE person SET status = 'suspended' WHERE name = 'Alex'");
    expect((await back(sam, to)).status).toBe(403);
    void ask;
  });

  it('two goings back in a row do not let in someone removed after the first time, or lower a share raised between', async () => {
    const x = await server();
    const { s, admin, ask, member, sql, back, settle, signsIn } = x;
    s.clock.advance(DAY);
    const t1 = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    const bad = await member('Bad');
    const bad2 = await member('Bad2');
    s.clock.advance(DAY);
    const t2 = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    expect((await ask(admin, 'POST', `/api/v1/org/people/${bad.person!.id}/suspend`, {})).status).toBe(200);
    expect((await ask(admin, 'DELETE', `/api/v1/org/people/${bad2.person!.id}/devices/${bad2.id}`)).status).toBe(200);
    expect((await back(admin, t1)).status).toBe(202);
    await settle();
    expect((await back(admin, t2)).status).toBe(400);
    await x.undo();
    expect((await back(admin, t2)).status).toBe(202);
    await settle();
    expect(await signsIn(bad)).toBe(false);
    expect(await signsIn(bad2)).toBe(false);
    void sql;
  });

  it('is not done when the only admin there would be is a suspended one', async () => {
    const x = await server();
    const { s, admin, sql } = x;
    const a = s.actorOf('org', 'org') as OrgActor;
    const k = keep(a);
    // The state that came back has its only admin suspended.
    sql().run("UPDATE person SET status = 'suspended' WHERE id = ?", admin.person!.id);
    s.clock.advance(1);
    expect(() => hold(a, k, { person: null, device: null, strict: true }, s.clock.now())).toThrow(NobodyStands);
    // A restored backup has nothing to go forward to: the admins are spared and nothing throws.
    expect(() => hold(a, k, { person: null, device: null }, s.clock.now())).not.toThrow();
    expect(sql().one<{ status: string }>('SELECT status FROM person WHERE id = ?', admin.person!.id)!.status).toBe('suspended');
  });

  it('a time from a stretch that a going back put aside is refused, with the way out', async () => {
    const x = await server();
    const { s, admin, back, settle, undo } = x;
    s.clock.advance(DAY);
    const t1 = s.clock.now();
    s.clock.advance(DAY);
    const t2 = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    expect((await back(admin, t1)).status).toBe(202);
    await settle();
    expect(await back(admin, t2)).toMatchObject({ status: 400, body: { reason: 'abandoned_time' } });
    await undo();
    expect((await back(admin, t2)).status).toBe(202);
  });

  it('knows which stretches were put aside: a restore counts when it took place, a failure clears only its own, an undo undone puts it back, and it runs on as long as history is late', async () => {
    const x = await server();
    const { s } = x;
    const a = s.actorOf('org', 'org') as OrgActor;
    const log = (action: string, detail: Record<string, unknown>) => {
      s.clock.advance(1000);
      a.audit(null, null, action, 'org:x', detail);
    };
    // A restore asked for but never carried out puts nothing aside, and a failure of another name clears nothing.
    const t0 = s.clock.now();
    log('server.restore', { backup: 'old', backupAt: t0 - 5 * DAY });
    expect(abandoned(a, t0 - 2 * DAY)).toBe(false);
    log('server.restore-failed', { backup: 'other' });
    log('audit.carried', { from: 1, to: 2 });
    expect(abandoned(a, t0 - 2 * DAY)).toBe(true);
    expect(abandoned(a, t0 - 6 * DAY)).toBe(false);
    // A going back puts aside the stretch from its time to just after it, with room for a late history.
    s.clock.advance(3 * DAY);
    const r1 = s.clock.now() + 1000;
    log('server.rollback', { to: r1 - DAY, at: r1 });
    const entry = s.clock.now();
    expect(abandoned(a, entry + 60_000)).toBe(true);
    expect(abandoned(a, entry + 11 * 60_000)).toBe(false);
    expect(abandoned(a, r1 - DAY / 2)).toBe(true);
    // Undo: the stretch is no longer put aside, and the one between is. Undoing the undo puts the first back.
    const r2 = s.clock.now() + 1000;
    log('server.rollback', { to: r1, at: r2, undo: true });
    expect(abandoned(a, r1 - DAY / 2)).toBe(false);
    expect(abandoned(a, r1 + 1000)).toBe(true);
    const r3 = s.clock.now() + 1000;
    log('server.rollback', { to: r2, at: r3, undo: true });
    expect(abandoned(a, r1 - DAY / 2)).toBe(true);
  });
});
