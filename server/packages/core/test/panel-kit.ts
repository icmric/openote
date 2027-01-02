// A server managed in a browser, for its tests (docs/server/31).
import { expect } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';
import { j } from './fixtures.js';

export async function server(on = true, kind?: 'personal') {
  const s = new TestServer();
  s.viewer = true;
  const { admin } = await (kind ? s.setUp('Alex', 'Notebooks', kind) : s.setUp('Alex'));
  const ask = async (d: TestDevice, method: string, path: string, body?: unknown, headers?: Record<string, string>) => (s.clock.advance(1), j(await d.req(method, path, body, headers ? { headers } : {})));
  const allow = (v: boolean) => ask(admin, 'PATCH', '/api/v1/org/settings', { 'panel.allowed': v });
  if (on) expect((await allow(true)).status).toBe(200);
  const enter = async (by: Record<string, unknown>) => {
    const d = await s.device();
    s.clock.advance(1);
    const r = await j(await d.req('POST', '/api/v1/join', { ...by, device: d.id, publicKey: d.publicKey, boxKey: null, name: 'Browser', platform: 'web', appVersion: '1.1.0', label: 'Firefox', panel: true }));
    return { d, r };
  };
  const link = async () => {
    const r = await ask(admin, 'POST', '/api/v1/me/panel', {});
    return { r, token: String(r.body.link ?? '').split('#')[1]! };
  };
  const panel = async () => {
    const { d, r } = await enter({ token: (await link()).token });
    expect(r.body).toMatchObject({ state: 'approved', as: 'Alex' });
    expect((await d.signIn()).status).toBe(200);
    return d;
  };
  const member = async (name: string, role: 'lead' | 'member' | 'admin' = 'lead') => {
    const c = await ask(admin, 'POST', '/api/v1/org/codes', { scope: 'staff' });
    const d = await s.device();
    const r = await j(await d.join(c.body.short, name));
    expect((await ask(admin, 'POST', `/api/v1/org/requests/${r.body.request}/approve`, {})).status).toBe(200);
    expect((await d.signIn()).status).toBe(200);
    if (role !== 'lead') expect((await ask(admin, 'PATCH', `/api/v1/org/people/${d.person!.id}`, { role, confirm: name })).status).toBe(200);
    return d;
  };
  return { s, admin, ask, allow, enter, link, panel, member };
}
