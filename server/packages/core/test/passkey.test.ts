// Passkeys for managing the server in a browser (docs/server/31): saving one, signing in with it, and using it again for
// each big change, tied to that very change.
import { describe, expect, it } from 'vitest';
import { SoftPasskey, type PasskeyTweak, type TestDevice } from '@openote/testkit';
import { rawSignature } from '../src/auth/passkey.js';
import { PANEL_IDLE_MS } from '../src/org/panel.js';
import { j } from './fixtures.js';
import { server } from './panel-kit.js';

const MINUTE = 60_000;

async function withPasskey(kind: 'es256' | 'rs256' = 'es256', org?: 'personal') {
  const k = await server(true, org);
  const { ask } = k;
  const save = async (d: TestDevice, key: SoftPasskey, t: PasskeyTweak = {}, headers?: Record<string, string>) => {
    const st = await ask(d, 'POST', '/api/v1/me/passkeys/start', {});
    expect(st.status).toBe(200);
    return ask(d, 'POST', '/api/v1/me/passkeys', { ...(await key.create(st.body.challenge, t)), label: 'Firefox' }, headers);
  };
  const d = await k.panel();
  const key = await SoftPasskey.make(d.origin, kind);
  expect((await save(d, key)).status).toBe(201);
  /** Asks, and answers the passkey challenge as the page does. */
  const confirmed = async (by: TestDevice, method: string, path: string, body?: unknown, use = key, t: PasskeyTweak = {}) => {
    const first = await ask(by, method, path, body);
    expect(first.body).toMatchObject({ reason: 'passkey_required' });
    return ask(by, method, path, body, await use.header(first.body.challenge, t));
  };
  const passkeyIn = async (use = key, t: PasskeyTweak = {}) => {
    const b = await k.s.device();
    k.s.clock.advance(1);
    const { nonce } = (await j(await b.req('POST', '/api/v1/session/challenge', { device: b.id, passkey: true }))).body;
    const body = { passkey: await use.get(nonce, t), device: b.id, publicKey: b.publicKey, boxKey: null, name: 'Browser', platform: 'web', appVersion: '1.1.0', label: 'Edge', panel: true };
    return { b, body, r: await j(await b.req('POST', '/api/v1/join', body)) };
  };
  return { ...k, d, key, save, confirmed, passkeyIn };
}
const change = ['PATCH', '/api/v1/org/settings', { 'devices.max': 3 }] as const;

describe('a big change needs the passkey', () => {
  for (const kind of ['es256', 'rs256'] as const)
    it(`goes through with the passkey's word for it, once (${kind})`, async () => {
      const { d, ask, key, confirmed } = await withPasskey(kind);
      expect((await confirmed(d, ...change)).status).toBe(200);
      const first = await ask(d, ...change);
      expect(first.body.passkeys).toEqual([key.id]);
      const h = await key.header(first.body.challenge);
      expect((await ask(d, ...change, h)).status).toBe(200);
      expect((await ask(d, ...change, h)).body.reason).toBe('passkey_required');
    });

  it('is for that method, path and body, that browser and the next five minutes, and nothing else', async () => {
    const { s, d, ask, key, panel } = await withPasskey();
    const challenge = async () => key.header((await ask(d, ...change)).body.challenge);
    const refused = async (r: Promise<{ status: number; body: Record<string, any> }>) => expect((await r).body).toMatchObject({ error: 'forbidden', reason: 'passkey_required' });
    await refused(ask(d, 'PATCH', '/api/v1/org/settings', { 'devices.max': 9 }, await challenge()));
    await refused(ask(d, 'PATCH', '/api/v1/org/settings?x=1', change[2], await challenge()));
    await refused(ask(d, 'PATCH', '/api/v1/org/updates', change[2], await challenge()));
    await refused(ask(await panel(), ...change, await challenge()));
    const slow = await challenge();
    s.clock.advance(4 * MINUTE);
    expect((await ask(d, ...change, slow)).status).toBe(200);
    const late = await challenge();
    s.clock.advance(5 * MINUTE);
    await refused(ask(d, ...change, late));
    for (const h of ['', 'a.b.c', 'a.b.c.d', 'x'.repeat(20_000)]) await refused(ask(d, ...change, { 'Openote-Passkey': h }));
  });

  it('refuses an answer without the fingerprint, face or PIN, from another page, or by another key', async () => {
    const { d, key, confirmed } = await withPasskey();
    const bad: PasskeyTweak[] = [{ flags: 0x01 }, { flags: 0x04 }, { rp: 'evil.test' }, { origin: 'https://evil.test' }, { type: 'webauthn.create' }, { more: { crossOrigin: true } }, { more: { topOrigin: 'https://evil.test' } }, { more: { challenge: 'AAAA' } }];
    for (const t of bad) expect((await confirmed(d, ...change, key, t)).status).toBe(403);
    const other = await SoftPasskey.make(d.origin);
    expect((await confirmed(d, ...change, other)).status).toBe(403);
    Object.defineProperty(other, 'id', { value: key.id });
    expect((await confirmed(d, ...change, other)).status).toBe(403);
    expect((await confirmed(d, ...change)).status).toBe(200);
  });

  it("another person's passkey does not count, and a copied one is noticed", async () => {
    const { ask, d, key, confirmed, save, member, enter } = await withPasskey();
    const other = await member('Robin', 'admin');
    const link = await ask(other, 'POST', '/api/v1/me/panel', {});
    const theirs = (await enter({ token: String(link.body.link).split('#')[1]! })).d;
    expect((await theirs.signIn()).status).toBe(200);
    const robin = await SoftPasskey.make(d.origin);
    expect((await save(theirs, robin)).status).toBe(201);
    expect((await confirmed(d, ...change, robin)).status).toBe(403);
    expect((await confirmed(d, ...change, key, { count: 7 })).status).toBe(200);
    for (const count of [7, 3, 0]) expect((await confirmed(d, ...change, key, { count })).status).toBe(403);
    expect((await confirmed(d, ...change, key, { count: 8 })).status).toBe(200);
  });

  it('without a passkey it says there is none, and gives no challenge', async () => {
    const { ask, panel } = await server();
    const r = await ask(await panel(), ...change);
    expect(r.body).toMatchObject({ reason: 'passkey_required', passkeys: [] });
    expect(r.body.challenge).toBeUndefined();
  });

  const needing = (ask: Awaited<ReturnType<typeof server>>['ask'], d: TestDevice) => async (method: string, path: string, body?: unknown) => {
    const r = await ask(d, method, path, body);
    if (r.body.reason === 'passkey_required') return true;
    expect(r.status).toBeLessThan(300);
    return false;
  };

  it('a new or opened share link needs it, and stopping one does not', async () => {
    const { ask, admin, d } = await withPasskey('es256', 'personal');
    const nb = crypto.randomUUID();
    expect((await ask(admin, 'POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' })).status).toBe(201);
    const share = await ask(admin, 'POST', `/api/v1/notebooks/${nb}/codes`, { level: 'read' });
    expect(share.status).toBe(201);
    const needs = needing(ask, d);
    expect(await needs('GET', `/api/v1/notebooks/${nb}/sharing`)).toBe(true);
    expect(await needs('POST', `/api/v1/org/codes/${share.body.id}/replace`, {})).toBe(true);
    const odd = `%${share.body.id.charCodeAt(0).toString(16)}${share.body.id.slice(1)}`;
    expect(await needs('POST', `/api/v1/org/codes/${odd}/replace`, {})).toBe(true);
    expect(await needs('POST', `/api/v1/org/codes/${share.body.id}/pause`, {})).toBe(false);
    expect(await needs('POST', `/api/v1/org/codes/${share.body.id}/resume`, {})).toBe(true);
  });

  it('letting in staff or making a lead needs it; letting in members does not', async () => {
    const { s, ask, admin, d, member, confirmed } = await withPasskey();
    const needs = needing(ask, d);
    const asks = async (short: string, name: string) => (await j(await (await s.device()).join(short, name))).body.request as string;
    expect(await needs('POST', '/api/v1/org/codes', { scope: 'staff' })).toBe(true);
    const staff = await ask(admin, 'POST', '/api/v1/org/codes', { scope: 'staff' });
    expect(await needs('POST', `/api/v1/org/codes/${staff.body.id}/replace`, {})).toBe(true);
    expect(await needs('POST', `/api/v1/org/codes/${staff.body.id}/resume`, {})).toBe(true);
    const lee = await asks(staff.body.short, 'Lee');
    expect(await needs('POST', `/api/v1/org/requests/${lee}/approve`, {})).toBe(true);
    expect((await confirmed(d, 'POST', `/api/v1/org/requests/${lee}/approve`, {})).status).toBe(200);

    const team = await ask(d, 'POST', '/api/v1/spaces', { name: 'Year 7', color: 'fern', layout: 'team' });
    expect(team.status).toBe(201);
    const code = await ask(d, 'POST', '/api/v1/org/codes', { scope: 'space', space: team.body.id });
    expect(code.status).toBe(201);
    expect(await needs('POST', `/api/v1/org/requests/${await asks(code.body.short, 'Kim')}/approve`, {})).toBe(false);

    const robin = (await member('Robin')).person!.id;
    const members = `/api/v1/spaces/${team.body.id}/members`;
    expect(await needs('POST', members, { person: robin, spaceRole: 'lead' })).toBe(true);
    expect(await needs('POST', members, { person: robin, spaceRole: 'member' })).toBe(false);
    expect(await needs('PATCH', `${members}/${robin}`, { nickname: 'Rob' })).toBe(false);
    expect(await needs('PATCH', `${members}/${robin}`, { spaceRole: 'lead' })).toBe(true);
  });

  it('letting in members needs it too when the role new people get is more than a member', async () => {
    const { s, ask, admin, d } = await withPasskey();
    const needs = needing(ask, d);
    const team = await ask(d, 'POST', '/api/v1/spaces', { name: 'Year 7', color: 'fern', layout: 'team' });
    expect(team.status).toBe(201);
    const shelf = (await ask(d, 'POST', '/api/v1/collections', { name: 'Science' })).body.id;
    const role = await ask(admin, 'POST', '/api/v1/org/roles', { name: 'Readers', can: [], opens: [{ collection: shelf, level: 'read' }] });
    expect(role.status).toBeLessThan(300);
    expect(await needs('PATCH', `/api/v1/spaces/${team.body.id}`, { joinMode: 'open' })).toBe(false);
    expect(await needs('PATCH', `/api/v1/spaces/${team.body.id}`, { joinMode: 'approve' })).toBe(false);
    const { request } = (await j(await (await s.device()).join(team.body.code.short, 'Kim'))).body;
    expect((await ask(admin, 'PUT', '/api/v1/org/roles/default', { role: role.body.id })).status).toBeLessThan(300);
    expect(await needs('POST', `/api/v1/org/requests/${request}/approve`, {})).toBe(true);
    expect(await needs('PATCH', `/api/v1/spaces/${team.body.id}`, { joinMode: 'open' })).toBe(true);
    expect(await needs('POST', '/api/v1/spaces', { name: 'Open', color: 'fern', layout: 'team', joinMode: 'open' })).toBe(true);
  });

  it('signing a real device out or removing a passkey needs it; signing a browser out does not', async () => {
    const { ask, admin, d, key, panel, member } = await withPasskey();
    const needs = needing(ask, d);
    const me = admin.person!.id;
    expect(await needs('DELETE', `/api/v1/me/devices/${admin.id}`)).toBe(true);
    expect(await needs('DELETE', `/api/v1/org/people/${me}/devices/${admin.id}`)).toBe(true);
    const robin = await member('Robin');
    expect(await needs('DELETE', `/api/v1/org/people/${robin.person!.id}/devices/${robin.id}`)).toBe(true);
    expect(await needs('DELETE', `/api/v1/org/people/${me}/passkeys/${key.id}`)).toBe(true);
    expect(await needs('DELETE', `/api/v1/me/devices/${(await panel()).id}`)).toBe(false);
    expect((await ask(admin, 'GET', '/api/v1/me/devices')).status).toBe(200);
  });

  it('moving something into a collection needs it once a role opens one', async () => {
    const { ask, admin, d } = await withPasskey();
    const nb = crypto.randomUUID();
    expect((await ask(admin, 'POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' })).status).toBe(201);
    const needs = needing(ask, d);
    const shelf = (await ask(d, 'POST', '/api/v1/collections', { name: 'Science' })).body.id;
    expect(await needs('PUT', `/api/v1/notebooks/${nb}/collection`, { collection: shelf })).toBe(false);
    expect((await ask(admin, 'POST', '/api/v1/org/roles', { name: 'Readers', can: [], opens: [{ collection: shelf, level: 'read' }] })).status).toBeLessThan(300);
    expect(await needs('PUT', `/api/v1/notebooks/${nb}/collection`, { collection: null })).toBe(true);
    expect(await needs('PATCH', `/api/v1/collections/${shelf}`, { name: 'Maths' })).toBe(true);
  });

  it('what only the app may do stays refused', async () => {
    const { ask, d, key } = await withPasskey();
    const first = await ask(d, ...change);
    expect((await ask(d, 'POST', '/api/v1/me/devices', {}, await key.header(first.body.challenge))).body.reason).toBe('app_only');
  });
});

describe('saving a passkey', () => {
  it('one for each code from the app, within ten minutes; after that an existing passkey must agree', async () => {
    const { s, ask, d, key, save, panel } = await withPasskey();
    const more = await SoftPasskey.make(d.origin);
    expect((await save(d, more)).body.reason).toBe('passkey_required');
    const st = await ask(d, 'POST', '/api/v1/me/passkeys/start', {});
    const body = { ...(await more.create(st.body.challenge)), label: 'Phone' };
    const first = await ask(d, 'POST', '/api/v1/me/passkeys', body);
    expect((await ask(d, 'POST', '/api/v1/me/passkeys', body, await key.header(first.body.challenge))).status).toBe(201);
    const late = await panel();
    s.clock.advance(11 * MINUTE);
    expect((await save(late, await SoftPasskey.make(d.origin))).body.reason).toBe('passkey_required');
  });

  it('a browser signed in by a passkey cannot save another on its own', async () => {
    const { passkeyIn, save } = await withPasskey();
    const { b } = await passkeyIn();
    await b.signIn();
    expect((await save(b, await SoftPasskey.make(b.origin))).body.reason).toBe('passkey_required');
  });

  it('refuses one made for another server, unchecked, twice, or with a challenge for something else', async () => {
    const { ask, key, save, panel } = await withPasskey();
    for (const t of [{ rp: 'evil.test' }, { origin: 'https://evil.test' }, { flags: 0x41 }, { flags: 0x05 }, { type: 'webauthn.get' }] as PasskeyTweak[]) {
      const d = await panel();
      expect((await save(d, await SoftPasskey.make(d.origin), t)).body).toMatchObject({ error: 'bad_request', reason: 'passkey' });
    }
    const d = await panel();
    expect((await save(d, key)).body.reason).toBe('passkey_known');
    const first = await ask(d, ...change);
    const made = await (await SoftPasskey.make(d.origin)).create(first.body.challenge);
    expect((await ask(d, 'POST', '/api/v1/me/passkeys', made)).body.reason).toBe('passkey');
  });

  it('a browser that could not keep its first one is told before it makes it', async () => {
    const { s, ask, panel } = await server();
    const d = await panel();
    s.clock.advance(11 * MINUTE);
    expect((await ask(d, 'POST', '/api/v1/me/passkeys/start', {})).body).toMatchObject({ reason: 'passkey_required', passkeys: [] });
  });

  it('the app itself has none to save', async () => {
    const { ask, admin } = await withPasskey();
    const st = await ask(admin, 'POST', '/api/v1/me/passkeys/start', {});
    const made = await (await SoftPasskey.make(admin.origin)).create(st.body.challenge);
    expect((await ask(admin, 'POST', '/api/v1/me/passkeys', made)).status).toBe(403);
  });
});

describe('signing in with a passkey', () => {
  it('works, and the browser is like any other', async () => {
    const { ask, admin, passkeyIn, confirmed } = await withPasskey();
    const { b, r } = await passkeyIn();
    expect(r.body).toMatchObject({ state: 'approved', as: 'Alex' });
    expect((await b.signIn()).status).toBe(200);
    expect((await ask(b, 'GET', '/api/v1/org/people')).status).toBe(200);
    expect((await confirmed(b, ...change)).status).toBe(200);
    expect((await ask(admin, 'GET', '/api/v1/org/panels')).body.items.map((i: { label: string }) => i.label)).toContain('Edge');
  });

  it('refuses a wrong one, the same answer twice, one for another device, and one without the checks', async () => {
    const { s, passkeyIn, key } = await withPasskey();
    expect((await passkeyIn(await SoftPasskey.make(key.origin))).r.body).toMatchObject({ error: 'not_found', reason: 'passkey' });
    for (const t of [{ flags: 0x01 }, { rp: 'evil.test' }, { origin: 'https://evil.test' }] as PasskeyTweak[]) expect((await passkeyIn(key, t)).r.status).toBe(404);
    const { body, r } = await passkeyIn();
    expect(r.status).toBe(200);
    const c = await s.device();
    expect((await c.req('POST', '/api/v1/join', { ...body, device: c.id, publicKey: c.publicKey })).status).toBe(404);
    const e = await s.device();
    expect((await e.req('POST', '/api/v1/join', { ...body, panel: undefined, device: e.id, publicKey: e.publicKey })).status).toBe(400);
  });

  it('a question for a device signature is not one for a passkey, and asking has a limit for each network', async () => {
    const { s, key } = await withPasskey();
    const b = await s.device();
    const nonce = async (more: object) => j(await b.req('POST', '/api/v1/session/challenge', { device: b.id, ...more }));
    const join = async (n: string) => {
      s.clock.advance(1);
      return j(await b.req('POST', '/api/v1/join', { passkey: await key.get(n), device: b.id, publicKey: b.publicKey, boxKey: null, name: 'Browser', platform: 'web', appVersion: '1.1.0', label: 'Edge', panel: true }));
    };
    expect((await join((await nonce({})).body.nonce)).status).toBe(404);
    const slow = (await nonce({ passkey: true })).body.nonce;
    s.clock.advance(4 * MINUTE);
    expect((await join(slow)).status).toBe(200);
    let last = 200;
    for (let i = 0; i < 300 && last === 200; i++) last = (await nonce({ passkey: true })).status;
    expect(last).toBe(429);
    expect((await nonce({})).status).toBe(200);
  });

  it('only for someone who still manages the server, and only while this is on', async () => {
    const { ask, allow, admin, save, passkeyIn, member, enter } = await withPasskey();
    const other = await member('Robin', 'admin');
    const link = await ask(other, 'POST', '/api/v1/me/panel', {});
    const d = (await enter({ token: String(link.body.link).split('#')[1]! })).d;
    await d.signIn();
    const robin = await SoftPasskey.make(d.origin);
    await save(d, robin);
    expect((await ask(admin, 'PATCH', `/api/v1/org/people/${other.person!.id}`, { role: 'lead', confirm: 'Robin' })).status).toBe(200);
    expect((await passkeyIn(robin)).r.body.reason).toBe('not_admin');
    await allow(false);
    expect((await passkeyIn()).r.body.reason).toBe('panel_off');
  });
});

describe('the list, and taking one away', () => {
  it('ends it and the browsers it signed in, and everyone with a say can see it', async () => {
    const { ask, admin, d, key, passkeyIn, confirmed } = await withPasskey();
    const { b } = await passkeyIn();
    await b.signIn();
    expect((await ask(admin, 'GET', '/api/v1/org/panels')).body.passkeys).toMatchObject([{ id: key.id, name: 'Alex', label: 'Firefox' }]);
    expect((await ask(admin, 'DELETE', `/api/v1/org/people/${admin.person!.id}/passkeys/${key.id}`)).status).toBe(200);
    expect((await ask(b, 'GET', '/api/v1/org/people')).body.error).toBe('device_revoked');
    expect((await passkeyIn()).r.status).toBe(404);
    expect((await ask(d, ...change)).body.passkeys).toEqual([]);
    void confirmed;
    const log = (await ask(admin, 'GET', '/api/v1/org/audit')).body.items.map((i: { action: string }) => i.action);
    expect(log).toEqual(expect.arrayContaining(['passkey.add', 'passkey.remove']));
  });

  it("is not another person's to take, unless they look after people", async () => {
    const { ask, admin, key, member } = await withPasskey();
    const lead = await member('Robin');
    const path = `/api/v1/org/people/${admin.person!.id}/passkeys/${key.id}`;
    expect((await ask(lead, 'DELETE', path)).status).toBe(403);
    expect((await ask(lead, 'DELETE', `/api/v1/org/people/${lead.person!.id}/passkeys/${key.id}`)).status).toBe(404);
    const second = await member('Kim', 'admin');
    expect((await ask(second, 'DELETE', path)).body.error).toBe('confirm_required');
  });
});

describe('what a new admin asked for in a browser', () => {
  const asked = async () => {
    const k = await withPasskey();
    const b = await k.member('Robin', 'admin');
    const link = await k.ask(b, 'POST', '/api/v1/me/panel', {});
    const d = (await k.enter({ token: String(link.body.link).split('#')[1]! })).d;
    await d.signIn();
    const robin = await SoftPasskey.make(d.origin);
    await k.save(d, robin);
    const r = await k.confirmed(d, 'PATCH', '/api/v1/org/settings', { 'devices.max': 1 }, robin);
    expect(r.status).toBe(202);
    const approve = async () => {
      await k.admin.signIn();
      return (await k.ask(k.admin, 'POST', `/api/v1/org/approvals/${r.body.request}/approve`, {})).body;
    };
    return { ...k, b, d, approve };
  };
  it('still stands when the browser ran out or was signed out by them', async () => {
    const one = await asked();
    one.s.clock.advance(PANEL_IDLE_MS);
    expect((await one.ask(one.d, 'GET', '/api/v1/org/people')).body.reason).toBe('panel_ended');
    expect(await one.approve()).toMatchObject({ state: 'done' });
    const two = await asked();
    await two.ask(two.d, 'DELETE', '/api/v1/me/panel');
    expect(await two.approve()).toMatchObject({ state: 'done' });
  });
  it('does not when someone removed the browser', async () => {
    const k = await asked();
    expect((await k.ask(k.admin, 'DELETE', `/api/v1/org/people/${k.b.person!.id}/devices/${k.d.id}`, { confirm: 'Robin' })).status).toBe(200);
    expect((await k.approve()).error).toBe('not_found');
  });
});

it('reads signatures as browsers write them, and nothing looser', () => {
  const ok = [0x30, 6, 2, 1, 5, 2, 1, 7];
  expect(rawSignature(new Uint8Array(ok))!.filter((x) => x)).toEqual(new Uint8Array([5, 7]));
  for (const bad of [[], [0x30], [0x30, 6, 2, 1, 5, 2, 1], [...ok, 0], [0x30, 7, ...ok.slice(2), 0], [0x30, 6, 2, 0, 2, 1, 7, 0], [0x30, 37, 2, 33, ...Array(33).fill(1), 2, 0]]) expect(rawSignature(new Uint8Array(bad))).toBeNull();
});
