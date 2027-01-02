// Managing the server in a browser (docs/server/31): off until an admin turns it on, its own kind of session, and only
// what the list allows. A browser that reads notebooks never becomes one that manages, nor the other way round.
import { describe, expect, it } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';
import { routes } from '../src/org/actor.js';
import { PANEL_IDLE_MS, PANEL_MAX_MS, PANEL_MAY } from '../src/org/panel.js';
import { SETTINGS } from '../src/org/settings.js';
import { j } from './fixtures.js';

const MINUTE = 60_000;

async function server(on = true) {
  const s = new TestServer();
  s.viewer = true;
  const { admin } = await s.setUp('Alex');
  const ask = async (d: TestDevice, method: string, path: string, body?: unknown) => (s.clock.advance(1), j(await d.req(method, path, body)));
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

describe('the list of what a browser may do', () => {
  const withSession = routes.filter((r) => r.auth.includes('session')).map((r) => `${r.method} ${r.path}`);

  it('names every route that takes a session, and no other', () => {
    expect(withSession.filter((r) => !(r in PANEL_MAY))).toEqual([]);
    expect(Object.keys(PANEL_MAY).filter((r) => !withSession.includes(r))).toEqual([]);
  });

  it('is what the server does: every route that is not everyday work is refused before its handler runs', async () => {
    const { ask, panel } = await server();
    const id = crypto.randomUUID();
    const d = await panel();
    for (const [route, may] of Object.entries(PANEL_MAY)) {
      if (may === 'everyday') continue;
      const [method, path] = route.split(' ') as [string, string];
      const r = await ask(d, method, path.replace(/:[a-z]+/gi, id), method === 'GET' ? undefined : {});
      expect({ route, status: r.status, reason: r.body.reason }).toEqual({ route, status: 403, reason: may === 'app' ? 'app_only' : 'passkey_required' });
    }
  });
});

describe('managing in a browser is off until an admin turns it on', () => {
  it('is off on every kind of server, and then nothing signs a browser in', async () => {
    expect(SETTINGS['panel.allowed']).toEqual({ school: false, business: false, personal: false });
    const { admin, ask, enter, link } = await server(false);
    expect((await link()).r.body.reason).toBe('panel_off');
    const c = await ask(admin, 'POST', '/api/v1/me/devices', {});
    expect((await enter({ code: c.body.code })).r.body.reason).toBe('panel_off');
  });

  it('needs the pages to be on this host as well', async () => {
    const t = new TestServer();
    t.viewer = false;
    const { admin } = await t.setUp('Alex');
    t.clock.advance(1);
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'panel.allowed': true })).status).toBe(200);
    t.clock.advance(1);
    expect((await j(await admin.req('POST', '/api/v1/me/panel', {}))).body.reason).toBe('panel_off');
  });

  it('turning it off signs out the browsers that are in, and turning it on again does not bring them back', async () => {
    const { ask, allow, panel } = await server();
    const d = await panel();
    expect((await ask(d, 'GET', '/api/v1/org/people')).status).toBe(200);
    await allow(false);
    expect((await ask(d, 'GET', '/api/v1/org/people')).status).toBe(403);
    await allow(true);
    expect((await ask(d, 'GET', '/api/v1/org/people')).body.error).toBe('device_revoked');
  });
});

describe('signing in', () => {
  it('works with the link from the app, once, and not after a minute', async () => {
    const { s, link, enter } = await server();
    const one = await link();
    expect(one.r.body.link).toMatch(/^https:\/\/[^/]+\/manage#[\w-]{43}$/);
    expect((await enter({ token: one.token })).r.body.state).toBe('approved');
    expect((await enter({ token: one.token })).r.body.error).toBe('code_closed');
    const late = await link();
    s.clock.advance(MINUTE);
    expect((await enter({ token: late.token })).r.body.error).toBe('code_closed');
  });

  it("works with an admin's Add a device code, and signs out none of their devices", async () => {
    const { s, admin, ask, enter } = await server();
    s.clock.advance(1);
    await ask(admin, 'PATCH', '/api/v1/org/settings', { 'devices.max': 1 });
    const c = await ask(admin, 'POST', '/api/v1/me/devices', {});
    const { d, r } = await enter({ code: c.body.code });
    expect(r.body.state).toBe('approved');
    expect((await d.signIn()).status).toBe(200);
    expect((await ask(admin, 'GET', '/api/v1/org/people')).status).toBe(200);
  });

  it('refuses anyone who is not an admin, and every other kind of code', async () => {
    const { admin, ask, enter, member } = await server();
    const lead = await member('Sam');
    expect((await ask(lead, 'POST', '/api/v1/me/panel', {})).status).toBe(403);
    const c = await ask(lead, 'POST', '/api/v1/me/devices', {});
    expect((await enter({ code: c.body.code })).r.body.reason).toBe('not_admin');
    const staff = await ask(admin, 'POST', '/api/v1/org/codes', { scope: 'staff' });
    expect((await enter({ code: staff.body.short })).r.body.reason).toBe('not_admin');
  });

  it("the link's code lets in nothing but a browser that manages: not an app, not a viewer", async () => {
    const { s, link } = await server();
    for (const platform of ['linux', 'web']) {
      const { token } = await link();
      const d = await s.device();
      s.clock.advance(1);
      const r = await j(await d.req('POST', '/api/v1/join', { token, device: d.id, publicKey: d.publicKey, name: 'X', platform, appVersion: '1.1.0' }));
      expect(r.body.reason).toBe('panel_only');
      const p = await j(await d.req('POST', '/api/v1/join', { token, device: d.id, publicKey: d.publicKey, name: 'X', platform: 'linux', appVersion: '1.1.0', panel: true }));
      expect(p.status).toBe(400);
    }
  });

  it('at most three at once: the one unused longest is signed out', async () => {
    const { s, ask, panel } = await server();
    const all: TestDevice[] = [];
    for (let i = 0; i < 4; i++) {
      s.clock.advance(MINUTE);
      all.push(await panel());
    }
    expect((await ask(all[0]!, 'GET', '/api/v1/org/people')).body.error).toBe('device_revoked');
    for (const d of all.slice(1)) expect((await ask(d, 'GET', '/api/v1/org/people')).status).toBe(200);
  });
});

describe('a browser that reads notebooks and one that manages never mix', () => {
  it('a viewer signed in by view link or share code gets no management, whoever it belongs to', async () => {
    const s = new TestServer();
    s.viewer = true;
    const { admin } = await s.setUp('Eric', 'Notes', 'personal');
    const ask = async (d: TestDevice, m: string, p: string, b?: unknown) => (s.clock.advance(1), j(await d.req(m, p, b)));
    await ask(admin, 'PATCH', '/api/v1/org/settings', { 'panel.allowed': true });
    const nb = crypto.randomUUID();
    await ask(admin, 'POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' });
    const c = await ask(admin, 'POST', `/api/v1/notebooks/${nb}/codes`, { level: 'read', mode: 'open' });
    const v = await s.device();
    s.clock.advance(1);
    expect((await j(await v.join(c.body.short, 'Maya', { platform: 'web' }))).body.state).toBe('approved');
    expect((await v.signIn()).status).toBe(200);
    for (const route of Object.keys(PANEL_MAY)) {
      const [method, path] = route.split(' ') as [string, string];
      if (/^\/api\/v1\/me\/devices/.test(path)) continue;
      expect((await ask(v, method, path.replace(/:[a-z]+/gi, nb), method === 'GET' ? undefined : {})).body.reason, route).toBe('web_device');
    }
    // A viewer already in cannot turn itself into a manager, even with an admin's link.
    const l = await ask(admin, 'POST', '/api/v1/me/panel', {});
    const r = await ask(v, 'POST', '/api/v1/join', { token: l.body.link.split('#')[1], device: v.id, publicKey: v.publicKey, name: 'X', platform: 'web', appVersion: '1.1.0', panel: true });
    expect(r.status).toBeGreaterThanOrEqual(400);

    // The browser that manages is told the notebook's name, and is not let in, even to the admin's own open one.
    const l2 = await ask(admin, 'POST', '/api/v1/me/panel', {});
    const p = await s.device();
    s.clock.advance(1);
    expect((await j(await p.req('POST', '/api/v1/join', { token: l2.body.link.split('#')[1], device: p.id, publicKey: p.publicKey, name: 'X', platform: 'web', appVersion: '1.1.0', panel: true }))).status).toBe(200);
    expect((await j(await p.signIn())).body.notebooks).toMatchObject([{ id: nb, title: 'Recipes' }]);
    expect((await admin.since(nb)).status).toBe(200);
    const read = await p.since(nb);
    expect(read.status).toBeGreaterThanOrEqual(401);
    expect(read.status).toBeLessThan(500);
    // Nor after the notebook's list of who may use it is sent again.
    await ask(admin, 'POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' });
    expect((await p.since(nb)).status).toBeGreaterThanOrEqual(401);
  });

  it('signed out, it cannot come back as anything with the same key', async () => {
    const { s, admin, ask, panel, link } = await server();
    const d = await panel();
    expect((await ask(d, 'DELETE', '/api/v1/me/panel')).body).toEqual({ ended: true });
    expect((await d.signIn()).status).toBe(403);
    d.token = null;
    const { token } = await link();
    const again = await ask(d, 'POST', '/api/v1/join', { token, device: d.id, publicKey: d.publicKey, name: 'X', platform: 'web', appVersion: '1.1.0', panel: true });
    expect(again.body.reason).toBe('device_known');
    const c = await ask(admin, 'POST', '/api/v1/me/devices', {});
    s.clock.advance(1);
    expect((await j(await d.join(c.body.code, 'X'))).body.reason).toBe('panel_only');
  });
});

describe('how long it lasts', () => {
  it('ends after 30 minutes without use, for signing in again too', async () => {
    const { s, ask, panel } = await server();
    const d = await panel();
    s.clock.advance(PANEL_IDLE_MS - MINUTE);
    expect((await ask(d, 'GET', '/api/v1/org/people')).status).toBe(200);
    s.clock.advance(PANEL_IDLE_MS - MINUTE);
    expect((await ask(d, 'GET', '/api/v1/org/people')).status).toBe(200);
    expect((await d.signIn()).status).toBe(200);
    s.clock.advance(PANEL_IDLE_MS);
    expect((await ask(d, 'GET', '/api/v1/org/people')).body.reason).toBe('panel_ended');
    expect((await d.signIn()).status).toBe(403);
  });

  it('ends after 12 hours however much it is used', async () => {
    const { s, ask, panel } = await server();
    const d = await panel();
    const start = s.clock.now();
    while (s.clock.now() - start < PANEL_MAX_MS - 21 * MINUTE) {
      s.clock.advance(20 * MINUTE);
      expect((await d.signIn()).status).toBe(200);
      expect((await ask(d, 'GET', '/api/v1/org/people')).status).toBe(200);
    }
    s.clock.advance(21 * MINUTE);
    expect((await d.signIn()).status).toBe(403);
  });

  it('ends at once for someone who is no longer an admin', async () => {
    const { admin, ask, member, enter } = await server();
    const sam = await member('Sam', 'admin');
    const l = await ask(sam, 'POST', '/api/v1/me/panel', {});
    const { d } = await enter({ token: l.body.link.split('#')[1] });
    expect((await d.signIn()).status).toBe(200);
    expect((await ask(d, 'GET', '/api/v1/org/people')).status).toBe(200);
    expect((await ask(admin, 'PATCH', `/api/v1/org/people/${sam.person!.id}`, { role: 'member', confirm: 'Sam' })).body.role).toBe('member');
    expect((await ask(d, 'GET', '/api/v1/org/people')).body.error).toBe('device_revoked');
  });

  it("ends when the admin's device is signed out, or everyone is", async () => {
    const { admin, ask, member, enter } = await server();
    const sam = await member('Sam', 'admin');
    const open = async (by: TestDevice) => {
      const { d } = await enter({ token: (await ask(by, 'POST', '/api/v1/me/panel', {})).body.link.split('#')[1] });
      expect((await d.signIn()).status).toBe(200);
      return d;
    };
    const his = await open(sam);
    const mine = await open(admin);
    expect((await ask(admin, 'DELETE', `/api/v1/org/people/${sam.person!.id}/devices/${sam.id}`, { confirm: 'Sam' })).status).toBe(200);
    expect((await his.signIn()).status).toBe(403);
    expect((await ask(mine, 'GET', '/api/v1/org/people')).status).toBe(200);
    expect((await ask(admin, 'POST', '/api/v1/org/sessions/end-all', { confirm: 'Riverside High School' })).status).toBe(200);
    expect((await mine.signIn()).status).toBe(403);
  });
});

describe('everyone can see it', () => {
  it('the app lists the browsers and can remove one', async () => {
    const { admin, ask, panel } = await server();
    const d = await panel();
    const l = await ask(admin, 'GET', '/api/v1/org/panels');
    expect(l.body).toMatchObject({ can: true, allowed: true, items: [{ device: d.id, name: 'Alex', label: 'Firefox', this: false }] });
    expect((await ask(admin, 'GET', '/api/v1/me/devices')).body.items.find((x: { id: string }) => x.id === d.id)).toMatchObject({ platform: 'web', panel: true });
    expect((await ask(admin, 'DELETE', `/api/v1/me/devices/${d.id}`)).status).toBe(200);
    expect((await ask(d, 'GET', '/api/v1/org/people')).body.error).toBe('device_revoked');
    expect((await ask(admin, 'GET', '/api/v1/org/panels')).body.items).toEqual([]);
  });

  it('the log says what was done in a browser', async () => {
    const { ask, panel, admin } = await server();
    const d = await panel();
    expect((await ask(d, 'POST', '/api/v1/collections', { name: 'Science' })).status).toBe(201);
    const items = (await ask(admin, 'GET', '/api/v1/org/audit')).body.items as { action: string; browser?: true }[];
    expect(items[0]).toMatchObject({ browser: true });
    expect(items.some((i) => i.action === 'panel.sign-in' && i.browser)).toBe(true);
    expect(items.filter((i) => i.action === 'org.settings').every((i) => i.browser === undefined)).toBe(true);
  });
});

describe('a role that looks after people', () => {
  it('may open the page, sees only its own browsers, and is signed out when the role goes', async () => {
    const { admin, ask, enter, panel, member } = await server();
    await panel();
    const lead = await member('Robin');
    const open = () => ask(lead, 'POST', '/api/v1/me/panel', {});
    let made = 0;
    const give = async (can: string[]) => {
      const r = await ask(admin, 'POST', '/api/v1/org/roles', { name: `Role ${++made}`, can, opens: [] });
      expect(r.status).toBeLessThan(300);
      const g = await ask(admin, 'PUT', `/api/v1/org/people/${lead.person!.id}/roles`, { roles: [r.body.id] });
      expect(g.status).toBeLessThan(300);
    };
    expect((await open()).status).toBe(403);
    await give(['people.see']);
    expect((await open()).status).toBe(403);
    await give(['people.manage']);
    const d = (await enter({ token: String((await open()).body.link).split('#')[1]! })).d;
    expect((await d.signIn()).status).toBe(200);
    expect((await ask(d, 'GET', '/api/v1/org/people')).status).toBe(200);
    expect((await ask(d, 'GET', '/api/v1/org/settings')).status).toBe(403);
    expect((await ask(d, 'GET', '/api/v1/org/panels')).body.items).toMatchObject([{ device: d.id, this: true }]);
    expect((await ask(admin, 'GET', '/api/v1/org/panels')).body.items).toHaveLength(2);
    await give(['people.see']);
    expect((await ask(d, 'GET', '/api/v1/org/people')).body.reason).toBe('panel_ended');
  });
});
