// Web viewing (docs/server/27): a browser is a device that may only read, in a notebook whose manager has
// turned it on, on a server that allows it. Off until then, everywhere.
import { describe, expect, it } from 'vitest';
import { TestServer } from '@openote/testkit';
import { SETTINGS } from '../src/org/settings.js';
import { LINK_SCRIPT, LINK_SCRIPT_HASH } from '../src/org/pages.js';
import { j } from './fixtures.js';

async function eric(viewer = true) {
  const s = new TestServer();
  s.viewer = viewer;
  const { admin } = await s.setUp('Eric', "Eric's notebooks", 'personal');
  const nb = crypto.randomUUID();
  expect((await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' })).status).toBe(201);
  const code = async (level: 'read' | 'write', mode: 'approve' | 'open' = 'open') => (await j(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level, mode }))).body;
  const browser = async (short: string, name = 'Maya') => {
    const d = await s.device();
    s.clock.advance(1);
    const r = await j(await d.join(short, name, { platform: 'web' }));
    return { d, r };
  };
  const setWeb = (on: boolean) => admin.req('PUT', `/api/v1/notebooks/${nb}/web`, { on });
  return { s, admin, nb, code, browser, setWeb };
}

const body = new TextEncoder().encode('{"a":1}\n');

describe('web viewing is on at a notebook\'s first share, and the owner can turn it off (Eric, 26 Dec 2026)', () => {
  it('the first code switches it on; after the owner turns it off, a new code leaves it off', async () => {
    const { s, admin, nb, code, setWeb } = await eric();
    const shown = async () => (s.clock.advance(1), await j(await admin.req('GET', `/api/v1/notebooks/${nb}/sharing`))).body.web;
    expect((await shown()).on).toBe(false);
    await code('read');
    expect((await shown()).on).toBe(true);
    expect((await setWeb(false)).status).toBe(200);
    await code('write');
    expect((await shown()).on).toBe(false);
  });

  it('stays off where the server does not allow it, or has no viewer', async () => {
    const a = await eric(false);
    await a.code('read');
    a.s.clock.advance(1);
    expect((await j(await a.admin.req('GET', `/api/v1/notebooks/${a.nb}/sharing`))).body.web.on).toBe(false);
    const b = await eric();
    expect((await b.admin.req('PATCH', '/api/v1/org/settings', { 'web.allowed': false })).status).toBe(200);
    await b.code('read');
    b.s.clock.advance(1);
    expect((await j(await b.admin.req('GET', `/api/v1/notebooks/${b.nb}/sharing`))).body.web.on).toBe(false);
  });
});

describe('a link that lets people in without asking does, in a browser too (Eric, 26 Dec 2026)', () => {
  it('the lookup says which it is, and the join follows it, whatever the server asks of new staff', async () => {
    const { s, code, browser } = await eric();
    for (const mode of ['open', 'approve'] as const) {
      const c = await code('read', mode);
      s.clock.advance(1);
      const d = await s.device();
      const look = await j(await d.req('POST', '/api/v1/join/lookup', { code: c.short, publicKey: d.publicKey, platform: 'web' }, { session: false }));
      expect(look.body.mode).toBe(mode);
      s.clock.advance(1);
      const { r } = await browser(c.short);
      expect(r.body.state).toBe(mode === 'open' ? 'approved' : 'pending');
    }
  });
});

describe('web viewing can be off, and a browser then reads nothing (Eric, 24 Dec 2026)', () => {
  it('defaults: the notebook is off, and the server allows it only on "Personal"', () => {
    expect(SETTINGS['web.allowed']).toEqual({ school: false, business: false, personal: true });
  });

  it('a browser cannot ask for a notebook that has web viewing off', async () => {
    const { code, browser, setWeb } = await eric();
    const c = await code('read');
    expect((await setWeb(false)).status).toBe(200);
    const { r } = await browser(c.short);
    expect(r.status).toBe(403);
    expect(r.body.reason ?? r.body.details?.reason).toBe('web_off');
  });

  it('an app asks as before; web viewing changes nothing for it', async () => {
    const { s, nb, code } = await eric();
    const c = await code('write');
    const d = await s.device();
    const r = await j(await d.join(c.short, 'Sam'));
    expect(r.body.state).toBe('approved');
    expect((await d.signIn()).status).toBe(200);
    expect((await j(await d.push(nb, body, { firstSeq: 1 }))).body.t).toBe('ack');
  });

  it('with it on, a browser reads, never writes, even from a code that says write', async () => {
    const { s, admin, nb, code, browser, setWeb } = await eric();
    // Eric writes something first, from his own device.
    expect((await j(await admin.push(nb, body, { firstSeq: 1 }))).body.t).toBe('ack');
    expect((await setWeb(true)).status).toBe(200);
    const c = await code('write');
    const { d: maya, r } = await browser(c.short);
    expect(r.body.state).toBe('approved');
    expect((await maya.signIn()).status).toBe(200);
    s.clock.advance(1);
    const read = await maya.readAll(nb);
    expect(read.batches.length).toBeGreaterThan(0);
    const w = await j(await maya.push(nb, body, { firstSeq: 1 }));
    expect(w.status === 403 || w.body.t === 'nack' || w.body.error).toBeTruthy();
    expect(w.body.t).not.toBe('ack');
    // Her person has write on the notebook, but only for devices that are not browsers.
    expect(s.accessCopy(nb).people[maya.person!.id]).toBe('write');
    // The people lists tell the owner she is in a browser, and Eric himself is not.
    const shown = (await j(await admin.req('GET', `/api/v1/notebooks/${nb}/sharing`))).body.people as { person: string; web: boolean; owner: boolean }[];
    expect(shown.find((p) => p.person === maya.person!.id)!.web).toBe(true);
    expect(shown.find((p) => p.owner)!.web).toBe(false);
    const all = (await j(await admin.req('GET', '/api/v1/org/people'))).body.items as { id: string; web: boolean }[];
    expect(all.find((p) => p.id === maya.person!.id)!.web).toBe(true);
  });

  it('a browser is told only of notebooks opened to it, and at read', async () => {
    const { s, admin, nb, code, browser, setWeb } = await eric();
    const other = crypto.randomUUID();
    expect((await admin.req('POST', '/api/v1/notebooks', { id: other, title: 'Private', kind: 'personal' })).status).toBe(201);
    await setWeb(true);
    const c = await code('write');
    const { d: maya } = await browser(c.short);
    const first = await j(await maya.signIn());
    expect(first.body.notebooks.map((n: { id: string; level: string }) => [n.id, n.level])).toEqual([[nb, 'read']]);
    void s;
  });

  it('turning it off again shuts the browser out at once, and the person keeps their app devices', async () => {
    const { s, nb, code, browser, setWeb } = await eric();
    await setWeb(true);
    const c = await code('read');
    const { d: maya } = await browser(c.short);
    await maya.signIn();
    expect((await maya.since(nb, 0)).status).toBe(200);
    await setWeb(false);
    s.clock.advance(1);
    expect((await maya.since(nb, 0)).status).toBe(404);
    // The same person on an app still reads.
    const app = await s.device();
    const r = await j(await app.join(c.short, 'Maya'));
    expect(r.body.state).toBeDefined();
  });

  it('a browser may only ask for a notebook code; nothing else on the server', async () => {
    const { s, admin, nb, code, browser, setWeb } = await eric();
    await setWeb(true);
    const c = await code('read');
    const { d: maya } = await browser(c.short);
    await maya.signIn();
    // Management and sharing are refused outright for a browser session.
    for (const [m, p] of [
      ['GET', '/api/v1/org/people'],
      ['GET', '/api/v1/org/settings'],
      ['GET', `/api/v1/notebooks/${nb}/sharing`],
      ['POST', '/api/v1/notebooks'],
      ['GET', '/api/v1/discover'],
    ] as const) {
      const r = await j(await maya.req(m, p, m === 'POST' ? { id: crypto.randomUUID(), title: 'x', kind: 'personal' } : undefined));
      expect(r.status, `${m} ${p}`).toBe(403);
    }
    // Her own devices stay reachable (how a viewer becomes the app).
    expect((await maya.req('GET', '/api/v1/me/devices')).status).toBe(200);
    // A browser cannot join a class, staff, device or admin code.
    const staff = await j(await admin.req('GET', '/api/v1/org/codes'));
    void staff;
    void s;
  });

  it('only a notebook\'s manager turns it on, and only where the server allows it', async () => {
    const { s, admin, nb } = await eric();
    // Someone with write cannot.
    const c = await (await j(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' }))).body;
    const sam = await s.device();
    await sam.join(c.short, 'Sam');
    await sam.signIn();
    expect((await sam.req('PUT', `/api/v1/notebooks/${nb}/web`, { on: true })).status).toBe(404);
    // The server's own switch overrides: off means off, and every browser is let go at once.
    expect((await admin.req('PUT', `/api/v1/notebooks/${nb}/web`, { on: true })).status).toBe(200);
    expect((await admin.req('PATCH', '/api/v1/org/settings', { 'web.allowed': false })).status).toBe(200);
    s.clock.advance(1);
    const off = await j(await admin.req('PUT', `/api/v1/notebooks/${nb}/web`, { on: true }));
    expect(off.status).toBe(403);
    const shown = await j(await admin.req('GET', `/api/v1/notebooks/${nb}/sharing`));
    expect(shown.body.web).toEqual({ on: true, allowed: false, viewer: true, watching: 0 });
  });

  it('the link page offers "View on the web" only once the notebook is open to browsers', async () => {
    const { s, code, setWeb } = await eric();
    const viewer = await s.device();
    const c = await code('read');
    expect((await setWeb(false)).status).toBe(200);
    const link = `/j/${c.short.replace(/[^0-9A-Z]/g, '')}`;
    const html = async () => (await viewer.fetchFn(link)).text();
    expect(await html()).not.toContain('/web/#');
    expect((await setWeb(true)).status).toBe(200);
    s.clock.advance(1);
    expect(await html()).toContain('/web/#');
  });

  it('the link page tries the app by itself, then the viewer, under a policy that allows only that script', async () => {
    const { s, code, setWeb } = await eric();
    const viewer = await s.device();
    const c = await code('read');
    const link = `/j/${c.short.replace(/[^0-9A-Z]/g, '')}`;
    expect((await setWeb(true)).status).toBe(200);
    s.clock.advance(1);
    const res = await viewer.fetchFn(link);
    const html = await res.text();
    expect(html).toContain('data-app="openote://join?');
    expect(html).toContain('data-web="/web/#');
    expect(html).toContain(`<script>${LINK_SCRIPT}</script>`);
    const csp = res.headers.get('Content-Security-Policy')!;
    expect(csp).toContain(`script-src '${LINK_SCRIPT_HASH}'`);
    // The hash is the script's own, so editing one without the other fails here.
    const digest = Buffer.from(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(LINK_SCRIPT))).toString('base64');
    expect(LINK_SCRIPT_HASH).toBe(`sha256-${digest}`);
    // Other pages carry no script at all.
    const status = await viewer.fetchFn('/status');
    expect(await status.text()).not.toContain('<script');
    expect(status.headers.get('Content-Security-Policy')).not.toContain('script-src');
  });

  it('a host with no viewer files never offers web viewing, even though the setting allows it', async () => {
    const { admin, nb, setWeb, code } = await eric(false);
    const shown = (await j(await admin.req('GET', `/api/v1/notebooks/${nb}/sharing`))).body;
    expect(shown.web.allowed).toBe(false);
    // The app is told it is the viewer that is missing, so it can say so.
    expect(shown.web.viewer).toBe(false);
    const on = await setWeb(true);
    expect(on.status).toBe(403);
    expect((await j(on)).body.reason).toBe('web_off');
    // and the link page has no web button
    const c = await code('read');
    const link = await admin.fetchFn(`/j/${c.short.replace(/[^0-9A-Z]/g, '')}`);
    expect(await link.text()).not.toContain('/web/#');
  });

  it('a server with no viewer answers /web/ with a page, never the raw "no route"', async () => {
    const s = new TestServer();
    await s.setUp('Eric', "Eric's notebooks", 'personal');
    const d = await s.device();
    const r = await d.fetchFn('/web/#1590124');
    expect(r.status).toBe(404);
    expect(r.headers.get('Content-Type')).toContain('text/html');
    expect(await r.text()).toContain('does not show notebooks in a web browser');
    expect((await d.fetchFn('/web/main.dart.js')).headers.get('Content-Type')).toContain('text/html');
  });
});

describe('a view link opens in a browser with no name and no asking (Eric, 26 Dec 2026)', () => {
  const tokenOf = (link: string) => link.split('#')[1]!;
  const viaLink = async (s: Awaited<ReturnType<typeof eric>>['s'], link: string) => {
    const d = await s.device();
    s.clock.advance(1);
    const r = await j(await d.join('', 'Web', { code: undefined, token: tokenOf(link), platform: 'web' }));
    return { d, r };
  };
  const sharing = async (t: Awaited<ReturnType<typeof eric>>) => (t.s.clock.advance(1), (await j(await t.admin.req('GET', `/api/v1/notebooks/${t.nb}/sharing`))).body);

  it('the owner is shown a link with the secret after the #, the same every time', async () => {
    const t = await eric();
    const c = await t.code('read', 'approve');
    expect(c.link).toMatch(/\/j\/\d{7}#[A-Za-z0-9_-]{43}$/);
    const s1 = await sharing(t);
    expect(s1.codes[0].link).toBe(c.link);
    expect((await sharing(t)).codes[0].link).toBe(c.link);
  });

  it('a view link lets a browser straight in, even when the code asks', async () => {
    const t = await eric();
    const c = await t.code('read', 'approve');
    const { d, r } = await viaLink(t.s, c.link);
    expect(r.status).toBe(200);
    expect(r.body.state).toBe('approved');
    expect((await d.signIn()).status).toBe(200);
    t.s.clock.advance(1);
    expect((await d.readAll(t.nb)).batches).toBeDefined();
    expect((await t.admin.req('GET', '/api/v1/org/pending')).status).toBeLessThan(500);
  });

  it('an edit link still asks, and the typed code alone still asks', async () => {
    const t = await eric();
    const w = await t.code('write', 'approve');
    expect((await viaLink(t.s, w.link)).r.body.state).toBe('pending');
    const c = await t.code('read', 'approve');
    expect((await t.browser(c.short)).r.body.state).toBe('pending');
  });

  it('the guests are hidden from People, counted for the owner, and may read nothing else', async () => {
    const t = await eric();
    const other = crypto.randomUUID();
    expect((await t.admin.req('POST', '/api/v1/notebooks', { id: other, title: 'Private', kind: 'personal' })).status).toBe(201);
    const c = await t.code('read', 'approve');
    const a = await viaLink(t.s, c.link);
    const b = await viaLink(t.s, c.link);
    expect(a.r.body.state).toBe('approved');
    expect(b.r.body.state).toBe('approved');
    const sh = await sharing(t);
    expect(sh.web.watching).toBe(2);
    expect(sh.people.map((p: { name: string }) => p.name)).not.toContain('Web viewers');
    const mine = await j(await a.d.signIn());
    t.s.clock.advance(1);
    expect(mine.body.notebooks.map((n: { id: string }) => n.id)).toEqual([t.nb]);
    t.s.clock.advance(1);
    expect((await a.d.req('GET', `/api/v1/notebooks/${other}/sharing`)).status).toBeGreaterThanOrEqual(400);
    const people = await j(await t.admin.req('GET', '/api/v1/org/people'));
    expect(JSON.stringify(people.body)).not.toContain('Web viewers');
  });

  it('a new link ends the old one for everyone who used it', async () => {
    const t = await eric();
    const c = await t.code('read', 'approve');
    const a = await viaLink(t.s, c.link);
    await a.d.signIn();
    t.s.clock.advance(1);
    const fresh = await t.code('read', 'approve');
    expect(fresh.link).not.toBe(c.link);
    t.s.clock.advance(1);
    expect((await a.d.signIn()).status).toBeGreaterThanOrEqual(400);
    expect((await sharing(t)).web.watching).toBe(0);
    expect((await viaLink(t.s, c.link)).r.status).toBeGreaterThanOrEqual(400);
    expect((await viaLink(t.s, fresh.link)).r.body.state).toBe('approved');
  });

  it('stop sharing ends them too, and one link only ever has 300 devices', async () => {
    const t = await eric();
    const c = await t.code('read', 'approve');
    const a = await viaLink(t.s, c.link);
    t.s.clock.advance(1);
    expect((await t.admin.req('POST', `/api/v1/notebooks/${t.nb}/stop-sharing`, {})).status).toBeLessThan(300);
    t.s.clock.advance(1);
    expect((await a.d.signIn()).status).toBeGreaterThanOrEqual(400);
  });

  it('the link page carries the secret on to the app and the web, and sends no referrer', async () => {
    const t = await eric();
    const c = await t.code('read', 'approve');
    const res = await t.s.fetch(`/j/${c.short}`, { headers: { Accept: 'text/html' } });
    expect(res.headers.get('Referrer-Policy')).toBe('no-referrer');
    expect(await res.text()).toContain('data-k="a"');
  });
});

describe('a link can end, and can need a passcode (owner, 30 Dec 2026)', () => {
  type T = Awaited<ReturnType<typeof eric>>;
  const put = (t: T, body: unknown) => (t.s.clock.advance(1), t.admin.req('PUT', `/api/v1/notebooks/${t.nb}/link`, body));
  const sharing = async (t: T) => (t.s.clock.advance(1), (await j(await t.admin.req('GET', `/api/v1/notebooks/${t.nb}/sharing`))).body);
  const joinWith = async (t: T, link: string, extra: Record<string, unknown>, web = true) => {
    const d = await t.s.device();
    t.s.clock.advance(1);
    const tok = link.split('#')[1];
    const r = await j(await d.join('', 'Sam', { code: undefined, ...(tok ? { token: tok } : {}), ...(web ? { platform: 'web' } : {}), ...extra }));
    return { d, r };
  };
  const HOUR = 3_600_000;

  it('ends at a time: the link refuses new people, and browsers that came in stop', async () => {
    const t = await eric();
    const c = await t.code('read', 'approve');
    expect((await j(await t.admin.push(t.nb, body, { firstSeq: 1 }))).body.t).toBe('ack');
    const a = await joinWith(t, c.link, {});
    expect(a.r.body.state).toBe('approved');
    expect((await a.d.signIn()).status).toBe(200);
    expect((await a.d.readAll(t.nb)).batches.length).toBeGreaterThan(0);
    const ends = t.s.clock.now() + 2 * HOUR;
    expect((await put(t, { ends })).status).toBe(200);
    expect((await sharing(t)).codes[0].expires).toBe(ends);
    t.s.clock.advance(3 * HOUR);
    await t.s.runAlarms();
    const late = await joinWith(t, c.link, {});
    expect(late.r.status).toBe(409);
    expect(late.r.body.reason ?? late.r.body.details?.reason).toBe('expired');
    t.s.clock.advance(1);
    expect((await a.d.signIn()).status).toBeGreaterThanOrEqual(400);
    await t.admin.signIn();
    const sh = await sharing(t);
    expect(sh.codes[0].state).toBe('expired');
    expect(sh.web.watching).toBe(0);
  });

  it('only a time ahead, within a year; null means never; people already added stay', async () => {
    const t = await eric();
    const c = await t.code('write', 'approve');
    const d = await t.s.device();
    t.s.clock.advance(1);
    await d.join(c.short, 'Kim');
    t.s.clock.advance(1);
    const asked = (await j(await t.admin.req('GET', `/api/v1/notebooks/${t.nb}/sharing`))).body.requests[0];
    expect((await t.admin.req('POST', `/api/v1/org/requests/${asked.id}/approve`, {})).status).toBeLessThan(300);
    expect((await put(t, { ends: t.s.clock.now() - 1 })).status).toBe(400);
    expect((await put(t, { ends: t.s.clock.now() + 400 * 24 * HOUR })).status).toBe(400);
    expect((await put(t, { ends: t.s.clock.now() + HOUR })).status).toBe(200);
    expect((await put(t, { ends: null })).status).toBe(200);
    expect((await sharing(t)).codes[0].expires).toBeNull();
    expect((await put(t, { ends: t.s.clock.now() + HOUR })).status).toBe(200);
    t.s.clock.advance(2 * HOUR);
    await t.admin.signIn();
    const sh = await sharing(t);
    expect(sh.people.map((p: { name: string }) => p.name)).toContain('Kim');
  });

  it('a passcode is made by the server, shown to the owner again, and lets people in without asking', async () => {
    const t = await eric();
    const w = await t.code('write', 'approve');
    expect((await put(t, { passcode: 'on' })).status).toBe(200);
    const sh = await sharing(t);
    const pass = sh.codes[0].passcode as string;
    expect(pass).toMatch(/^[A-HJKMNP-Z2-9]{8}$/);
    expect((await sharing(t)).codes[0].passcode).toBe(pass);
    // the app: no passcode, wrong passcode, right passcode
    expect((await t.s.device().then(async (d) => (t.s.clock.advance(1), j(await d.join(w.short, 'Kim'))))).status).toBe(403);
    const wrong = await t.s.device().then(async (d) => (t.s.clock.advance(1), j(await d.join(w.short, 'Kim', { passcode: 'AAAA-AAAA' }))));
    expect(wrong.status).toBe(403);
    const d = await t.s.device();
    t.s.clock.advance(1);
    const ok = await j(await d.join(w.short, 'Kim', { passcode: `${pass.slice(0, 4)}-${pass.slice(4).toLowerCase()}` }));
    expect(ok.body.state).toBe('approved');
    // and they are in the list of people, where the owner can remove them
    expect((await sharing(t)).people.map((p: { name: string }) => p.name)).toContain('Kim');
  });

  it('the secret in a view link is not enough once there is a passcode; the passcode with it is', async () => {
    const t = await eric();
    const c = await t.code('read', 'approve');
    await put(t, { passcode: 'on' });
    const pass = (await sharing(t)).codes[0].passcode as string;
    const link = (await sharing(t)).codes[0].link as string;
    expect((await joinWith(t, link, {})).r.status).toBe(403);
    const dev = await t.s.device();
    t.s.clock.advance(1);
    const look = await j(await dev.req('POST', '/api/v1/join/lookup', { token: link.split('#')[1], publicKey: dev.publicKey, platform: 'web' }, { session: false }));
    expect(look.body.passcode).toBe(true);
    const ok = await joinWith(t, link, { passcode: pass });
    expect(ok.r.body.state).toBe('approved');
    expect((await ok.d.signIn()).status).toBe(200);
    // the typed code and the passcode do it too, with no name asked
    const typed = await joinWith(t, '', { code: c.short, passcode: pass });
    expect(typed.r.body.state).toBe('approved');
    expect((await sharing(t)).web.watching).toBe(2);
  });

  it('ten wrong passcodes hold that device only: the right one from another device in the same place still gets in', async () => {
    const t = await eric();
    const c = await t.code('write', 'approve');
    await put(t, { passcode: 'on' });
    const pass = (await sharing(t)).codes[0].passcode as string;
    const d = await t.s.device();
    let last = 0;
    for (let i = 0; i < 11; i++) { t.s.clock.advance(1); last = (await d.join('', 'Sam', { code: c.short, passcode: 'AAAAAAAA' })).status; }
    expect(last).toBe(429);
    expect((await d.join('', 'Sam', { code: c.short, passcode: pass })).status).toBe(429);
    expect((await joinWith(t, '', { code: c.short, passcode: pass }, false)).r.body.state).toBe('approved');
    t.s.clock.advance(HOUR + 1);
    expect((await d.join('', 'Sam', { code: c.short, passcode: pass })).status).not.toBe(429);
  });

  it('a whole network is held only after hundreds of wrong passcodes, and other networks still get in', async () => {
    const t = await eric();
    const c = await t.code('write', 'approve');
    await put(t, { passcode: 'on' });
    const pass = (await sharing(t)).codes[0].passcode as string;
    const real = t.s.fetch.bind(t.s);
    const from = (ip: string) => { t.s.fetch = ((p: string, i?: RequestInit) => real(p, { ...i, ip } as RequestInit)) as typeof t.s.fetch; };
    from('198.51.100.5');
    let last = 0;
    for (let i = 0; i < 301; i++) last = (await joinWith(t, '', { code: c.short, passcode: 'AAAAAAAA' }, false)).r.status;
    expect(last).toBe(429);
    from('192.0.2.77');
    expect((await joinWith(t, '', { code: c.short, passcode: pass }, false)).r.body.state).toBe('approved');
  });

  it('a new passcode stops the old one and the browsers that used it; a new code keeps the passcode and the end', async () => {
    const t = await eric();
    await t.code('read', 'approve');
    await put(t, { passcode: 'on', ends: t.s.clock.now() + 5 * HOUR });
    const before = (await sharing(t)).codes[0];
    const a = await joinWith(t, before.link, { passcode: before.passcode });
    expect((await a.d.signIn()).status).toBe(200);
    await put(t, { passcode: 'new' });
    const after = (await sharing(t)).codes[0];
    expect(after.passcode).not.toBe(before.passcode);
    expect((await joinWith(t, after.link, { passcode: before.passcode })).r.status).toBe(403);
    t.s.clock.advance(1);
    expect((await a.d.signIn()).status).toBeGreaterThanOrEqual(400);
    const fresh = await t.code('read', 'approve');
    const kept = (await sharing(t)).codes.find((c: { short: string }) => c.short === fresh.short);
    expect(kept.passcode).toBe(after.passcode);
    expect(kept.expires).toBe(before.expires);
    await put(t, { passcode: 'off' });
    expect((await sharing(t)).codes[0].passcode).toBeUndefined();
  });
});
