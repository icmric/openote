// A newly added admin asks before the big actions (docs/server/23-new-admin-probation.md). They are never
// blocked: the button works, the server keeps what was asked as a request, and an established admin
// presses Approve. Then the very same request runs, as the one who asked. Removing a new admin, on the other
// hand, is one established admin, at once (the safe direction).
import { ApiError, fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { fromUtf8 } from '../auth/bytes.js';
import type { Route } from '../http/router.js';
import type { OrgActor } from './actor.js';
import { requireAdmin, type Call, type Who } from './gate.js';
import { endedByItself } from './panel.js';
import { Q } from './queries.js';
import type { DeviceRow, PersonRow } from './rows.js';

type R = Route<OrgActor, Call>;

/** How long an admin counts as new, and how long a request waits. */
export const NEW_ADMIN_MS = 7 * 86_400_000;
const REQUEST_MS = 3 * 86_400_000;
const MAX_OPEN = 20;

interface RequestRow {
  [k: string]: string | number | Uint8Array | null;
  id: string;
  by_person: string;
  by_device: string;
  route: string;
  method: string;
  path: string;
  query: string;
  body: Uint8Array | null;
  label: string;
  target: string;
  created_at: number;
  state: 'open' | 'done' | 'failed' | 'declined' | 'withdrawn' | 'expired';
  decided_by: string | null;
  decided_at: number | null;
  result: number | null;
}

/** Whether this admin is new: made an admin in the last 7 days and not yet trusted. */
export const isNew = (a: OrgActor, p: PersonRow): boolean => p.role === 'admin' && p.admin_since !== null && p.trusted !== 1 && a.env.clock.now() - p.admin_since < NEW_ADMIN_MS;

/** When this admin stops asking, or null if they are not new. */
export const newUntil = (p: PersonRow, at: number): number | null => (p.role === 'admin' && p.admin_since !== null && p.trusted !== 1 && at - p.admin_since < NEW_ADMIN_MS ? p.admin_since + NEW_ADMIN_MS : null);

/** The admins who can approve: not new. When every admin is new, the oldest counts as established. */
export function established(a: OrgActor): PersonRow[] {
  const all = a.env.sql.all<PersonRow>(Q.adminsActive);
  const old = all.filter((p) => !isNew(a, p));
  if (old.length > 0) return old;
  const oldest = [...all].sort((x, y) => (x.admin_since ?? 0) - (y.admin_since ?? 0) || x.created_at - y.created_at)[0];
  return oldest ? [oldest] : [];
}

/** Whether an established admin has said yes to this very thing in the last day, for one that has to be begun again. */
export const wasApproved = (a: OrgActor, w: Who, route: string): boolean => !!a.env.sql.one(Q.requestApproved, w.person.id, route, a.env.clock.now() - 86_400_000);

/** Whether what this person asks for must wait for another admin's approval. */
export const mustAsk = (a: OrgActor, w: Who): boolean => isNew(a, w.person) && established(a).some((p) => p.id !== w.person.id);

const registry = new Map<string, R['handle']>();
const keyOf = (r: { method: string; path: string }) => `${r.method} ${r.path}`;

/**
 * Marks a route as one of the big actions. Its handler is unchanged: it runs when the request is approved.
 * `label` is a code (`notebook.delete`, `limits`, ...) that the app turns into words in the reader's language.
 */
export function gated(route: R, label: string, opts: { when?: (a: OrgActor, call: Call, params: Record<string, string>) => boolean; target?: (a: OrgActor, call: Call, params: Record<string, string>) => string } = {}): R {
  registry.set(keyOf(route), route.handle);
  return {
    ...route,
    handle: (a, req, params, call) => {
      if (call.approved || !call.who || !mustAsk(a, call.who) || (opts.when && !opts.when(a, call, params))) return route.handle(a, req, params, call);
      return ask(a, call, route, label, opts.target?.(a, call, params) ?? '');
    },
  };
}

/** Asking for the same thing twice is one request; the same route with something else in it is another. */
const sameBytes = (x: Uint8Array | null, y: Uint8Array): boolean => (x?.length ?? 0) === y.length && y.every((v, i) => x![i] === v);

function ask(a: OrgActor, call: Call, route: R, label: string, target: string): Response {
  const w = call.who!;
  const sql = a.env.sql;
  const now = a.env.clock.now();
  const same = sql.all<RequestRow>(Q.requestOpen, now - REQUEST_MS).filter((r) => r.by_person === w.person.id);
  const dup = same.find((r) => r.route === keyOf(route) && r.path === call.url.pathname && r.query === call.url.search && sameBytes(r.body, call.body));
  if (dup) return json({ request: dup.id, state: 'open' }, 202);
  if (same.length >= MAX_OPEN) fail('rate_limited', 'too many requests waiting', { retryAfter: 3600 });
  const id = crypto.randomUUID();
  sql.run(Q.requestInsert, id, w.person.id, w.device.id, keyOf(route), route.method, call.url.pathname, call.url.search, call.body.length ? call.body : null, label, target, now);
  a.audit(w.person, w.device.id, 'admin.request', `request:${id}`, { what: label, target });
  return json({ request: id, state: 'open' }, 202);
}

const out = (a: OrgActor, r: RequestRow, me: string) => ({
  id: r.id,
  by: a.env.sql.one<PersonRow>(Q.personGet, r.by_person)?.name ?? '',
  person: r.by_person,
  label: r.label,
  target: r.target,
  created: r.created_at,
  mine: r.by_person === me,
  state: r.state,
});

/** `GET /api/v1/org/approvals` (admins): what is waiting, for every admin to see. */
export function list(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  const rows = a.env.sql.all<RequestRow>(Q.requestOpen, a.env.clock.now() - REQUEST_MS);
  return json({ items: rows.map((r) => out(a, r, w.person.id)), canApprove: established(a).some((p) => p.id === w.person.id), next: null });
}

function open(a: OrgActor, id: string): RequestRow {
  const r = a.env.sql.one<RequestRow>(Q.requestGet, id);
  if (!r || r.state !== 'open') fail('not_found');
  if (r!.created_at <= a.env.clock.now() - REQUEST_MS) {
    a.env.sql.run(Q.requestSet, 'expired', null, a.env.clock.now(), null, r!.id);
    fail('not_found');
  }
  return r!;
}

/** `POST /api/v1/org/approvals/:id/approve` `{trust?: true}`: an established admin says yes, and the request runs as it was asked. */
export async function approve(a: OrgActor, call: Call, id: string, req: Request): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const r = open(a, id);
  if (r.by_person === w.person.id) fail('forbidden', 'another admin must approve');
  // A request that waits on outside work (an update, an export, a restore) is claimed first, so a second admin's approval at the same moment cannot run it again.
  const running = runningOf(a);
  if (running.has(r.id)) fail('busy', 'this request is already being approved', { retryAfter: 5 });
  running.add(r.id);
  try {
    return await decide(a, call, r, req);
  } finally {
    running.delete(r.id);
  }
}

const inFlight = new WeakMap<OrgActor, Set<string>>();
const runningOf = (a: OrgActor): Set<string> => {
  let s = inFlight.get(a);
  if (!s) inFlight.set(a, (s = new Set()));
  return s;
};

async function decide(a: OrgActor, call: Call, r: RequestRow, req: Request): Promise<Response> {
  const w = call.who!;
  if (!established(a).some((p) => p.id === w.person.id)) fail('forbidden', 'only an established admin can approve');
  const asker = a.env.sql.one<PersonRow>(Q.personGet, r.by_person);
  const device = a.env.sql.one<DeviceRow>(Q.deviceGet, r.by_device);
  const handle = registry.get(r.route);
  const now = a.env.clock.now();
  const trust = (call.body.length ? call.json<{ trust?: unknown }>().trust : undefined) === true;
  if (!asker || asker.status !== 'active' || asker.role !== 'admin' || !device || (device.revoked_at !== null && !endedByItself(a, device.id)) || !handle) {
    a.env.sql.run(Q.requestSet, 'failed', w.person.id, now, 0, r.id);
    a.audit(w.person, w.device.id, 'admin.request.void', `request:${r.id}`, { what: r.label });
    fail('not_found', 'the person who asked can no longer do this');
  }
  const body = r.body ?? new Uint8Array(0);
  let status = 200;
  let replay: Response | null = null;
  try {
    let parsed: unknown;
    const asked: Call = {
      url: new URL(call.origin + r.path + r.query),
      origin: call.origin,
      ip: call.ip,
      body,
      json<T>() {
        if (parsed === undefined) {
          parsed = JSON.parse(fromUtf8(body));
          if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) throw new ApiError('bad_request', 'not an object');
        }
        return parsed as T;
      },
      who: { person: asker!, device: device!, token: call.who!.token },
      signer: { device: device!.id, publicKey: device!.public_key },
      approved: r.id,
    };
    const params = paramsOf(r.route, r.path);
    replay = await handle!(a, new Request(asked.url, { method: r.method, ...(body.length ? { body: body as Uint8Array<ArrayBuffer> } : {}) }), params, asked);
    status = replay.status;
  } catch (e) {
    status = e instanceof ApiError ? e.status : 500;
  }
  void req;
  const ok = status >= 200 && status < 300;
  a.env.sql.run(Q.requestSet, ok ? 'done' : 'failed', w.person.id, now, status, r.id);
  a.audit(w.person, w.device.id, ok ? 'admin.request.approved' : 'admin.request.failed', `request:${r.id}`, { what: r.label, by: r.by_person, status });
  if (trust && asker) {
    a.env.sql.run(Q.personTrust, now, asker.id);
    a.audit(w.person, w.device.id, 'admin.trust', `person:${asker.id}`, { via: r.id });
  }
  return json({ id: r.id, state: ok ? 'done' : 'failed', status });
}

/** `POST /api/v1/org/approvals/:id/decline`: any admin says no, and the one who asked takes it back. */
export function decline(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireAdmin(w);
  const r = open(a, id);
  const mine = r.by_person === w.person.id;
  a.env.sql.run(Q.requestSet, mine ? 'withdrawn' : 'declined', w.person.id, a.env.clock.now(), null, r.id);
  a.audit(w.person, w.device.id, mine ? 'admin.request.withdraw' : 'admin.request.decline', `request:${r.id}`, { what: r.label });
  return json({ id: r.id, state: mine ? 'withdrawn' : 'declined' });
}

/** `POST /api/v1/org/people/:id/trust` (an established admin): the admin no longer needs to ask. */
export function trust(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireAdmin(w);
  if (!established(a).some((p) => p.id === w.person.id)) fail('forbidden', 'only an established admin can trust another');
  const p = a.env.sql.one<PersonRow>(Q.personGet, id);
  if (!p || p.role !== 'admin' || p.status !== 'active') fail('not_found');
  if (p!.id === w.person.id) fail('forbidden', 'not yourself');
  a.env.sql.run(Q.personTrust, a.env.clock.now(), p!.id);
  a.audit(w.person, w.device.id, 'admin.trust', `person:${p!.id}`, {});
  return json({ id: p!.id, trusted: true });
}

function paramsOf(route: string, path: string): Record<string, string> {
  const template = route.slice(route.indexOf(' ') + 1);
  const names: string[] = [];
  const re = new RegExp('^' + template.replace(/[.*+?^${}()|[\]\\]/g, '\\$&').replace(/:([a-zA-Z]+)/g, (_m, n: string) => (names.push(n), '([^/]+)')) + '$');
  const m = re.exec(path);
  const out: Record<string, string> = {};
  names.forEach((n, i) => (out[n] = decodeURIComponent(m?.[i + 1] ?? '')));
  return out;
}
