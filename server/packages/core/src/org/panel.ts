// Managing the server in a browser (docs/server/31-managing-in-a-browser.md). A browser that manages is its own kind
// of session: it never opens a notebook, a browser that reads notebooks can never become one, and it may use only
// what `PANEL_MAY` says. The list only narrows: every handler still checks who is asking.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { PROTOCOL_MAX } from '../version.js';
import type { OrgActor } from './actor.js';
import { isAdmin, type Call } from './gate.js';
import * as passkeys from './passkeys.js';
import type { Assertion } from '../auth/passkey.js';
import { makeCode } from './identity.js';
import { hasRoles, managesServer, ticksIn } from './permissions.js';
import { Q } from './queries.js';
import { defaultRole } from './roles.js';
import type { CodeRow, DeviceRow, JoinRow, PanelRow, PersonRow } from './rows.js';
import { panelAllowed } from './settings.js';

const MINUTE = 60_000;
/** How long a browser may go unused before it is signed out, and how long it lasts whatever happens. */
export const PANEL_IDLE_MS = 30 * MINUTE;
export const PANEL_MAX_MS = 12 * 60 * MINUTE;
/** How long the link of the app's Open button works. */
const OPEN_MS = MINUTE;
/** How many browsers one person may manage from at once; past it the one unused longest is signed out. */
const PANELS_EACH = 3;

/**
 * `everyday`: a signed-in browser may use it. `confirm`: only with the passkey again. `app`: never from a browser,
 * because it takes data out of the server, replaces everything on it, lets in another device as this person, or is
 * about a person's own notes.
 */
export type PanelMay = 'everyday' | 'confirm' | 'app';

/** Every route that takes a session. One that is missing is refused, and a test fails until it is added. */
export const PANEL_MAY: Readonly<Record<string, PanelMay>> = {
  // How people sign in
  'GET /api/v1/org/sign-in': 'everyday',
  'PUT /api/v1/org/sign-in': 'confirm',
  'DELETE /api/v1/org/sign-in': 'confirm',
  'GET /api/v1/org/sign-in/custom': 'everyday',
  'PUT /api/v1/org/sign-in/custom': 'confirm',
  'DELETE /api/v1/org/sign-in/custom': 'confirm',
  'GET /api/v1/org/sign-in/orgs': 'everyday',
  'PUT /api/v1/org/sign-in/orgs': 'confirm',
  // These finish on the device that started them.
  'POST /api/v1/org/sign-in/orgs/start': 'app',
  'POST /api/v1/org/sign-in/orgs/verify': 'app',
  'POST /api/v1/org/sign-in/orgs/add': 'app',
  // People
  'GET /api/v1/org/requests': 'everyday',
  'GET /api/v1/org/waiting': 'everyday',
  'POST /api/v1/org/requests/:id/approve': 'everyday',
  'POST /api/v1/org/requests/:id/decline': 'everyday',
  'GET /api/v1/org/codes': 'everyday',
  'POST /api/v1/org/codes': 'everyday',
  'POST /api/v1/org/codes/:id/pause': 'everyday',
  'POST /api/v1/org/codes/:id/resume': 'everyday',
  'POST /api/v1/org/codes/:id/replace': 'everyday',
  'GET /api/v1/org/people': 'everyday',
  'GET /api/v1/org/people/:id': 'everyday',
  'PATCH /api/v1/org/people/:id': 'confirm',
  'POST /api/v1/org/people/:id/suspend': 'everyday',
  'POST /api/v1/org/people/:id/resume': 'everyday',
  'DELETE /api/v1/org/people/:id/devices/:device': 'everyday',
  'POST /api/v1/org/people/:id/sign-in-code': 'confirm',
  'POST /api/v1/org/people/:id/trust': 'confirm',
  // Roles say what people may do, so changing one is always a big change.
  'GET /api/v1/org/roles': 'everyday',
  'POST /api/v1/org/roles': 'confirm',
  'PUT /api/v1/org/roles/default': 'confirm',
  'PATCH /api/v1/org/roles/:id': 'confirm',
  'DELETE /api/v1/org/roles/:id': 'confirm',
  'PUT /api/v1/org/people/:id/roles': 'confirm',
  'GET /api/v1/org/sign-in/rules': 'everyday',
  'PUT /api/v1/org/sign-in/rules': 'confirm',
  'GET /api/v1/org/proposals': 'everyday',
  'POST /api/v1/org/proposals/:id/agree': 'confirm',
  'POST /api/v1/org/proposals/:id/decline': 'everyday',
  'GET /api/v1/org/approvals': 'everyday',
  'POST /api/v1/org/approvals/:id/approve': 'confirm',
  'POST /api/v1/org/approvals/:id/decline': 'everyday',
  'POST /api/v1/org/sessions/end-all': 'confirm',
  'GET /api/v1/org/limits': 'everyday',
  'POST /api/v1/org/limits/clear': 'everyday',
  // The server
  'GET /api/v1/org/settings': 'everyday',
  'PATCH /api/v1/org/settings': 'confirm',
  'GET /api/v1/org/audit': 'everyday',
  'GET /api/v1/org/audit/chain': 'everyday',
  'GET /api/v1/org/updates': 'everyday',
  'POST /api/v1/org/updates/check': 'everyday',
  'POST /api/v1/org/updates/install': 'confirm',
  'PATCH /api/v1/org/updates': 'confirm',
  'GET /api/v1/org/mail': 'everyday',
  'PUT /api/v1/org/mail': 'confirm',
  'DELETE /api/v1/org/mail': 'confirm',
  'GET /api/v1/org/backups': 'everyday',
  'POST /api/v1/org/backups/now': 'everyday',
  'POST /api/v1/org/backups/restore': 'app',
  'POST /api/v1/org/backups/key': 'app',
  'GET /api/v1/org/offsite': 'app',
  'PUT /api/v1/org/offsite': 'app',
  'DELETE /api/v1/org/offsite': 'app',
  'POST /api/v1/org/offsite/sign-in': 'app',
  'GET /api/v1/org/offsite/sign-in': 'app',
  'POST /api/v1/org/offsite/now': 'app',
  'GET /api/v1/org/rollback': 'app',
  'POST /api/v1/org/rollback': 'app',
  'POST /api/v1/org/archive': 'app',
  'GET /api/v1/org/panels': 'everyday',
  // Notebooks: arranging them is everyday work, letting someone read one is not.
  'POST /api/v1/notebooks': 'app',
  'PATCH /api/v1/notebooks/:id': 'everyday',
  'DELETE /api/v1/notebooks/:id': 'confirm',
  'GET /api/v1/notebooks/:id/grants': 'everyday',
  'PUT /api/v1/notebooks/:id/grants': 'confirm',
  // It holds the links and passcodes that open the notebook.
  'GET /api/v1/notebooks/:id/sharing': 'confirm',
  'POST /api/v1/notebooks/:id/codes': 'confirm',
  'GET /api/v1/notebooks/:id/people/find': 'everyday',
  'POST /api/v1/notebooks/:id/people': 'confirm',
  'PATCH /api/v1/notebooks/:id/people/:person': 'confirm',
  'DELETE /api/v1/notebooks/:id/people/:person': 'everyday',
  'POST /api/v1/notebooks/:id/stop-sharing': 'everyday',
  'PUT /api/v1/notebooks/:id/link': 'confirm',
  'PUT /api/v1/notebooks/:id/web': 'confirm',
  'PUT /api/v1/notebooks/:id/discover': 'confirm',
  'POST /api/v1/notebooks/:id/join': 'app',
  'GET /api/v1/discover': 'everyday',
  'GET /api/v1/collections': 'everyday',
  'POST /api/v1/collections': 'everyday',
  'PATCH /api/v1/collections/:id': 'everyday',
  'DELETE /api/v1/collections/:id': 'everyday',
  'PUT /api/v1/notebooks/:id/collection': 'everyday',
  // Agreeing that a role opens a person's own notebook is its owner's to do, in the app.
  'PUT /api/v1/notebooks/:id/collection/agree': 'app',
  'PUT /api/v1/spaces/:id/collection': 'everyday',
  // Teams
  'GET /api/v1/spaces': 'everyday',
  'POST /api/v1/spaces': 'everyday',
  'GET /api/v1/spaces/:id': 'everyday',
  'PATCH /api/v1/spaces/:id': 'everyday',
  'DELETE /api/v1/spaces/:id': 'confirm',
  'POST /api/v1/spaces/:id/archive': 'confirm',
  'POST /api/v1/spaces/:id/restore': 'everyday',
  'POST /api/v1/spaces/:id/handover': 'confirm',
  'GET /api/v1/spaces/:id/members': 'everyday',
  'POST /api/v1/spaces/:id/members': 'everyday',
  'PATCH /api/v1/spaces/:id/members/:person': 'everyday',
  'DELETE /api/v1/spaces/:id/members/:person': 'everyday',
  // Layouts and class features work with what is inside notebooks.
  'GET /api/v1/layouts': 'app',
  'POST /api/v1/layouts': 'app',
  'DELETE /api/v1/layouts/:id': 'app',
  'POST /api/v1/notebooks/:id/held': 'app',
  'GET /api/v1/spaces/:id/held': 'app',
  'PUT /api/v1/notebooks/:id/held/match': 'app',
  'DELETE /api/v1/notebooks/:id/held/match': 'app',
  'PUT /api/v1/notebooks/:id/held/collected': 'app',
  'GET /api/v1/spaces/:id/handouts': 'app',
  'POST /api/v1/spaces/:id/handouts': 'app',
  'POST /api/v1/handouts/:id/update': 'app',
  'DELETE /api/v1/handouts/:id': 'app',
  'POST /api/v1/spaces/:id/feedback/:person': 'app',
  'PUT /api/v1/handouts/:id/copy': 'app',
  'PUT /api/v1/handouts/:id/people/:person': 'app',
  // This person. Adding a device or a way to sign in would outlast the browser, so those are in the app.
  'PATCH /api/v1/me': 'everyday',
  'GET /api/v1/me/devices': 'everyday',
  'POST /api/v1/me/devices': 'app',
  'DELETE /api/v1/me/devices/:device': 'everyday',
  'POST /api/v1/me/panel': 'app',
  'DELETE /api/v1/me/panel': 'everyday',
  // Saving a passkey needs one already saved, or a code from the app that signed this browser in just now (`check`).
  'POST /api/v1/me/passkeys/start': 'everyday',
  'POST /api/v1/me/passkeys': 'confirm',
  'DELETE /api/v1/org/people/:id/passkeys/:key': 'confirm',
  'POST /api/v1/me/sign-in/link': 'app',
  'DELETE /api/v1/me/sign-in/:provider': 'app',
  'POST /api/v1/me/grants': 'app',
  'POST /api/v1/me/pairings': 'app',
  'GET /api/v1/me/pairings/:id': 'app',
  'POST /api/v1/me/pairings/:id': 'app',
  'DELETE /api/v1/me/pairings/:id': 'app',
  'GET /api/v1/me/mail': 'app',
  'POST /api/v1/me/mail': 'app',
  'DELETE /api/v1/me/mail/:id': 'app',
};

/** What a request is about: the ids in its path, and its body. */
interface Asked {
  ids: Record<string, string | undefined>;
  call: Call;
}
type When = (a: OrgActor, r: Asked) => boolean;

/**
 * Everyday work that reaches further for some people or things. The question for each: could whoever this lets in
 * read other people's notebooks or run the server, or does it sign a real device out? Anything not known to be
 * everyday asks for the passkey.
 */
const codeScope = (a: OrgActor, id: string | undefined) => a.env.sql.one<CodeRow>(Q.codeGet, id ?? '')?.scope;
const notATeamCode: When = (a, { ids }) => codeScope(a, ids.id) !== 'space';
const rolesOpen: When = (a) => a.env.sql.one(Q.roleOpensAny) !== undefined;
/** Whether the role new people get is more than an ordinary member's. */
function newPeopleGetMore(a: OrgActor): boolean {
  if (!hasRoles(a)) return false;
  const role = a.env.sql.one<{ id: string; can: string | null }>(Q.roleGet, 'member');
  return defaultRole(a) !== 'member' || (!!role && role.can !== null && ticksIn(a, role).size > 0) || a.env.sql.one(Q.roleOpens, 'member') !== undefined;
}
const opensJoining: When = (a, { call }) => (call.json<{ joinMode?: unknown }>().joinMode ?? 'approve') !== 'approve' && newPeopleGetMore(a);
const realDevice: When = (a, { ids }) => a.env.sql.one<DeviceRow>(Q.deviceGet, ids.device ?? '')?.platform !== 'web';

const CONFIRM_WHEN: Readonly<Record<string, When>> = {
  // Staff may be made leads, and a lead reads the whole class.
  'POST /api/v1/org/codes': (_a, { call }) => call.json<{ scope?: unknown }>().scope !== 'space',
  'POST /api/v1/org/codes/:id/resume': notATeamCode,
  'POST /api/v1/org/codes/:id/replace': notATeamCode,
  'POST /api/v1/org/requests/:id/approve': (a, { ids }) => codeScope(a, a.env.sql.one<JoinRow>(Q.joinGet, ids.id ?? '')?.code_id) !== 'space' || newPeopleGetMore(a),
  'POST /api/v1/spaces': opensJoining,
  'PATCH /api/v1/spaces/:id': opensJoining,
  'POST /api/v1/spaces/:id/members': (_a, { call }) => call.json<{ spaceRole?: unknown }>().spaceRole !== 'member',
  'PATCH /api/v1/spaces/:id/members/:person': (_a, { call }) => (call.json<{ spaceRole?: unknown }>().spaceRole ?? 'member') !== 'member',
  // Where roles open collections, moving something into one shows it to everyone with that role.
  'PATCH /api/v1/collections/:id': rolesOpen,
  'PUT /api/v1/notebooks/:id/collection': rolesOpen,
  'PUT /api/v1/spaces/:id/collection': rolesOpen,
  'DELETE /api/v1/me/devices/:device': realDevice,
  'DELETE /api/v1/org/people/:id/devices/:device': realDevice,
};

/** The ids in a path, by their names in its route. */
function idsIn(route: string, path: string): Asked['ids'] {
  const parts = path.split('/');
  return Object.fromEntries(route.slice(route.indexOf('/')).split('/').flatMap((t, i) => (t.startsWith(':') ? [[t.slice(1), parts[i]]] : [])));
}

/** The browser session of this device, when it is one that manages the server (ended or not). */
export const of = (a: OrgActor, device: string): PanelRow | undefined => a.env.sql.one<PanelRow>(Q.panelGet, device);

/** Marks a browser that manages the server in a list of devices. */
export const mark = (a: OrgActor, d: DeviceRow): { panel?: true } => (d.platform === 'web' && of(a, d.id) ? { panel: true } : {});

/** Its time is up or its person signed it out. What they asked another admin for still stands (`endedByItself`). */
function end(a: OrgActor, p: PanelRow): void {
  a.env.sql.run(Q.panelEnd, a.env.clock.now(), p.device_id);
  cut(a, p);
}

/** Someone or something else put it out. */
function cut(a: OrgActor, p: PanelRow): void {
  const now = a.env.clock.now();
  a.env.sql.run(Q.deviceRevoke, now, p.person_id, now, p.device_id);
}

/** Whether this device was a browser that ran out or was signed out by its person, not one that was removed. */
export const endedByItself = (a: OrgActor, device: string): boolean => (of(a, device)?.ended_at ?? null) !== null;

const over = (a: OrgActor, p: PanelRow): boolean => {
  const now = a.env.clock.now();
  return p.ended_at !== null || now >= p.expires_at || now - p.seen_at >= PANEL_IDLE_MS;
};

/** Refuses a browser whose time is up, whose person no longer manages the server, or when this is turned off. */
export function requireLive(a: OrgActor, p: PanelRow, person: PersonRow): void {
  if (!panelAllowed(a)) fail('forbidden', 'managing in a browser is off', { reason: 'panel_off' });
  if (over(a, p) || !managesServer(a, person)) {
    (over(a, p) ? end : cut)(a, p);
    fail('device_revoked', 'signed out', { reason: 'panel_ended' });
  }
}

/** Whether a code from the app signed this browser in just now, which may save one passkey. */
export const maySaveFirst = (a: OrgActor, p: PanelRow): boolean => p.by === 'code' && a.env.clock.now() - p.created_at < passkeys.FRESH_MS;

/** The gate for a request from a browser that manages the server; `route` is the route it matched. True when the passkey must still agree. */
export function check(a: OrgActor, p: PanelRow, person: PersonRow, route: string, call: Call): boolean {
  requireLive(a, p, person);
  const may = Object.hasOwn(PANEL_MAY, route) ? PANEL_MAY[route] : 'app';
  if (may === 'app') fail('forbidden', 'only in the app', { reason: 'app_only' });
  const now = a.env.clock.now();
  // Once a minute is close enough, and saves a write for every request.
  if (now - p.seen_at >= MINUTE) a.env.sql.run(Q.panelSeen, now, p.device_id);
  const fresh = route === 'POST /api/v1/me/passkeys' && maySaveFirst(a, p);
  return (may === 'confirm' && !fresh) || CONFIRM_WHEN[route]?.(a, { ids: idsIn(route, call.url.pathname), call }) === true;
}

/** `POST /me/panel`: the app's Open button. A link that signs one browser in as this person, once, within a minute. */
export async function openLink(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  if (!managesServer(a, w.person)) fail('forbidden', 'nothing to manage here');
  if (!panelAllowed(a)) fail('forbidden', 'managing in a browser is off', { reason: 'panel_off' });
  const m = await makeCode(a, call.origin, { scope: 'device', personId: w.person.id, ttl: OPEN_MS, by: w.person.id });
  a.env.sql.run(Q.codeForPanel, m.row.id);
  // After the #, which a browser never sends: the secret is in nobody's logs.
  return json({ link: `${call.origin}/manage#${m.link.slice(m.link.lastIndexOf('/') + 1)}`, expires: m.row.expires_at }, 201);
}

interface Browser {
  device: string;
  platform: string;
  appVersion: string;
  label?: string;
}

/** `POST /join` with `panel`: signs a browser in with the link above, an Add a device code or the server's own sign-in. */
export function signIn(a: OrgActor, b: Browser, code: CodeRow, publicKey: Uint8Array): Response {
  const person = code.scope === 'device' && code.person_id ? a.env.sql.one<PersonRow>(Q.personGet, code.person_id) : undefined;
  // An organisation's own sign-in lets a browser in, but its word is not enough to save a passkey.
  return enter(a, b, person, publicKey, code.created_by === 'sso' ? null : 'code', () => a.env.sql.run(Q.codeSetState, 'used', code.id));
}

/** The same with a passkey saved before. */
export async function signInWithPasskey(a: OrgActor, call: Call, b: Browser & { passkey: Assertion }, publicKey: Uint8Array): Promise<Response> {
  if (!panelAllowed(a)) fail('forbidden', 'managing in a browser is off', { reason: 'panel_off' });
  const { person, key } = await passkeys.whoSignsIn(a, call, b.device, b.passkey);
  return enter(a, b, person, publicKey, key, () => {});
}

function enter(a: OrgActor, b: Browser, person: PersonRow | undefined, publicKey: Uint8Array, by: string | null, used: () => void): Response {
  const sql = a.env.sql;
  const now = a.env.clock.now();
  if (b.platform !== 'web') fail('bad_request', 'only a browser', { field: 'platform' });
  if (!panelAllowed(a)) fail('forbidden', 'managing in a browser is off', { reason: 'panel_off' });
  if (!person || person.status !== 'active' || !managesServer(a, person)) fail('forbidden', 'this cannot manage the server', { reason: 'not_admin' });
  // Every sign-in is a new device with a new key, so what one browser was can never turn into another.
  if (sql.one(Q.deviceGet, b.device)) fail('forbidden', 'device already known', { reason: 'device_known' });
  sql.tx(() => {
    const open = sql.all<PanelRow>(Q.panelsOpen).filter((p) => p.person_id === person!.id);
    open.filter((p) => over(a, p)).forEach((p) => end(a, p));
    const live = open.filter((p) => !over(a, p)).sort((x, y) => x.seen_at - y.seen_at);
    live.slice(0, Math.max(0, live.length - PANELS_EACH + 1)).forEach((p) => end(a, p));
    sql.run(Q.deviceInsert, b.device, person!.id, publicKey, null, b.label?.trim() || 'Browser', 'web', b.appVersion, PROTOCOL_MAX, now, now, now);
    sql.run(Q.panelInsert, b.device, person!.id, now, now, now + PANEL_MAX_MS, by);
    used();
    a.audit(person!, b.device, 'panel.sign-in', `person:${person!.id}`, { device: b.device, ...(by !== null && by !== 'code' ? { passkey: true } : {}) });
  });
  return json({ request: crypto.randomUUID(), state: 'approved', as: person!.name });
}

/** `DELETE /me/panel`: this browser signs out. */
export function signOut(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const p = of(a, w.device.id);
  if (!p) return fail('not_found', 'not a browser that manages the server');
  a.env.sql.tx(() => end(a, p));
  a.audit(w.person, w.device.id, 'panel.sign-out', `person:${w.person.id}`);
  return json({ ended: true });
}

/** `GET /org/panels`: the browsers signed in to manage this server. Removing one is `DELETE /org/people/:id/devices/:device`. */
export function list(a: OrgActor, call: Call): Response {
  const w = call.who!;
  if (!managesServer(a, w.person)) fail('forbidden', 'nothing to manage here');
  const open = a.env.sql.all<PanelRow & { label: string; name: string }>(Q.panelsOpen)
    .filter((p) => !over(a, p) && (isAdmin(w) || p.person_id === w.person.id));
  return json({
    // Whether this host carries the pages at all, and whether an admin turned it on.
    can: a.env.viewer === true,
    allowed: panelAllowed(a),
    passkeys: passkeys.listed(a, w),
    items: open.map((p) => ({ device: p.device_id, person: p.person_id, name: p.name, label: p.label, created: p.created_at, lastSeen: p.seen_at, expires: p.expires_at, this: p.device_id === w.device.id })),
  });
}

/** Signs out every browser that manages the server, or one person's, but never the one that asks (`except`). */
export function endAll(a: OrgActor, person?: string, except?: string): void {
  for (const p of a.env.sql.all<PanelRow>(Q.panelsOpen)) if ((!person || p.person_id === person) && p.device_id !== except) cut(a, p);
}

/** Signs out the browsers a passkey signed in, but never the one that asks. */
export function endSignedInBy(a: OrgActor, key: string, except: string): void {
  for (const p of a.env.sql.all<PanelRow>(Q.panelsOpen)) if (p.by === key && p.device_id !== except) cut(a, p);
}

/** Daily: signs out the ones whose time is up. */
export function prune(a: OrgActor): void {
  for (const p of a.env.sql.all<PanelRow>(Q.panelsOpen)) if (over(a, p)) end(a, p);
}
