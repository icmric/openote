// Sign in with an account Openote is registered with (no secret, no registration by the server's owner):
// the app signs in at the provider itself and gives the server the signed token. These tests run the
// server's real checks against a stand-in provider that signs tokens the way Microsoft does.
import { describe, expect, it } from 'vitest';
import { StandInProvider, TestServer, type Consent, type TestDevice } from '@openote/testkit';
import { validate } from '@openote/protocol';

const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });
const CLIENT = 'openote-app-client-id';
const TENANT = '11111111-2222-4333-8444-555555555555';
const OTHER = '99999999-8888-4777-8666-555555555555';

async function world() {
  const s = new TestServer();
  const idp = await StandInProvider.create(() => s.clock.now());
  s.oidc = { ...idp.oidc(), builtIn: { microsoft: CLIENT } };
  const { admin } = await s.setUp('Alex Admin', 'Riverside High School', 'school');
  return { s, idp, admin };
}

const allow = (admin: TestDevice, tenants: string[]) => admin.req('PUT', '/api/v1/org/sign-in/orgs', { provider: 'microsoft', orgs: tenants.map((tenant) => ({ tenant, label: 'Riverside' })) });

async function start(d: TestDevice) {
  return j(await d.req('POST', '/api/v1/signin/app/start', { device: d.id, publicKey: d.publicKey, platform: 'linux', appVersion: '1.1.0' }, { session: false }));
}
const finish = async (d: TestDevice, id: string, idToken: string) => j(await d.req('POST', '/api/v1/signin/app/finish', { id, provider: 'microsoft', idToken }, { session: false }));

/** The whole thing: ask for a nonce, "sign in at Microsoft" with it, hand the token over. */
async function signIn(idp: StandInProvider, d: TestDevice, who: Consent, over: { clientId?: string; nonce?: string } = {}) {
  const st = await start(d);
  expect(st.status).toBe(200);
  const token = await idp.idTokenFor(who, { nonce: over.nonce ?? st.body.nonce, clientId: over.clientId ?? CLIENT });
  return { st, answer: await finish(d, st.body.id, token), token };
}
const amy = (extra: Partial<Consent> = {}): Consent => ({ sub: 'ms-amy', email: 'amy@school.test', name: 'Amy Wong', tid: TENANT, ...extra });

describe('sign in with an account Openote is registered with', () => {
  it('offers only providers whose client id is built in', async () => {
    const { s, idp } = await world();
    const on = await j(await s.fetch('/api/v1/signin/app/options'));
    expect(on.body).toEqual({ providers: [{ provider: 'microsoft', clientId: CLIENT }] });
    expect(validate('http', 'signinAppOptions', on.body)).toEqual([]);
    // Before Openote has registered (no id built in), nothing is offered.
    const bare = new TestServer();
    bare.oidc = { ...idp.oidc(), builtIn: { microsoft: '' } };
    await bare.setUp('Alex Admin', 'Riverside High School', 'school');
    expect((await j(await bare.fetch('/api/v1/signin/app/options'))).body).toEqual({ providers: [] });
  });

  it('adds someone from an allowed organisation straight away, as an ordinary member, with no approval', async () => {
    const { s, idp, admin } = await world();
    const put = await j(await allow(admin, [TENANT.toUpperCase()]));
    expect(put.body.orgs).toEqual([{ tenant: TENANT, label: 'Riverside' }]);
    expect(validate('management', 'signinOrgs', put.body)).toEqual([]);

    const d = await s.device();
    const r = await signIn(idp, d, amy());
    expect(r.answer.body).toMatchObject({ state: 'done', as: 'Amy Wong' });
    expect(validate('http', 'signinAppStart', r.st.body)).toEqual([]);
    expect(validate('http', 'signinAppFinish', r.answer.body)).toEqual([]);
    expect((await j(await d.join(r.answer.body.code, 'Amy Wong'))).body.state).toBe('approved');
    expect((await d.signIn()).status).toBe(200);
    expect(d.person?.role).toBe('member');

    // A second device, the same account: the same person.
    const d2 = await s.device();
    const r2 = await signIn(idp, d2, amy());
    await d2.join(r2.answer.body.code, 'x');
    await d2.signIn();
    expect(d2.person?.id).toBe(d.person?.id);
  });

  it('lets in nobody from a directory an admin has not allowed, and creates no one', async () => {
    const { s, idp, admin } = await world();
    await allow(admin, [TENANT]);
    const people = async () => {
      s.clock.advance(1000);
      return ((await j(await admin.req('GET', '/api/v1/org/people'))).body.items as unknown[]).length;
    };
    const before = await people();
    const r = await signIn(idp, await s.device(), amy({ tid: OTHER }));
    expect(r.answer.body).toMatchObject({ state: 'failed', reason: 'wrong_domain' });
    expect(await people()).toBe(before);
    // Nothing allowed at all: the same.
    await allow(admin, []);
    expect((await signIn(idp, await s.device(), amy())).answer.body.reason).toBe('wrong_domain');
  });

  it('is an admin\'s to set, and the organisation must be a directory id', async () => {
    const { s, admin } = await world();
    const m = await s.device();
    expect((await allow(m, [TENANT])).status).toBeGreaterThanOrEqual(400);
    expect((await allow(admin, ['school.test'])).status).toBe(400);
  });

  it('turns away a token made for another app, another attempt, or by another key, and an expired one', async () => {
    const { s, idp, admin } = await world();
    await allow(admin, [TENANT]);
    expect((await signIn(idp, await s.device(), amy(), { clientId: 'someone-elses-app' })).answer.body.reason).toBe('provider');
    expect((await signIn(idp, await s.device(), amy(), { nonce: 'a-nonce-from-another-attempt' })).answer.body.reason).toBe('provider');
    expect((await signIn(idp, await s.device(), amy({ badSignature: true }))).answer.body.reason).toBe('provider');
    expect((await signIn(idp, await s.device(), amy({ claims: { exp: Math.floor(s.clock.now() / 1000) - 3600 } }))).answer.body.reason).toBe('expired');
    // A token that names a directory other than the one it was issued by.
    expect((await signIn(idp, await s.device(), amy({ claims: { iss: 'https://idp.test.example/other/v2.0' } }))).answer.body.reason).toBe('provider');
  });

  it('spends the attempt on the first try, and keeps it to the device that started it', async () => {
    const { s, idp, admin } = await world();
    await allow(admin, [TENANT]);
    const d = await s.device();
    const st = await start(d);
    const good = await idp.idTokenFor(amy(), { nonce: st.body.nonce, clientId: CLIENT });
    const bad = await idp.idTokenFor(amy({ badSignature: true }), { nonce: st.body.nonce, clientId: CLIENT });
    // Another device cannot use this attempt.
    const thief = await s.device();
    await start(thief);
    expect((await thief.req('POST', '/api/v1/signin/app/finish', { id: st.body.id, provider: 'microsoft', idToken: good }, { session: false })).status).toBe(404);
    // The first try, even a failed one, uses it up: a second go with a good token is refused.
    expect((await finish(d, st.body.id, bad)).body.state).toBe('failed');
    expect((await finish(d, st.body.id, good)).body).toMatchObject({ state: 'failed', reason: 'expired' });
    // And one that was never tried expires.
    s.clock.advance(1000); // the same signed request twice at once would be a replay
    const st2 = await start(d);
    s.clock.advance(11 * 60_000);
    const late = await idp.idTokenFor(amy(), { nonce: st2.body.nonce, clientId: CLIENT });
    expect((await finish(d, st2.body.id, late)).body).toMatchObject({ state: 'failed', reason: 'expired' });
  });

  it('refuses to start on a device that is already signed in', async () => {
    const { s, admin } = await world();
    expect((await admin.req('POST', '/api/v1/signin/app/start', { device: admin.id, publicKey: admin.publicKey, platform: 'linux', appVersion: '1.1.0' }, { session: false })).status).toBe(403);
    void s;
  });

  it('signs a linked person in whatever their directory, and never as a new person when the directory is not allowed', async () => {
    const { s, idp, admin } = await world();
    await allow(admin, [TENANT]);
    const d = await s.device();
    const first = await signIn(idp, d, amy());
    await d.join(first.answer.body.code, 'Amy');
    await d.signIn();
    // The organisation is taken off the list: Amy is still Amy (linked), a stranger from there is not let in.
    await allow(admin, []);
    const again = await signIn(idp, await s.device(), amy());
    expect(again.answer.body.state).toBe('done');
    expect((await signIn(idp, await s.device(), amy({ sub: 'ms-stranger', email: 's@school.test' }))).answer.body.reason).toBe('wrong_domain');
  });

  it('lets an admin add their own organisation by signing in, and never a personal account as one', async () => {
    const { s, idp, admin } = await world();
    const PERSONAL = '9188040d-6c67-4c5b-b112-36a304b66dad';
    const add = async (who: Consent, over: { clientId?: string; nonce?: string } = {}) => {
      s.clock.advance(1000);
      const st = await j(await admin.req('POST', '/api/v1/org/sign-in/orgs/start', {}));
      expect(st.status).toBe(200);
      const token = await idp.idTokenFor(who, { nonce: over.nonce ?? st.body.nonce, clientId: over.clientId ?? CLIENT });
      s.clock.advance(1000);
      const v = await j(await admin.req('POST', '/api/v1/org/sign-in/orgs/verify', { id: st.body.id, idToken: token }));
      if (v.status !== 200) return { st, r: v };
      s.clock.advance(1000);
      return { st, r: await j(await admin.req('POST', '/api/v1/org/sign-in/orgs/add', { id: st.body.id })) };
    };
    const ok = await add(amy({ email: 'alex@riverside.test' }));
    expect(ok.r.status).toBe(200);
    expect(ok.r.body.orgs).toEqual([{ tenant: TENANT, label: 'riverside.test' }]);
    // The person from that organisation now joins on their own.
    expect((await signIn(idp, await s.device(), amy({ sub: 'ms-new', email: 'new@riverside.test' }))).answer.body.state).toBe('done');

    // A personal account is not an organisation, however it gets here.
    expect((await add(amy({ tid: PERSONAL }))).r.status).toBe(400);
    expect((await allow(admin, [PERSONAL])).status).toBe(400);
    s.clock.advance(1000);
    await allow(admin, [PERSONAL.toUpperCase()]);
    expect((await signIn(idp, await s.device(), amy({ tid: PERSONAL, sub: 'ms-personal' }))).answer.body.reason).toBe('wrong_domain');

    // A token for another app or attempt adds nothing.
    expect((await add(amy({ tid: OTHER }), { clientId: 'someone-elses-app' })).r.status).toBe(400);
    expect((await add(amy({ tid: OTHER }), { nonce: 'another-attempt-nonce' })).r.status).toBe(400);
    expect(((await j(await admin.req('GET', '/api/v1/org/sign-in/orgs'))).body.orgs as { tenant: string }[]).some((o) => o.tenant === OTHER)).toBe(false);

    // Only an admin can ask.
    const m = await s.device();
    expect((await m.req('POST', '/api/v1/org/sign-in/orgs/start', {})).status).toBeGreaterThanOrEqual(400);
  });

  it('asks the other admins before a new admin adds an organisation, and writes it in the audit log', async () => {
    const { s, idp, admin } = await world();
    const code = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.short;
    const b = await s.device();
    const asked = await j(await b.join(code, 'Newcomer'));
    expect((await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {})).status).toBe(200);
    expect((await b.signIn()).status).toBe(200);
    expect((await admin.req('PATCH', `/api/v1/org/people/${b.person!.id}`, { role: 'admin', confirm: 'Newcomer' })).status).toBe(200);

    // Their own sign-in is checked at once, but nothing is added: it goes to the other admin.
    s.clock.advance(1000);
    const st = await j(await b.req('POST', '/api/v1/org/sign-in/orgs/start', {}));
    const token = await idp.idTokenFor(amy({ tid: OTHER, email: 'new@elsewhere.test' }), { nonce: st.body.nonce, clientId: CLIENT });
    s.clock.advance(1000);
    expect((await j(await b.req('POST', '/api/v1/org/sign-in/orgs/verify', { id: st.body.id, idToken: token }))).status).toBe(200);
    s.clock.advance(1000);
    const req = await j(await b.req('POST', '/api/v1/org/sign-in/orgs/add', { id: st.body.id }));
    expect(req.status).toBe(202);
    const orgs = async () => ((await j(await admin.req('GET', '/api/v1/org/sign-in/orgs'))).body.orgs as { tenant: string }[]).map((o) => o.tenant);
    s.clock.advance(1000);
    expect(await orgs()).toEqual([]);
    // Nobody from that directory gets in while it waits.
    expect((await signIn(idp, await s.device(), amy({ tid: OTHER, sub: 'ms-x' }))).answer.body.reason).toBe('wrong_domain');

    // Days later the established admin approves, and it is added as asked and logged.
    s.clock.advance(2 * 86_400_000);
    expect((await admin.signIn()).status).toBe(200);
    const done = await j(await admin.req('POST', `/api/v1/org/approvals/${req.body.request}/approve`, {}));
    expect(done.body).toMatchObject({ state: 'done', status: 200 });
    s.clock.advance(1000);
    expect(await orgs()).toEqual([OTHER]);
    const log = (await j(await admin.req('GET', '/api/v1/org/audit'))).body;
    const text = JSON.stringify(log);
    expect(text).toContain('admin.request');
    expect(text).toContain('signin.orgs');
  });

  describe('an organisation\'s own sign-in', () => {
    const ISSUER = 'https://idp.test.example/org';
    const MINE = 'openote-in-our-idp';
    const put = (admin: TestDevice, over: Record<string, unknown> = {}) =>
      admin.req('PUT', '/api/v1/org/sign-in/custom', { issuer: ISSUER, clientId: MINE, label: 'Riverside sign-in', domains: ['Riverside.test', '@riverside.test'], ...over });
    const asks = async (idp: StandInProvider, d: TestDevice, who: Consent, over: { clientId?: string } = {}) => {
      const st = await start(d);
      const token = await idp.idTokenFor(who, { nonce: st.body.nonce, clientId: over.clientId ?? MINE, issuer: ISSUER });
      return (await d.req('POST', '/api/v1/signin/app/finish', { id: st.body.id, provider: 'oidc', idToken: token }, { session: false }).then(j)).body;
    };
    const kid = (extra: Partial<Consent> = {}): Consent => ({ sub: 'okta-1', email: 'kid@riverside.test', name: 'Kid One', ...extra });

    it('is set by an admin, offered with its address, and lets in the listed domains as members', async () => {
      const { s, idp, admin } = await world();
      const set = await j(await put(admin));
      expect(set.status).toBe(200);
      expect(set.body).toEqual({ issuer: ISSUER, clientId: MINE, label: 'Riverside sign-in', domains: ['riverside.test'] });
      const opts = await j(await s.fetch('/api/v1/signin/app/options'));
      expect(opts.body.providers).toContainEqual({ provider: 'oidc', clientId: MINE, issuer: ISSUER, label: 'Riverside sign-in' });
      expect(validate('http', 'signinAppOptions', opts.body)).toEqual([]);

      const d = await s.device();
      const r = await asks(idp, d, kid());
      expect(r).toMatchObject({ state: 'done', as: 'Kid One' });
      expect((await j(await d.join(r.code, 'Kid One'))).body.state).toBe('approved');
      await d.signIn();
      expect(d.person?.role).toBe('member');
    });

    it('turns away another domain, another app\'s token, and an address the provider says is not verified', async () => {
      const { s, idp, admin } = await world();
      await put(admin);
      expect((await asks(idp, await s.device(), kid({ email: 'x@gmail.test' }))).reason).toBe('wrong_domain');
      expect((await asks(idp, await s.device(), kid(), { clientId: 'another-app' })).reason).toBe('provider');
      expect((await asks(idp, await s.device(), kid({ emailVerified: false }))).reason).toBe('not_verified');
      expect((await asks(idp, await s.device(), kid({ badSignature: true }))).reason).toBe('provider');
    });

    it('needs a real https sign-in address, a client id and a list of domains, and is an admin\'s to change', async () => {
      const { s, admin } = await world();
      expect((await put(admin, { issuer: 'http://idp.test.example/org' })).status).toBe(400);
      expect((await put(admin, { issuer: 'https://idp.test.example/org?x=1' })).status).toBe(400);
      expect((await put(admin, { issuer: 'https://nowhere.test.example/org' })).status).toBe(400);
      expect((await put(admin, { domains: [] })).status).toBe(400);
      expect((await put(await s.device())).status).toBeGreaterThanOrEqual(400);
      s.clock.advance(1000);
      expect((await put(admin)).status).toBe(200);
      s.clock.advance(1000);
      expect((await j(await admin.req('DELETE', '/api/v1/org/sign-in/custom'))).body.issuer).toBe('');
      s.clock.advance(1000);
      expect((await j(await s.fetch('/api/v1/signin/app/options'))).body.providers.some((p: { provider: string }) => p.provider === 'oidc')).toBe(false);
    });

    it('turned off: whoever is signed in stays, an admin who only ever had it still gets in, and a new admin has to ask', async () => {
      const { s, idp, admin } = await world();
      await put(admin);
      const join = async (who: Consent) => {
        const d = await s.device();
        const r = await asks(idp, d, who);
        await d.join(r.code, who.name!);
        await d.signIn();
        return d;
      };
      const kim = await join(kid({ sub: 'okta-kim', email: 'kim@riverside.test', name: 'Kim Head' }));
      const sam = await join(kid());
      s.clock.advance(1000);
      expect((await admin.req('PATCH', `/api/v1/org/people/${kim.person!.id}`, { role: 'admin', confirm: 'Kim Head' })).status).toBe(200);
      await kim.signIn();

      // Newly an admin, so it goes to the other one and nothing changes yet.
      s.clock.advance(1000);
      expect((await kim.req('DELETE', '/api/v1/org/sign-in/custom')).status).toBe(202);
      expect((await j(await admin.req('GET', '/api/v1/org/sign-in/custom'))).body.issuer).toBe(ISSUER);

      // A week on, Kim does it. Kim never had any other way in.
      s.clock.advance(8 * 86_400_000);
      for (const d of [admin, kim, sam]) await d.signIn();
      expect((await j(await kim.req('DELETE', '/api/v1/org/sign-in/custom'))).body.issuer).toBe('');
      expect((await asks(idp, await s.device(), kid())).reason).toBe('provider');

      // Everyone's devices still sign in by their own key, and Kim can still manage and let others back in.
      for (const d of [kim, sam]) expect((await d.signIn()).status).toBe(200);
      s.clock.advance(1000);
      const back = await j(await kim.req('POST', `/api/v1/org/people/${sam.person!.id}/sign-in-code`, { confirm: 'Kid One' }));
      const second = await s.device();
      await second.join(back.body.code, 'Kid One');
      await second.signIn();
      expect(second.person?.id).toBe(sam.person!.id);
      // And themselves, on another device, with a code from the one they have.
      const own = await j(await kim.req('POST', '/api/v1/me/devices', {}));
      const other = await s.device();
      await other.join(own.body.code, 'Kim Head');
      await other.signIn();
      expect(other.person?.role).toBe('admin');
      const log = JSON.stringify((await j(await kim.req('GET', '/api/v1/org/audit'))).body);
      expect(log).toContain('signin.custom.off');
    });
  });
});
