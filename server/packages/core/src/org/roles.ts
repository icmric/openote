// Roles (docs/server/30-roles.md): a name, what is ticked on it, and the collections it opens. An organisation makes its
// own; five come with the server. A person can hold several and they only add up. Everything here is for admins,
// except two things: whoever may share reads the names, and the owner of a notebook agrees to a role opening it.
//
// `person.role` stays what older apps and builds read: `admin` is the truth, `lead` is anyone whose roles can make or
// run teams, and `member` is everyone else. `setRoles` is the one place that writes either.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import { classesOn } from './classes.js';
import { bodyOf, isAdmin, requireAdmin, type Call } from './gate.js';
import { Q } from './queries.js';
import type { PersonRow, RoleRow } from './rows.js';
import { notebooksInCollection, notebooksOfPerson, notebooksOfRole, openingsOf, openLevel, touch, type NotebookRow, type Opening } from './access.js';
import { can, givenRoles, hasRoles, holdersOf, isPermission, PERMISSIONS, rolesOf, ticksIn, type Permission } from './permissions.js';
import { putSetting } from './settings.js';

const MAX_ROLES = 100;
const MAX_OPENS = 200;
const MAX_PER_PERSON = 20;
const MAX_DOMAINS = 200;
/** The two every server has: someone with no other role holds one of them. */
const EVERYDAY: readonly string[] = ['lead', 'member'];

/** Everything but what stays with admins. A Manager looks after people and teams and opens nobody's pages. */
const MANAGER: readonly Permission[] = PERMISSIONS.filter((p) => p !== 'members.edit');

const now = (a: OrgActor) => a.env.clock.now();

function requireOrg(a: OrgActor): void {
  if (!hasRoles(a)) fail('forbidden', 'roles are for an organisation', { reason: 'personal' });
}

/** The roles a server starts with, written the first time roles are looked at (an archive from before them has none). */
function ensureRoles(a: OrgActor): void {
  const sql = a.env.sql;
  if (sql.one(Q.roleGet, 'member')) return;
  const t = now(a);
  sql.tx(() => {
    for (const [id, ticks] of [['manager', MANAGER], ['lead', null], ['member', null], ['guest', []]] as const) {
      if (!sql.one(Q.roleGet, id)) sql.run(Q.roleInsert, id, null, ticks && JSON.stringify(ticks), null, t, t);
    }
  });
}

function roleOr404(a: OrgActor, id: string): RoleRow {
  ensureRoles(a);
  const r = a.env.sql.one<RoleRow>(Q.roleGet, id);
  if (!r) fail('not_found');
  return r!;
}

/** What someone whose only extra is this role is to a build that knows three: in charge of teams, or not. */
function baseOf(a: OrgActor, r: RoleRow): 'lead' | 'member' {
  if (r.id === 'lead' || r.id === 'member') return r.id;
  const t = ticksIn(a, r);
  return t.has('teams.make') || t.has('teams.run') ? 'lead' : 'member';
}

// ---------------------------------------------------------------- giving roles

/**
 * Gives [personId] exactly these roles, and sends every notebook that changes for them. Nobody is left with none:
 * an empty list is the everyday member. An admin stays an admin, with these besides.
 */
export function setRoles(a: OrgActor, personId: string, ids: string[], by: string | null): void {
  const sql = a.env.sql;
  ensureRoles(a);
  sql.tx(() => {
    const p = sql.one<PersonRow>(Q.personGet, personId)!;
    const before = notebooksOfPerson(a, personId);
    const roles = [...new Set(ids)].map((id) => roleOr404(a, id));
    const base = p.role === 'admin' ? 'admin' : roles.some((r) => baseOf(a, r) === 'lead') ? 'lead' : 'member';
    sql.run(Q.rolePersonClear, personId);
    if (base !== p.role) sql.run(Q.personSetRole, base, now(a), personId);
    // The everyday role alone needs no row: it is what someone with none has.
    if (!(roles.length === 1 && roles[0]!.id === base)) for (const r of roles) sql.run(Q.rolePersonPut, personId, r.id, base, by, now(a));
    touch(a, new Set([...before, ...notebooksOfPerson(a, personId)]));
  });
}

/** Lets an existing member in as staff too (a staff code), keeping the roles they were given. */
export function addLead(a: OrgActor, p: PersonRow, by: string | null): void {
  setRoles(a, p.id, [...givenRoles(a, p), 'lead'], by);
}

/** The role new people get: what an admin chose, or a member when that role is gone. */
export function defaultRole(a: OrgActor): string {
  const id = a.setting<string>('roles.default');
  return a.env.sql.one(Q.roleGet, id) ? id : 'member';
}

/**
 * The role of someone who has just joined for the first time. [email] is an address their sign-in vouches for; the
 * part after its @ must be exactly one an admin listed. Later changes by an admin are never undone by this.
 */
export function firstRole(a: OrgActor, personId: string, email: string | null): void {
  if (!hasRoles(a)) return;
  const domain = email ? email.slice(email.lastIndexOf('@') + 1).toLowerCase() : '';
  const rule = domain ? a.env.sql.one<{ role_id: string }>(Q.domainGet, domain)?.role_id : undefined;
  const id = rule ?? defaultRole(a);
  if (id !== 'member') setRoles(a, personId, [id], null);
}

// ---------------------------------------------------------------- the list

const opensOf = (a: OrgActor, id: string) => a.env.sql.all<{ collection_id: string; level: string }>(Q.roleOpens, id).map((r) => ({ collection: r.collection_id, level: r.level }));

const roleOut = (a: OrgActor, r: RoleRow) => ({
  id: r.id,
  name: r.name,
  can: [...ticksIn(a, r)],
  people: holdersOf(a, r.id).length,
  opens: opensOf(a, r.id),
  removable: !EVERYDAY.includes(r.id),
});

/**
 * `GET /org/roles`: for an admin every role with what it does; for whoever looks after people, lets them in or shares
 * notebooks, the names to choose from.
 */
export function rolesList(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireOrg(a);
  const full = isAdmin(w);
  if (!full && !can(a, w.person, 'notebooks.share') && !can(a, w.person, 'people.manage')) fail('forbidden');
  ensureRoles(a);
  const rows = a.env.sql.all<RoleRow>(Q.rolesAll);
  return json({
    items: rows.map((r) => (full ? roleOut(a, r) : { id: r.id, name: r.name, people: holdersOf(a, r.id).length })),
    ...(full
      ? {
          default: defaultRole(a),
          admins: a.env.sql.all(Q.adminsActive).length,
          // What can be ticked here. Writing on members' pages belongs to the parked class features.
          permissions: PERMISSIONS.filter((p) => p !== 'members.edit' || classesOn(a)),
        }
      : {}),
  });
}

// ---------------------------------------------------------------- making and changing one

interface RoleBody {
  name?: string | null;
  can?: string[];
  opens?: { collection: string; level: 'read' | 'write' }[];
}

/** What was asked for, checked whole before any of it is written. */
function checked(a: OrgActor, call: Call, r: RoleRow | null): { name: string | null; ticks: Permission[] | null; opens: NonNullable<RoleBody['opens']> | null } {
  const b = bodyOf<RoleBody>(call, 'management', 'rolePut');
  let name = r?.name ?? null;
  if (b.name !== undefined) {
    name = b.name === null ? null : b.name.trim();
    const builtIn = r !== null && r.created_by === null;
    if (name === '' || (name === null && !builtIn)) fail('bad_request', 'a role needs a name', { field: 'name' });
    const same = name?.toLowerCase();
    if (same && a.env.sql.all<RoleRow>(Q.rolesAll).some((x) => x.id !== r?.id && x.name?.toLowerCase() === same)) fail('bad_request', 'another role has this name', { field: 'name', reason: 'taken' });
  } else if (r === null) fail('bad_request', 'a role needs a name', { field: 'name' });
  const odd = b.can?.find((t) => !isPermission(t));
  if (odd !== undefined) fail('bad_request', `${odd} is not a permission here`, { field: 'can' });
  const opens = b.opens ?? null;
  if (opens) {
    if (opens.length > MAX_OPENS || new Set(opens.map((o) => o.collection)).size !== opens.length) fail('bad_request', 'each collection once', { field: 'opens' });
    for (const o of opens) if (!a.env.sql.one(Q.collectionGet, o.collection)) fail('not_found', 'no such collection', { field: 'opens' });
  }
  return { name, ticks: (b.can as Permission[] | undefined) ?? null, opens };
}

function putOpens(a: OrgActor, id: string, opens: NonNullable<RoleBody['opens']>, by: string): void {
  const sql = a.env.sql;
  const before = opensOf(a, id);
  sql.run(Q.roleOpensClear, id);
  for (const o of opens) sql.run(Q.roleOpensPut, o.collection, id, o.level, by, now(a));
  const key = (o: { collection: string; level: string }) => `${o.collection} ${o.level}`;
  const was = new Set(before.map(key));
  const is = new Set(opens.map(key));
  const changed = new Set([...before.filter((o) => !is.has(key(o))), ...opens.filter((o) => !was.has(key(o)))].map((o) => o.collection));
  touch(a, new Set([...changed].flatMap((c) => notebooksInCollection(a, c))));
}

/** `POST /org/roles`: a new role. Nothing is ticked and nothing opens unless it says so. */
export function roleCreate(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  requireOrg(a);
  ensureRoles(a);
  const b = checked(a, call, null);
  const sql = a.env.sql;
  if (sql.all(Q.rolesAll).length >= MAX_ROLES) fail('bad_request', 'too many roles', { reason: 'limit' });
  const id = crypto.randomUUID();
  const t = now(a);
  sql.tx(() => {
    sql.run(Q.roleInsert, id, b.name, JSON.stringify(b.ticks ?? []), w.person.id, t, t);
    if (b.opens) putOpens(a, id, b.opens, w.person.id);
  });
  a.audit(w.person, w.device.id, 'role.create', `role:${id}`, { name: b.name, can: b.ticks ?? [], opens: b.opens ?? [] });
  return json(roleOut(a, roleOr404(a, id)), 201);
}

/** `PATCH /org/roles/:id`: its name, its ticks or what it opens. In force for everyone who holds it before this answers. */
export function rolePatch(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireAdmin(w);
  requireOrg(a);
  if (id === 'admin') fail('forbidden', 'an admin can do everything', { reason: 'fixed' });
  const r = roleOr404(a, id);
  const b = checked(a, call, r);
  const sql = a.env.sql;
  const was = ticksIn(a, r);
  sql.tx(() => {
    const held = sql.all<{ person_id: string }>(Q.rolePersonsOf, id).map((x) => x.person_id);
    // Read before anything changes: whose roles are in force is decided by what they were.
    const holders = held.map((p) => ({ p, roles: givenRoles(a, sql.one<PersonRow>(Q.personGet, p)!) })).filter((x) => x.roles.includes(id));
    sql.run(Q.roleUpdate, b.name, b.ticks ? JSON.stringify([...new Set(b.ticks)]) : r.can, now(a), id);
    const after = roleOr404(a, id);
    if (baseOf(a, after) !== baseOf(a, r)) for (const h of holders) setRoles(a, h.p, h.roles, w.person.id);
    if (b.ticks) settle(a, id, was, ticksIn(a, after), w.person.id);
    if (b.opens) putOpens(a, id, b.opens, w.person.id);
  });
  a.audit(w.person, w.device.id, 'role.update', `role:${id}`, { ...(b.name !== r.name ? { name: b.name } : {}), ...(b.ticks ? { can: b.ticks } : {}), ...(b.opens ? { opens: b.opens } : {}) });
  return json(roleOut(a, roleOr404(a, id)));
}

/**
 * Three of the everyday ticks are also settings, which notebooks and older builds read: they are kept the same. And the
 * notebooks are told of the two that change what happens inside them.
 */
function settle(a: OrgActor, id: string, was: Set<Permission>, is: Set<Permission>, by: string): void {
  const mirror = (key: string, p: Permission) => {
    if (a.setting<boolean>(key) !== is.has(p)) putSetting(a.env.sql, key, is.has(p), by, now(a));
  };
  if (id === 'member') {
    mirror('spaces.membersSeeEachOther', 'people.see');
    mirror('personal.membersMayShare', 'notebooks.share');
  }
  if (id === 'lead') mirror('permissions.lead.editMemberPages', 'members.edit');
  const changed = (p: Permission) => was.has(p) !== is.has(p);
  if (changed('members.edit') || (id === 'member' && changed('people.see'))) touch(a, a.env.sql.all<{ id: string }>(Q.notebooksAll).map((r) => r.id));
}

/** The old switch for leads writing on members' pages was used: the Team lead role says the same. */
export function leadsMayEdit(a: OrgActor, on: boolean): void {
  const r = a.env.sql.one<RoleRow>(Q.roleGet, 'lead');
  if (!r || r.can === null) return;
  const t = ticksIn(a, r);
  if (on) t.add('members.edit');
  else t.delete('members.edit');
  a.env.sql.run(Q.roleUpdate, r.name, JSON.stringify([...t]), now(a), 'lead');
}

/** `DELETE /org/roles/:id`: the role goes and so does what it opened. Nobody who held it goes: left with none, they are a member. */
export function roleDelete(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireAdmin(w);
  requireOrg(a);
  if (id === 'admin' || EVERYDAY.includes(id)) fail('forbidden', 'this role stays', { reason: 'fixed' });
  const r = roleOr404(a, id);
  const sql = a.env.sql;
  // Taking it away would quietly change what new people get, perhaps to something wider.
  if (defaultRole(a) === id || sql.all<{ role_id: string }>(Q.domainsAll).some((d) => d.role_id === id)) fail('bad_request', 'new people get this role', { reason: 'in_use' });
  sql.tx(() => {
    const opened = notebooksOfRole(a, id);
    for (const { person_id } of sql.all<{ person_id: string }>(Q.rolePersonsOf, id)) {
      setRoles(a, person_id, givenRoles(a, sql.one<PersonRow>(Q.personGet, person_id)!).filter((x) => x !== id), w.person.id);
    }
    sql.run(Q.roleOpensClear, id);
    sql.run(Q.agreedClearRole, id);
    sql.run(Q.grantsClearSubject, `role:${id}`);
    sql.run(Q.roleDelete, id);
    touch(a, opened);
  });
  a.audit(w.person, w.device.id, 'role.delete', `role:${id}`, { name: r.name });
  return json({ ok: true });
}

// ---------------------------------------------------------------- who gets them

/** `PUT /org/people/:id/roles` `{roles}`: exactly these. Making someone an admin, or not one, is another route with rules of its own. */
export function personRolesPut(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireAdmin(w);
  requireOrg(a);
  const b = bodyOf<{ roles: string[] }>(call, 'management', 'personRolesPut');
  const p = a.env.sql.one<PersonRow>(Q.personGet, id);
  if (!p || p.status === 'erased' || !rolesOf(a, p).length) fail('not_found');
  const ids = [...new Set(b.roles)].filter((r) => r !== 'admin');
  if (b.roles.includes('admin') !== (p!.role === 'admin')) fail('bad_request', 'admins are made elsewhere', { field: 'roles', reason: 'admin' });
  if (ids.length > MAX_PER_PERSON) fail('bad_request', 'too many roles', { field: 'roles' });
  for (const r of ids) roleOr404(a, r);
  const from = rolesOf(a, p!);
  setRoles(a, id, ids, w.person.id);
  const to = rolesOf(a, a.env.sql.one<PersonRow>(Q.personGet, id)!);
  a.audit(w.person, w.device.id, 'person.roles', `person:${id}`, { from, to });
  return json({ person: id, roles: to });
}

/** `PUT /org/roles/default` `{role}`: what new people get. Never admin. */
export function defaultPut(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  requireOrg(a);
  const { role } = call.json<{ role?: unknown }>();
  if (typeof role !== 'string' || role === 'admin') fail('bad_request', 'a role other than admin', { field: 'role' });
  const r = roleOr404(a, role as string);
  putSetting(a.env.sql, 'roles.default', r.id, w.person.id, now(a));
  a.audit(w.person, w.device.id, 'role.default', `role:${r.id}`);
  return json({ default: r.id });
}

const rulesOut = (a: OrgActor) => json({ items: a.env.sql.all<{ domain: string; role_id: string }>(Q.domainsAll).map((d) => ({ domain: d.domain, role: d.role_id })), default: defaultRole(a) });

/** `GET /org/sign-in/rules`: which role an email address gives someone who joins. */
export function rulesGet(a: OrgActor, call: Call): Response {
  requireAdmin(call.who!);
  requireOrg(a);
  ensureRoles(a);
  return rulesOut(a);
}

/** `PUT /org/sign-in/rules` `{items: [{domain, role}]}`: all of them at once. Only people who join after this are affected. */
export function rulesPut(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  requireOrg(a);
  const b = bodyOf<{ items: { domain: string; role: string }[] }>(call, 'management', 'signinRulesPut');
  const items = b.items.map((i) => ({ domain: i.domain.trim().toLowerCase().replace(/^@/, ''), role: i.role }));
  if (items.length > MAX_DOMAINS) fail('bad_request', 'too many', { field: 'items' });
  for (const i of items) {
    if (!/^(?=.{1,253}$)[a-z0-9-]+(\.[a-z0-9-]+)+$/.test(i.domain)) fail('bad_request', 'not the end of an email address', { field: 'domain' });
    if (i.role === 'admin') fail('bad_request', 'never admin', { field: 'role' });
    roleOr404(a, i.role);
  }
  if (new Set(items.map((i) => i.domain)).size !== items.length) fail('bad_request', 'each address once', { field: 'domain' });
  a.env.sql.tx(() => {
    a.env.sql.run(Q.domainsClear);
    for (const i of items) a.env.sql.run(Q.domainPut, i.domain, i.role, w.person.id, now(a));
  });
  a.audit(w.person, w.device.id, 'signin.rules', `org:${a.org().id}`, { items });
  return rulesOut(a);
}

// ---------------------------------------------------------------- a notebook and the roles that open it

const agreedOut = (o: Opening) => ({ role: o.role, level: o.level, agreed: openLevel(o) });

/**
 * `PUT /notebooks/:id/collection/agree` `{roles: [{role, level}]}`: the owner of a notebook says which roles may open it
 * because of the collection it is in, and how far. It names what they were shown, so a role that came or was widened
 * since still waits. An empty list takes it back.
 */
export function agreePut(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const sql = a.env.sql;
  const nb = sql.one<NotebookRow>(Q.notebookGet, id);
  if (!nb || nb.state === 'deleted' || nb.kind !== 'personal' || nb.owner_id !== w.person.id) fail('not_found');
  const b = bodyOf<{ roles: { role: string; level: 'read' | 'write' }[] }>(call, 'management', 'notebookAgree');
  const open = new Map(openingsOf(a, nb!).map((o) => [o.role, o]));
  if (new Set(b.roles.map((r) => r.role)).size !== b.roles.length) fail('bad_request', 'each role once', { field: 'roles' });
  for (const r of b.roles) {
    const o = open.get(r.role);
    // No further than it opens now: they cannot agree to what they have not been asked.
    if (!o || (r.level === 'write' && o.level === 'read')) fail('bad_request', 'that role does not open it that far', { field: 'roles' });
  }
  sql.tx(() => {
    sql.run(Q.agreedClear, id);
    for (const r of b.roles) sql.run(Q.agreedPut, id, r.role, r.level, w.person.id, now(a));
    touch(a, [id]);
  });
  a.audit(w.person, w.device.id, 'notebook.agree', `notebook:${id}`, { roles: b.roles });
  return json({ roles: openingsOf(a, sql.one<NotebookRow>(Q.notebookGet, id)!).map(agreedOut) });
}

/** The roles that have a notebook, for its people list: shared with by name, or through its collection. */
export function rolesWith(a: OrgActor, nb: NotebookRow) {
  const sql = a.env.sql;
  const name = (id: string) => sql.one<RoleRow>(Q.roleGet, id)?.name ?? null;
  const shared = sql
    .all<{ subject: string; level: string }>(Q.grantsOf, nb.id)
    .filter((g) => g.subject.startsWith('role:'))
    .map((g) => ({ role: g.subject.slice(5), level: g.level, via: 'share' as const, agreed: g.level as string | null, collection: null as string | null }));
  const opened = openingsOf(a, nb).map((o) => ({ ...agreedOut(o), via: 'collection' as const, collection: o.collection }));
  return [...shared, ...opened].map((r) => ({ ...r, name: name(r.role), people: holdersOf(a, r.role).length }));
}

/** Why a set of grants names a role it may not, or null: only an organisation's own, and never admin. */
export function roleGrantBroken(a: OrgActor, grants: { subject: string }[]): string | null {
  const ids = grants.filter((g) => g.subject.startsWith('role:')).map((g) => g.subject.slice(5));
  if (!ids.length) return null;
  if (!hasRoles(a)) return 'roles are for an organisation';
  ensureRoles(a);
  return ids.every((id) => a.env.sql.one(Q.roleGet, id)) ? null : 'no such role';
}
