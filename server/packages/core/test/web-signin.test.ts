// Signing in to the web viewer with Google or Microsoft (docs/server/27): the answer comes back to the
// browser's own page, and the browser it lets in is a reader that never costs a person a real device.
import { describe, expect, it } from 'vitest';
import { StandInProvider, TestServer, type TestDevice } from '@openote/testkit';

const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });
const pathOf = (url: string) => {
  const u = new URL(url);
  return u.pathname + u.search;
};

async function world() {
  const s = new TestServer();
  const idp = await StandInProvider.create(() => s.clock.now());
  s.oidc = idp.oidc();
  const { admin } = await s.setUp('Alex Admin', 'Riverside High School', 'school');
  expect((await admin.req('PUT', '/api/v1/org/sign-in', { provider: 'google', clientId: idp.client.id, clientSecret: idp.client.secret, domains: ['school.test'], required: false })).status).toBe(200);
  return { s, idp, admin };
}

const start = (d: TestDevice, extra: Record<string, unknown>) =>
  d.req('POST', '/api/v1/signin/start', { device: d.id, publicKey: d.publicKey, appVersion: '1.1.0', ...extra }, { session: false });

/** The browser agrees at the provider, then presses Let it in; returns what the server sent it back to. */
async function agree(s: TestServer, idp: StandInProvider, url: string, email: string) {
  const back = await idp.consent(url, { sub: `sub-${email}`, email }, '');
  const html = await (await s.fetch(pathOf(back))).text();
  const state = /name="state" value="([^"]+)"/.exec(html)![1]!;
  const res = await s.fetch('/auth/confirm', { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ state, choice: 'allow' }).toString() });
  return res.text();
}

describe('the viewer signs in with the organisation account', () => {
  it('a browser sends no port, an app must, and the answer comes back to the viewer\'s own address', async () => {
    const { s, idp } = await world();
    const app = await s.device();
    expect((await start(app, { platform: 'linux' })).status).toBe(400);
    const page = await s.device();
    expect((await start(page, { platform: 'web', port: 49152 })).status).toBe(400);
    const started = await j(await start(page, { platform: 'web' }));
    expect(started.status).toBe(200);
    const html = await agree(s, idp, started.body.url, 'amy@school.test');
    const secret = /\/web\/#signin=([\w-]+)/.exec(html)?.[1];
    expect(secret).toBeTruthy();
    expect(html).not.toContain('127.0.0.1');

    // Without the secret it is not finished; with it, the code comes once.
    const poll = async (q: string) => j(await page.req('GET', `/api/v1/signin/${started.body.id}${q}`, undefined, { session: false }));
    expect((await poll('')).body.state).toBe('waiting');
    expect((await poll('?secret=wrong')).body.state).toBe('waiting');
    const done = await poll(`?secret=${secret}`);
    expect(done.body.state).toBe('done');
    expect(done.body.code).toBeTruthy();
    s.clock.advance(1);
    expect((await poll(`?secret=${secret}`)).body.state).toBe('failed');
  });

  it('the browser it lets in only reads, and never takes a real device\'s place', async () => {
    const { s, idp } = await world();
    // Amy has two real devices already: the limit.
    const first = await s.device();
    const st1 = await j(await start(first, { platform: 'linux', port: 49152 }));
    const html1 = await agree(s, idp, st1.body.url, 'amy@school.test');
    const secret1 = /secret=([\w-]+)/.exec(html1)![1]!;
    const code1 = (await j(await first.req('GET', `/api/v1/signin/${st1.body.id}?secret=${secret1}`, undefined, { session: false }))).body.code as string;
    expect((await j(await first.join(code1, 'Amy'))).body.state).toBe('approved');
    expect((await first.signIn()).status).toBe(200);
    const a2 = await j(await first.req('POST', '/api/v1/me/devices', {}));
    const second = await s.device();
    s.clock.advance(1);
    expect((await j(await second.join(a2.body.code, 'Amy'))).body.state).toBe('approved');
    expect((await second.signIn()).status).toBe(200);

    // Then a browser signs in as her.
    const page = await s.device();
    const st = await j(await start(page, { platform: 'web' }));
    const html = await agree(s, idp, st.body.url, 'amy@school.test');
    const secret = /#signin=([\w-]+)/.exec(html)![1]!;
    const code = (await j(await page.req('GET', `/api/v1/signin/${st.body.id}?secret=${secret}`, undefined, { session: false }))).body.code as string;
    s.clock.advance(1);
    const joined = await j(await page.join(code, 'Amy', { platform: 'web' }));
    expect(joined.body.state).toBe('approved');
    expect((await page.signIn()).status).toBe(200);
    // Her two real devices are still signed in.
    s.clock.advance(1);
    expect((await first.req('GET', '/api/v1/me/devices')).status).toBe(200);
    expect((await second.req('GET', '/api/v1/me/devices')).status).toBe(200);
    // The browser reaches nothing on the organisation side except its own devices.
    s.clock.advance(1);
    expect((await page.req('GET', '/api/v1/org/people')).status).toBe(403);
    expect((await page.req('GET', '/api/v1/me/devices')).status).toBe(200);
  });
});
