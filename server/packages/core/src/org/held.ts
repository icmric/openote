// Held student work (Eric, 26 Dec 2026). When a lead imports a class from OneNote, a student who has not joined yet
// has their work held in a leads-only `group` notebook. Once a lead confirms who the student is, that person gets read
// access to it, their own device copies it into their own My work, and then says so here. The server never writes into
// anyone's notebook. A held notebook stays until the lead moves it to the bin: nothing here deletes it, so a dropped
// connection cannot lose work, and a wrong match can be undone until the work is collected.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import type { Call, Who } from './gate.js';
import { Q } from './queries.js';
import { touch, type NotebookRow } from './access.js';
import type { PersonRow } from './rows.js';

type HeldRow = {
  notebook_id: string; space_id: string; label: string; person_id: string | null; matched_by: string | null; matched_at: number | null;
  collected_at: number | null; collected_part: string | null; created_by: string; created_at: number;
};

const isAdmin = (w: Who) => w.person.role === 'admin';
const roleIn = (a: OrgActor, spaceId: string, personId: string) =>
  a.env.sql.one<{ space_role: 'lead' | 'member' }>(Q.spaceMembership, spaceId, personId)?.space_role ?? null;

function leadOf(a: OrgActor, w: Who, spaceId: string): void {
  if (!isAdmin(w) && roleIn(a, spaceId, w.person.id) !== 'lead') fail('forbidden');
}

function heldOr404(a: OrgActor, notebookId: string): HeldRow {
  const h = a.env.sql.one<HeldRow>(Q.heldGet, notebookId);
  if (!h) fail('not_found');
  return h!;
}

const state = (h: HeldRow) => (h.collected_at !== null ? 'collected' : h.person_id !== null ? 'matched' : 'waiting');

const leadView = (a: OrgActor, h: HeldRow) => ({
  notebook: h.notebook_id, label: h.label, state: state(h),
  person: h.person_id, name: h.person_id ? (a.env.sql.one<PersonRow>(Q.personGet, h.person_id)?.name ?? null) : null,
});

/** `POST /notebooks/:id/held`: a lead says this leads-only notebook holds one student's imported work. */
export function heldCreate(a: OrgActor, call: Call, notebookId: string): Response {
  const w = call.who!;
  const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, notebookId);
  if (!nb || nb.state === 'deleted' || nb.kind !== 'group' || !nb.space_id) fail('bad_request', 'held work is kept in a leads-only group notebook');
  leadOf(a, w, nb!.space_id!);
  const b = call.json<{ label?: unknown }>();
  const label = typeof b.label === 'string' ? b.label.trim() : '';
  if (!label || label.length > 200) fail('bad_request', 'label is 1 to 200 characters', { field: 'label' });
  // Only the space's leads may hold any grant on it, so work is never visible to anyone else.
  const grants = a.env.sql.all<{ subject: string; level: string }>(Q.grantsOf, notebookId);
  if (grants.some((g) => g.subject !== `space:${nb!.space_id}:lead`)) fail('bad_request', 'a held notebook is for leads only');
  if (a.env.sql.one<HeldRow>(Q.heldGet, notebookId)) fail('bad_request', 'already held');
  a.env.sql.run(Q.heldInsert, notebookId, nb!.space_id, label, w.person.id, a.env.clock.now());
  a.audit(w.person, w.device.id, 'held.create', `notebook:${notebookId}`, { space: nb!.space_id });
  return json(leadView(a, heldOr404(a, notebookId)), 201);
}

/** `GET /spaces/:id/held`: a lead sees every held notebook. A member sees only the one matched to them, never the others. */
export function heldList(a: OrgActor, call: Call, spaceId: string): Response {
  const w = call.who!;
  const role = roleIn(a, spaceId, w.person.id);
  const rows = a.env.sql.all<HeldRow>(Q.heldOfSpace, spaceId);
  if (isAdmin(w) || role === 'lead') return json({ items: rows.map((h) => leadView(a, h)) });
  if (role !== 'member') fail('not_found');
  return json({ items: rows.filter((h) => h.person_id === w.person.id && h.collected_at === null).map((h) => ({ notebook: h.notebook_id, label: h.label })) });
}

/** `PUT /notebooks/:id/held/match`: a lead confirms who this student is. The person may then read it. */
export function heldMatch(a: OrgActor, call: Call, notebookId: string): Response {
  const w = call.who!;
  const h = heldOr404(a, notebookId);
  leadOf(a, w, h.space_id);
  if (h.collected_at !== null) fail('bad_request', 'already collected');
  const b = call.json<{ person?: unknown }>();
  if (typeof b.person !== 'string') fail('bad_request', 'person', { field: 'person' });
  const person = b.person as string;
  if (roleIn(a, h.space_id, person) !== 'member') fail('bad_request', 'a student is a member of the team', { field: 'person' });
  if (a.env.sql.one(Q.heldOfPerson, h.space_id, person)) fail('bad_request', 'this person already has held work');
  const sql = a.env.sql;
  sql.tx(() => {
    if (h.person_id) sql.run(Q.grantDelete, notebookId, `person:${h.person_id}`);
    sql.run(Q.grantPut, notebookId, `person:${person}`, 'read', w.person.id, a.env.clock.now());
    sql.run(Q.heldMatch, person, w.person.id, a.env.clock.now(), notebookId);
  });
  touch(a, [notebookId]);
  a.audit(w.person, w.device.id, 'held.match', `notebook:${notebookId}`, { person });
  return json(leadView(a, heldOr404(a, notebookId)));
}

/** `DELETE /notebooks/:id/held/match`: undo a match before anything is collected. The person loses access again. */
export function heldUnmatch(a: OrgActor, call: Call, notebookId: string): Response {
  const w = call.who!;
  const h = heldOr404(a, notebookId);
  leadOf(a, w, h.space_id);
  if (h.collected_at !== null) fail('bad_request', 'already collected');
  const sql = a.env.sql;
  sql.tx(() => {
    if (h.person_id) sql.run(Q.grantDelete, notebookId, `person:${h.person_id}`);
    sql.run(Q.heldUnmatch, notebookId);
  });
  touch(a, [notebookId]);
  a.audit(w.person, w.device.id, 'held.unmatch', `notebook:${notebookId}`, {});
  return json(leadView(a, heldOr404(a, notebookId)));
}

/**
 * `PUT /notebooks/:id/held/collected`: the matched person's device says its copy is in their own My work. Safe to
 * repeat. The copy must already hold something on the server, so a report sent before the push finished is refused.
 */
export function heldCollected(a: OrgActor, call: Call, notebookId: string): Response {
  const w = call.who!;
  const h = heldOr404(a, notebookId);
  if (h.person_id !== w.person.id) fail('forbidden');
  const b = call.json<{ part?: unknown }>();
  if (typeof b.part !== 'string') fail('bad_request', 'part', { field: 'part' });
  const part = a.env.sql.one<NotebookRow>(Q.notebookGet, b.part as string);
  if (!part || part.kind !== 'part' || part.owner_id !== w.person.id || part.space_id !== h.space_id) fail('bad_request', 'part is your own My work in this team', { field: 'part' });
  if (h.collected_at !== null) return json({ state: 'collected' });
  const used = a.env.sql.one<{ n: number }>(Q.usageOfNotebook, part!.id)!.n;
  if (used <= 0) fail('bad_request', 'your copy has not reached the server yet', { field: 'part' });
  a.env.sql.run(Q.heldCollect, a.env.clock.now(), part!.id, notebookId);
  a.audit(w.person, w.device.id, 'held.collected', `notebook:${notebookId}`, {});
  return json({ state: 'collected' });
}
