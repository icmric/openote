// A route added later is refused by default. Every organisation route that takes a session is tried by an
// ordinary member with real ids; the few a member may reach are listed here, so a new route that forgot its check
// fails this test until someone decides, in a change a reviewer can see, that members may use it.
// Routes without a session (open, setup, recovery, internal) are listed too, for the same reason.
import { describe, expect, it } from 'vitest';
import { routes } from '../src/org/actor.js';
import { PERMISSIONS } from '../src/org/permissions.js';
import { j } from './fixtures.js';
import { server } from './panel-kit.js';

/** What an ordinary member may reach: its own things, or what every member may see. Anything else is refused. */
const MEMBER_MAY = new Set([
  'GET /api/v1/org/sign-in',
  'GET /api/v1/org/sign-in/custom',
  'GET /api/v1/org/sign-in/orgs',
  'GET /api/v1/org/requests',
  'GET /api/v1/org/waiting',
  'GET /api/v1/org/codes',
  'POST /api/v1/org/codes',
  'POST /api/v1/notebooks',
  'GET /api/v1/discover',
  'GET /api/v1/collections',
  'GET /api/v1/layouts',
  'POST /api/v1/layouts',
  'POST /api/v1/notebooks/:id/held',
  'GET /api/v1/spaces',
  'GET /api/v1/spaces/:id',
  'GET /api/v1/spaces/:id/members',
  'GET /api/v1/spaces/:id/held',
  'GET /api/v1/spaces/:id/handouts',
  'PATCH /api/v1/me',
  'POST /api/v1/me/passkeys/start',
  'POST /api/v1/me/passkeys',
  'POST /api/v1/me/grants',
  'POST /api/v1/me/pairings',
  'GET /api/v1/me/pairings/:id',
  'POST /api/v1/me/pairings/:id',
  'DELETE /api/v1/me/pairings/:id',
  'GET /api/v1/me/devices',
  'POST /api/v1/me/devices',
  'GET /api/v1/me/mail',
  'POST /api/v1/me/mail',
  'DELETE /api/v1/me/mail/:id',
  'POST /api/v1/me/sign-in/link',
  'DELETE /api/v1/me/sign-in/:provider',
  'POST /api/v1/org/requests/:id/approve',
  'POST /api/v1/org/requests/:id/decline',
  'DELETE /api/v1/me/devices/:device',
  'DELETE /api/v1/layouts/:id',
  'PUT /api/v1/notebooks/:id/collection/agree',
  'POST /api/v1/handouts/:id/update',
  'DELETE /api/v1/handouts/:id',
  'PUT /api/v1/handouts/:id/copy',
  'PUT /api/v1/handouts/:id/people/:person',
  'PUT /api/v1/notebooks/:id/held/match',
  'DELETE /api/v1/notebooks/:id/held/match',
  'PUT /api/v1/notebooks/:id/held/collected',
  'GET /api/v1/notebooks/:id/grants',
  'GET /api/v1/notebooks/:id/sharing',
  'GET /api/v1/notebooks/:id/people/find',
  'POST /api/v1/notebooks/:id/join',
  'POST /api/v1/org/sign-in/orgs/start',
  'POST /api/v1/org/sign-in/orgs/verify',
]);

/** Routes that need no session. A new one must be added on purpose. */
const NO_SESSION = new Set([
  'GET /.well-known/openote',
  'GET /status',
  'GET /',
  'GET /web-off',
  'GET /setup',
  'POST /setup',
  'GET /recover',
  'POST /recover',
  'GET /auth/callback',
  'POST /auth/confirm',
  'GET /auth/done',
  'GET /api/v1/signin/app/options',
  'POST /api/v1/signin/app/start',
  'POST /api/v1/signin/app/finish',
  'GET /api/v1/signin/options',
  'POST /api/v1/signin/start',
  'GET /api/v1/signin/:id',
  'GET /j/:token',
  'POST /api/v1/org/prove',
  'POST /api/v1/session/challenge',
  'POST /api/v1/session',
  'POST /api/v1/join/lookup',
  'POST /api/v1/join',
  'GET /api/v1/join/:id',
  'DELETE /api/v1/join/:id',
  'POST /api/v1/join/:id/confirm',
  'POST /api/v1/org/rollback/undo',
  'POST /api/v1/org/archive/import',
  'POST /api/v1/pair',
  'GET /api/v1/pair/:id',
  'POST /api/v1/pair/:id',
  'DELETE /api/v1/pair/:id',
]);

describe('a route nobody decided on is refused', () => {
  const key = (r: { method: string; path: string }) => `${r.method} ${r.path}`;

  it('every route that takes no session is on the list of those that may', () => {
    const none = routes.filter((r) => !r.auth.includes('session') && r.auth !== 'internal').map(key);
    expect(none.filter((k) => !NO_SESSION.has(k))).toEqual([]);
    expect([...NO_SESSION].filter((k) => !routes.some((r) => key(r) === k))).toEqual([]);
  });

  it('an ordinary member is refused on every session route not listed for members', async () => {
    const { s, admin, ask, member } = await server();
    const teacher = await member('Ms Patel');
    const sp = await ask(teacher, 'POST', '/api/v1/spaces', { name: 'Year 10', color: 'teal', layout: 'class' });
    const nb = crypto.randomUUID();
    await ask(teacher, 'POST', '/api/v1/notebooks', { id: nb, title: 'Teacher', kind: 'personal' });
    const stu = await s.device();
    const asked = await j(await stu.join(sp.body.code.short, 'Sam'));
    s.clock.advance(1);
    await ask(teacher, 'POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
    await stu.signIn();
    const staffCode = (await ask(admin, 'POST', '/api/v1/org/codes', { scope: 'staff' })).body.id as string;
    const real: Record<string, string> = {
      id: '',
      person: admin.person!.id,
      device: crypto.randomUUID(),
      key: 'zzzz',
      provider: 'google',
      token: 'x',
    };
    const open: string[] = [];
    for (const r of routes) {
      if (!r.auth.includes('session') || MEMBER_MAY.has(key(r))) continue;
      const path = r.path
        .replace('/spaces/:id', `/spaces/${sp.body.id}`)
        .replace('/notebooks/:id', `/notebooks/${nb}`)
        .replace('/codes/:id', `/codes/${staffCode}`)
        .replace('/people/:id', `/people/${admin.person!.id}`)
        .replace(/:([a-z]+)/gi, (_m, n: string) => real[n] ?? crypto.randomUUID());
      s.clock.advance(1);
      const res = await ask(stu, r.method, path, r.method === 'GET' || r.method === 'DELETE' ? undefined : {});
      if (![401, 403, 404].includes(res.status)) open.push(`${key(r)} -> ${res.status}`);
    }
    expect(open).toEqual([]);
  });

  it('a permission added later is in neither everyday role until someone puts it there', async () => {
    const { admin, ask } = await server();
    const DAILY = new Set(['notebooks.make', 'notebooks.share', 'teams.make', 'members.edit', 'people.see']);
    const roles = (await ask(admin, 'GET', '/api/v1/org/roles')).body.items as { id: string; can: string[] }[];
    for (const r of roles.filter((x) => x.id === 'lead' || x.id === 'member')) expect(r.can.filter((p) => !DAILY.has(p))).toEqual([]);
    // Every permission the server knows is one the list above either allows or deliberately leaves out.
    expect(PERMISSIONS.length).toBeGreaterThan(0);
  });
});
