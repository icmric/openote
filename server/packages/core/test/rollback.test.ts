// Going back to an earlier time (docs/server/05 §5a): who may, what is asked of every actor, what
// is kept and from whom, and that the audit trail carries across.
import { entryHash } from '../src/org/audit.js';
import { describe, expect, it } from 'vitest';
import { FakeHistory, TestServer, TEST_SECRETS } from '@openote/testkit';
import { j } from './fixtures.js';

const DAY = 86_400_000;
async function server() {
  const s = new TestServer();
  const made = new Map<string, FakeHistory>();
  s.history = (kind, id) => {
    const h = new FakeHistory(s.clock, `${kind}:${id.slice(0, 4)}`);
    made.set(`${kind}:${id}`, h);
    return h;
  };
  const { admin, recoveryCode } = await s.setUp('Eric', 'Eric notebooks', 'personal');
  return { s, admin, recoveryCode, made };
}
const body = (s: TestServer, at: number, confirm = 'Eric notebooks') => ({ at, confirm });

describe('going back to an earlier time', () => {
  it('asks every notebook the earlier state had, then the organisation, and keeps what undoes it', async () => {
    const { s, admin, made } = await server();
    const a = crypto.randomUUID();
    expect((await admin.req('POST', '/api/v1/notebooks', { id: a, title: 'Old', kind: 'personal' })).status).toBe(201);
    s.clock.advance(2 * DAY);
    const to = s.clock.now() - DAY;
    s.clock.advance(DAY);
    await admin.signIn();
    const later = crypto.randomUUID();
    expect((await admin.req('POST', '/api/v1/notebooks', { id: later, title: 'After', kind: 'personal' })).status).toBe(201);

    const r = await j(await admin.req('POST', '/api/v1/org/rollback', body(s, to)));
    expect(r.status).toBe(202);
    expect(r.body.notebooks).toBe(1);
    expect(made.get(`notebook:${a}`)!.calls.some((c) => c.startsWith('restore:'))).toBe(true);
    expect(made.get(`notebook:${later}`)!.calls).toEqual([]); // made after: left alone
    const org = made.get('org:org')!;
    expect(org.calls.filter((c) => c.startsWith('restore:'))).toHaveLength(1);
    expect(org.restarted).toBe(1);
    // The pointers that undo it are not in any answer.
    expect(JSON.stringify(r.body)).not.toContain('@undo');
  });

  it('needs the server name typed, an admin, and a time inside the history', async () => {
    const { s, admin } = await server();
    expect((await j(await admin.req('POST', '/api/v1/org/rollback', body(s, s.clock.now() - DAY, 'nope')))).body.error).toBe('confirm_required');
    expect((await j(await admin.req('POST', '/api/v1/org/rollback', body(s, s.clock.now() + DAY)))).body.error).toBe('bad_request');
    expect((await j(await admin.req('POST', '/api/v1/org/rollback', body(s, s.clock.now() - 40 * DAY)))).body.error).toBe('bad_request');
    const code = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
    void code;
  });

  it('a person who is not an admin cannot ask, and cannot read what is kept', async () => {
    const { s, admin } = await server();
    const nb = crypto.randomUUID();
    await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Mine', kind: 'personal' });
    const c = await j(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' }));
    const kim = await s.device();
    await kim.join(c.body.code ?? c.body.short, 'Kim');
    await kim.signIn();
    s.clock.advance(2 * DAY);
    await kim.signIn();
    expect((await kim.req('POST', '/api/v1/org/rollback', body(s, s.clock.now() - DAY))).status).toBe(403);
    expect((await kim.req('GET', '/api/v1/org/rollback')).status).toBe(403);
  });

  it('carries the audit trail across and says who went back; the copy is used only with the setup and recovery codes', async () => {
    const { s, admin, recoveryCode, made } = await server();
    const a = crypto.randomUUID();
    await admin.req('POST', '/api/v1/notebooks', { id: a, title: 'Old', kind: 'personal' });
    s.clock.advance(2 * DAY);
    const to = s.clock.now() - DAY;
    await admin.signIn();
    await admin.req('POST', `/api/v1/notebooks/${a}/codes`, { level: 'read' });
    const orgSql = s.sqlOf('org', 'org');
    const before = orgSql.all<{ action: string }>('SELECT action FROM audit WHERE at > ? ORDER BY id', to).map((r) => r.action);
    expect(before.length).toBeGreaterThan(0);

    expect((await admin.req('POST', '/api/v1/org/rollback', body(s, to))).status).toBe(202);
    // The host puts the earlier storage back: what the audit trail held after `to` is gone from it.
    orgSql.run('DELETE FROM audit WHERE at > ?', to);
    s.sleep('org', 'org');
    s.clock.advance(1000);
    expect((await admin.signIn()).status).toBe(200); // any request starts it again
    const after = orgSql.all<{ action: string; detail: string }>('SELECT action, detail FROM audit WHERE at > ? ORDER BY id', to);
    expect(after.map((r) => r.action)).toContain('server.rollback');
    for (const b of before) expect(after.map((r) => r.action)).toContain(b);
    // The log is the same chain it was, with the rollback written at its end: every link still holds.
    const rows = orgSql.all<{ id: number; at: number; actor: string | null; device: string | null; action: string; target: string; detail: string; prev: string | null; hash: string | null }>('SELECT * FROM audit WHERE hash IS NOT NULL ORDER BY id');
    let prev = '0'.repeat(64);
    for (const r of rows) {
      expect(r.prev).toBe(prev);
      expect(entryHash(prev, r)).toBe(r.hash);
      prev = r.hash!;
    }
    expect(rows[rows.length - 1]!.action).toBe('server.rollback');

    const state = await j(await admin.req('GET', '/api/v1/org/rollback'));
    expect(state.body.last).toMatchObject({ to, by: 'Eric', kept: true });
    expect(JSON.stringify(state.body)).not.toContain('@undo');

    // Undoing: not with a session, not with one code, not with the wrong recovery code.
    const undo = (code: unknown, recovery: unknown) => s.fetch('/api/v1/org/rollback/undo', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code, recovery }) });
    expect((await undo(TEST_SECRETS.SETUP_TOKEN, 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA')).status).toBe(403);
    expect((await undo('wrong', recoveryCode)).status).toBe(403);
    expect((await admin.req('POST', '/api/v1/org/rollback/undo', { code: TEST_SECRETS.SETUP_TOKEN })).status).toBe(403);
    expect((await undo(TEST_SECRETS.SETUP_TOKEN, recoveryCode)).status).toBe(503); // the notebooks are still being told
    s.sleep('notebook', a);
    s.clock.advance(2000);
    await s.runAlarms();
    const ok = await undo(TEST_SECRETS.SETUP_TOKEN, recoveryCode);
    expect(ok.status).toBe(202);
    const oldNb = made.get(`notebook:${a}`)!;
    expect(oldNb.calls.filter((c) => c.startsWith('restore:')).some((c) => c.includes('@undo'))).toBe(true);
  });

  it('refuses everything on a host that keeps no history', async () => {
    const s = new TestServer();
    const { admin, recoveryCode } = await s.setUp('Eric', 'Eric notebooks', 'personal');
    expect((await j(await admin.req('GET', '/api/v1/org/rollback'))).body.available).toBe(false);
    expect((await admin.req('POST', '/api/v1/org/rollback', body(s, s.clock.now() - DAY))).status).toBe(503);
    const r = await s.fetch('/api/v1/org/rollback/undo', { method: 'POST', body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, recovery: recoveryCode }) });
    expect(r.status).toBe(404);
  });
});
