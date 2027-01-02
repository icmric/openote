// Every handler asks one place what a person may do (org/permissions.ts). With no role changed, the answers are
// the ones the checks it replaced gave: written here as they were, and compared for every setting they read.
import { readdirSync, readFileSync } from 'node:fs';
import { describe, expect, it } from 'vitest';
import { can, editsMemberPages, managesServer, mayLead, PERMISSIONS, ticksOf } from '../src/org/permissions.js';
import { defaultFor } from '../src/org/settings.js';
import type { OrgActor } from '../src/org/actor.js';
import type { PersonRow } from '../src/org/rows.js';

type Kind = 'organisation' | 'personal';
const actor = (kind: Kind, set: Record<string, unknown>): OrgActor =>
  ({ org: () => ({ kind }), setting: (k: string) => (k in set ? set[k] : defaultFor(k, kind)), env: { sql: { all: () => [], one: () => undefined } } }) as unknown as OrgActor;
const person = (role: PersonRow['role']) => ({ id: `p-${role}`, role, member_id: null }) as PersonRow;

describe('with no role changed, everyone can do what they could before', () => {
  const bools = [true, false];
  for (const kind of ['organisation', 'personal'] as const) {
    it(`on a server for ${kind}`, () => {
      for (const whoCreates of ['admins', 'leads', 'anyone'])
        for (const others of bools) for (const share of bools) for (const see of bools) for (const edit of bools) {
          const a = actor(kind, {
            'spaces.whoCreates': whoCreates, 'personal.othersMayAdd': others, 'personal.membersMayShare': share,
            'spaces.membersSeeEachOther': see, 'permissions.lead.editMemberPages': edit,
          });
          for (const role of ['admin', 'lead', 'member'] as const) {
            const p = person(role);
            const admin = role === 'admin';
            const was: Record<string, boolean> = {
              'notebooks.make': kind !== 'personal' || admin || others,
              'notebooks.share': !(role === 'member' && !share),
              'teams.make': admin || whoCreates === 'anyone' || (whoCreates === 'leads' && role === 'lead'),
              'people.see': admin || see,
            };
            for (const only of ['teams.run', 'collections.arrange', 'layouts.shared', 'people.letIn', 'people.manage', 'activity.see']) was[only] = admin;
            for (const [what, expected] of Object.entries(was)) expect(can(a, p, what as never), `${role} ${what} ${whoCreates}`).toBe(expected);
            expect(managesServer(a, p)).toBe(admin);
            if (role !== 'member') expect(editsMemberPages(a, p)).toBe(edit);
            // Only a member who can make teams of their own is new to being put in charge of one.
            expect(mayLead(a, p)).toBe(role !== 'member' || whoCreates === 'anyone');
          }
        }
    });
  }

  it('an admin has every permission there is', () => {
    expect([...ticksOf(actor('organisation', {}), person('admin'))]).toEqual([...PERMISSIONS]);
  });
});

describe('roles are asked about in one place', () => {
  // A comparison with a role's name anywhere else is a check that a role somebody makes would be missed by.
  const MAY: Record<string, string> = {
    'permissions.ts': 'the one place',
    'gate.ts': 'isAdmin',
    'approvals.ts': 'who counts as a new admin',
    'manage.ts': 'changing who is an admin',
    'identity.ts': 'what a code makes of a new person',
    'roles.ts': 'writes person.role from the roles someone holds',
    'usage.ts': 'the storage limit of members and of staff',
    'discover.ts': 'staff can find what is open to everyone',
  };
  it('no other file compares a person’s role', () => {
    const dir = new URL('../src/org/', import.meta.url);
    const found = readdirSync(dir).filter((f) => f.endsWith('.ts') && /\.role\s*[!=]==/.test(readFileSync(new URL(f, dir), 'utf8')));
    expect(found.filter((f) => !(f in MAY))).toEqual([]);
  });
});
