// Step 2: setup, sessions, joining, devices, codes (build plan 12 §9; 04 §1, §5; spec 15 §3 to §5).
import { describe, expect, it } from 'vitest';
import { TestServer, TEST_SECRETS, type TestDevice } from '@openote/testkit';
import { handleFront } from '@openote/core';
import { validate } from '@openote/protocol';

const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });

async function staffCode(s: TestServer, admin: TestDevice): Promise<string> {
  const r = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
  expect(r.status).toBe(201);
  return r.body.short;
}

async function joinAsTeacher(s: TestServer, admin: TestDevice, name = 'Ms Patel'): Promise<TestDevice> {
  const code = await staffCode(s, admin);
  const t = await s.device();
  const asked = await j(await t.join(code, name));
  expect(asked.body.state).toBe('pending');
  const approved = await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
  expect(approved.status).toBe(200);
  expect((await t.signIn()).status).toBe(200);
  return t;
}

const randomNonce = () => Buffer.from(crypto.getRandomValues(new Uint8Array(32))).toString('base64url');

describe('setup (05 §3.1)', () => {
  it('needs the setup token, and is gone once finished', async () => {
    const s = new TestServer();
    expect((await s.fetch('/setup')).status).toBe(403);
    expect((await s.fetch('/setup?code=wrong')).status).toBe(403);
    const form = await s.fetch(`/setup?code=${TEST_SECRETS.SETUP_TOKEN}`);
    expect(form.status).toBe(200);
    expect(form.headers.get('Content-Security-Policy')).toContain("default-src 'none'");
    const html = await form.text();
    expect(html).toContain('Recovery code');
    // Personal is first and ticked (Eric's first deploy made a School server by default).
    expect(html).toMatch(/name="kind" value="personal" checked/);
    expect(html.indexOf('value="personal"')).toBeLessThan(html.indexOf('value="organisation"'));
    // No time zone is guessed: empty unless the host knows the visitor's.
    expect(html).toContain('name="timeZone" value=""');
    // The recovery code can be saved as a file without any script: the same code as the form sends.
    const shown = /name="recoveryCode" value="([A-Z0-9-]+)"/.exec(html)![1]!;
    const link = /download="Openote recovery code\.txt" href="data:text\/plain;charset=utf-8,([^"]+)"/.exec(html);
    expect(decodeURIComponent(link![1]!)).toContain(`Recovery code: ${shown}`);
    await s.setUp();
    expect((await s.fetch(`/setup?code=${TEST_SECRETS.SETUP_TOKEN}`)).status).toBe(404);
    const wk = await j(await s.fetch('/.well-known/openote'));
    expect(wk.body.state).toBe('active');
    expect(wk.body.name).toBe('Riverside High School');
  });

  it('speaks the browser\'s language before setup, and fills in the time zone the host knows', async () => {
    const s = new TestServer();
    const req = new Request(`https://notes.test.example/setup?code=${TEST_SECRETS.SETUP_TOKEN}`, { headers: { 'Accept-Language': 'de-DE,de;q=0.9,en;q=0.5' } });
    const res = await handleFront({ clock: s.clock, log: s.log, secrets: s.secrets, actors: s, blobs: s.blobs }, req, { timeZone: 'Europe/Berlin' });
    const html = await res.text();
    expect(html).toContain('<html lang="de">');
    expect(html).toContain('Einrichtung abschließen');
    expect(html).toContain('name="timeZone" value="Europe/Berlin"');
    expect(html).toMatch(/<option value="de" selected>/);
  });

  it('works from the HTML form too, and refuses without the saved tick', async () => {
    const s = new TestServer();
    const base = { code: TEST_SECRETS.SETUP_TOKEN, kind: 'school', name: 'R', timeZone: 'UTC', updatesTime: '00:00', adminName: 'A', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2' };
    const no = await s.fetch('/setup', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams(base).toString() });
    expect(no.status).toBe(400);
    const yes = await s.fetch('/setup', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ ...base, saved: 'true' }).toString() });
    expect(yes.status).toBe(201);
    expect(await yes.text()).toMatch(/[A-HJKMNP-Z2-9]{4}-[A-HJKMNP-Z2-9]{4}/);
  });

  it('is impossible when no setup token is configured', async () => {
    const s = new TestServer();
    (s as unknown as { secrets: { get: (n: string) => Promise<string | undefined> } }).secrets = { get: async (n) => (n === 'SETUP_TOKEN' ? undefined : TEST_SECRETS.SESSION_KEY) };
    expect((await s.fetch('/setup?code=anything')).status).toBe(403);
  });

  it('refuses sign-in and joining before setup', async () => {
    const s = new TestServer();
    const d = await s.device();
    expect((await d.join('ABCD-EFGH', 'x')).status).toBe(503);
  });
});

describe('sessions (spec §4)', () => {
  it('gives a token and a session answer that matches its schema', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const r = await j(await admin.signIn());
    expect(validate('http', 'session', r.body)).toEqual([]);
    expect(r.body.person.role).toBe('admin');
    expect(r.body.devices.max).toBe(2);
    expect(r.body.expires - s.clock.now()).toBe(3_600_000);
  });

  it('answers a challenge for an unknown device exactly like a known one', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const a = await j(await s.fetch('/api/v1/session/challenge', { method: 'POST', body: JSON.stringify({ device: admin.id }) }));
    const b = await j(await s.fetch('/api/v1/session/challenge', { method: 'POST', body: JSON.stringify({ device: crypto.randomUUID() }) }));
    expect(Object.keys(a.body)).toEqual(Object.keys(b.body));
    expect(a.status).toBe(b.status);
  });

  it('refuses a challenge used twice, an expired one, and one signed for another server', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const { body: c } = await j(await s.fetch('/api/v1/session/challenge', { method: 'POST', body: JSON.stringify({ device: admin.id }) }));
    const sig = await admin.sign(`openote-session-v1\n${s.origin}\n${c.nonce}`);
    const send = () => s.fetch('/api/v1/session', { method: 'POST', body: JSON.stringify({ device: admin.id, nonce: c.nonce, signature: sig }) });
    expect((await send()).status).toBe(200);
    expect((await j(await send())).body.error).toBe('bad_signature');

    const { body: c2 } = await j(await s.fetch('/api/v1/session/challenge', { method: 'POST', body: JSON.stringify({ device: admin.id }) }));
    s.clock.advance(61_000);
    const late = await s.fetch('/api/v1/session', { method: 'POST', body: JSON.stringify({ device: admin.id, nonce: c2.nonce, signature: await admin.sign(`openote-session-v1\n${s.origin}\n${c2.nonce}`) }) });
    expect((await j(late)).body.error).toBe('bad_signature');

    const { body: c3 } = await j(await s.fetch('/api/v1/session/challenge', { method: 'POST', body: JSON.stringify({ device: admin.id }) }));
    const other = await s.fetch('/api/v1/session', { method: 'POST', body: JSON.stringify({ device: admin.id, nonce: c3.nonce, signature: await admin.sign(`openote-session-v1\nhttps://evil.example\n${c3.nonce}`) }) });
    expect((await j(other)).body.error).toBe('bad_signature');
  });

  it('takes a challenge only from the device it was given to, unchanged, and once even when sent twice at the same moment', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const ask = async (device: string) => (await j(await s.fetch('/api/v1/session/challenge', { method: 'POST', body: JSON.stringify({ device }) }))).body.nonce as string;
    const send = async (nonce: string) => s.fetch('/api/v1/session', { method: 'POST', body: JSON.stringify({ device: admin.id, nonce, signature: await admin.sign(`openote-session-v1\n${s.origin}\n${nonce}`) }) });
    expect((await send(await ask(crypto.randomUUID()))).status).not.toBe(200);
    const good = await ask(admin.id);
    const raw = Buffer.from(good, 'base64url');
    for (const i of [0, 5, 6, 15, 16, 31]) {
      const bad = Buffer.from(raw);
      bad[i]! ^= 1;
      expect((await j(await send(bad.toString('base64url')))).body.error).toBe('bad_signature');
    }
    expect((await send(randomNonce())).status).not.toBe(200);
    // A wrong answer in the device's name does not use the challenge up.
    const wrong = await s.fetch('/api/v1/session', { method: 'POST', body: JSON.stringify({ device: admin.id, nonce: good, signature: Buffer.alloc(64, 7).toString('base64url') }) });
    expect(wrong.status).not.toBe(200);
    expect((await Promise.all([send(good), send(good), send(good)])).filter((r) => r.status === 200)).toHaveLength(1);
  });

  it('a token expires after an hour; signing in again works', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    expect((await admin.req('GET', '/api/v1/me/devices')).status).toBe(200);
    s.clock.advance(3_600_000);
    expect((await j(await admin.req('GET', '/api/v1/me/devices'))).body.error).toBe('unauthorised');
    await admin.signIn();
    expect((await admin.req('GET', '/api/v1/me/devices')).status).toBe(200);
  });

  it('a device clock minutes out is told the server time, and signing again with it works', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    // Ten minutes slow, as a laptop that missed its time sync might be.
    const off = await j(await admin.req('GET', '/api/v1/org/people', undefined, { time: s.clock.now() - 600_000 }));
    expect(off.status).toBe(401);
    expect(off.body.error).toBe('bad_signature');
    expect(off.body.reason).toBe('clock');
    expect(off.body.serverTime).toBe(s.clock.now());
    // The device adds the difference and signs again: accepted.
    expect((await admin.req('GET', '/api/v1/org/people', undefined, { time: off.body.serverTime as number })).status).toBe(200);
    // A bad signature with a good time says nothing about the clock.
    const thief = await s.device();
    thief.token = admin.token;
    const bad = await j(await thief.req('GET', '/api/v1/org/people'));
    expect(bad.body.error).toBe('bad_signature');
    expect(bad.body.reason).toBeUndefined();
    expect(bad.body.serverTime).toBeUndefined();
  });

  it('management needs both the token and a fresh signature from the same device (10 §3.3)', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    expect((await j(await admin.req('GET', '/api/v1/org/people', undefined, { sign: false }))).body.error).toBe('bad_signature');
    expect((await j(await admin.req('GET', '/api/v1/org/people', undefined, { session: false }))).body.error).toBe('unauthorised');
    expect((await j(await admin.req('GET', '/api/v1/org/people', undefined, { time: s.clock.now() - 61_000 }))).body.error).toBe('bad_signature');
    // A stolen token used from another device is refused.
    const thief = await s.device();
    thief.token = admin.token;
    expect((await j(await thief.req('GET', '/api/v1/org/people'))).body.error).toBe('bad_signature');
    expect((await admin.req('GET', '/api/v1/org/people')).status).toBe(200);
  });

  it('refuses a replayed signature', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    let captured: RequestInit | undefined;
    const spy = await (await import('@openote/testkit')).TestDevice.make(async (p, init) => {
      captured = init;
      return s.fetch(p, init);
    }, s.origin, { now: () => s.clock.now() });
    (spy as unknown as { keys: unknown }).keys = (admin as unknown as { keys: unknown }).keys;
    Object.defineProperty(spy, 'id', { value: admin.id });
    spy.token = admin.token;
    expect((await spy.req('GET', '/api/v1/me/devices')).status).toBe(200);
    expect((await j(await s.fetch('/api/v1/me/devices', captured))).body.error).toBe('replayed');
  });

  it('"sign everyone out" ends every token, and needs the organisation name', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin);
    expect((await j(await admin.req('POST', '/api/v1/org/sessions/end-all', {}))).body.error).toBe('confirm_required');
    expect((await admin.req('POST', '/api/v1/org/sessions/end-all', { confirm: 'Riverside High School' })).status).toBe(200);
    expect((await j(await t.req('GET', '/api/v1/me/devices'))).body.error).toBe('unauthorised');
    expect((await t.signIn()).status).toBe(200);
    expect((await t.req('GET', '/api/v1/me/devices')).status).toBe(200);
  });
});

describe('joining (spec §5)', () => {
  it('the whole staff join: code, ask, wait, approve, sign in', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const code = await staffCode(s, admin);
    const look = await j(await s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: code.toLowerCase().replace('-', ' ') }) }));
    expect(validate('http', 'lookup', look.body)).toEqual([]);
    expect(look.body).toMatchObject({ scope: 'staff', org: 'Riverside High School', open: true, mode: 'approve' });

    const t = await s.device();
    const asked = await j(await t.join(code, 'Ms Patel'));
    expect(validate('http', 'join', asked.body)).toEqual([]);
    expect(asked.body.state).toBe('pending');
    // Not signed in yet.
    expect((await j(await t.signIn())).body.error).toBe('unknown_device');

    // The teacher waits; the admin approves while they wait.
    const waiting = t.req('GET', `/api/v1/join/${asked.body.request}?wait=25`);
    const list = await j(await admin.req('GET', '/api/v1/org/requests'));
    expect(list.body.items.map((r: { name: string }) => r.name)).toEqual(['Ms Patel']);
    expect((await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {})).status).toBe(200);
    expect((await j(await waiting)).body.state).toBe('approved');

    const session = await j(await t.signIn());
    expect(session.body.person).toMatchObject({ name: 'Ms Patel', role: 'lead' });
  });

  it('only the asking device can see or withdraw its request', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const code = await staffCode(s, admin);
    const t = await s.device();
    const asked = await j(await t.join(code, 'Ms Patel'));
    const other = await s.device();
    expect((await other.req('GET', `/api/v1/join/${asked.body.request}`)).status).toBe(401);
    expect((await j(await t.req('DELETE', `/api/v1/join/${asked.body.request}`))).body.state).toBe('withdrawn');
    expect((await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {})).status).toBe(404);
  });

  it('declining wakes the waiter with "declined"', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const code = await staffCode(s, admin);
    const t = await s.device();
    const asked = await j(await t.join(code, 'Mr Jones'));
    const waiting = t.req('GET', `/api/v1/join/${asked.body.request}?wait=25`);
    await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/decline`, {});
    expect((await j(await waiting)).body.state).toBe('declined');
  });

  it('a join must be signed with the key it brings', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const code = await staffCode(s, admin);
    const t = await s.device();
    const u = await s.device();
    const r = await t.req('POST', '/api/v1/join', { code, device: t.id, publicKey: u.publicKey, name: 'X', platform: 'linux', appVersion: '1.1.0' });
    expect((await j(r)).body.error).toBe('bad_signature');
  });

  it('a device already signed in cannot join as someone new without its session', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const code = await staffCode(s, admin);
    admin.token = null;
    expect((await j(await admin.join(code, 'Someone else'))).body.error).toBe('forbidden');
  });

  it('paused and replaced codes are closed, with the reason', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const made = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
    await admin.req('POST', `/api/v1/org/codes/${made.body.id}/pause`, {});
    const t = await s.device();
    expect((await j(await t.join(made.body.short, 'X'))).body).toMatchObject({ error: 'code_closed', reason: 'paused' });
    await admin.req('POST', `/api/v1/org/codes/${made.body.id}/replace`, {});
    s.clock.advance(1); // the same signed request in the same millisecond would be a replay
    expect((await j(await t.join(made.body.short, 'X'))).body).toMatchObject({ error: 'code_closed', reason: 'replaced' });
  });

  it('wrong code guesses are limited per address: 40 an hour (10 §3.4)', async () => {
    const s = new TestServer();
    await s.setUp();
    const look = (ip: string) => s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: 'AAAA-AAAA' }), ip });
    for (let i = 0; i < 40; i++) expect((await look('198.51.100.1')).status).toBe(404);
    const blocked = await j(await look('198.51.100.1'));
    expect(blocked.body.error).toBe('rate_limited');
    expect(blocked.body.retryAfter).toBeGreaterThan(3000);
    expect((await look('198.51.100.2')).status).toBe(404);
    s.clock.advance(3_600_000);
    expect((await look('198.51.100.1')).status).toBe(404);
  });

  it('an admin can lift the wrong-code blocks; the whole-server count stays, and it is logged', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const look = (ip: string) => s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: 'AAAA-AAAA' }), ip });
    for (let i = 0; i < 41; i++) await look('198.51.100.1');
    expect((await j(await look('198.51.100.1'))).body.error).toBe('rate_limited');
    const stranger = await s.device();
    expect((await stranger.req('POST', '/api/v1/org/limits/clear', {})).status).toBe(401);
    expect((await admin.req('POST', '/api/v1/org/limits/clear', {})).status).toBe(200);
    expect((await look('198.51.100.1')).status).toBe(404);
    // The count for the whole server was kept: 200 wrong guesses in the hour is still all it takes.
    for (let i = 0; i < 200; i++) await look(`203.0.${Math.floor(i / 10)}.${(i % 10) + 1}`);
    await admin.req('POST', '/api/v1/org/limits/clear', {});
    expect((await j(await look('192.0.2.77'))).body.error).toBe('rate_limited');
    const audit = (await j(await admin.req('GET', '/api/v1/org/audit'))).body;
    expect(JSON.stringify(audit)).toContain('server.limits-cleared');
  });

  it('a mistyped code is never counted: a whole school may mistype all day', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const good = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.short as string;
    const look = (code: string) => s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code }), ip: '198.51.100.9' });
    for (let i = 0; i < 300; i++) {
      const at = [0, 1, 2, 4, 5, 6, 7][i % 7]!;
      const wrong = good.slice(0, at) + ((Number(good[at]) + 1 + (i % 9)) % 10) + good.slice(at + 1);
      const r = await j(await look(wrong));
      expect(r.status).toBe(404);
      expect(r.body.reason).toBe('mistyped');
    }
    // A digit left off is a mistake too, once no 6-digit code from before is left.
    for (let i = 0; i < 60; i++) expect((await look(good.slice(0, 7))).status).toBe(404);
    expect((await look(good)).status).toBe(200);
    expect((await j(await admin.req('GET', '/api/v1/org/limits'))).body).toEqual({ blocks: [], open: [] });
  });

  it('a 6-digit code from before still joins, and then wrong 6-digit codes count', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const made = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body;
    s.sqlOf('org', 'org').run('UPDATE code SET short = ? WHERE id = ?', '482916', made.id);
    const look = (code: string) => s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code }), ip: '198.51.100.9' });
    expect((await look('482 916')).status).toBe(200);
    for (let i = 0; i < 40; i++) expect((await look('111 111')).status).toBe(404);
    expect((await look('482 916')).status).toBe(429);
  });

  it('tells admins what is blocked, from where, and which codes let people straight in; links still work', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const made = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body;
    const space = (await j(await admin.req('POST', '/api/v1/spaces', { name: 'Year 10 Physics', color: 'teal', layout: 'class', joinMode: 'open' }))).body;
    expect(space.joinMode).toBe('open');
    await admin.req('POST', '/api/v1/spaces', { name: 'Asks first', color: 'teal', layout: 'class' });
    const look = (body: object) => s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify(body), ip: '198.51.100.9' });
    for (let i = 0; i < 45; i++) await look({ code: '0000000' });
    for (let i = 0; i < 10; i++) await s.fetch('/recover', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ recoveryCode: 'AAAA' }), ip: '203.0.113.5' });
    const seen = (await j(await admin.req('GET', '/api/v1/org/limits'))).body;
    expect(seen.blocks).toMatchObject([
      { what: 'recovery', network: '203.0.113.5', tries: 10, active: true, here: false },
      { what: 'codes', network: '198.51.100.9', tries: 40, active: true },
    ]);
    expect(seen.blocks[0].until).toBeGreaterThan(s.clock.now());
    expect(seen.open).toEqual([{ scope: 'space', name: 'Year 10 Physics' }]);
    // Said once for each block in the log that cannot be edited.
    const log = (await j(await admin.req('GET', '/api/v1/org/audit'))).body.items.filter((x: { action: string }) => x.action === 'join.blocked');
    expect(log).toHaveLength(2);
    expect((await look({ token: made.link.split('/j/')[1] })).status).toBe(200);
    // Only admins may see it; it ends with the hour, or when lifted, and is still told for a week.
    const other = await s.device();
    expect((await other.req('GET', '/api/v1/org/limits')).status).toBe(401);
    s.clock.advance(3_600_000);
    await admin.signIn();
    const list = async () => {
      s.clock.advance(1); // the same signed request in the same millisecond would be a replay
      return (await j(await admin.req('GET', '/api/v1/org/limits'))).body.blocks.map((b: { active: boolean }) => b.active);
    };
    expect(await list()).toEqual([false, false]);
    for (let i = 0; i < 40; i++) await look({ code: '0000000' });
    expect(await list()).toEqual([true, false, false]);
    await admin.req('POST', '/api/v1/org/limits/clear', {});
    expect(await list()).toEqual([false, false, false]);
    s.clock.advance(8 * 86_400_000);
    await admin.signIn();
    expect(await list()).toEqual([]);
  });

  it('counts an IPv6 address as its /64 network, and caps wrong guesses for the whole server', async () => {
    const s = new TestServer();
    await s.setUp();
    const look = (ip: string) => s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: '0000000' }), ip });
    for (let i = 0; i < 40; i++) expect((await look(`2001:db8:1:2:${i}::${i + 1}`)).status).toBe(404);
    expect((await j(await look('2001:db8:1:2:ffff::1'))).body.error).toBe('rate_limited');
    expect((await look('2001:db8:1:3::1')).status).toBe(404);
    // Many networks, one server: the whole-server cap stops a guesser who has plenty of addresses.
    for (let i = 0; i < 200; i++) await look(`203.0.${Math.floor(i / 10)}.${i % 10 + 1}`);
    expect((await j(await look('192.0.2.77'))).body.error).toBe('rate_limited');
    s.clock.advance(3_600_000);
    expect((await look('192.0.2.77')).status).toBe(404);
  });

  it('requests expire after 14 days', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const code = await staffCode(s, admin);
    const t = await s.device();
    const asked = await j(await t.join(code, 'Late'));
    s.clock.advance(14 * 86_400_000);
    expect((await j(await t.req('GET', `/api/v1/join/${asked.body.request}`))).body.state).toBe('expired');
  });

  it('a link token works like the short code', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const made = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
    const token = made.body.link.split('/j/')[1];
    const look = await j(await s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ token }) }));
    expect(look.body.scope).toBe('staff');
    const page = await s.fetch(`/j/${token}`);
    const html = await page.text();
    expect(html).toContain(made.body.short.slice(0, 4));
    expect(html).toContain('Join “Riverside High School”');
  });

  it('a link with the short code opens the same page; a wrong one does not, and is rate limited (S-L2, S-J5)', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const made = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
    const digits = made.body.short.replace(/\D/g, '');
    const ok = await s.fetch(`/j/${digits}`);
    expect(ok.status).toBe(200);
    const html = await ok.text();
    expect(html).toContain('Join “Riverside High School”');
    // The button the app registers to open, carrying this server's address and the code.
    expect(html).toMatch(new RegExp(`href="openote://join\\?server=http[^"]+&amp;code=${digits}"`));
    expect(html).toContain('openote.org/download');
    const wrong = digits === '0000000' ? '1111111' : '0000000';
    expect((await s.fetch(`/j/${wrong}`)).status).toBe(404);
    let limited = false;
    for (let i = 0; i < 60 && !limited; i++) limited = (await s.fetch(`/j/${wrong}`)).status === 429;
    expect(limited).toBe(true);
  });
});

describe('devices (05 §6, 04 §5)', () => {
  it('Add a device: a 15-minute code, no approval, at most 2 devices; the third replaces the least used after confirming', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin);

    const add = await j(await t.req('POST', '/api/v1/me/devices', {}));
    expect(validate('management', 'signInCode', add.body)).toEqual([]);
    expect(add.body.expires - s.clock.now()).toBe(15 * 60_000);
    expect(add.body.replaces).toBeNull();
    // The lookup names who the code joins as, so the app asks for no name.
    const look = await j(await s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: add.body.code }) }));
    expect(validate('http', 'lookup', look.body)).toEqual([]);
    expect(look.body).toMatchObject({ scope: 'device', as: 'Ms Patel', open: true });
    const second = await s.device();
    expect((await j(await second.join(add.body.code, 'ignored'))).body).toMatchObject({ state: 'approved', as: 'Ms Patel' });
    expect((await j(await second.signIn())).body.person.name).toBe('Ms Patel');

    // The code worked once.
    const again = await s.device();
    expect((await j(await again.join(add.body.code, 'x'))).body.error).toBe('code_closed');

    // At 2: a new code names the device that will be signed out (not this one), and needs confirming.
    s.clock.advance(60_000);
    await second.signIn();
    const add2 = await j(await t.req('POST', '/api/v1/me/devices', {}));
    expect(add2.body.replaces.device).toBe(second.id);
    const third = await s.device();
    const asked = await j(await third.join(add2.body.code, 'x'));
    expect(asked.body).toMatchObject({ state: 'pending', replaces: { device: second.id } });
    expect((await j(await third.req('POST', `/api/v1/join/${asked.body.request}/confirm`, {}))).body.state).toBe('approved');
    expect((await j(await second.req('GET', '/api/v1/me/devices'))).body.error).toBe('device_revoked');
    expect((await third.signIn()).status).toBe(200);
    expect((await j(await t.req('GET', '/api/v1/me/devices'))).body.items).toHaveLength(2);
  });

  it('at the limit, one Add a device code lets in one device, and only before it runs out', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin);
    const first = await j(await t.req('POST', '/api/v1/me/devices', {}));
    const second = await s.device();
    expect((await j(await second.join(first.body.code, 'x'))).body.state).toBe('approved');

    // At 2 devices: two devices ask with the same code before either confirms.
    s.clock.advance(60_000);
    const add = await j(await t.req('POST', '/api/v1/me/devices', {}));
    const a = await s.device();
    const b = await s.device();
    const askA = await j(await a.join(add.body.code, 'x'));
    const askB = await j(await b.join(add.body.code, 'x'));
    expect(askA.body.state).toBe('pending');
    expect(askB.body.state).toBe('pending');
    s.clock.advance(1);
    expect((await j(await a.req('POST', `/api/v1/join/${askA.body.request}/confirm`, {}))).body.state).toBe('approved');
    s.clock.advance(1);
    expect((await j(await b.req('POST', `/api/v1/join/${askB.body.request}/confirm`, {}))).body).toMatchObject({ error: 'code_closed', reason: 'closed' });
    expect((await j(await t.req('GET', '/api/v1/me/devices'))).body.items).toHaveLength(2);

    // A request left waiting cannot be confirmed once its code has run out.
    s.clock.advance(60_000);
    await a.signIn();
    const late = await j(await t.req('POST', '/api/v1/me/devices', {}));
    const c = await s.device();
    const askC = await j(await c.join(late.body.code, 'x'));
    expect(askC.body.state).toBe('pending');
    s.clock.advance(15 * 60_000);
    expect((await j(await c.req('POST', `/api/v1/join/${askC.body.request}/confirm`, {}))).body).toMatchObject({ error: 'code_closed', reason: 'expired' });
    expect((await j(await t.req('GET', '/api/v1/me/devices'))).body.items).toHaveLength(2);
  });

  it('an expired device code does not work', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const add = await j(await admin.req('POST', '/api/v1/me/devices', {}));
    s.clock.advance(15 * 60_000);
    const d = await s.device();
    expect((await j(await d.join(add.body.code, 'x'))).body).toMatchObject({ error: 'code_closed', reason: 'expired' });
  });

  it('sign-in codes: 24 hours; admins for anyone; an admin target needs confirm; teachers cannot make them for staff', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin);
    const forT = await j(await admin.req('POST', `/api/v1/org/people/${t.person!.id}/sign-in-code`, {}));
    expect(forT.status).toBe(201);
    expect(forT.body.expires - s.clock.now()).toBe(86_400_000);
    expect((await j(await admin.req('POST', `/api/v1/org/people/${admin.person!.id}/sign-in-code`, {}))).body.error).toBe('confirm_required');
    expect((await admin.req('POST', `/api/v1/org/people/${admin.person!.id}/sign-in-code`, { confirm: 'Alex Admin' })).status).toBe(201);
    expect((await j(await t.req('POST', `/api/v1/org/people/${admin.person!.id}/sign-in-code`, {}))).body.error).toBe('forbidden');
    const lost = await s.device();
    expect((await j(await lost.join(forT.body.code, 'x'))).body.as).toBe('Ms Patel');
  });

  it('a revoked device is refused at once, even with time left on its token (04 §5)', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin);
    expect((await admin.req('DELETE', `/api/v1/org/people/${t.person!.id}/devices/${t.id}`, {})).status).toBe(200);
    expect((await j(await t.req('GET', '/api/v1/me/devices'))).body.error).toBe('device_revoked');
    expect((await j(await t.signIn())).body.error).toBe('device_revoked');
  });

  it('removing a device closes the codes its person made and nobody used', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const mine = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
    const other = await s.device();
    s.clock.advance(1);
    expect((await admin.req('DELETE', `/api/v1/me/devices/${admin.id}`, {})).status).toBe(200);
    s.clock.advance(1);
    expect((await j(await other.join(mine.body.short, 'X'))).body).toMatchObject({ error: 'code_closed' });
  });

  it('an admin reads the backup state, and sets its time and number kept', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    expect((await j(await admin.req('GET', '/api/v1/org/backups'))).body).toEqual({ supported: false });
    expect((await admin.req('POST', '/api/v1/org/backups/key', {})).status).toBe(503);
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'backup.time': '03:30', 'backup.keep': 7 })).status).toBe(200);
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'backup.keep': 0 })).status).toBe(400);
    const t = await joinAsTeacher(s, admin);
    expect((await t.req('GET', '/api/v1/org/backups')).status).toBe(403);
  });

  it('a device that signed itself out (Forget) joins again as if never seen, with a new key', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin);
    const before = t.person!.id;
    expect((await t.req('DELETE', `/api/v1/me/devices/${t.id}`, {})).status).toBe(200);
    expect((await j(await t.signIn())).body.error).toBe('device_revoked');

    // The same install (same device id), its key dropped by Forget, joins with a new code.
    const again = await s.device(t.id);
    s.clock.advance(1000); // a second identical request in the same millisecond is a replay
    const code = await staffCode(s, admin);
    const asked = await j(await again.join(code, 'Kim'));
    expect(asked.body.state).toBe('pending');
    // It can wait on its own request, signed with the new key.
    expect((await j(await again.req('GET', `/api/v1/join/${asked.body.request}`))).body.state).toBe('pending');
    expect((await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {})).status).toBe(200);
    const signed = await j(await again.signIn());
    expect(signed.status).toBe(200);
    expect(signed.body.person.name).toBe('Kim');
    expect(signed.body.person.id).not.toBe(before);
    // The old key stays out.
    expect((await j(await t.signIn())).body.error).toBe('bad_signature');
  });

  it('a device still signed in cannot be taken over by a new key without its session', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin);
    const other = await s.device(t.id);
    s.clock.advance(1000);
    const code = await staffCode(s, admin);
    expect((await j(await other.join(code, 'Someone'))).body.error).toBe('bad_signature');
  });

  it('revoking another admin\'s device needs confirm', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin, 'Second Admin');
    await admin.req('PATCH', `/api/v1/org/people/${t.person!.id}`, { role: 'admin', confirm: 'Second Admin' });
    expect((await j(await admin.req('DELETE', `/api/v1/org/people/${t.person!.id}/devices/${t.id}`, {}))).body.error).toBe('confirm_required');
    expect((await admin.req('DELETE', `/api/v1/org/people/${t.person!.id}/devices/${t.id}`, { confirm: 'Second Admin' })).status).toBe(200);
  });
});

describe('a second admin agrees (10 §3.3, S-R2, S-R3, S-R4)', () => {
  it('suspending an admin, or making a sign-in code for one, needs another admin to agree first (22 Dec)', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin, 'Second Admin');
    // One admin: nothing to agree.
    expect((await admin.req('PATCH', `/api/v1/org/people/${t.person!.id}`, { role: 'admin', confirm: 'Second Admin' })).status).toBe(200);
    expect((await admin.req('POST', `/api/v1/org/people/${t.person!.id}/trust`, {})).status).toBe(200); // no longer new (docs/server/23)
    // Two admins: suspending waits, and nothing changes until the other agrees.
    const asked = await j(await admin.req('POST', `/api/v1/org/people/${t.person!.id}/suspend`, {}));
    expect(asked.status).toBe(202);
    expect((await j(await t.req('GET', '/api/v1/me/devices'))).body.error).toBeUndefined();
    expect((await j(await admin.req('POST', `/api/v1/org/proposals/${asked.body.proposal}/agree`, {}))).body.error).toBe('forbidden');
    expect((await t.req('POST', `/api/v1/org/proposals/${asked.body.proposal}/agree`, {})).status).toBe(200);
    expect((await j(await t.req('GET', '/api/v1/me/devices'))).body.error).toBe('person_suspended');
    expect((await admin.req('POST', `/api/v1/org/people/${t.person!.id}/resume`, {})).status).toBe(200);
    // A sign-in code for the other admin: the first ask waits; once agreed, asking again makes it, once.
    s.clock.advance(1000);
    const code = await j(await admin.req('POST', `/api/v1/org/people/${t.person!.id}/sign-in-code`, { confirm: 'Second Admin' }));
    expect(code.status).toBe(202);
    expect((await t.req('POST', `/api/v1/org/proposals/${code.body.proposal}/agree`, {})).status).toBe(200);
    s.clock.advance(1000);
    expect((await admin.req('POST', `/api/v1/org/people/${t.person!.id}/sign-in-code`, { confirm: 'Second Admin' })).status).toBe(201);
    s.clock.advance(1000);
    expect((await admin.req('POST', `/api/v1/org/people/${t.person!.id}/sign-in-code`, { confirm: 'Second Admin' })).status).toBe(202);
  });

  it('a lone admin only confirms; with two admins another must agree to make or remove an admin', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin, 'Second Admin');
    s.clock.advance(1000);
    const u = await joinAsTeacher(s, admin, 'Third Person');
    // One admin: the change is made at once, after the name is typed.
    const first = await admin.req('PATCH', `/api/v1/org/people/${t.person!.id}`, { role: 'admin', confirm: 'Second Admin' });
    expect(first.status).toBe(200);
    expect((await admin.req('POST', `/api/v1/org/people/${t.person!.id}/trust`, {})).status).toBe(200); // no longer new (docs/server/23)
    // Two admins: making another admin waits for the other one.
    const asked = await j(await admin.req('PATCH', `/api/v1/org/people/${u.person!.id}`, { role: 'admin', confirm: 'Third Person' }));
    expect(asked.status).toBe(202);
    const listed = await j(await t.req('GET', '/api/v1/org/proposals'));
    expect(listed.body.items).toHaveLength(1);
    expect(listed.body.items[0]).toMatchObject({ name: 'Third Person', role: 'admin', mine: false });
    expect((await j(await u.req('GET', '/api/v1/org/proposals'))).body.error).toBe('forbidden');
    expect((await j(await u.req('POST', `/api/v1/org/proposals/${asked.body.proposal}/agree`, {}))).body.error).toBe('forbidden');
    // The one who proposed cannot agree to their own.
    expect((await j(await admin.req('POST', `/api/v1/org/proposals/${asked.body.proposal}/agree`, {}))).body.error).toBe('forbidden');
    expect((await t.req('POST', `/api/v1/org/proposals/${asked.body.proposal}/agree`, {})).status).toBe(200);
    const got = await j(await admin.req('GET', `/api/v1/org/people/${u.person!.id}`));
    expect(got.body, JSON.stringify(got)).toMatchObject({ role: 'admin' });
    expect((await admin.req('POST', `/api/v1/org/people/${u.person!.id}/trust`, {})).status).toBe(200);
    // Removing one waits too, and the other admin can decline.
    const removal = await j(await admin.req('PATCH', `/api/v1/org/people/${u.person!.id}`, { role: 'member', confirm: 'Third Person' }));
    expect(removal.status).toBe(202);
    expect((await t.req('POST', `/api/v1/org/proposals/${removal.body.proposal}/decline`, {})).status).toBe(200);
    expect((await j(await admin.req('GET', '/api/v1/org/people'))).body.items.find((x: { id: string }) => x.id === u.person!.id).role).toBe('admin');
    expect((await j(await admin.req('GET', '/api/v1/org/proposals'))).body.items).toHaveLength(0);
  });

  it('a proposal lapses after a week, and its proposer can withdraw it', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin, 'Second Admin');
    s.clock.advance(1000);
    const u = await joinAsTeacher(s, admin, 'Third Person');
    await admin.req('PATCH', `/api/v1/org/people/${t.person!.id}`, { role: 'admin', confirm: 'Second Admin' });
    const asked = await j(await admin.req('PATCH', `/api/v1/org/people/${u.person!.id}`, { role: 'admin', confirm: 'Third Person' }));
    expect((await admin.req('POST', `/api/v1/org/proposals/${asked.body.proposal}/decline`, {})).status).toBe(200);
    const again = await j(await admin.req('PATCH', `/api/v1/org/people/${u.person!.id}`, { role: 'admin', confirm: 'Third Person' }));
    s.clock.advance(8 * 86_400_000);
    await t.signIn();
    expect((await j(await t.req('POST', `/api/v1/org/proposals/${again.body.proposal}/agree`, {}))).body.error).toBe('not_found');
  });
});

describe('people (04 §1)', () => {
  it('only admins see the people list and change roles; never their own; never the last admin', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin);
    expect((await j(await t.req('GET', '/api/v1/org/people'))).body.error).toBe('forbidden');
    const list = await j(await admin.req('GET', '/api/v1/org/people'));
    expect(list.body.items).toHaveLength(2);
    for (const p of list.body.items) expect(validate('management', 'person', p)).toEqual([]);
    expect((await j(await admin.req('PATCH', `/api/v1/org/people/${admin.person!.id}`, { role: 'lead', confirm: 'Alex Admin' }))).body.error).toBe('forbidden');
    expect((await j(await admin.req('PATCH', `/api/v1/org/people/${t.person!.id}`, { role: 'admin' }))).body.error).toBe('confirm_required');
    expect((await j(await t.req('PATCH', `/api/v1/org/people/${admin.person!.id}`, { role: 'member' }))).body.error).toBe('forbidden');
  });

  it('suspending refuses sessions at once and keeps everything; resuming restores', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const t = await joinAsTeacher(s, admin);
    expect((await admin.req('POST', `/api/v1/org/people/${t.person!.id}/suspend`, {})).status).toBe(200);
    expect((await j(await t.req('GET', '/api/v1/me/devices'))).body.error).toBe('person_suspended');
    expect((await j(await admin.req('POST', `/api/v1/org/people/${admin.person!.id}/suspend`, {}))).body.error).toBe('forbidden');
    await admin.req('POST', `/api/v1/org/people/${t.person!.id}/resume`, {});
    expect((await t.req('GET', '/api/v1/me/devices')).status).toBe(200);
  });

  it('every action is in the audit list, with no content', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    await joinAsTeacher(s, admin);
    const a = await j(await admin.req('GET', '/api/v1/org/audit'));
    const actions = a.body.items.map((r: { action: string }) => r.action);
    expect(actions).toEqual(expect.arrayContaining(['org.setup', 'code.make', 'join.request', 'join.approve']));
    for (const r of a.body.items) expect(validate('management', 'auditEntry', r)).toEqual([]);
  });
});

describe('recovery (05 §7)', () => {
  it('the recovery code gives a one-time admin code and is replaced', async () => {
    const s = new TestServer();
    const { recoveryCode } = await s.setUp();
    const post = (code: string) => s.fetch('/recover', { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify({ recoveryCode: code }) });
    expect((await post('AAAA-AAAA-AAAA-AAAA-AAAA-AAAA')).status).toBe(403);
    const ok = await j(await post(recoveryCode.toLowerCase()));
    expect(ok.status).toBe(201);
    expect(ok.body.recoveryCode).toMatch(/^[A-Z2-9]{4}(-[A-Z2-9]{4}){5}$/);
    expect((await post(recoveryCode)).status).toBe(403); // the old one no longer works
    // It makes a new admin, so the lookup names nobody and the app asks for a name.
    const look = await j(await s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: ok.body.code }) }));
    expect(look.body.scope).toBe('device');
    expect(look.body.as).toBeUndefined();
    const d = await s.device();
    expect((await j(await d.join(ok.body.code, 'Jo Smith'))).body.state).toBe('approved');
    expect((await j(await d.signIn())).body.person).toMatchObject({ name: 'Jo Smith', role: 'admin' });
  });

  it('on a personal server it brings back the owner, with their notebooks (owner, 19 Dec 2026)', async () => {
    const s = new TestServer();
    const { admin, recoveryCode } = await s.setUp('Eric', "Eric's notebooks", 'personal');
    const nb = crypto.randomUUID();
    expect((await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' })).status).toBe(201);
    const form = await s.fetch('/recover', { headers: { 'Accept-Language': 'en' } });
    expect(await form.text()).toContain('Get back in with the recovery code');
    const ok = await j(await s.fetch('/recover', { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify({ recoveryCode }) }));
    expect(ok.status).toBe(201);
    // A code for the owner: the lookup names them, and the device joins as them without an approval.
    const look = await j(await s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: ok.body.code }) }));
    expect(look.body.as).toBe('Eric');
    const d = await s.device();
    expect((await j(await d.join(ok.body.code, 'ignored'))).body.state).toBe('approved');
    const session = await j(await d.signIn());
    expect(session.body.person).toMatchObject({ id: admin.person!.id, name: 'Eric', role: 'admin' });
    expect(session.body.notebooks.map((n: { id: string }) => n.id)).toContain(nb);
    // The session says which notebooks are this person's own, so another device of theirs can bring them in by itself.
    expect(session.body.notebooks.find((n: { id: string }) => n.id === nb)).toMatchObject({ mine: true });
  });

  it('the server\'s own page hands over to the app, with copy buttons, once the new recovery code is ticked as saved', async () => {
    const s = new TestServer();
    const { recoveryCode } = await s.setUp();
    const res = await s.fetch('/recover', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ recoveryCode }) });
    expect(res.status).toBe(201);
    const html = await res.text();
    expect(html).toMatch(/href="openote:\/\/join\?server=[^"]+&amp;code=[A-Z0-9]+"/);
    expect(html).toContain('data-copy=');
    expect(html).toContain('id="saved"');
    expect(html).toContain('class="stack gated"');
    // One small script, allowed by this response's own nonce and nothing else.
    const csp = res.headers.get('Content-Security-Policy')!;
    const nonce = /script-src 'nonce-([^']+)'/.exec(csp)![1];
    expect(html).toContain(`<script nonce="${nonce}">`);
    expect(html.match(/<script/g)).toHaveLength(1);
    expect(/script-src [^;]*unsafe-inline/.test(csp)).toBe(false);
  });

  describe('a recovery whose answer was lost can be asked again (the app brings the new code)', () => {
    const post = (s: TestServer, body: Record<string, string>, ip?: string) =>
      s.fetch('/recover', { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify(body), ip });

    it('answers a repeat of the same call again, and the new code stands', async () => {
      const s = new TestServer();
      const { recoveryCode } = await s.setUp();
      const fresh = 'QRST-UVWX-2345-6789-ABCD-EFGH';
      const first = await j(await post(s, { recoveryCode, newRecoveryCode: fresh }));
      expect(first.status).toBe(201);
      expect(first.body.recoveryCode).toBe(fresh);
      // The answer never arrived: the same call again.
      const again = await j(await post(s, { recoveryCode, newRecoveryCode: fresh }));
      expect(again.status).toBe(201);
      expect(again.body.recoveryCode).toBe(fresh);
      expect(again.body.code).not.toBe(first.body.code);
      // The old code alone is dead; the new one is the one in force.
      expect((await post(s, { recoveryCode })).status).toBe(403);
      const used = await j(await post(s, { recoveryCode: fresh }));
      expect(used.status).toBe(201);
      expect(used.body.recoveryCode).not.toBe(fresh);
    });

    it('does not let the old code alone, or with another new code, get anywhere', async () => {
      const s = new TestServer();
      const { recoveryCode } = await s.setUp();
      const fresh = 'QRST-UVWX-2345-6789-ABCD-EFGH';
      expect((await post(s, { recoveryCode, newRecoveryCode: fresh })).status).toBe(201);
      // Someone who stole the old code and brings a code of their own.
      expect((await post(s, { recoveryCode, newRecoveryCode: 'WWWW-UVWX-2345-6789-ABCD-EFGH' })).status).toBe(403);
      expect((await post(s, { recoveryCode })).status).toBe(403);
      // The real owner's new code is untouched by those tries.
      expect((await post(s, { recoveryCode: fresh })).status).toBe(201);
    });

    it('stops answering the repeat once the new code has been used, or a day has passed', async () => {
      const s = new TestServer();
      const { recoveryCode } = await s.setUp();
      const fresh = 'QRST-UVWX-2345-6789-ABCD-EFGH';
      expect((await post(s, { recoveryCode, newRecoveryCode: fresh })).status).toBe(201);
      s.clock.advance(25 * 3_600_000);
      expect((await post(s, { recoveryCode, newRecoveryCode: fresh })).status).toBe(403);
      const s2 = new TestServer();
      const r2 = (await s2.setUp()).recoveryCode;
      expect((await post(s2, { recoveryCode: r2, newRecoveryCode: fresh })).status).toBe(201);
      expect((await post(s2, { recoveryCode: fresh })).status).toBe(201); // the new code used: it changes again
      expect((await post(s2, { recoveryCode: r2, newRecoveryCode: fresh })).status).toBe(403);
    });

    it('refuses a new code that is not one, or is the old one, and counts wrong tries', async () => {
      const s = new TestServer();
      const { recoveryCode } = await s.setUp();
      expect((await post(s, { recoveryCode, newRecoveryCode: 'nope' })).status).toBe(400);
      expect((await post(s, { recoveryCode, newRecoveryCode: recoveryCode })).status).toBe(400);
      expect((await post(s, { recoveryCode })).status).toBe(201); // still works the old way
      for (let i = 0; i < 10; i++) {
        expect((await post(s, { recoveryCode: 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA', newRecoveryCode: 'QRST-UVWX-2345-6789-ABCD-EFGH' }, '198.51.100.7')).status).toBe(403);
      }
      expect((await post(s, { recoveryCode: 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA', newRecoveryCode: 'QRST-UVWX-2345-6789-ABCD-EFGH' }, '198.51.100.7')).status).toBe(429);
    });
  });

  it('recovery tries are limited: 10 an hour per address', async () => {
    const s = new TestServer();
    await s.setUp();
    const post = () => s.fetch('/recover', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ recoveryCode: 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA' }) });
    for (let i = 0; i < 10; i++) expect((await post()).status).toBe(403);
    expect((await post()).status).toBe(429);
  });
});

describe('daily clean-up', () => {
  it('runs on the alarm and leaves pending requests expired', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp();
    const code = await staffCode(s, admin);
    const t = await s.device();
    await t.join(code, 'Late');
    s.clock.advance(15 * 86_400_000);
    await s.runAlarms();
    const list = await j(await (await s.device()).req('GET', '/api/v1/org/requests'));
    expect(list.status).toBe(401);
    await admin.signIn();
    expect((await j(await admin.req('GET', '/api/v1/org/requests'))).body.items).toHaveLength(0);
  });
});

describe('adding your own device can be turned off (owner, 25 Dec 2026)', () => {
  it('stops people making an Add a device code, but not an admin', async () => {
    const { aClass, j: jj } = await import('./fixtures.js');
    const c = await aClass();
    const sam = await c.student('Sam');
    expect((await sam.req('POST', '/api/v1/me/devices', {})).status).toBe(201);
    expect((await c.admin.req('PATCH', '/api/v1/org/settings', { 'devices.selfAdd': false })).status).toBe(200);
    c.s.clock.advance(1);
    const refused = await jj(await sam.req('POST', '/api/v1/me/devices', {}));
    expect(refused.status).toBe(403);
    expect(refused.body.reason).toBe('devices_off');
    expect((await jj(await sam.req('GET', '/api/v1/me/devices'))).body.selfAdd).toBe(false);
    c.s.clock.advance(1);
    expect((await c.admin.req('POST', '/api/v1/me/devices', {})).status).toBe(201);
  });
});
