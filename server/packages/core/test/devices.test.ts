// A person's own devices (docs/server/28): the code whose secret the server never sees, letting a device in
// by its key, and the messages between one person's devices.
import { describe, expect, it } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';
import { ORG_MIGRATIONS } from '../src/org/schema.js';

const j = async (r: Response | Promise<Response>) => {
  const x = await r;
  return { status: x.status, body: (await x.json()) as Record<string, any> };
};

/** Time moves between requests, as it does: two of the same in one millisecond are a replay. */
function server(): TestServer {
  const s = new TestServer();
  const now = s.clock.now.bind(s.clock);
  s.clock.now = () => (s.clock.advance(1), now());
  return s;
}

async function setUp(max = 5) {
  const s = server();
  const { admin } = await s.setUp('Eric', 'Home', 'personal');
  expect((await admin.req('PATCH', '/api/v1/org/settings', { 'devices.max': max })).status).toBe(200);
  return { s, admin };
}

const begin = (d: TestDevice, locator: string, body = 'aGVsbG8') => d.req('POST', '/api/v1/pair', { locator, device: d.id, publicKey: d.publicKey, body });
const joinBody = (d: TestDevice) => ({ grant: true, device: d.id, publicKey: d.publicKey, boxKey: null, name: 'x', platform: 'linux', appVersion: '1.1.0', label: 'Laptop' });
const letIn = (a: TestDevice, d: TestDevice, replaces: string | null = null) => a.req('POST', '/api/v1/me/grants', { device: d.id, publicKey: d.publicKey, replaces });

async function add(s: TestServer, admin: TestDevice): Promise<TestDevice> {
  const d = await s.device();
  expect((await letIn(admin, d)).status).toBe(201);
  expect((await j(d.req('POST', '/api/v1/join', joinBody(d)))).body.state).toBe('approved');
  await d.signIn();
  return d;
}

async function someoneElse(s: TestServer, admin: TestDevice): Promise<TestDevice> {
  const code = await j(admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
  const t = await s.device();
  const asked = await j(t.join(code.body.short, 'Sam'));
  if (asked.body.state === 'pending') await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
  await t.signIn();
  return t;
}

describe('putting two devices in touch', () => {
  it('passes messages both ways and ends for both', async () => {
    const { s, admin } = await setUp();
    const open = await j(admin.req('POST', '/api/v1/me/pairings', { locator: 'K7Q' }));
    expect(open.status).toBe(201);
    expect(Math.abs(open.body.expires - s.clock.now() - 15 * 60_000)).toBeLessThan(1000);
    const d = await s.device();
    const t = await j(begin(d, 'K7Q'));
    expect(t.body.left).toBe(2);
    const at = `/api/v1/me/pairings/${open.body.id}`;
    const seen = await j(admin.req('GET', at));
    expect(seen.body.try).toEqual({ id: t.body.id, device: d.id });
    expect(seen.body.messages).toEqual([{ n: 1, body: 'aGVsbG8' }]);
    expect((await admin.req('POST', at, { try: t.body.id, body: 'b25l' })).status).toBe(200);
    expect((await j(d.req('GET', `/api/v1/pair/${t.body.id}?after=0`))).body.messages).toEqual([{ n: 2, body: 'b25l' }]);
    expect((await d.req('POST', `/api/v1/pair/${t.body.id}`, { body: 'dHdv' })).status).toBe(200);
    expect((await j(admin.req('GET', `${at}?try=${t.body.id}&after=1`))).body.messages).toEqual([{ n: 3, body: 'dHdv' }]);
    await admin.req('DELETE', at);
    expect((await j(d.req('GET', `/api/v1/pair/${t.body.id}?after=0`))).body).toEqual({ state: 'closed', messages: [] });
  });

  it('a waiting read answers as soon as there is something', async () => {
    const { s, admin } = await setUp();
    const open = await j(admin.req('POST', '/api/v1/me/pairings', { locator: 'K7Q' }));
    const waiting = j(admin.req('GET', `/api/v1/me/pairings/${open.body.id}?wait=20`));
    const d = await s.device();
    await begin(d, 'K7Q');
    expect((await waiting).body.messages).toHaveLength(1);
  });

  it('ends after three tries, however they came', async () => {
    const { s, admin } = await setUp();
    const open = await j(admin.req('POST', '/api/v1/me/pairings', { locator: 'K7Q' }));
    for (let i = 0; i < 3; i++) {
      const d = await s.device();
      const t = await j(begin(d, 'K7Q'));
      expect(t.status).toBe(201);
      await d.req('DELETE', `/api/v1/pair/${t.body.id}`);
    }
    expect((await j(begin(await s.device(), 'K7Q'))).body.error).toBe('code_closed');
    expect((await j(admin.req('GET', `/api/v1/me/pairings/${open.body.id}`))).body.state).toBe('closed');
  });

  it('one try at a time, and nobody else can read or write it', async () => {
    const { s, admin } = await setUp();
    const open = await j(admin.req('POST', '/api/v1/me/pairings', { locator: 'K7Q' }));
    const d = await s.device();
    const t = await j(begin(d, 'K7Q'));
    const spy = await s.device();
    expect((await j(begin(spy, 'K7Q'))).body.error).toBe('busy');
    expect((await spy.req('GET', `/api/v1/pair/${t.body.id}`)).status).toBeGreaterThanOrEqual(400);
    // The same id with another key: the signature is checked with the key the try began with.
    const fake = await s.device(d.id);
    expect((await fake.req('GET', `/api/v1/pair/${t.body.id}`)).status).toBe(401);
    const other = await add(s, admin);
    expect((await j(other.req('GET', `/api/v1/me/pairings/${open.body.id}`))).body.state).toBe('closed');
    expect((await other.req('POST', `/api/v1/me/pairings/${open.body.id}`, { try: t.body.id, body: 'eA' })).status).toBe(404);
  });

  it('a device already here can get to know another of the same person, and nobody else can', async () => {
    const s = server();
    const { admin } = await s.setUp();
    const second = await add(s, admin);
    await admin.req('POST', '/api/v1/me/pairings', { locator: 'K7Q' });
    const t = await j(begin(second, 'K7Q'));
    expect(t.status).toBe(201);
    await second.req('DELETE', `/api/v1/pair/${t.body.id}`);
    const kim = await someoneElse(s, admin);
    expect((await j(begin(kim, 'K7Q'))).body.reason).toBe('signed_in');
    // The same device id with another key is somebody else.
    const fake = await s.device(second.id);
    expect((await begin(fake, 'K7Q')).status).toBeGreaterThanOrEqual(401);
  });

  it('is gone after 15 minutes, and a wrong start of a code counts as a guess', async () => {
    const { s, admin } = await setUp();
    await admin.req('POST', '/api/v1/me/pairings', { locator: 'K7Q' });
    s.clock.advance(15 * 60_000);
    const d = await s.device();
    for (let i = 0; i < 10; i++) expect((await j(begin(d, 'K7Q'))).status).toBe(404);
    expect((await j(begin(d, 'K7Q'))).body.reason).toBe('device');
  });

  it('takes the first letters only: a whole code is refused, not looked up', async () => {
    const { s, admin } = await setUp();
    expect((await admin.req('POST', '/api/v1/me/pairings', { locator: 'K7Q4XH9TP' })).status).toBe(400);
    expect((await begin(await s.device(), 'K7Q4XH9TP')).status).toBe(400);
  });

  it('two people waiting cannot share the same letters, and a new code ends the last', async () => {
    const { s, admin } = await setUp();
    const second = await add(s, admin);
    const one = await j(admin.req('POST', '/api/v1/me/pairings', { locator: 'K7Q' }));
    expect((await j(second.req('POST', '/api/v1/me/pairings', { locator: 'K7Q' }))).body.taken).toBe(true);
    await admin.req('POST', '/api/v1/me/pairings', { locator: 'ABC' });
    expect((await j(admin.req('GET', `/api/v1/me/pairings/${one.body.id}`))).body.state).toBe('closed');
  });
});

describe('letting a device in by its key', () => {
  it('works once, for that key only', async () => {
    const { s, admin } = await setUp();
    const d = await s.device();
    await letIn(admin, d);
    const thief = await s.device(d.id);
    expect((await thief.req('POST', '/api/v1/join', joinBody(thief))).status).toBe(404);
    expect((await j(d.req('POST', '/api/v1/join', joinBody(d)))).body.state).toBe('approved');
    await d.signIn();
    expect(d.person!.id).toBe(admin.person!.id);
    await admin.req('DELETE', `/api/v1/me/devices/${d.id}`);
    d.token = null;
    expect((await d.req('POST', '/api/v1/join', joinBody(d))).status).toBe(404);
  });

  it('is never a code someone could type', async () => {
    const { s, admin } = await setUp();
    const d = await s.device();
    await letIn(admin, d);
    const short = s.sqlOf('org', 'org').one<{ short: string }>('SELECT short FROM code WHERE bound_key IS NOT NULL')!.short;
    const other = await s.device();
    expect((await other.join(`${short.slice(0, 4)}-${short.slice(4)}`, 'x')).status).toBe(404);
  });

  it('ends when any device of the person is signed out, and after a day', async () => {
    const { s, admin } = await setUp();
    const lost = await add(s, admin);
    const d = await s.device();
    await letIn(lost, d);
    await admin.req('DELETE', `/api/v1/me/devices/${lost.id}`);
    expect((await d.req('POST', '/api/v1/join', joinBody(d))).status).toBe(404);
    await letIn(admin, d);
    s.clock.advance(24 * 3_600_000);
    expect((await d.req('POST', '/api/v1/join', joinBody(d))).status).toBeGreaterThanOrEqual(400);
  });

  it('at the limit, says which device goes first and signs out only that one', async () => {
    const { s, admin } = await setUp(2);
    const old = await add(s, admin);
    const d = await s.device();
    const asked = await j(letIn(admin, d));
    expect(asked.body).toMatchObject({ error: 'confirm_required', reason: 'replaces', device: old.id });
    expect((await letIn(admin, d, old.id)).status).toBe(201);
    expect((await j(d.req('POST', '/api/v1/join', joinBody(d)))).body.state).toBe('approved');
    expect((await j(old.req('GET', '/api/v1/me/devices'))).body.error).toBe('device_revoked');
  });

  it('is refused where an admin has turned adding devices off', async () => {
    const s = server();
    const { admin } = await s.setUp();
    await admin.req('PATCH', '/api/v1/org/settings', { 'devices.selfAdd': false });
    const t = await someoneElse(s, admin);
    expect((await j(letIn(t, await s.device()))).body.reason).toBe('devices_off');
    expect((await j(t.req('POST', '/api/v1/me/pairings', { locator: 'K7Q' }))).body.reason).toBe('devices_off');
    expect((await letIn(admin, await s.device())).status).toBe(201);
  });
});

describe('messages between a person\'s own devices', () => {
  it('reach the other device once taken, and only that person\'s', async () => {
    const { s, admin } = await setUp();
    const d = await add(s, admin);
    expect((await admin.req('POST', '/api/v1/me/mail', { to: d.id, body: 'c2VhbGVk' })).status).toBe(201);
    const got = await j(d.req('GET', '/api/v1/me/mail'));
    expect(got.body.items).toMatchObject([{ from: admin.id, body: 'c2VhbGVk' }]);
    expect((await j(admin.req('GET', '/api/v1/me/mail'))).body.items).toEqual([]);
    await admin.req('DELETE', `/api/v1/me/mail/${got.body.items[0].id}`); // not theirs to take
    expect((await j(d.req('GET', '/api/v1/me/mail'))).body.items).toHaveLength(1);
    await d.req('DELETE', `/api/v1/me/mail/${got.body.items[0].id}`);
    expect((await j(d.req('GET', '/api/v1/me/mail'))).body.items).toEqual([]);
  });

  it('never reach another person, and stop at a limit', async () => {
    const s = server();
    const { admin } = await s.setUp();
    const t = await someoneElse(s, admin);
    expect((await t.req('POST', '/api/v1/me/mail', { to: admin.id, body: 'eA' })).status).toBe(404);
    const d = await add(s, admin);
    for (let i = 0; i < 50; i++) expect((await admin.req('POST', '/api/v1/me/mail', { to: d.id, body: 'eA' })).status).toBe(201);
    expect((await j(admin.req('POST', '/api/v1/me/mail', { to: d.id, body: 'eA' }))).body.error).toBe('over_limit');
    s.clock.advance(14 * 24 * 3_600_000);
    await admin.signIn();
    expect((await admin.req('POST', '/api/v1/me/mail', { to: d.id, body: 'eA' })).status).toBe(201);
  });

  it('go with the device when it is signed out', async () => {
    const { s, admin } = await setUp();
    const d = await add(s, admin);
    await admin.req('POST', '/api/v1/me/mail', { to: d.id, body: 'eA' });
    await admin.req('DELETE', `/api/v1/me/devices/${d.id}`);
    expect(Number(s.sqlOf('org', 'org').one<{ n: number }>('SELECT COUNT(*) AS n FROM device_mail')!.n)).toBe(0);
  });
});

it('the migration is one an older build can live with', () => {
  expect(ORG_MIGRATIONS[16]).toMatch(/^\s*-- additive/);
});
