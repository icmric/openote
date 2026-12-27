// Where feedback lives (feedback design, 25 Dec 2026). A lead's notes, marks and decisions are never written into a
// member's own pages. Each member has a Feedback notebook the team's leads write and that member reads, and each team
// has a Drafts notebook only its leads can see, where feedback waits until it is sent. Both are ordinary `group`
// notebooks told apart by `purpose`, so they need no new kind and no new permission.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import { classesOr404 } from './classes.js';
import { touch, type NotebookRow } from './access.js';
import { createNotebook } from './spaces.js';
import type { Call } from './gate.js';
import { Q } from './queries.js';
import type { SpaceRow } from './rows.js';

/** The word each notebook is titled with. The app shows its own words; this is only what a list without the app reads. */
const TITLE = { feedback: 'Feedback', drafts: 'Drafts' } as const;

/** `POST /spaces/:id/feedback/:person`: makes, if they are not made yet, this member's Feedback notebook and the team's
 * Drafts notebook, and says which they are. Leads of the team and admins only. Safe to call again. */
export function feedbackEnsure(a: OrgActor, call: Call, spaceId: string, personId: string): Response {
  classesOr404(a);
  const w = call.who!;
  const sql = a.env.sql;
  const found = sql.one<SpaceRow>(Q.spaceGet, spaceId);
  if (!found || found.state === 'deleted') return fail('not_found');
  const space: SpaceRow = found;
  const mine = sql.one<{ space_role: 'lead' | 'member' }>(Q.spaceMembership, spaceId, w.person.id)?.space_role;
  if (w.person.role !== 'admin' && mine !== 'lead') fail('forbidden');
  const theirs = sql.one<{ space_role: 'lead' | 'member' }>(Q.spaceMembership, spaceId, personId)?.space_role;
  if (theirs !== 'member') fail('bad_request', 'not a member of this team', { field: 'person' });
  const person = sql.one<{ name: string }>('SELECT name FROM person WHERE id = ?', personId)!;
  const result = sql.tx(() => {
    let feedback: NotebookRow | undefined = sql.one<NotebookRow>(Q.notebookByPurpose, spaceId, 'feedback', personId);
    let drafts: NotebookRow | undefined = sql.one<NotebookRow>(Q.notebookByPurpose, spaceId, 'drafts', null);
    if (!feedback) {
      feedback = createNotebook(a, crypto.randomUUID(), `${person.name} · ${TITLE.feedback}`, 'group', spaceId, personId, w.person.id);
      sql.run(Q.notebookSetPurpose, 'feedback', feedback.id);
      // The member reads; leads already have their level from the group kind.
      sql.run(Q.grantPut, feedback.id, `person:${personId}`, 'read', w.person.id, a.env.clock.now());
      touch(a, [feedback.id]);
    }
    if (!drafts) {
      drafts = createNotebook(a, crypto.randomUUID(), `${space.name} · ${TITLE.drafts}`, 'group', spaceId, null, w.person.id);
      sql.run(Q.notebookSetPurpose, 'drafts', drafts.id);
    }
    return { feedback: feedback!.id, drafts: drafts!.id };
  });
  return json(result);
}
