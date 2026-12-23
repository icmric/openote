// Sign in with Google or Microsoft (docs/server/21-setup-joining-admin-plan.md, S-S1 to S-S3), against a
// stand-in provider that runs here: the server's real checks of the id_token, the browser round trip,
// the code the app is handed, and what a wrong or hostile answer cannot do.
import { describe, expect, it } from 'vitest';
import { StandInProvider, TestServer, type Consent, type TestDevice } from '@openote/testkit';
import { validate } from '@openote/protocol';

const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });
const pathOf = (url: string) => {
  const u = new URL(url);
  return u.pathname + u.search;
};

async function world(kind: 'school' | 'business' | 'personal' = 'school') {
  const s = new TestServer();
  const idp = await StandInProvider.create(() => s.clock.now());
  s.oidc = idp.oidc();
  const { admin } = await s.setUp('Alex Admin', 'Riverside High School', kind);
  return { s, idp, admin };
}

const connect = (admin: TestDevice, idp: StandInProvider, extra: Record<string, unknown> = {}) =>
  admin.req('PUT', '/api/v1/org/sign-in', { provider: 'google', clientId: idp.client.id, clientSecret: idp.client.secret, domains: ['school.test'], required: false, ...extra });

/** A new device asks to sign in; returns what the app would open and ask about. */
async function begin(s: TestServer, d: TestDevice) {
  const r = await j(await d.req('POST', '/api/v1/signin/start', { device: d.id, publicKey: d.publicKey, platform: 'linux', appVersion: '1.1.0', port: 49152 }, { session: false }));
  return r;
}
/** What the app's own browser was handed at the end (the secret in the loopback address); the app shows it when it asks. */
let handed = '';
const poll = async (d: TestDevice, id: string, secret: string = handed) => j(await d.req('GET', `/api/v1/signin/${id}${secret ? `?secret=${encodeURIComponent(secret)}` : ''}`, undefined, { session: false }));

/** The person's browser on the page the server shows after the provider: reads it and presses a button. */
async function answerPage(s: TestServer, shown: Response, choice: 'allow' | 'cancel' = 'allow'): Promise<Response> {
  if (shown.status !== 200) return shown;
  const html = await shown.text();
  handed = '';
  const state = /name="state" value="([^"]+)"/.exec(html)![1]!;
  const res = await s.fetch('/auth/confirm', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ state, choice }).toString() });
  const m = /http:\/\/127\.0\.0\.1:(\d+)\/signin\?secret=([\w-]+)/.exec(await res.clone().text());
  if (m) handed = m[2]!;
  return res;
}

/** The whole round trip: start, the person agrees at the provider, the browser comes back and they press Let it in, the app asks. */
async function signInWith(s: TestServer, idp: StandInProvider, d: TestDevice, who: Consent, prefix = '') {
  const started = await begin(s, d);
  expect(started.status).toBe(200);
  const back = await idp.consent(started.body.url, who, prefix);
  const page = await answerPage(s, await s.fetch(pathOf(back)));
  const answer = await poll(d, started.body.id);
  return { started, page, answer };
}

describe('connecting Google or Microsoft (S-S1)', () => {
  it('is an admin\'s to set, never shows the secret, and keeps it when it is left out', async () => {
    const { s, idp, admin } = await world();
    const none = await j(await admin.req('GET', '/api/v1/org/sign-in'));
    expect(none.body).toMatchObject({ provider: null, hasSecret: false, domains: [], required: false, redirect: 'https://notes.test.example/auth/callback' });
    expect(validate('management', 'signinConfig', none.body)).toEqual([]);

    const set = await j(await connect(admin, idp, { domains: ['@School.test', 'school.test'] }));
    expect(set.status).toBe(200);
    expect(set.body).toMatchObject({ provider: 'google', clientId: idp.client.id, hasSecret: true, domains: ['school.test'] });
    expect(JSON.stringify(set.body)).not.toContain(idp.client.secret);

    // Left out, the saved secret stays.
    const again = await admin.req('PUT', '/api/v1/org/sign-in', { provider: 'google', clientId: idp.client.id, domains: ['school.test'], required: false });
    expect(again.status).toBe(200);
    const t = await s.device();
    const ok = await signInWith(s, idp, t, { sub: 'g-1', email: 'amy@school.test' });
    expect(ok.answer.body.state).toBe('done');

    // Anyone can ask whether it is offered, with no secret in it.
    const open = await j(await s.fetch('/api/v1/signin/options'));
    expect(open.body).toEqual({ provider: 'google', required: false });
  });

  it('is refused for anyone who is not an admin, and Microsoft needs its tenant', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp);
    const code = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.short;
    const t = await s.device();
    const asked = await j(await t.join(code, 'Ms Patel'));
    await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
    await t.signIn();
    expect((await t.req('PUT', '/api/v1/org/sign-in', { provider: 'google', clientId: 'x', clientSecret: 'y', domains: [], required: false })).status).toBe(403);
    expect((await t.req('DELETE', '/api/v1/org/sign-in')).status).toBe(403);
    expect((await connect(admin, idp, { provider: 'microsoft' })).status).toBe(400);
    expect((await connect(admin, idp, { required: true, domains: [] })).status).toBe(400);
    expect((await admin.req('PUT', '/api/v1/org/sign-in', { provider: 'google', clientId: 'x', domains: [], required: false })).status).toBe(200); // keeps the saved secret
  });

  it('starts nothing until it is connected', async () => {
    const { s } = await world();
    const t = await s.device();
    expect((await begin(s, t)).status).toBe(404);
  });
});

describe('signing in on a new device (S-S2)', () => {
  it('lets in someone from an allowed domain, as one person across devices, and hands the code once', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp);
    const d1 = await s.device();
    const first = await signInWith(s, idp, d1, { sub: 'g-amy', email: 'Amy@School.test', name: 'Amy Wong' });
    expect(first.page.status).toBe(200);
    expect(await first.page.text()).toContain('You are signed in');
    expect(first.answer.body).toMatchObject({ state: 'done', as: 'Amy Wong' });
    expect(validate('http', 'signinPoll', first.answer.body)).toEqual([]);
    expect(validate('http', 'signinStart', first.started.body)).toEqual([]);

    // The app joins with the code as it does for Add one of my devices: no approval, and signed in.
    expect((await j(await d1.join(first.answer.body.code, 'Amy Wong'))).body.state).toBe('approved');
    expect((await d1.signIn()).status).toBe(200);
    expect(d1.person?.name).toBe('Amy Wong');
    expect(d1.person?.role).toBe('member');

    // Asked again, the code is not handed out a second time.
    const second = await poll(d1, first.started.body.id);
    expect(second.body.code).toBeUndefined();

    // A second device, the same account: the same person, not a new one.
    const d2 = await s.device();
    const next = await signInWith(s, idp, d2, { sub: 'g-amy', email: 'amy@school.test', name: 'Amy W.' });
    await d2.join(next.answer.body.code, 'whatever');
    await d2.signIn();
    expect(d2.person?.id).toBe(d1.person?.id);
    const people = (await j(await admin.req('GET', '/api/v1/org/people'))).body.items as { name: string; email: string }[];
    expect(people.filter((p) => p.email === 'amy@school.test')).toHaveLength(1);
  });

  it('asks the person first, naming the device and the account, and gives nothing until they allow it', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp);
    const d = await s.device();
    const started = await j(await d.req('POST', '/api/v1/signin/start', { device: d.id, publicKey: d.publicKey, platform: 'windows', appVersion: '1.1.0', label: 'Room 4 laptop', port: 49152 }, { session: false }));
    const back = await idp.consent(started.body.url, { sub: 'g-c', email: 'cam@school.test', name: 'Cam' });
    const shown = await s.fetch(pathOf(back));
    const html = await shown.text();
    expect(shown.status).toBe(200);
    expect(html).toContain('A Windows device is asking to sign in with cam@school.test.');
    expect(html).toContain('Asked at ');
    expect(html).toContain('calls itself “Room 4 laptop”');
    expect(html).toContain('cam@school.test');
    expect(html).toContain('Let this device sign in?');
    // Nothing is handed over, and no one exists, before the answer.
    expect((await poll(d, started.body.id)).body).toEqual({ state: 'waiting' });
    const people = async () => ((await j(await admin.req('GET', '/api/v1/org/people'))).body.items as { email: string }[]).map((p) => p.email);
    expect(await people()).not.toContain('cam@school.test');
    // Cancel ends it. A later Let it in on the same page does nothing.
    const state = /name="state" value="([^"]+)"/.exec(html)![1]!;
    const post = (choice: string) => s.fetch('/auth/confirm', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ state, choice }).toString() });
    expect((await post('cancel')).status).toBe(400);
    expect((await post('allow')).status).toBe(400);
    s.clock.advance(1000);
    expect((await poll(d, started.body.id)).body).toEqual({ state: 'failed', reason: 'cancelled' });
    expect(await people()).not.toContain('cam@school.test');
  });

  it('a device cannot pose as something else: the page leads with what the server knows, and the device\'s own name is marked as its own', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp);
    const d = await s.device();
    const label = 'Your school laptop  <b>Allow</b> ' + 'x'.repeat(80);
    const started = await j(await d.req('POST', '/api/v1/signin/start', { device: d.id, publicKey: d.publicKey, platform: 'linux', appVersion: '1.1.0', label, port: 49152 }, { session: false }));
    const back = await idp.consent(started.body.url, { sub: 'g-d', email: 'dee@school.test', name: 'Dee' });
    const html = await (await s.fetch(pathOf(back))).text();
    const lead = /<p class="lead">([^<]*)<\/p>/.exec(html)![1]!;
    expect(lead).toBe('A Linux device is asking to sign in with dee@school.test.');
    expect(html).not.toContain('<b>Allow</b>');
    expect(html).toContain('calls itself “Your school laptop &lt;b&gt;Allow&lt;/b&gt; ');
    expect(html).not.toContain('x'.repeat(41));
    // A platform it makes up is refused.
    const e = await s.device();
    const other = await j(await e.req('POST', '/api/v1/signin/start', { device: e.id, publicKey: e.publicKey, platform: 'Your school laptop', appVersion: '1.1.0', port: 49153 }, { session: false }));
    expect(other.status).toBe(400); // not on the list: refused at the door
  });

  it('refuses an account outside the allowed domains and creates nobody', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp);
    const d = await s.device();
    const r = await signInWith(s, idp, d, { sub: 'g-x', email: 'mallory@gmail.com' });
    expect(r.page.status).toBe(400);
    expect(r.answer.body).toEqual({ state: 'failed', reason: 'wrong_domain' });
    const people = (await j(await admin.req('GET', '/api/v1/org/people'))).body.items as { email: string }[];
    expect(people.some((p) => p.email === 'mallory@gmail.com')).toBe(false);
  });

  it('does not make accounts on a server with no domains named: only linked accounts get in', async () => {
    const { s, idp, admin } = await world('personal');
    await connect(admin, idp, { domains: [] });
    const d = await s.device();
    const r = await signInWith(s, idp, d, { sub: 'g-stranger', email: 'stranger@gmail.com' });
    expect(r.answer.body).toEqual({ state: 'failed', reason: 'no_account' });
  });

  it('turns away what the provider got wrong: audience, expiry, nonce, signature, unverified email', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp);
    const cases: [string, Consent, string][] = [
      ['audience', { sub: 'a', email: 'a@school.test', claims: { aud: 'someone-else' } }, 'provider'],
      ['expired', { sub: 'a', email: 'a@school.test', claims: { exp: 1 } }, 'expired'],
      ['nonce', { sub: 'a', email: 'a@school.test', claims: { nonce: 'other' } }, 'provider'],
      ['issuer', { sub: 'a', email: 'a@school.test', claims: { iss: 'https://evil.example' } }, 'provider'],
      ['signature', { sub: 'a', email: 'a@school.test', badSignature: true }, 'provider'],
      ['unverified', { sub: 'a', email: 'a@school.test', emailVerified: false }, 'not_verified'],
    ];
    for (const [name, who, reason] of cases) {
      const d = await s.device();
      const r = await signInWith(s, idp, d, who);
      expect(r.answer.body, name).toEqual({ state: 'failed', reason });
      expect(r.answer.body.code, name).toBeUndefined();
    }
    const people = (await j(await admin.req('GET', '/api/v1/org/people'))).body.items as { email: string }[];
    expect(people.some((p) => p.email === 'a@school.test')).toBe(false);
  });

  it('says cancelled when the person declines, and a failing provider is only a failure', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp);
    const d = await s.device();
    const started = await begin(s, d);
    await s.fetch(pathOf(idp.decline(started.body.url)));
    expect((await poll(d, started.body.id)).body).toEqual({ state: 'failed', reason: 'cancelled' });

    const d2 = await s.device();
    const again = await begin(s, d2);
    const back = await idp.consent(again.body.url, { sub: 'q', email: 'q@school.test' });
    idp.tokenFails = true;
    expect((await s.fetch(pathOf(back))).status).toBe(400);
    expect((await poll(d2, again.body.id)).body).toEqual({ state: 'failed', reason: 'provider' });
  });

  it('waits until the browser comes back, expires, and keeps the answer for the device that asked', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp);
    const d = await s.device();
    const started = await begin(s, d);
    expect((await poll(d, started.body.id)).body).toEqual({ state: 'waiting' });
    // Another device cannot read it, and signs nothing for it.
    const other = await s.device();
    // Its own key is not the one that started it: refused, and nothing about the sign-in is said.
    expect((await poll(other, started.body.id)).status).toBe(401);
    s.clock.advance(11 * 60_000);
    expect((await poll(d, started.body.id)).body).toEqual({ state: 'failed', reason: 'expired' });
    // Too late: the browser's answer is not accepted any more, and a state is good once.
    const late = await idp.consent(started.body.url, { sub: 'z', email: 'z@school.test' });
    expect((await s.fetch(pathOf(late))).status).toBe(400);
    expect((await s.fetch('/auth/callback?code=x&state=nothing')).status).toBe(400);
  });

  it('refuses to start on a device that is already signed in', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp);
    const r = await j(await admin.req('POST', '/api/v1/signin/start', { device: admin.id, publicKey: admin.publicKey, platform: 'linux', appVersion: '1.1.0', port: 49152 }, { session: false }));
    expect(r.status).toBe(403);
    void s;
  });
});

describe('linking an account to a person', () => {
  it('lets an admin sign in on a new device with their own account, with the same rights', async () => {
    const { s, idp, admin } = await world('personal');
    await connect(admin, idp, { domains: [] });
    const link = await j(await admin.req('POST', '/api/v1/me/sign-in/link', {}));
    expect(link.status).toBe(200);
    const back = await idp.consent(link.body.url, { sub: 'g-alex', email: 'alex@gmail.com' });
    expect((await answerPage(s, await s.fetch(pathOf(back)))).status).toBe(200);
    expect((await poll(admin, link.body.id)).body.state).toBe('done');
    const mine = await j(await admin.req('GET', '/api/v1/org/sign-in'));
    expect(mine.body.linked).toEqual([{ provider: 'google', email: 'alex@gmail.com' }]);

    const phone = await s.device();
    const r = await signInWith(s, idp, phone, { sub: 'g-alex', email: 'alex@gmail.com' });
    await phone.join(r.answer.body.code, 'Phone');
    await phone.signIn();
    expect(phone.person?.id).toBe(admin.person?.id);
    expect(phone.person?.role).toBe('admin');

    // Unlinking ends it.
    expect((await admin.req('DELETE', '/api/v1/me/sign-in/google')).status).toBe(200);
    const again = await signInWith(s, idp, await s.device(), { sub: 'g-alex', email: 'alex@gmail.com' });
    expect(again.answer.body.reason).toBe('no_account');
  });

  it('does not let one account be linked to two people', async () => {
    const { s, idp, admin } = await world('personal');
    await connect(admin, idp, { domains: [] });
    const l1 = await j(await admin.req('POST', '/api/v1/me/sign-in/link', {}));
    await answerPage(s, await s.fetch(pathOf(await idp.consent(l1.body.url, { sub: 'g-shared', email: 'one@gmail.com' }))));
    // A second person on the server.
    const code = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.short;
    const t = await s.device();
    const asked = await j(await t.join(code, 'Kim'));
    await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
    await t.signIn();
    const l2 = await j(await t.req('POST', '/api/v1/me/sign-in/link', {}));
    await answerPage(s, await s.fetch(pathOf(await idp.consent(l2.body.url, { sub: 'g-shared', email: 'one@gmail.com' }))));
    expect((await poll(t, l2.body.id)).body).toEqual({ state: 'failed', reason: 'taken' });
  });

  it('checks the tenant for Microsoft', async () => {
    const { s, idp, admin } = await world();
    const tenant = '11111111-2222-3333-4444-555555555555';
    await connect(admin, idp, { provider: 'microsoft', tenant });
    const prefix = `/${tenant}/v2.0`;
    const ok = await signInWith(s, idp, await s.device(), { sub: 'm-1', email: 'sam@school.test', tid: tenant }, prefix);
    expect(ok.answer.body.state).toBe('done');
    const other = await signInWith(s, idp, await s.device(), { sub: 'm-2', email: 'eve@school.test', tid: '99999999-2222-3333-4444-555555555555' }, `/99999999-2222-3333-4444-555555555555/v2.0`);
    expect(other.answer.body.state).toBe('failed');
  });
});

describe('when sign-in is required', () => {
  it('turns away a new person with a plain code, but not people who are already in', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp, { required: true });
    const code = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.short;
    const t = await s.device();
    const asked = await j(await t.join(code, 'Ms Patel'));
    expect(asked.status).toBe(403);
    expect(asked.body.reason).toBe('sign_in_required');

    // Through the provider they are in, and the same code then works for them (a person already, so no new account).
    const r = await signInWith(s, idp, t, { sub: 'g-patel', email: 'patel@school.test', name: 'Ms Patel' });
    expect(r.answer.body.state).toBe('done');
    expect((await j(await t.join(r.answer.body.code, 'Ms Patel'))).body.state).toBe('approved');
    await t.signIn();
    const staff = await j(await t.join(code, 'Ms Patel'));
    expect(staff.status).not.toBe(403);

    // An add-a-device code from someone already in still works.
    const mine = await j(await admin.req('POST', '/api/v1/me/devices', {}));
    const d2 = await s.device();
    expect((await j(await d2.join(mine.body.short ?? mine.body.code, 'Alex'))).status).toBe(200);
  });

  it('hands the answer only to a browser on the device that asked (loopback secret)', async () => {
    const { s, idp, admin } = await world();
    await connect(admin, idp, { domains: ['school.test'] });
    const attacker = await s.device();
    const started = await begin(s, attacker);
    const back = await idp.consent(started.body.url, { sub: 'g-victim', email: 'victim@school.test' });
    // The victim opens the attacker's link on their own device and presses Let it in.
    const done = await answerPage(s, await s.fetch(pathOf(back)));
    const html = await done.text();
    expect(html).toContain('http://127.0.0.1:49152/signin?secret=');
    // The attacker's device only learns it is not finished: with no secret, a wrong one, or none given.
    expect((await poll(attacker, started.body.id, '')).body).toEqual({ state: 'waiting' });
    expect((await poll(attacker, started.body.id, 'guess')).body).toEqual({ state: 'waiting' });
    // The device whose own browser was sent the secret gets its code, once.
    const ok = await poll(attacker, started.body.id, handed);
    expect(ok.body.state).toBe('done');
    expect(typeof ok.body.code).toBe('string');
  });
});
