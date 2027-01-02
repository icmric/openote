// Management for identity (03 §13, 04 §1, spec 15 §12). Every route here is session + signed; each
// checks its own role rule here, next to the action, and writes an audit row.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { blocksNow, openCodes, type OrgActor } from './actor.js';
import { bodyOf, isAdmin, requireAdmin, type Call, type Who } from './gate.js';
import * as panel from './panel.js';
import { can, mayActOn, maySignInAs, requireCan, rolesOf } from './permissions.js';
import { Q } from './queries.js';
import type { CodeRow, DeviceRow, JoinRow, PersonRow, ProposalRow } from './rows.js';
import { endDevice } from './devices.js';
import { approve, DEVICE_CODE_MS, endLinkViewers, makeCode as newCode, SIGN_IN_CODE_MS } from './identity.js';
import { showShortCode } from '../auth/codes.js';
import { notebooksOfPerson, resolve, touch, type NotebookRow } from './access.js';
import { defaultFor, EDITABLE, putSetting, setting, SETTINGS } from './settings.js';
import { isNew, newUntil } from './approvals.js';
import { leadsMayEdit } from './roles.js';

const now = (a: OrgActor) => a.env.clock.now();

/** Confirmed actions (spec §12) carry the target's name exactly as shown. */
export function confirmed(call: Call, name: string): void {
  const c = call.body.length ? call.json<{ confirm?: unknown }>().confirm : undefined;
  if (c !== name) fail('confirm_required', 'confirm with the name');
}

function personOr404(a: OrgActor, id: string): PersonRow {
  const p = a.env.sql.one<PersonRow>(Q.personGet, id);
  if (!p || p.status === 'erased') fail('not_found');
  return p!;
}

const leadsSpace = (a: OrgActor, w: Pick<Who, 'person'>, spaceId: string | null) =>
  spaceId !== null && a.env.sql.one<{ space_role: string }>(Q.spaceMembership, spaceId, w.person.id)?.space_role === 'lead';

/** Whether [w] may let people into team [spaceId]: its leads, and whoever lets people in or runs every team. */
const letsInto = (a: OrgActor, w: Pick<Who, 'person'>, spaceId: string | null): boolean => leadsSpace(a, w, spaceId) || can(a, w.person, 'people.letIn') || can(a, w.person, 'teams.run');

/** Whether [w] manages notebook [id]: who decides on its share codes (14 §3.2). */
export const managesNotebook = (a: OrgActor, w: Pick<Who, 'person'>, id: string | null): boolean => {
  if (id === null) return false;
  const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, id);
  return !!nb && resolve(a, nb, w.person.id).get(w.person.id) === 'manage';
};

const leadsMember = (a: OrgActor, w: Who, personId: string) => a.env.sql.one(Q.isLeadOfMember, w.person.id, personId) !== undefined;

// ---------------------------------------------------------------- requests

export type PendingRow = JoinRow & { code_scope: string; code_space: string | null; code_notebook: string | null; code_level: string | null };

export const requestOut = (r: PendingRow) => ({
  id: r.id,
  scope: r.code_scope,
  space: r.code_space,
  notebook: r.code_notebook,
  level: r.code_level,
  name: r.name,
  memberId: r.member_id,
  platform: r.platform,
  created: r.created_at,
  rosterMatch: null,
});

/** How long a request waits for an answer before it is no longer shown. */
export const PENDING_WINDOW_MS = 14 * 86_400_000;

/** The requests [w] may answer. A share code's go to whoever manages that notebook, and to them only: an admin of a
 *  personal server is its owner anyway (14 §3.2). */
const requestsFor = (a: OrgActor, w: Pick<Who, 'person'>): PendingRow[] =>
  a.env.sql.all<PendingRow>(Q.joinPendingList, now(a) - PENDING_WINDOW_MS).filter((r) =>
    r.code_scope === 'notebook' ? managesNotebook(a, w, r.code_notebook) : r.code_scope === 'space' ? letsInto(a, w, r.code_space) : isAdmin(w),
  );

/** `GET /org/requests`: the people waiting to be let in. */
export const requests = (a: OrgActor, call: Call): Response => json({ items: requestsFor(a, call.who!).map(requestOut), next: null });

/**
 * Whether anyone could ask to be let in and [w] be the one to answer. An app is told when it signs in, and does not
 * look for requests when it is false.
 */
export function answersRequests(a: OrgActor, w: Pick<Who, 'person'>): boolean {
  if (can(a, w.person, 'people.letIn') || can(a, w.person, 'teams.run')) return true;
  if (a.env.sql.all<{ role: string }>(Q.spacesOfPerson, w.person.id).some((s) => s.role === 'lead')) return true;
  return notebooksOfPerson(a, w.person.id).some((id) => a.env.sql.one(Q.codeAsksForNotebook, id) && managesNotebook(a, w, id)) || requestsFor(a, w).length > 0;
}

/**
 * `GET /org/waiting`: what an open app looks at every few minutes, instead of the lists themselves. It takes only the
 * session, so it writes nothing. `mark` is empty when nothing waits for this person and changes when what waits does;
 * only then does the app ask for the lists.
 */
export function waiting(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const asks = requestsFor(a, w);
  const blocks = isAdmin(w) ? blocksNow(a, call.ip) : [];
  return json({
    mark: [
      ...(asks.length ? [`${asks.length}.${asks[asks.length - 1]!.id}`] : []),
      ...(blocks.length ? [...blocks.map((b) => `${b.at}${b.active ? '+' : ''}`), openCodes(a).length] : []),
    ].join(' '),
  });
}

/** `POST /org/requests/:id/approve` and `POST /org/requests/:id/decline`: lets someone in, or doesn't. */
export function decide(a: OrgActor, call: Call, id: string, yes: boolean): Response {
  const w = call.who!;
  const sql = a.env.sql;
  const r = sql.one<JoinRow>(Q.joinGet, id);
  if (!r || r.state !== 'pending') fail('not_found');
  const code = sql.one<CodeRow>(Q.codeGet, r!.code_id)!;
  const allowed =
    code.scope === 'staff'
      ? isAdmin(w)
      : code.scope === 'space'
        ? letsInto(a, w, code.space_id)
        : code.scope === 'notebook'
          ? managesNotebook(a, w, code.notebook_id)
          : false;
  if (!allowed) fail('forbidden');
  // Letting people in does not open a team's notebooks: nobody answers their own request but an admin.
  if (yes && code.scope === 'space' && r!.as_person === w.person.id && !isAdmin(w)) fail('forbidden', 'not yourself');
  if (yes) {
    const person = approve(a, id, w);
    return json({ state: 'approved', person: person.id });
  }
  sql.run(Q.joinDecide, 'declined', w.person.id, now(a), id);
  a.audit(w.person, w.device.id, 'join.decline', `request:${id}`, { scope: code.scope });
  a.wake(id);
  return json({ state: 'declined' });
}

// ---------------------------------------------------------------- codes

/** A code as the app sees it. */
export function codeOut(a: OrgActor, c: CodeRow, link: string | null, passcode: string | null = null) {
  return {
    id: c.id,
    scope: c.scope,
    space: c.space_id,
    ...(c.scope === 'notebook' ? { notebook: c.notebook_id, level: c.level, mode: c.mode } : {}),
    short: showShortCode(c.short),
    ...(link ? { link } : {}),
    // A code past its end time is still stored as active: the app is told it has ended.
    state: c.state === 'active' && c.expires_at !== null && c.expires_at <= a.env.clock.now() ? 'expired' : c.state,
    expires: c.expires_at,
    ...(passcode ? { passcode } : {}),
  };
}

/** `GET /org/codes`: the codes this person may see. */
export function codes(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const rows = a.env.sql.all<CodeRow>(Q.codesVisible).filter((c) => c.scope === 'space' ? letsInto(a, w, c.space_id) : isAdmin(w));
  // Links are shown only when a code is made or replaced: only the token's hash is kept (02 §3.4).
  return json({ items: rows.map((c) => codeOut(a, c, null)), next: null });
}

/** `POST /org/codes`: a new join code. */
export async function makeCode(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  const b = call.json<{ scope?: unknown; space?: unknown }>();
  if (b.scope === 'staff') {
    requireAdmin(w);
    const old = a.env.sql.one<CodeRow>(Q.codeActiveStaff);
    if (old) a.env.sql.run(Q.codeSetState, 'replaced', old.id);
  } else if (b.scope === 'space' && typeof b.space === 'string') {
    if (!letsInto(a, w, b.space)) fail('forbidden');
    if (!a.env.sql.one(Q.spaceGet, b.space)) fail('not_found');
    const old = a.env.sql.one<CodeRow>(Q.codeActiveForSpace, b.space);
    if (old) a.env.sql.run(Q.codeSetState, 'replaced', old.id);
  } else {
    fail('bad_request', 'scope', { field: 'scope' });
  }
  const made = await makeCode2(a, call, b.scope as 'staff' | 'space', b.scope === 'space' ? (b.space as string) : null);
  return json(made, 201);
}

async function makeCode2(a: OrgActor, call: Call, scope: 'staff' | 'space', space: string | null) {
  const w = call.who!;
  const m = await newCode(a, call.origin, { scope, spaceId: space, by: w.person.id });
  a.audit(w.person, w.device.id, 'code.make', `code:${m.row.id}`, { scope, space });
  return codeOut(a, m.row, m.link);
}

/**
 * `POST /org/codes/:id/pause` and `POST /org/codes/:id/resume` and `POST /org/codes/:id/replace`: stops a
 * code for now, starts it again, or swaps it for a new one.
 */
export async function codeState(a: OrgActor, call: Call, id: string, action: 'pause' | 'resume' | 'replace'): Promise<Response> {
  const w = call.who!;
  const sql = a.env.sql;
  const c = sql.one<CodeRow>(Q.codeGet, id);
  if (!c || (c.scope !== 'staff' && c.scope !== 'space' && c.scope !== 'notebook')) fail('not_found');
  const allowed =
    c!.scope === 'staff' ? isAdmin(w) : c!.scope === 'notebook' ? managesNotebook(a, w, c!.notebook_id) : letsInto(a, w, c!.space_id);
  if (!allowed) fail(c!.scope === 'notebook' ? 'not_found' : 'forbidden');
  if (c!.state === 'replaced' || c!.state === 'used') fail('code_closed', 'replaced', { reason: 'replaced' });
  if (action === 'replace') {
    sql.run(Q.codeSetState, 'replaced', c!.id);
    if (c!.scope === 'notebook') {
      endLinkViewers(a, c!.notebook_id!, c!.id);
      const m = await newCode(a, call.origin, { scope: 'notebook', notebookId: c!.notebook_id, level: c!.level, mode: c!.mode, by: w.person.id });
      a.audit(w.person, w.device.id, 'code.make', `code:${m.row.id}`, { scope: 'notebook', notebook: c!.notebook_id, level: c!.level });
      return json(codeOut(a, m.row, m.link), 201);
    }
    return json(await makeCode2(a, call, c!.scope as 'staff' | 'space', c!.space_id), 201);
  }
  sql.run(Q.codeSetState, action === 'pause' ? 'paused' : 'active', c!.id);
  a.audit(w.person, w.device.id, `code.${action}`, `code:${c!.id}`);
  return json(codeOut(a, sql.one<CodeRow>(Q.codeGet, id)!, null));
}

// ---------------------------------------------------------------- people

function personOut(a: OrgActor, p: PersonRow, full: boolean, at?: number) {
  return {
    id: p.id,
    name: p.name,
    role: p.role,
    ...(full ? { roles: rolesOf(a, p) } : {}),
    status: p.status,
    memberId: full ? p.member_id : null,
    email: full ? p.email : null,
    storageLimit: p.storage_limit,
    lastSeen: p.last_seen_at,
    // Whether this person has a web browser signed in (docs/server/27), for a tag beside the name.
    web: a.env.sql.all<DeviceRow>(Q.devicesOfPersonWeb, p.id).length > 0,
    // A new admin asks before the big actions until this time (docs/server/23); null for everyone else.
    ...(at !== undefined ? { askUntil: newUntil(p, at) } : {}),
  };
}

/** `GET /org/people`: everyone on the server. */
export function people(a: OrgActor, call: Call): Response {
  requireCan(a, call.who!, 'people.manage');
  const after = call.url.searchParams.get('after') ?? '';
  const limit = Math.min(100, Math.max(1, Number(call.url.searchParams.get('limit') ?? '100') || 100));
  const rows = a.env.sql.all<PersonRow>(Q.personList, after, 'erased', limit + 1);
  const items = rows.slice(0, limit).map((p) => personOut(a, p, true, now(a)));
  return json({ items, next: rows.length > limit ? rows[limit - 1]!.id : null });
}

/** `GET /org/people/:id`: one person, with their devices. */
export function person(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const p = personOr404(a, id);
  const full = w.person.id === id || leadsMember(a, w, id) || can(a, w.person, 'people.manage');
  if (!full) fail('forbidden');
  const devices = a.env.sql.all<DeviceRow>(Q.devicesOfPerson, id).map((d) => ({ id: d.id, label: d.label, platform: d.platform, lastSeen: d.last_seen_at, ...panel.mark(a, d) }));
  return json({ ...personOut(a, p, full, now(a)), devices });
}

function lastAdminGuard(a: OrgActor, p: PersonRow): void {
  if (p.role === 'admin' && p.status === 'active' && Number(a.env.sql.one<{ n: number }>(Q.countActiveAdmins)!.n) <= 1) fail('forbidden', 'the last admin');
}

/** How long another admin has to agree to a change of admin. */
const PROPOSAL_MS = 7 * 86_400_000;

const activeAdmins = (a: OrgActor): number => Number(a.env.sql.one<{ n: number }>(Q.countActiveAdmins)!.n);

/**
 * One admin may suspend or demote another without a second admin's agreement when it is the safe direction
 * (docs/server/23 §5): an established admin acting on a new admin, or the admin the recovery code made, when
 * there are exactly two (owner, 23 Dec 2026).
 */
const mayActAlone = (a: OrgActor, w: Who, p: PersonRow): boolean => p.role === 'admin' && ((isNew(a, p) && !isNew(a, w.person)) || (w.person.trusted === 2 && activeAdmins(a) === 2));

function applyRole(a: OrgActor, by: { person: PersonRow; deviceId: string }, p: PersonRow, role: PersonRow['role'], via: string | null): void {
  if (p.role === 'admin') lastAdminGuard(a, p);
  // The roles they were given go with the old one: this route sets one of the three, whole.
  const before = notebooksOfPerson(a, p.id);
  a.env.sql.run(Q.rolePersonClear, p.id);
  a.env.sql.run(Q.personSetRole, role, now(a), p.id);
  touch(a, new Set([...before, ...notebooksOfPerson(a, p.id)]));
  if (role === 'admin') a.env.sql.run(Q.personNewAdmin, now(a), 0, p.id);
  else if (p.role === 'admin') a.env.sql.run(Q.personFormerAdmin, p.id);
  a.audit(by.person, by.deviceId, 'person.role', `person:${p.id}`, { from: p.role, to: role, ...(via ? { agreedProposal: via } : {}) });
}

/** `PATCH /org/people/:id`: their name, role or limits. */
export function patchPerson(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireAdmin(w);
  const b = bodyOf<{ role?: PersonRow['role'] }>(call, 'management', 'personPatch');
  const p = personOr404(a, id);
  if (b.role && b.role !== p.role) {
    if (p.id === w.person.id) fail('forbidden', 'not your own role');
    if (b.role === 'admin' || p.role === 'admin') confirmed(call, p.name);
    // With two or more admins, making or removing one needs another admin to agree (10 §3.3, owner 20 Dec);
    // a lone admin only confirms.
    if ((b.role === 'admin' || p.role === 'admin') && activeAdmins(a) >= 2 && !mayActAlone(a, w, p)) {
      if (p.role === 'admin') lastAdminGuard(a, p);
      const sql = a.env.sql;
      const proposal = crypto.randomUUID();
      sql.tx(() => {
        sql.run(Q.proposalCloseFor, w.person.id, now(a), p.id);
        sql.run(Q.proposalInsert, proposal, p.id, b.role!, w.person.id, now(a));
      });
      a.audit(w.person, w.device.id, 'admin.propose', `person:${id}`, { from: p.role, to: b.role, proposal });
      return json({ proposal, state: 'open', person: personOut(a, p, true) }, 202);
    }
    applyRole(a, { person: w.person, deviceId: w.device.id }, p, b.role, null);
  }
  return json(personOut(a, a.env.sql.one<PersonRow>(Q.personGet, id)!, true));
}

/** A person renames themselves (owner, 24 Dec 2026): the name others see in People and Share. Only the
 *  name, only their own; everything shown from the person row follows at once. */
export function renameMe(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const b = bodyOf<{ name?: string }>(call, 'management', 'personPatch');
  const name = typeof b.name === 'string' ? b.name.trim() : '';
  if (!name) fail('bad_request', 'name');
  if (name !== w.person.name) {
    // Every change is a line in the log, which is never trimmed.
    a.rate('rename', w.person.id, 'hit', 30);
    a.env.sql.tx(() => {
      a.env.sql.run(Q.personSetName, name, now(a), w.person.id);
      touch(a, notebooksOfPerson(a, w.person.id));
    });
    a.audit(w.person, w.device.id, 'person.rename', `person:${w.person.id}`);
  }
  return json(personOut(a, a.env.sql.one<PersonRow>(Q.personGet, w.person.id)!, false));
}

/** What an admin proposal asks for besides a role: these are kept in `new_role`. */
const SUSPEND = 'suspend';
const SIGN_IN = 'sign-in';

/** Another admin must agree to a hard change to an admin when there are two or more (owner, 22 Dec 2026). */
function proposeFor(a: OrgActor, w: NonNullable<Call['who']>, p: PersonRow, what: string, action: string): Response {
  const sql = a.env.sql;
  const proposal = crypto.randomUUID();
  sql.tx(() => {
    sql.run(Q.proposalCloseFor, w.person.id, now(a), p.id);
    sql.run(Q.proposalInsert, proposal, p.id, what, w.person.id, now(a));
  });
  a.audit(w.person, w.device.id, 'admin.propose', `person:${p.id}`, { action, proposal });
  return json({ proposal, state: 'open', person: personOut(a, p, true) }, 202);
}

const proposalOut = (a: OrgActor, r: ProposalRow, me: string) => {
  const target = a.env.sql.one<PersonRow>(Q.personGet, r.target);
  const by = a.env.sql.one<PersonRow>(Q.personGet, r.proposed_by);
  return { id: r.id, person: r.target, name: target?.name ?? '', from: target?.role ?? 'member', role: r.new_role, by: by?.name ?? '', mine: r.proposed_by === me, created: r.created_at };
};

/** The changes of admin waiting for another admin, for every admin to see. */
export function proposals(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  const rows = a.env.sql.all<ProposalRow>(Q.proposalOpen, now(a) - PROPOSAL_MS);
  return json({ items: rows.map((r) => proposalOut(a, r, w.person.id)), next: null });
}

function proposalOr404(a: OrgActor, id: string): ProposalRow {
  const r = a.env.sql.one<ProposalRow>(Q.proposalGet, id);
  if (!r || r.state !== 'open') fail('not_found');
  if (r!.created_at <= now(a) - PROPOSAL_MS) {
    a.env.sql.run(Q.proposalSetState, 'expired', null, now(a), r!.id);
    fail('not_found');
  }
  return r!;
}

/** Another admin (never the one who proposed it) agrees: the change is made. */
export function agreeProposal(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireAdmin(w);
  const r = proposalOr404(a, id);
  if (r.proposed_by === w.person.id) fail('forbidden', 'another admin must agree');
  const p = personOr404(a, r.target);
  const sql = a.env.sql;
  sql.tx(() => {
    if (r.new_role === SUSPEND) {
      lastAdminGuard(a, p);
      sql.run(Q.personSetStatus, 'suspended', now(a), p.id);
      touch(a, notebooksOfPerson(a, p.id));
      a.audit(w.person, w.device.id, 'person.suspend', `person:${p.id}`, { agreedProposal: r.id });
    } else if (r.new_role !== SIGN_IN && p.role !== r.new_role) applyRole(a, { person: w.person, deviceId: w.device.id }, p, r.new_role as PersonRow['role'], r.id);
    sql.run(Q.proposalSetState, 'agreed', w.person.id, now(a), r.id);
  });
  return json(personOut(a, sql.one<PersonRow>(Q.personGet, p.id)!, true));
}

/** Any admin declines it; the one who proposed it withdraws it. */
export function declineProposal(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireAdmin(w);
  const r = proposalOr404(a, id);
  a.env.sql.run(Q.proposalSetState, r.proposed_by === w.person.id ? 'withdrawn' : 'declined', w.person.id, now(a), r.id);
  a.audit(w.person, w.device.id, r.proposed_by === w.person.id ? 'admin.withdraw' : 'admin.decline', `person:${r.target}`, { proposal: r.id });
  return json({ id: r.id, state: r.proposed_by === w.person.id ? 'withdrawn' : 'declined' });
}

/**
 * `POST /org/people/:id/suspend` and `POST /org/people/:id/resume`: keeps someone out, or lets them back;
 * suspending an admin may need a second one to agree.
 */
export function setStatus(a: OrgActor, call: Call, id: string, status: 'suspended' | 'active'): Response {
  const w = call.who!;
  requireCan(a, w, 'people.manage');
  const p = personOr404(a, id);
  if (!mayActOn(a, w, p)) fail('forbidden', 'they can do more than you', { reason: 'outranked' });
  if (p.id === w.person.id) fail('forbidden', 'not yourself');
  if (status === 'suspended') lastAdminGuard(a, p);
  if (p.status === 'pending') fail('forbidden', 'pending');
  if (status === 'suspended' && p.role === 'admin' && activeAdmins(a) >= 2 && !mayActAlone(a, w, p)) return proposeFor(a, w, p, SUSPEND, 'suspend');
  a.env.sql.tx(() => {
    a.env.sql.run(Q.personSetStatus, status, now(a), id);
    touch(a, notebooksOfPerson(a, id));
  });
  a.audit(w.person, w.device.id, status === 'suspended' ? 'person.suspend' : 'person.resume', `person:${id}`);
  return json(personOut(a, a.env.sql.one<PersonRow>(Q.personGet, id)!, true));
}

// ---------------------------------------------------------------- devices

/** `DELETE /org/people/:id/devices/:device` and `DELETE /me/devices/:device`: signs one device out for good. */
export function revoke(a: OrgActor, call: Call, personId: string, deviceId: string): Response {
  const w = call.who!;
  const sql = a.env.sql;
  const d = sql.one<DeviceRow>(Q.deviceGet, deviceId);
  if (!d || d.person_id !== personId || d.revoked_at !== null) fail('not_found');
  const own = personId === w.person.id;
  if (!own) {
    requireCan(a, w, 'people.manage');
    const owner = sql.one<PersonRow>(Q.personGet, personId)!;
    if (!mayActOn(a, w, owner)) fail('forbidden', 'they can do more than you', { reason: 'outranked' });
    if (owner.role === 'admin') confirmed(call, owner.name);
  }
  sql.tx(() => {
    sql.run(Q.deviceRevoke, now(a), w.person.id, now(a), deviceId);
    // A lost or stolen device must not leave working codes behind: what the person made and nobody
    // has used yet is closed (they make new ones from a device they trust).
    sql.run(Q.codesEndByPerson, personId);
    endDevice(a, personId, deviceId);
    // Nor a browser it may have signed in to manage the server.
    if (d!.platform !== 'web') panel.endAll(a, personId, w.device.id);
    touch(a, notebooksOfPerson(a, personId));
  });
  a.audit(w.person, w.device.id, 'device.revoke', `device:${deviceId}`, { person: personId });
  return json({ revoked: deviceId });
}

/** `GET /me/devices`: this person's own devices. */
export function myDevices(a: OrgActor, call: Call): Response {
  const w = call.who!;
  return json({
    max: a.setting<number>('devices.max'),
    selfAdd: isAdmin(w) || a.setting<boolean>('devices.selfAdd'),
    items: a.env.sql.all<DeviceRow>(Q.devicesOfPerson, w.person.id).map((d) => ({ id: d.id, label: d.label, platform: d.platform, lastSeen: d.last_seen_at, this: d.id === w.device.id, ...panel.mark(a, d) })),
  });
}

/** Add device (05 §6): a 15-minute one-time code for the person's own next device, no approval. */
export async function addDevice(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  maySelfAdd(a, w);
  return json(await deviceCode(a, call, w.person, DEVICE_CODE_MS), 201);
}

/** A sign-in code (05 §6): 24 hours, made by an admin, or a lead for members of their spaces. */
export async function signInCode(a: OrgActor, call: Call, id: string): Promise<Response> {
  const w = call.who!;
  const p = personOr404(a, id);
  if (p.status !== 'active') fail('forbidden', 'not active');
  if (!maySignInAs(a, w, p)) fail('forbidden');
  if (!mayActOn(a, w, p)) fail('forbidden', 'they can do more than you', { reason: 'outranked' });
  if (p.role === 'admin') confirmed(call, p.name);
  // A code that signs in as another admin needs a second admin to have agreed to it first; the
  // agreement is used up by making the code.
  if (p.role === 'admin' && p.id !== w.person.id && activeAdmins(a) >= 2) {
    const agreed = a.env.sql.one<ProposalRow>(Q.proposalAgreedSignIn, p.id, w.person.id, now(a) - SIGN_IN_CODE_MS);
    if (!agreed) return proposeFor(a, w, p, SIGN_IN, 'sign-in-code');
    a.env.sql.run(Q.proposalSetState, 'expired', agreed.decided_by, now(a), agreed.id);
  }
  return json(await deviceCode(a, call, p, SIGN_IN_CODE_MS), 201);
}

/** Whether this person may add a device of their own here. */
export function maySelfAdd(a: OrgActor, w: Who): void {
  if (!isAdmin(w) && !a.setting<boolean>('devices.selfAdd')) fail('forbidden', 'adding devices is off on this server', { reason: 'devices_off' });
}

/** The device signed out when this person's next one joins: the one used least recently, at the limit (07 A9). */
export function nextReplaces(a: OrgActor, w: Who, personId: string): DeviceRow | null {
  const active = a.env.sql.all<DeviceRow>(Q.devicesOfPersonNative, personId);
  return active.length >= a.setting<number>('devices.max') ? active.find((d) => d.id !== (personId === w.person.id ? w.device.id : '')) ?? active[0]! : null;
}

/** Codes one person may make in an hour. Each is a row and a line in the log, which is never trimmed, so anyone who is signed in (a web viewer too) must not make them without end. */
const CODES_PER_HOUR = 20;
/** Sign-in codes made for other people (a lead or admin getting a class back in): only trusted people reach them, so far more. */
const SIGN_IN_CODES_PER_HOUR = 200;
/** A class or an office opening one link, each then adding the app, all from one address. */
const VIEWER_CODES_PER_NETWORK_HOUR = 5000;

async function deviceCode(a: OrgActor, call: Call, p: PersonRow, ttl: number) {
  const w = call.who!;
  // Everyone who opened a view link is one person on the server, so each is counted by network instead.
  const viewer = !!w.person.member_id?.startsWith('link:');
  if (ttl === DEVICE_CODE_MS) viewer ? a.rate('viewer-device-code', call.ip, 'hit', VIEWER_CODES_PER_NETWORK_HOUR) : a.rate('device-code', w.person.id, 'hit', CODES_PER_HOUR);
  else a.rate('sign-in-code', w.person.id, 'hit', SIGN_IN_CODES_PER_HOUR);
  const replaces = nextReplaces(a, w, p.id); // said first
  const m = await newCode(a, call.origin, { scope: 'device', personId: p.id, replacesDevice: replaces?.id ?? null, ttl, by: w.person.id });
  a.audit(w.person, w.device.id, ttl === DEVICE_CODE_MS ? 'device.code' : 'person.sign-in-code', `person:${p.id}`, { code: m.row.id });
  return {
    code: m.shown,
    link: m.link,
    expires: m.row.expires_at,
    replaces: replaces ? { device: replaces.id, label: replaces.label } : null,
  };
}

// ---------------------------------------------------------------- organisation

/** `POST /org/sessions/end-all`: signs everyone out, everywhere. */
export function endAll(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  confirmed(call, a.org().name);
  a.env.sql.tx(() => {
    a.env.sql.run(Q.orgBumpGeneration, now(a));
    panel.endAll(a);
    // Every notebook checks tokens itself, so each learns the new generation (12 §11).
    touch(a, a.env.sql.all<{ id: string }>(Q.notebooksAll).map((r) => r.id));
  });
  a.audit(w.person, w.device.id, 'org.sessions-end-all', `org:${a.org().id}`);
  return json({ generation: a.org().generation });
}

/** `GET /org/audit`: the log of what admins did, newest first. */
export function audit(a: OrgActor, call: Call): Response {
  requireCan(a, call.who!, 'activity.see');
  const before = Number(call.url.searchParams.get('after') ?? Number.MAX_SAFE_INTEGER) || Number.MAX_SAFE_INTEGER;
  const limit = Math.min(100, Math.max(1, Number(call.url.searchParams.get('limit') ?? '100') || 100));
  const rows = a.env.sql.all<{ id: number; at: number; actor: string | null; device: string | null; action: string; target: string; detail: string }>(Q.auditList, before, limit + 1);
  const nameOf = (id: string | null) => (id && a.env.sql.one<PersonRow>(Q.personGet, id)?.name) || null;
  // Everyone else an entry is about, so an app never needs the whole list of people to say who.
  const namesIn = (r: { target: string }, d: Record<string, unknown>) =>
    Object.fromEntries([d.person, d.to, r.target.startsWith('person:') ? r.target.slice(7) : null].flatMap((id) => (typeof id === 'string' && nameOf(id) ? [[id, nameOf(id)]] : [])));
  return json({
    items: rows.slice(0, limit).map((r) => {
      const detail = JSON.parse(r.detail) as Record<string, unknown>;
      return { id: r.id, at: r.at, actor: r.actor, actorName: nameOf(r.actor), names: namesIn(r, detail), action: r.action, target: r.target, detail, ...(r.device && panel.of(a, r.device) ? { browser: true } : {}) };
    }),
    next: rows.length > limit ? String(rows[limit - 1]!.id) : null,
  });
}

/** The organisation's settings (03 §13): every one, with its default for this kind of server and
 * whether an admin changed it. Admins only. */
export function settingsGet(a: OrgActor, call: Call): Response {
  requireAdmin(call.who!);
  const kind = a.org().kind;
  const out: Record<string, { value: unknown; default: unknown; changed: boolean; editable: boolean }> = {};
  for (const key of Object.keys(SETTINGS)) {
    const value = setting(a.env.sql, kind, key);
    out[key] = { value, default: defaultFor(key, kind), changed: Boolean(a.env.sql.one(Q.settingGet, key)), editable: key in EDITABLE };
  }
  return json(out);
}

/** Changes settings an admin may change here. Every key is checked before any is written, so a
 * patch with one wrong value changes nothing. */
export function settingsPatch(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  const b = bodyOf<Record<string, unknown>>(call, 'management', 'settingsPatch');
  const changes = Object.entries(b).filter(([k]) => k !== 'confirm');
  if (!changes.length) fail('bad_request', 'nothing to change');
  for (const [k, v] of changes) {
    const ok = EDITABLE[k];
    if (!ok) fail('bad_request', `${k} cannot be changed here`, { field: k });
    if (!ok!(v)) fail('bad_request', `${k} has the wrong kind of value`, { field: k });
  }
  // A browser can't open this door, or keep it open, for itself (docs/server/31).
  if ('panel.allowed' in b && w.device.platform === 'web') fail('forbidden', 'only in the app', { reason: 'app_only' });
  const t = now(a);
  a.env.sql.tx(() => {
    for (const [k, v] of changes) putSetting(a.env.sql, k, v as boolean | number, w.person.id, t);
    if (b['panel.allowed'] === false) panel.endAll(a);
    const edits = b['permissions.lead.editMemberPages'];
    if (typeof edits === 'boolean') leadsMayEdit(a, edits);
  });
  // Browsers are let in or out of every notebook at once (docs/server/27); whether leads may write to members' pages
  // changes every member's own notebook.
  if (changes.some(([k]) => k === 'web.allowed' || k === 'permissions.lead.editMemberPages')) touch(a, a.env.sql.all<{ id: string }>(Q.notebooksAll).map((r) => r.id));
  a.audit(w.person, w.device.id, 'org.settings', `org:${a.org().id}`, Object.fromEntries(changes));
  return settingsGet(a, call);
}
