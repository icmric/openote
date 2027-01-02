// What a person may do on this server, decided in ONE place (docs/server/30-roles.md). A handler asks
// `can` or `requireCan` for one named permission and never looks at the name of anybody's role.
//
// What stays with admins for good is not here: making admins, making and giving roles, sign-in, updates,
// backups, going back, archives, mail and signing everyone out ask `isAdmin`/`requireAdmin` in gate.ts.
import { fail } from '../http/errors.js';
import type { OrgActor } from './actor.js';
import type { Who } from './gate.js';
import type { PersonRow } from './rows.js';

export const PERMISSIONS = [
  /** Make a notebook of their own here. */
  'notebooks.make',
  /** Share the notebooks they own, or let others find them. */
  'notebooks.share',
  'teams.make',
  /** Rename any team, change who is in it and how people join. It does not open its notebooks. */
  'teams.run',
  /** Write on a member's own pages, in the teams they lead. */
  'members.edit',
  'collections.arrange',
  'layouts.shared',
  /** Find anyone on the server by name. */
  'people.see',
  /** Answer the people waiting to join a team, and make a team's join code. */
  'people.letIn',
  /** The list of people with their addresses and devices: suspend, sign a device out, make a sign-in code. */
  'people.manage',
  'activity.see',
] as const;
export type Permission = (typeof PERMISSIONS)[number];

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

/** Everything [p] may do. An admin may do all of it. */
export function ticksOf(a: OrgActor, p: PersonRow): ReadonlySet<Permission> {
  if (p.role === 'admin') return new Set(PERMISSIONS);
  return presetTicks(a, p.role === 'lead' ? 'lead' : 'member');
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
  const t = ticksOf(a, p);
  return (['people.manage', 'people.letIn', 'teams.run', 'collections.arrange', 'activity.see'] as const).some((x) => t.has(x));
};

/** Whether [p] may be put in charge of a team: a member may not, unless they can make teams themselves. */
export const mayLead = (a: OrgActor, p: PersonRow): boolean => p.role !== 'member' || can(a, p, 'teams.make');

/**
 * Whether [w] may act on [p]: suspend them, sign a device out, or make a code that signs in as them. Never on
 * an admin, and never on someone who can do a thing [w] cannot, because a sign-in code is that person.
 */
export function mayActOn(a: OrgActor, w: Who, p: PersonRow): boolean {
  if (w.person.role === 'admin') return true; // admins acting on admins have rules of their own (manage.ts)
  if (p.role === 'admin') return false;
  const mine = ticksOf(a, w.person);
  return [...ticksOf(a, p)].every((t) => mine.has(t));
}
