// Spaces, members and the notebook directory (03 §13, spec 15 §11, 04 §2 and §3, 01 §4; build plan 12 §10).
import { classesOn } from './classes.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { validate } from '@openote/protocol';
import type { OrgActor } from './actor.js';
import { bodyOf, isAdmin, type Call, type Who } from './gate.js';
import { can, mayLead, requireCan } from './permissions.js';
import { Q } from './queries.js';
import type { PersonRow, SpaceRow } from './rows.js';
import { defaultGrants, kindRuleBroken, notebooksOfPerson, notebooksOfSpace, resolve, touch, type Level, type NotebookRow } from './access.js';
import { makeCode } from './identity.js';
import { roleGrantBroken } from './roles.js';

const now = (a: OrgActor) => a.env.clock.now();

function spaceOr404(a: OrgActor, id: string): SpaceRow {
  const s = a.env.sql.one<SpaceRow>(Q.spaceGet, id);
  if (!s || s.state === 'deleted') fail('not_found');
  return s!;
}

const roleIn = (a: OrgActor, spaceId: string, personId: string): 'lead' | 'member' | null =>
  (a.env.sql.one<{ space_role: 'lead' | 'member' }>(Q.spaceMembership, spaceId, personId)?.space_role ?? null);

/** The space's leads may manage it (04 §2), and whoever may run every team. */
function requireManager(a: OrgActor, w: Who, spaceId: string): void {
  if (roleIn(a, spaceId, w.person.id) !== 'lead' && !can(a, w.person, 'teams.run')) fail('forbidden');
}

/** Running every team does not open its notebooks: only an admin or the team's own lead puts themselves in it. */
function notThemselves(a: OrgActor, w: Who, spaceId: string, personId: string): void {
  if (personId === w.person.id && !isAdmin(w) && roleIn(a, spaceId, personId) !== 'lead') fail('forbidden', 'not yourself');
}

// ---------------------------------------------------------------- notebooks in the directory

/** Makes a notebook with its kind's default grants. Inside the caller's transaction. */
export function createNotebook(a: OrgActor, id: string, title: string, kind: NotebookRow['kind'], spaceId: string | null, ownerId: string | null, by: string): NotebookRow {
  const sql = a.env.sql;
  const t = now(a);
  sql.run(Q.notebookInsert, id, title, kind, spaceId, ownerId, by, t, t);
  for (const g of defaultGrants(kind, spaceId, ownerId)) sql.run(Q.grantPut, id, g.subject, g.level, by, t);
  touch(a, [id]);
  return sql.one<NotebookRow>(Q.notebookGet, id)!;
}

/** A member joined a space: a `class` space gives them their own `part` notebook at once (01 §4). */
export function memberAdded(a: OrgActor, space: SpaceRow, person: PersonRow, role: 'lead' | 'member', by: string): void {
  const sql = a.env.sql;
  touch(a, notebooksOfSpace(a, space.id));
  if (role === 'member' && space.layout === 'class' && !sql.one(Q.partOf, space.id, person.id)) {
    createNotebook(a, crypto.randomUUID(), person.name, 'part', space.id, person.id, by);
  }
}

function levelOf(a: OrgActor, nb: NotebookRow, personId: string): Level | null {
  return resolve(a, nb, personId).get(personId) ?? null;
}

function notebookOr404(a: OrgActor, id: string): NotebookRow {
  const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, id);
  if (!nb) fail('not_found');
  return nb!;
}

function requireManage(a: OrgActor, w: Who, nb: NotebookRow): void {
  if (levelOf(a, nb, w.person.id) !== 'manage') fail(levelOf(a, nb, w.person.id) ? 'forbidden' : 'not_found');
}

/** What one person may make over the server's life, deleted ones counted (their rows stay): admins, who run the place, are not held to it. */
const MAX_NOTEBOOKS_EACH = 1000;
const MAX_TEAMS_EACH = 300;
function tooMany(a: OrgActor, w: Who, table: 'notebook' | 'space', max: number): void {
  if (isAdmin(w)) return;
  const row = table === 'notebook' ? a.env.sql.one<{ n: number }>('SELECT COUNT(*) AS n FROM notebook WHERE created_by = ?', w.person.id) : a.env.sql.one<{ n: number }>('SELECT COUNT(*) AS n FROM space WHERE created_by = ?', w.person.id);
  const n = row!.n;
  if (Number(n) >= max) fail('forbidden', `too many ${table}s made by one person`, { reason: 'limit', limit: max });
}

/** `POST /notebooks`: a new notebook, with this person as its owner. */
export function notebookCreate(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const b = bodyOf<{ id: string; title: string; kind: 'personal' | 'material' | 'shared' | 'group'; space?: string }>(call, 'http', 'notebookCreate');
  const sql = a.env.sql;
  if (sql.one(Q.notebookGet, b.id)) fail('bad_request', 'id in use', { field: 'id' });
  tooMany(a, w, 'notebook', MAX_NOTEBOOKS_EACH);
  let nb: NotebookRow;
  if (b.kind === 'personal') {
    if (!a.setting<boolean>('personal.allowed')) fail('forbidden', 'personal notebooks are off');
    if (!can(a, w.person, 'notebooks.make')) {
      if (a.org().kind === 'personal') fail('forbidden', 'only the owner adds notebooks here', { reason: 'owner_only' });
      requireCan(a, w, 'notebooks.make');
    }
    nb = sql.tx(() => createNotebook(a, b.id, b.title, 'personal', null, w.person.id, w.person.id));
  } else {
    if (!b.space) fail('bad_request', 'space', { field: 'space' });
    spaceOr404(a, b.space!);
    if (roleIn(a, b.space!, w.person.id) !== 'lead') fail('forbidden', 'leads only');
    nb = sql.tx(() => createNotebook(a, b.id, b.title, b.kind, b.space!, null, w.person.id));
  }
  a.audit(w.person, w.device.id, 'notebook.create', `notebook:${nb.id}`, { kind: nb.kind, space: nb.space_id, title: nb.title });
  return json({ id: nb.id, title: nb.title, kind: nb.kind, space: nb.space_id, level: 'manage', state: nb.state }, 201);
}

/** `PATCH /notebooks/:id`: its name or colour. */
export function notebookPatch(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const nb = notebookOr404(a, id);
  requireManage(a, w, nb);
  const b = bodyOf<{ title?: string; state?: NotebookRow['state'] }>(call, 'http', 'notebookPatch');
  const sql = a.env.sql;
  sql.tx(() => {
    if (b.title) sql.run(Q.notebookSetTitle, b.title, now(a), id);
    if (b.state && b.state !== nb.state) {
      if (b.state === 'deleted') fail('bad_request', 'use DELETE', { field: 'state' });
      sql.run(Q.notebookSetState, b.state, null, now(a), id);
      touch(a, [id]);
    }
  });
  a.audit(w.person, w.device.id, 'notebook.update', `notebook:${id}`, { title: b.title !== undefined, state: b.state });
  const after = notebookOr404(a, id);
  return json({ id, title: after.title, kind: after.kind, space: after.space_id, level: levelOf(a, after, w.person.id) ?? 'read', state: after.state });
}

/** `DELETE /notebooks/:id`: deletes it. */
export function notebookDelete(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const nb = notebookOr404(a, id);
  requireManage(a, w, nb);
  if (nb.kind === 'part') fail('forbidden', 'a member’s own notebook goes with their membership');
  a.env.sql.tx(() => {
    a.env.sql.run(Q.notebookSetState, 'deleted', now(a), now(a), id);
    touch(a, [id]);
  });
  a.audit(w.person, w.device.id, 'notebook.delete', `notebook:${id}`, { title: nb.title });
  return json({ id, state: 'deleted' });
}

/** `GET /notebooks/:id/grants`: who has been given it. */
export function grantsGet(a: OrgActor, call: Call, id: string): Response {
  const nb = notebookOr404(a, id);
  requireManage(a, call.who!, nb);
  return json({ grants: a.env.sql.all(Q.grantsOf, id) });
}

/** `PUT /notebooks/:id/grants`: gives it to people, or takes it back. */
export function grantsPut(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const nb = notebookOr404(a, id);
  requireManage(a, w, nb);
  const b = bodyOf<{ grants: { subject: string; level: Level }[] }>(call, 'management', 'grants');
  const owner = nb.owner_id ? a.env.sql.one<PersonRow>(Q.personGet, nb.owner_id) : undefined;
  const broken = kindRuleBroken(nb, b.grants, !owner || can(a, owner, 'notebooks.share')) ?? roleGrantBroken(a, b.grants);
  if (broken) fail('forbidden', broken);
  // Who may share, rename and delete is the owner's to say: another manager can use the notebook
  // but cannot add or remove a manager (the app shows the same).
  if (nb.owner_id && w.person.id !== nb.owner_id) {
    const manages = (gs: { subject: string; level: string }[]) => gs.filter((g) => g.level === 'manage').map((g) => g.subject).sort().join(',');
    const before = manages(a.env.sql.all<{ subject: string; level: string }>(Q.grantsOf, id));
    if (manages(b.grants) !== before) fail('forbidden', 'only the owner changes who can manage', { reason: 'owner_only' });
  }
  // A manager may not take their own manage away by accident: at least one manage must remain.
  if (!b.grants.some((g) => g.level === 'manage')) fail('forbidden', 'someone must keep manage');
  const sql = a.env.sql;
  sql.tx(() => {
    sql.run(Q.grantsClear, id);
    for (const g of b.grants) sql.run(Q.grantPut, id, g.subject, g.level, w.person.id, now(a));
    touch(a, [id]);
  });
  a.audit(w.person, w.device.id, 'notebook.grants', `notebook:${id}`, { grants: b.grants.length });
  return json({ grants: sql.all(Q.grantsOf, id) });
}

// ---------------------------------------------------------------- spaces

function spaceOut(a: OrgActor, s: SpaceRow) {
  return {
    id: s.id,
    name: s.name,
    color: s.color,
    layout: s.layout,
    joinMode: s.join_mode,
    joinClosesAt: s.join_closes_at,
    joinLimit: s.join_limit,
    options: JSON.parse(String(s.options)),
    state: s.state,
    collection: s.collection_id ?? null,
    leads: a.env.sql.all<{ person_id: string }>(Q.spaceMembersByRole, s.id, 'lead').map((r) => r.person_id),
    members: Number(a.env.sql.one<{ n: number }>(Q.spaceMemberCount, s.id)!.n),
  };
}

/** `GET /spaces`: the teams this person may see. */
export function spacesList(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const rows = can(a, w.person, 'teams.run') ? a.env.sql.all<SpaceRow>(Q.spacesAll) : a.env.sql.all<SpaceRow>(Q.spacesOfMember, w.person.id);
  return json({ items: rows.map((s) => spaceOut(a, s)), next: null });
}

/** `POST /spaces`: a new team. */
export async function spaceCreate(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireCan(a, w, 'teams.make');
  const b = bodyOf<{ name: string; color: string; layout: 'class' | 'team' | 'team-private'; joinMode?: 'approve' | 'open' }>(call, 'management', 'spaceCreate');
  tooMany(a, w, 'space', MAX_TEAMS_EACH);
  // A class team is a class feature. Existing class teams keep working; new ones wait until the switch is on.
  if (b.layout === 'class' && !classesOn(a)) fail('bad_request', 'class teams are not available', { field: 'layout' });
  const sql = a.env.sql;
  const id = crypto.randomUUID();
  const t = now(a);
  sql.tx(() => {
    sql.run(Q.spaceInsert, id, b.name, b.color, b.layout, b.joinMode ?? 'approve', w.person.id, t, t);
    sql.run(Q.spaceMemberInsert, id, w.person.id, 'lead', w.person.id, t);
    const words = { material: 'Team material', shared: 'Shared' };
    createNotebook(a, crypto.randomUUID(), words.material, 'material', id, null, w.person.id);
    if (b.layout === 'class' || b.layout === 'team') createNotebook(a, crypto.randomUUID(), words.shared, 'shared', id, null, w.person.id);
  });
  const code = await makeCode(a, call.origin, { scope: 'space', spaceId: id, by: w.person.id });
  a.audit(w.person, w.device.id, 'space.create', `space:${id}`, { layout: b.layout });
  return json({ ...spaceOut(a, sql.one<SpaceRow>(Q.spaceGet, id)!), code: { id: code.row.id, short: code.shown, link: code.link } }, 201);
}

/** `GET /spaces/:id`: one team. */
export function spaceGet(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const s = spaceOr404(a, id);
  if (!roleIn(a, id, w.person.id) && !can(a, w.person, 'teams.run')) fail('not_found');
  return json(spaceOut(a, s));
}

/** `PATCH /spaces/:id`: its name, colour, how people join and its options. */
export function spacePatch(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const s = spaceOr404(a, id);
  requireManager(a, w, id);
  const b = call.json<{ name?: string; color?: string; joinMode?: 'approve' | 'open'; joinClosesAt?: number | null; joinLimit?: number | null; options?: Record<string, unknown> }>();
  const next = {
    name: b.name ?? s.name,
    color: b.color ?? s.color,
    joinMode: b.joinMode ?? s.join_mode,
    joinClosesAt: b.joinClosesAt === undefined ? s.join_closes_at : b.joinClosesAt,
    joinLimit: b.joinLimit === undefined ? s.join_limit : b.joinLimit,
    options: b.options ?? JSON.parse(String(s.options)),
  };
  const errors = validate('management', 'space', { ...spaceOut(a, s), name: next.name, color: next.color, joinMode: next.joinMode, joinClosesAt: next.joinClosesAt, joinLimit: next.joinLimit, options: next.options });
  if (errors.length) fail('bad_request', errors[0]);
  a.env.sql.run(Q.spaceUpdate, next.name, next.color, next.joinMode, next.joinClosesAt, next.joinLimit, JSON.stringify(next.options), now(a), id);
  a.audit(w.person, w.device.id, 'space.update', `space:${id}`);
  return json(spaceOut(a, spaceOr404(a, id)));
}

/**
 * `DELETE /spaces/:id` and `POST /spaces/:id/archive` and `POST /spaces/:id/restore`: puts a team away,
 * brings it back or deletes it.
 */
export function spaceState(a: OrgActor, call: Call, id: string, state: 'archived' | 'active' | 'deleted'): Response {
  const w = call.who!;
  const s = a.env.sql.one<SpaceRow>(Q.spaceGet, id);
  if (!s) fail('not_found');
  requireManager(a, w, id);
  if (state === 'deleted' && !isAdmin(w) && roleIn(a, id, w.person.id) !== 'lead') fail('forbidden', 'its leads and admins only');
  a.env.sql.tx(() => {
    a.env.sql.run(Q.spaceSetState, state, state === 'deleted' ? now(a) : null, now(a), id);
    touch(a, notebooksOfSpace(a, id));
  });
  a.audit(w.person, w.device.id, `space.${state === 'active' ? 'restore' : state === 'archived' ? 'archive' : 'delete'}`, `space:${id}`);
  return json(spaceOut(a, a.env.sql.one<SpaceRow>(Q.spaceGet, id)!));
}

/** `POST /spaces/:id/handover`: makes someone else its lead, and this person leaves the lead. */
export function handover(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const s = spaceOr404(a, id);
  requireManager(a, w, id);
  const b = bodyOf<{ to: string; confirm: string }>(call, 'management', 'handover');
  if (b.confirm !== s.name) fail('confirm_required');
  const to = a.env.sql.one<PersonRow>(Q.personGet, b.to);
  if (!to || to.status !== 'active' || !mayLead(a, to)) fail('bad_request', 'to', { field: 'to' });
  notThemselves(a, w, id, to!.id);
  const sql = a.env.sql;
  sql.tx(() => {
    const was = roleIn(a, id, to!.id);
    if (was === 'member') sql.run(Q.spaceMemberSetRole, 'lead', id, to!.id);
    else if (!was) sql.run(Q.spaceMemberInsert, id, to!.id, 'lead', w.person.id, now(a));
    if (roleIn(a, id, w.person.id) === 'lead' && w.person.id !== to!.id) sql.run(Q.spaceMemberEnd, now(a), id, w.person.id);
    touch(a, notebooksOfSpace(a, id));
  });
  a.audit(w.person, w.device.id, 'space.handover', `space:${id}`, { to: to!.id });
  return json(spaceOut(a, spaceOr404(a, id)));
}

// ---------------------------------------------------------------- members

/** `GET /spaces/:id/members`: the people in a team, as far as this person may see them. */
export function members(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  spaceOr404(a, id);
  const mine = roleIn(a, id, w.person.id);
  const runs = mine === 'lead' || can(a, w.person, 'teams.run');
  const sees = runs || (mine === 'member' && can(a, w.person, 'people.see'));
  if (!sees && !mine) fail('not_found');
  const rows = a.env.sql.all<{ person_id: string; space_role: 'lead' | 'member'; nickname: string | null; name: string; member_id: string | null }>(Q.spaceMembers, id);
  // A member who may not see the others sees the leads only (04 §4).
  const visible = sees ? rows : rows.filter((r) => r.space_role === 'lead' || r.person_id === w.person.id);
  return json({
    items: visible.map((r) => ({ person: r.person_id, name: r.name, spaceRole: r.space_role, nickname: r.nickname, memberId: runs ? r.member_id : null, opened: null })),
    next: null,
  });
}

/** `POST /spaces/:id/members`: adds someone who is on the server already. */
export function memberAdd(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const s = spaceOr404(a, id);
  requireManager(a, w, id);
  const b = bodyOf<{ person?: string; memberId?: string; spaceRole: 'lead' | 'member' }>(call, 'management', 'memberAdd');
  const sql = a.env.sql;
  const p = b.person ? sql.one<PersonRow>(Q.personGet, b.person) : sql.one<PersonRow>(Q.personByMemberId, b.memberId!);
  if (!p || p.status !== 'active') fail('not_found');
  notThemselves(a, w, id, p!.id);
  if (b.spaceRole === 'lead' && !mayLead(a, p!)) fail('forbidden', 'a lead must be staff');
  if (roleIn(a, id, p!.id)) fail('already_member');
  sql.tx(() => {
    sql.run(Q.spaceMemberInsert, id, p!.id, b.spaceRole, w.person.id, now(a));
    memberAdded(a, s, p!, b.spaceRole, w.person.id);
  });
  a.audit(w.person, w.device.id, 'space.member-add', `space:${id}`, { person: p!.id, role: b.spaceRole });
  return json({ person: p!.id, name: p!.name, spaceRole: b.spaceRole }, 201);
}

/** `PATCH /spaces/:id/members/:person`: changes someone's role or groups in the team. */
export function memberPatch(a: OrgActor, call: Call, id: string, personId: string): Response {
  const w = call.who!;
  spaceOr404(a, id);
  requireManager(a, w, id);
  const role = roleIn(a, id, personId);
  if (!role) fail('not_found');
  const b = call.json<{ spaceRole?: 'lead' | 'member'; nickname?: string | null }>();
  const sql = a.env.sql;
  sql.tx(() => {
    if (b.nickname !== undefined) {
      if (b.nickname !== null && (typeof b.nickname !== 'string' || b.nickname.length > 120)) fail('bad_request', 'nickname', { field: 'nickname' });
      sql.run(Q.spaceMemberSetNickname, b.nickname, id, personId);
    }
    if (b.spaceRole && b.spaceRole !== role) {
      notThemselves(a, w, id, personId);
      if (role === 'lead') lastLeadGuard(a, id);
      if (b.spaceRole === 'lead' && !mayLead(a, sql.one<PersonRow>(Q.personGet, personId)!)) fail('forbidden', 'a lead must be staff');
      sql.run(Q.spaceMemberSetRole, b.spaceRole, id, personId);
      touch(a, notebooksOfSpace(a, id));
    }
  });
  a.audit(w.person, w.device.id, 'space.member-update', `space:${id}`, { person: personId });
  return json({ person: personId, spaceRole: roleIn(a, id, personId) });
}

function lastLeadGuard(a: OrgActor, spaceId: string): void {
  if (Number(a.env.sql.one<{ n: number }>(Q.spaceLeadCount, spaceId)!.n) <= 1) fail('forbidden', 'the last lead');
}

/** Remove a member (managers), or leave (anyone but the last lead). Their `part` notebook stays for the leads. */
export function memberRemove(a: OrgActor, call: Call, id: string, personId: string): Response {
  const w = call.who!;
  spaceOr404(a, id);
  const self = personId === w.person.id;
  if (!self) requireManager(a, w, id);
  const role = roleIn(a, id, personId);
  if (!role) fail('not_found');
  if (role === 'lead') lastLeadGuard(a, id);
  const affected = new Set([...notebooksOfSpace(a, id), ...notebooksOfPerson(a, personId)]);
  a.env.sql.tx(() => {
    a.env.sql.run(Q.spaceMemberEnd, now(a), id, personId);
    touch(a, affected);
  });
  a.audit(w.person, w.device.id, self ? 'space.leave' : 'space.member-remove', `space:${id}`, { person: personId });
  return json({ removed: personId });
}
