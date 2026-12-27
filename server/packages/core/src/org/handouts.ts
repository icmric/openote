// Hand-outs (Eric, 25 Dec 2026): a team lead hands out a page of the team's material. Each member's own device
// makes its own copy in My work and reports how it is going; the server only keeps this record, so it never
// writes into anyone's notebook. A copy that has not been reported is "not collected", which is not the same
// as "not started". Hand-in is a status, not a lock; locking is a choice made for one hand-out.
import { fail } from '../http/errors.js';
import { INTERNAL_PREFIX } from '../internal.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import type { Call, Who } from './gate.js';
import { Q } from './queries.js';
import type { NotebookRow } from './access.js';
import type { SpaceRow } from './rows.js';
import { classesOr404 } from './classes.js';

type HandoutRow = {
  id: string; space_id: string; notebook_id: string; page_id: string; title: string; audience: string | null;
  hand_in: number; lock_on_hand_in: number; version: number; state: string; created_by: string; created_at: number; updated_at: number;
  reviewer: string | null;
};
type CopyRow = { handout_id: string; person_id: string; state: 'collected' | 'working' | 'handed_in' | 'changed' | 'returned'; version: number; page_id: string | null; updated_at: number; snapshot: string | null };

const isAdmin = (w: Who) => w.person.role === 'admin';
const roleIn = (a: OrgActor, spaceId: string, personId: string) =>
  a.env.sql.one<{ space_role: 'lead' | 'member' }>(Q.spaceMembership, spaceId, personId)?.space_role ?? null;

function leadOf(a: OrgActor, w: Who, spaceId: string): void {
  if (!a.env.sql.one<SpaceRow>(Q.spaceGet, spaceId)) fail('not_found');
  if (!isAdmin(w) && roleIn(a, spaceId, w.person.id) !== 'lead') fail('forbidden');
}

/** The lead of [h]'s team who may act on it. A request sent to a reviewer is theirs alone, even an admin's hands are off it. */
function leadOfHandout(a: OrgActor, w: Who, h: HandoutRow): void {
  leadOf(a, w, h.space_id);
  if (h.reviewer !== null && h.reviewer !== w.person.id) fail('forbidden');
}

function handoutOr404(a: OrgActor, id: string): HandoutRow {
  const h = a.env.sql.one<HandoutRow>(Q.handoutGet, id);
  if (!h || h.state !== 'active') fail('not_found');
  return h!;
}

/** Whether this hand-out is for [personId]: everyone in the team, or the people it names. */
const aimedAt = (h: HandoutRow, personId: string): boolean => h.audience === null || (JSON.parse(h.audience) as string[]).includes(personId);

const out = (h: HandoutRow) => ({
  id: h.id, space: h.space_id, notebook: h.notebook_id, page: h.page_id, title: h.title,
  audience: h.audience === null ? null : (JSON.parse(h.audience) as string[]),
  handIn: h.hand_in === 1, lock: h.lock_on_hand_in === 1, version: h.version,
  ...(h.reviewer === null ? {} : { reviewer: h.reviewer }),
});

/** `GET /spaces/:id/handouts`: a lead sees each hand-out with every member's state; a member sees theirs. */
export function handoutsList(a: OrgActor, call: Call, spaceId: string): Response {
  classesOr404(a);
  const w = call.who!;
  if (!a.env.sql.one<SpaceRow>(Q.spaceGet, spaceId)) fail('not_found');
  const role = roleIn(a, spaceId, w.person.id);
  const sql = a.env.sql;
  const all = sql.all<HandoutRow>(Q.handoutsOfSpace, spaceId);
  if (isAdmin(w) || role === 'lead') {
    const members = sql.all<{ person_id: string; name: string; space_role: string }>(Q.spaceMembers, spaceId).filter((m) => m.space_role === 'member');
    return json({
      // A request sent to a reviewer is seen by that reviewer only.
      items: all.filter((h) => h.reviewer === null || h.reviewer === w.person.id).map((h) => {
        const copies = new Map(sql.all<CopyRow>(Q.handoutCopiesOf, h.id).map((c) => [c.person_id, c]));
        const subs = sql.all<{ person_id: string; n: number; notebook_id: string; file_id: string; size: number; at: number }>(Q.handoutSubmissionsOf, h.id);
        return {
          ...out(h),
          people: members.filter((m) => aimedAt(h, m.person_id)).map((m) => {
            const c = copies.get(m.person_id);
            // No report yet: the person's device has not collected it. Never shown as "not started".
            return { person: m.person_id, name: m.name, state: c ? c.state : 'waiting', version: c?.version ?? null, page: c?.page_id ?? null, snapshot: c?.snapshot ? JSON.parse(c.snapshot) : null,
              submissions: subs.filter((x) => x.person_id === m.person_id).map((x) => ({ n: x.n, notebook: x.notebook_id, file: x.file_id, size: x.size, at: x.at })) };
          }),
        };
      }),
    });
  }
  if (role !== 'member') fail('not_found');
  return json({
    items: all.filter((h) => aimedAt(h, w.person.id)).map((h) => {
      const c = sql.one<CopyRow>(Q.handoutCopyGet, h.id, w.person.id);
      return { ...out(h), mine: c ? { state: c.state, version: c.version, page: c.page_id } : null };
    }),
  });
}

/** `POST /spaces/:id/handouts`: hand a page of one of the team's notebooks out. */
export function handoutCreate(a: OrgActor, call: Call, spaceId: string): Response {
  classesOr404(a);
  const w = call.who!;
  leadOf(a, w, spaceId);
  const b = call.json<{ notebook?: unknown; page?: unknown; title?: unknown; audience?: unknown; handIn?: unknown; lock?: unknown }>();
  if (typeof b.notebook !== 'string' || typeof b.page !== 'string' || !b.page) fail('bad_request', 'notebook and page are required');
  const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, b.notebook as string);
  if (!nb || nb.space_id !== spaceId || nb.kind !== 'material') fail('bad_request', "a hand-out comes from the team's material", { field: 'notebook' });
  const title = typeof b.title === 'string' ? b.title.trim() : '';
  if (!title || title.length > 200) fail('bad_request', 'title is 1 to 200 characters', { field: 'title' });
  let audience: string | null = null;
  if (b.audience !== null && b.audience !== undefined) {
    if (!Array.isArray(b.audience) || b.audience.length === 0 || b.audience.length > 5000 || !b.audience.every((x) => typeof x === 'string')) fail('bad_request', 'audience is a list of people, or null for everyone', { field: 'audience' });
    for (const p of b.audience as string[]) if (roleIn(a, spaceId, p) !== 'member') fail('bad_request', 'audience names a person who is not a member', { field: 'audience' });
    audience = JSON.stringify([...new Set(b.audience as string[])]);
  }
  const handIn = b.handIn === undefined ? true : b.handIn === true;
  const lock = b.lock === true;
  if (lock && !handIn) fail('bad_request', 'locking needs hand-in', { field: 'lock' });
  const id = crypto.randomUUID();
  const t = a.env.clock.now();
  a.env.sql.run(Q.handoutInsert, id, spaceId, nb!.id, b.page as string, title, audience, handIn ? 1 : 0, lock ? 1 : 0, w.person.id, t, t);
  a.audit(w.person, w.device.id, 'handout.create', `handout:${id}`, { space: spaceId });
  return json(out(handoutOr404(a, id)), 201);
}

/**
 * `POST /spaces/:id/reviews`: a member sends a page of their own to a reviewer. Only a lead of their own team can be
 * the reviewer, and only that lead can see it. It is an ordinary hand-out for one person from then on (hand in,
 * decide, changes needed, resubmit), with nothing handed out and no template.
 */
export function reviewCreate(a: OrgActor, call: Call, spaceId: string): Response {
  classesOr404(a);
  const w = call.who!;
  if (!a.env.sql.one<SpaceRow>(Q.spaceGet, spaceId)) fail('not_found');
  if (roleIn(a, spaceId, w.person.id) !== 'member') fail('forbidden');
  const b = call.json<{ page?: unknown; title?: unknown; reviewer?: unknown }>();
  if (typeof b.page !== 'string' || !b.page || b.page.length > 100) fail('bad_request', 'page is required', { field: 'page' });
  const title = typeof b.title === 'string' ? b.title.trim() : '';
  if (!title || title.length > 200) fail('bad_request', 'title is 1 to 200 characters', { field: 'title' });
  if (typeof b.reviewer !== 'string' || b.reviewer === w.person.id || roleIn(a, spaceId, b.reviewer) !== 'lead') fail('bad_request', 'the reviewer is a lead of your team', { field: 'reviewer' });
  // The page is in the person's own notebook in this team, which is the only place a request can come from.
  const part = a.env.sql.one<NotebookRow>(Q.partOf, spaceId, w.person.id);
  if (!part) fail('bad_request', 'no notebook of yours in this team');
  if ((a.env.sql.one<{ n: number }>(Q.handoutReviewsOpenBy, spaceId, w.person.id)?.n ?? 0) >= 200) fail('bad_request', 'too many open requests');
  const id = crypto.randomUUID();
  const t = a.env.clock.now();
  a.env.sql.run(Q.handoutReviewInsert, id, spaceId, part!.id, b.page as string, title, JSON.stringify([w.person.id]), w.person.id, t, t, b.reviewer as string);
  a.env.sql.run(Q.handoutCopyPut, id, w.person.id, 'collected', 1, b.page as string, t, null);
  a.audit(w.person, w.device.id, 'review.create', `handout:${id}`, { space: spaceId });
  return json(out(handoutOr404(a, id)), 201);
}

/** `POST /handouts/:id/update`: the original changed; members who have not started take the new version. */
export function handoutUpdate(a: OrgActor, call: Call, id: string): Response {
  classesOr404(a);
  const h = handoutOr404(a, id);
  leadOfHandout(a, call.who!, h);
  a.env.sql.run(Q.handoutBump, a.env.clock.now(), id);
  return json(out(handoutOr404(a, id)));
}

/** `DELETE /handouts/:id`: stop handing it out. Copies already made stay with their people. */
export function handoutWithdraw(a: OrgActor, call: Call, id: string): Response {
  classesOr404(a);
  const h = handoutOr404(a, id);
  // The person who sent a request may take it back; otherwise it is the lead's.
  if (h.reviewer === null || h.created_by !== call.who!.person.id) leadOfHandout(a, call.who!, h);
  a.env.sql.run(Q.handoutWithdraw, a.env.clock.now(), id);
  a.audit(call.who!.person, call.who!.device.id, 'handout.withdraw', `handout:${id}`, {});
  return json({ ok: true });
}

const MEMBER_STATES = ['collected', 'working', 'handed_in', 'changed'] as const;

/** `PUT /handouts/:id/copy`: a member's device says how its copy is going. */
export async function copyReport(a: OrgActor, call: Call, id: string): Promise<Response> {
  classesOr404(a);
  const w = call.who!;
  const h = handoutOr404(a, id);
  if (roleIn(a, h.space_id, w.person.id) !== 'member' || !aimedAt(h, w.person.id)) fail('forbidden');
  const b = call.json<{ state?: unknown; version?: unknown; page?: unknown; snapshot?: unknown; submission?: unknown }>();
  if (!MEMBER_STATES.includes(b.state as never)) fail('bad_request', 'state is collected, working, handed_in or changed', { field: 'state' });
  if (b.state === 'handed_in' && h.hand_in !== 1) fail('bad_request', 'this hand-out is not handed in', { field: 'state' });
  const version = typeof b.version === 'number' && Number.isInteger(b.version) && b.version >= 1 && b.version <= h.version ? b.version : fail('bad_request', 'version', { field: 'version' });
  const page = typeof b.page === 'string' && b.page.length <= 100 ? b.page : null;
  // What the page held at hand-in: block id -> short fingerprint. Small, and only kept at a hand-in.
  let snapshot: string | null = null;
  if (b.state === 'handed_in' && b.snapshot !== undefined && b.snapshot !== null) {
    const snap = b.snapshot as Record<string, unknown>;
    const ok = typeof snap === 'object' && !Array.isArray(snap) && Object.keys(snap).length <= 5000 &&
      Object.entries(snap).every(([k, v]) => k.length <= 64 && typeof v === 'string' && v.length <= 64);
    if (!ok) fail('bad_request', 'snapshot is block ids with short fingerprints', { field: 'snapshot' });
    snapshot = JSON.stringify(snap);
  }
  // The page as it was handed in: a file the member's device stored in their own notebook. The server pins it, so it
  // cannot be let go or swapped afterwards, and keeps one per hand-in. Without a real stored file the hand-in is refused.
  let submission: { notebook: string; file: string; size: number } | null = null;
  if (b.state === 'handed_in' && b.submission !== undefined && b.submission !== null) {
    const f = (b.submission as { file?: unknown }).file;
    if (typeof f !== 'string' || !/^[0-9a-f]{64}$/.test(f)) fail('bad_request', 'submission is a stored file', { field: 'submission' });
    const part = a.env.sql.one<NotebookRow>(Q.partOf, h.space_id, w.person.id);
    if (!part) fail('bad_request', 'no notebook of yours in this team', { field: 'submission' });
    submission = { notebook: part!.id, file: f as string, size: 0 };
  }
  const had = a.env.sql.one<CopyRow>(Q.handoutCopyGet, id, w.person.id);
  // After a hand-in the page stays editable. What is done after it shows as "changed" (not "working"), and a hand-in
  // can be made again. "Changed" only follows a hand-in; a stale report cannot undo a hand-in, and nobody but the
  // lead can return a copy.
  const handedIn = had?.state === 'handed_in' || had?.state === 'changed';
  if (b.state === 'changed' && !handedIn) fail('bad_request', 'nothing was handed in');
  if (handedIn && b.state !== 'handed_in' && b.state !== 'changed') fail('bad_request', 'already handed in');
  let n: number | null = null;
  if (submission) {
    const res = await a.env.actors.call(
      'notebook',
      submission.notebook,
      new Request(`https://internal/api/v1/n/${submission.notebook}/_pin`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', [`${INTERNAL_PREFIX}caller`]: 'org' },
        body: JSON.stringify({ file: submission.file, reason: `handout:${id}` }),
      }),
    );
    if (!res.ok) fail('bad_request', 'that file is not stored yet', { field: 'submission' });
    submission.size = ((await res.json()) as { size: number }).size;
  }
  a.env.sql.run(Q.handoutCopyPut, id, w.person.id, b.state as string, version, page, a.env.clock.now(), snapshot);
  if (submission) {
    n = (a.env.sql.one<{ n: number }>(Q.handoutSubmissionLast, id, w.person.id)?.n ?? 0) + 1;
    a.env.sql.run(Q.handoutSubmissionInsert, id, w.person.id, n, submission.notebook, submission.file, submission.size, a.env.clock.now());
  }
  return json({ state: b.state, locked: h.lock_on_hand_in === 1 && b.state === 'handed_in', ...(n ? { submission: n } : {}) });
}

/** `PUT /handouts/:id/people/:person`: the lead hands a copy back. */
export function copyReturn(a: OrgActor, call: Call, id: string, personId: string): Response {
  classesOr404(a);
  const h = handoutOr404(a, id);
  leadOfHandout(a, call.who!, h);
  const had = a.env.sql.one<CopyRow>(Q.handoutCopyGet, id, personId);
  if (!had || (had.state !== 'handed_in' && had.state !== 'changed')) fail('bad_request', 'only a handed-in copy is returned');
  a.env.sql.run(Q.handoutCopyPut, id, personId, 'returned', had!.version, null, a.env.clock.now(), null);
  return json({ state: 'returned' });
}
