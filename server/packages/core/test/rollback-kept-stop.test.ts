import { expect, it } from 'vitest';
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
it('a stop while a going back gives up leaves the admins who stand now standing', async () => {
  const x = await mk(); const rat = await x.member('Rat', 'admin');
  x.sql().run("UPDATE person SET status='suspended' WHERE name='Alex'"); await rat.signIn(); await x.ask(rat, 'PATCH', '/api/v1/me', { name: 'Rat' });
  x.s.clock.advance(DAY); const t = x.s.clock.now(); x.s.clock.advance(DAY);
  x.sql().run("UPDATE person SET status='active' WHERE name='Alex'"); await x.admin.signIn(); await x.ask(x.admin, 'PATCH', '/api/v1/me', { name: 'Alex' });
  const sam = await x.member('Sam'); x.sql().run("UPDATE person SET role='admin', trusted=1, admin_since=? WHERE name='Sam'", x.s.clock.now());
  x.sql().run("UPDATE person SET status='suspended' WHERE name='Rat'");
  let hit = 0; (x.s as any).restoreFails = (key: string) => { const raw = x.s.blobs.items.get('org/rollback/pending') as any; if (!key.startsWith('org') || !raw) return false; const txt = new TextDecoder().decode(raw.body ?? raw.bytes ?? raw); const rec = JSON.parse(txt); if (rec.tries === 4 && hit < 1) { hit++; return true; } return false; };
  x.s.clock.advance(1); await sam.signIn(); let r: any = {}; try { r = await x.ask(sam, 'POST', '/api/v1/org/rollback', { at: t, confirm: 'Notes' }); } catch (e) { r = { status: String(e) }; }
  for (let i = 0; i < 60; i++) { try { await x.s.fetch('/.well-known/openote'); } catch { x.s.crash('org', 'org'); } if (!x.s.blobs.items.has('org/rollback/pending')) break; x.s.clock.advance(1000); try { await x.s.runAlarms(); } catch { x.s.crash('org', 'org'); } if (hit === 1) { hit = 2; x.s.crash('org', 'org'); } }
  expect(hit).toBe(2);
  expect(x.sql().all<any>('SELECT name FROM person WHERE role=? AND status=?','admin','active').map((p: any) => p.name).sort()).toEqual(['Alex', 'Sam']);
  expect(await x.signsIn(x.admin)).toBe(true);
  void ( 0); expect(r.status).toBe(202);
});
