// What a person may do on this server, decided in ONE place (docs/server/30-roles.md). A handler asks
// `can` or `requireCan` for one named permission and never looks at the name of anybody's role.
//
// What stays with admins for good is not here: making admins, making and giving roles, sign-in, updates,
// backups, going back, archives, mail and signing everyone out ask `isAdmin`/`requireAdmin` in gate.ts.
import { fail } from '../http/errors.js';
import type { OrgActor } from './actor.js';
import type { Who } from './gate.js';
import { Q } from './queries.js';
import type { CodeRow, PersonRow, RoleRow } from './rows.js';

interface Meaning {
  /** Gives someone something to manage, so the server's own pages open for them too (docs/server/31). */
  manages: boolean;
  /** Ticked on the Manager role a new server starts with. A server that has its roles already keeps them as they are. */
  manager: boolean;
}

/** Every permission. What a new one means is said here; docs/server/29 has the rest of what it needs. */
const MEANS = {
  /** Make a notebook of their own here. */
  'notebooks.make': { manages: false, manager: true },
  /** Share the notebooks they own, or let others find them. */
  'notebooks.share': { manages: false, manager: true },
  'teams.make': { manages: false, manager: true },
  /** Rename any team, change who is in it and how people join. It does not open its notebooks. */
  'teams.run': { manages: true, manager: true },
  /** Write on a member's own pages, in the teams they lead. A Manager opens nobody's pages. */
  'members.edit': { manages: false, manager: false },
  'collections.arrange': { manages: true, manager: true },
  'layouts.shared': { manages: false, manager: true },
  /** Find anyone on the server by name. */
  'people.see': { manages: false, manager: true },
  /** Answer the people waiting to join a team, and make a team's join code. */
  'people.letIn': { manages: true, manager: true },
  /** The list of people with their addresses and devices: suspend, sign a device out, make a sign-in code. */
  'people.manage': { manages: true, manager: true },
  'activity.see': { manages: true, manager: true },
} as const satisfies Record<string, Meaning>;
export type Permission = keyof typeof MEANS;
export const PERMISSIONS = Object.keys(MEANS) as readonly Permission[];
/** What the Manager role starts with: looking after people and teams. */
export const MANAGER = PERMISSIONS.filter((p) => MEANS[p].manager);

const KNOWN: ReadonlySet<string> = new Set(PERMISSIONS);
export const isPermission = (v: unknown): v is Permission => typeof v === 'string' && KNOWN.has(v);

/** What the two everyday roles can do while nobody has changed them: as this server's settings say. */
export function presetTicks(a: OrgActor, role: 'lead' | 'member'): Set<Permission> {
  const personal = a.org().kind === 'personal';
  const lead = role === 'lead';
  const makesTeams = a.setting<string>('spaces.whoCreates');
  const on = new Set<Permission>();
  const tick = (p: Permission, yes: boolean) => void (yes && on.add(p));
  // A personal server is the owner's: others add notebooks only when the owner lets them.
  tick('notebooks.make', !personal || a.setting<boolean>('personal.othersMayAdd'));
  tick('notebooks.share', lead || a.setting<boolean>('personal.membersMayShare'));
  tick('teams.make', makesTeams === 'anyone' || (lead && makesTeams === 'leads'));
  tick('members.edit', (lead || makesTeams === 'anyone') && a.setting<boolean>('permissions.lead.editMemberPages'));
  tick('people.see', a.setting<boolean>('spaces.membersSeeEachOther'));
  return on;
}

// ---------------------------------------------------------------- whose roles

/** Roles are an organisation's. On a personal server there are only its owner and the people they share with. */
export const hasRoles = (a: OrgActor): boolean => a.org().kind !== 'personal';
/** Whoever opened a share link in a browser: a row in `person`, but nobody on this server. They hold no role. */
const isLinkViewer = (p: PersonRow): boolean => p.member_id?.startsWith('link:') === true;

/** What is ticked on a stored role. A tick this build does not know gives nothing. */
export function ticksIn(a: OrgActor, role: { id: string; can: string | null }): Set<Permission> {
  if (role.can === null) return role.id === 'lead' || role.id === 'member' ? presetTicks(a, role.id) : new Set();
  const v = JSON.parse(role.can) as unknown;
  return new Set(Array.isArray(v) ? v.filter(isPermission) : []);
}

const given = (a: OrgActor, p: PersonRow) => a.env.sql.all<{ id: string; can: string | null }>(Q.roleCans, p.id, p.role);

/** The roles somebody gave [p]; none when they have just the everyday one. */
export const givenRoles = (a: OrgActor, p: PersonRow): string[] => (hasRoles(a) ? given(a, p).map((r) => r.id) : []);

/** Every role [p] holds, as ids. Someone given none has the one `person.role` names. An admin's `admin` comes first. */
export function rolesOf(a: OrgActor, p: PersonRow): string[] {
  if (isLinkViewer(p)) return [];
  const ids = givenRoles(a, p);
  return p.role === 'admin' ? ['admin', ...ids] : ids.length ? ids : [p.role];
}

/** The active people who hold role [id]; with [only], just whether that one person does. */
export function holdersOf(a: OrgActor, id: string, only?: string): string[] {
  if (!hasRoles(a)) return [];
  if (only !== undefined) {
    const p = a.env.sql.one<PersonRow>(Q.personGet, only);
    return p && p.status === 'active' && rolesOf(a, p).includes(id) ? [only] : [];
  }
  const ids = a.env.sql.all<{ id: string }>(Q.roleHolders, id).map((r) => r.id);
  if (id === 'lead' || id === 'member') ids.push(...a.env.sql.all<{ id: string }>(Q.roleHoldersByDefault, id).map((r) => r.id));
  return ids;
}

/** Everything [p] may do: what any one of their roles allows. An admin may do all of it. */
export function ticksOf(a: OrgActor, p: PersonRow): ReadonlySet<Permission> {
  if (p.role === 'admin') return new Set(PERMISSIONS);
  if (isLinkViewer(p)) return new Set();
  const roles = hasRoles(a) ? given(a, p) : [];
  if (roles.length) return new Set(roles.flatMap((r) => [...ticksIn(a, r)]));
  const everyday = p.role === 'lead' ? 'lead' : 'member';
  return ticksIn(a, (hasRoles(a) && a.env.sql.one<RoleRow>(Q.roleGet, everyday)) || { id: everyday, can: null });
}

export const can = (a: OrgActor, p: PersonRow, what: Permission): boolean => p.role === 'admin' || ticksOf(a, p).has(what);

/** Whether [p] may write on the pages of members of a team they lead. Being an admin does not give it by itself:
 * an admin who leads a team edits pages when team leads may. */
export const editsMemberPages = (a: OrgActor, p: PersonRow): boolean => (p.role === 'admin' ? presetTicks(a, 'lead') : ticksOf(a, p)).has('members.edit');

/** Stops a request the caller's roles do not allow. */
export function requireCan(a: OrgActor, w: Who, what: Permission): void {
  if (!can(a, w.person, what)) fail('forbidden', `needs ${what}`, { reason: 'role' });
}

/** Whether [p] has anything to manage here: who the server's own pages open for. */
export const managesServer = (a: OrgActor, p: PersonRow): boolean => {
  if (p.role === 'admin') return true;
  return [...ticksOf(a, p)].some((t) => MEANS[t].manages);
};

/** Whether [p], who is no admin, can open any team to others. An open team's code does not let them in by itself: somebody else does. */
export const opensTeams = (a: OrgActor, p: PersonRow): boolean => p.role !== 'admin' && (can(a, p, 'teams.run') || can(a, p, 'people.letIn'));

/** Whether [p] may be put in charge of a team: a member may not, unless they can make teams themselves. */
export const mayLead = (a: OrgActor, p: PersonRow): boolean => p.role !== 'member' || can(a, p, 'teams.make');

/**
 * Whether [w] may act on [p]: suspend them, sign a device out, or make a code that signs in as them. Never on
 * an admin, and never on someone who can do a thing [w] cannot, because a sign-in code is that person.
 */
export function mayActOn(a: OrgActor, w: Pick<Who, 'person'>, p: PersonRow): boolean {
  if (w.person.role === 'admin') return true; // admins acting on admins have rules of their own (manage.ts)
  if (p.role === 'admin') return false;
  const mine = ticksOf(a, w.person);
  return [...ticksOf(a, p)].every((t) => mine.has(t)) && opensNoMore(a, w.person, p);
}

/** Whether [w] may make a code that signs in as [p]: whoever looks after people, and a lead for members of their teams. */
export const maySignInAs = (a: OrgActor, w: Pick<Who, 'person'>, p: PersonRow): boolean =>
  can(a, w.person, 'people.manage') || (w.person.role === 'lead' && p.role === 'member' && a.env.sql.one(Q.isLeadOfMember, w.person.id, p.id) !== undefined);

/**
 * Whether a sign-in code somebody else made still stands. It is asked again when the code is used, a day later perhaps:
 * the person may have been given more since, or be an admin now, or its maker may look after nobody any more.
 */
export function signInCodeStands(a: OrgActor, code: CodeRow, p: PersonRow): boolean {
  const maker = code.created_by !== p.id ? a.env.sql.one<PersonRow>(Q.personGet, code.created_by) : undefined;
  if (!maker) return true; // their own, or one the server made after a sign-in or a recovery code
  if (p.role === 'admin' && (p.admin_since ?? 0) > code.created_at) return false;
  return maker.status === 'active' && maySignInAs(a, { person: maker }, p) && mayActOn(a, { person: maker }, p);
}

const opened = (a: OrgActor, p: PersonRow) =>
  hasRoles(a) ? rolesOf(a, p).flatMap((id) => a.env.sql.all<{ collection_id: string; level: string }>(Q.roleOpens, id)) : [];

/** Whether everything [p]'s roles open, [me] could open too, at least as far. */
function opensNoMore(a: OrgActor, me: PersonRow, p: PersonRow): boolean {
  const theirs = opened(a, p);
  if (!theirs.length) return true;
  const mine = opened(a, me);
  return theirs.every((t) => {
    const parent = a.env.sql.one<{ parent_id: string | null }>(Q.collectionGet, t.collection_id)?.parent_id;
    return mine.some((m) => (m.collection_id === t.collection_id || m.collection_id === parent) && (m.level === 'write' || t.level === 'read'));
  });
}
