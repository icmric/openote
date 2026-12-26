// Sharing one notebook with other people on a personal server (docs/server/14 §3.2, §3.3): its
// share codes, who has it, and taking it back. Every route is session + signed and needs `manage`
// of the notebook; to anyone else the notebook does not exist (not_found, as 04 §3).
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import { bodyOf, type Call, type Who } from './gate.js';
import { Q } from './queries.js';
import type { CodeRow, PersonRow } from './rows.js';
import { webAllowed } from './settings.js';
import { touch, type NotebookRow } from './access.js';
import { endLinkViewers, isGuest, linkViewerCount, makeCode, notebookLink } from './identity.js';
import { codeOut, managesNotebook, requestOut, type PendingRow } from './manage.js';
import { discoverOf } from './discover.js';

const PENDING_WINDOW_MS = 14 * 86_400_000;

/** The notebook, when the caller manages it; not_found otherwise, so it is not revealed. */
function managed(a: OrgActor, call: Call, id: string): NotebookRow {
  const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, id);
  if (!nb || nb.state === 'deleted' || !managesNotebook(a, call.who!, id)) fail('not_found');
  return nb!;
}

/** Share codes exist only for a personal notebook on a personal server (14 §1, §3.2). */
function shareable(a: OrgActor, nb: NotebookRow): void {
  if (a.org().kind !== 'personal' || nb.kind !== 'personal') fail('forbidden', 'share codes are for a personal server');
}

function peopleOf(a: OrgActor, nb: NotebookRow) {
  const sql = a.env.sql;
  const out = [];
  for (const g of sql.all<{ subject: string; level: 'read' | 'write' | 'manage' }>(Q.grantsOf, nb.id)) {
    if (!g.subject.startsWith('person:')) continue;
    const p = sql.one<PersonRow>(Q.personGet, g.subject.slice('person:'.length));
    if (!p || p.status === 'erased' || isGuest(p)) continue;
    out.push({ person: p.id, name: p.name, level: g.level, owner: p.id === nb.owner_id, lastSeen: p.last_seen_at, web: sql.all(Q.devicesOfPersonWeb, p.id).length > 0 });
  }
  // The owner first, then by name.
  return out.sort((x, y) => (x.owner === y.owner ? x.name.localeCompare(y.name) : x.owner ? -1 : 1));
}

/** `GET /notebooks/:id/sharing`: who a notebook is shared with, and its code. */
export async function sharing(a: OrgActor, call: Call, id: string): Promise<Response> {
  const nb = managed(a, call, id);
  const sql = a.env.sql;
  return json({
    codes: await Promise.all(sql.all<CodeRow>(Q.codesOfNotebook, nb.id).map(async (c) => codeOut(a, c, await notebookLink(a, c, call.origin)))),
    people: peopleOf(a, nb),
    requests: sql.all<PendingRow>(Q.joinPendingForNotebook, a.env.clock.now() - PENDING_WINDOW_MS, nb.id).map(requestOut),
    // Private (null) or how anyone on the server can join it (14 §3.6).
    discover: discoverOf(a, nb.id),
    // Whether people can read it in a web browser, and whether this server allows that at all (27).
    web: { on: nb.web_view === 1, allowed: webAllowed(a), viewer: a.env.viewer === true, watching: linkViewerCount(a, sql.all<CodeRow>(Q.codesOfNotebook, nb.id).map((c) => c.id)) },
  });
}

/** Turns reading this notebook in a web browser on or off. Off by default; a browser only ever reads. */
export function webPut(a: OrgActor, call: Call, id: string): Response {
  const nb = managed(a, call, id);
  const b = call.body.length ? call.json<{ on?: unknown }>() : {};
  if (typeof b.on !== 'boolean') fail('bad_request', 'on is true or false', { field: 'on' });
  if (b.on && !webAllowed(a)) fail('forbidden', 'web viewing is off on this server', { reason: 'web_off' });
  const want = b.on ? 1 : 0;
  if (nb.web_view !== want) {
    a.env.sql.run(Q.notebookSetWeb, want, nb.id);
    touch(a, [nb.id]);
    a.audit(call.who!.person, call.who!.device.id, 'notebook.web', `notebook:${nb.id}`, { on: b.on });
  }
  return json({ web: { on: b.on, allowed: webAllowed(a) } });
}

/** A share code for [level], replacing the one there was (the old one stops working). */
export async function shareCode(a: OrgActor, call: Call, id: string): Promise<Response> {
  const w = call.who!;
  const nb = managed(a, call, id);
  shareable(a, nb);
  const b = bodyOf<{ level: 'read' | 'write' | 'manage'; mode?: 'approve' | 'open' }>(call, 'management', 'shareCodeCreate');
  onlyOwnerGivesManage(nb, w.person.id, b.level);
  const sql = a.env.sql;
  const old = sql.one<CodeRow>(Q.codeActiveForNotebook, nb.id, b.level);
  if (old) {
    sql.run(Q.codeSetState, 'replaced', old.id);
    endLinkViewers(a, nb.id, old.id);
  }
  // The first time a notebook is shared, reading it in a browser is switched on too (owner, 26 Dec), where this
  // server allows it. The owner can turn it off at any time; later codes never switch it back on.
  if (nb.web_view === 0 && webAllowed(a) && !sql.one(Q.codeAnyForNotebook, nb.id)) {
    sql.run(Q.notebookSetWeb, 1, nb.id);
    touch(a, [nb.id]);
    a.audit(w.person, w.device.id, 'notebook.web', `notebook:${nb.id}`, { on: true, first: true });
  }
  // Each person is approved by the owner unless the owner says otherwise (owner, 4 Dec).
  const m = await makeCode(a, call.origin, { scope: 'notebook', notebookId: nb.id, level: b.level, mode: b.mode ?? 'approve', by: w.person.id });
  a.audit(w.person, w.device.id, 'code.make', `code:${m.row.id}`, { scope: 'notebook', notebook: nb.id, level: b.level, mode: b.mode ?? 'approve' });
  return json(codeOut(a, m.row, m.link), 201);
}

/** *Can manage* is given by the notebook's owner only, so it can't be passed along or taken from them. */
function onlyOwnerGivesManage(nb: NotebookRow, me: string, level: string): void {
  if (level === 'manage' && nb.owner_id !== me) fail('forbidden', 'only the owner gives manage');
}

function otherPerson(a: OrgActor, nb: NotebookRow, personId: string): string {
  if (personId === nb.owner_id) fail('forbidden', "the owner's access is fixed");
  const subject = `person:${personId}`;
  if (!a.env.sql.one(Q.grantGet, nb.id, subject)) fail('not_found');
  return subject;
}

/** `PATCH /notebooks/:id/people/:person`: changes what one person may do in it. */
export function personPatch(a: OrgActor, call: Call, id: string, personId: string): Response {
  const w = call.who!;
  const nb = managed(a, call, id);
  const subject = otherPerson(a, nb, personId);
  const b = bodyOf<{ level: 'read' | 'write' | 'manage' }>(call, 'management', 'sharePersonPatch');
  onlyOwnerGivesManage(nb, w.person.id, b.level);
  const sql = a.env.sql;
  sql.tx(() => {
    sql.run(Q.grantPut, nb.id, subject, b.level, w.person.id, a.env.clock.now());
    touch(a, [nb.id]);
  });
  a.audit(w.person, w.device.id, 'notebook.share.level', `notebook:${nb.id}`, { person: personId, level: b.level });
  return json({ people: peopleOf(a, nb) });
}

/** Takes the notebook away from one person. Their devices stop at what they had (14 §3.3). */
export function personRemove(a: OrgActor, call: Call, id: string, personId: string): Response {
  const w = call.who!;
  const nb = managed(a, call, id);
  const subject = otherPerson(a, nb, personId);
  const sql = a.env.sql;
  sql.tx(() => {
    sql.run(Q.grantDelete, nb.id, subject);
    touch(a, [nb.id]);
  });
  a.audit(w.person, w.device.id, 'notebook.share.remove', `notebook:${nb.id}`, { person: personId });
  return json({ people: peopleOf(a, nb) });
}

/** Every code stops, every waiting request is declined, and only the owner keeps the notebook. */
export function stopSharing(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const nb = managed(a, call, id);
  if (!nb.owner_id) fail('forbidden', 'only a personal notebook');
  const sql = a.env.sql;
  const t = a.env.clock.now();
  const waiting = sql.all<PendingRow>(Q.joinPendingForNotebook, t - PENDING_WINDOW_MS, nb.id);
  sql.tx(() => {
    for (const c of sql.all<CodeRow>(Q.codesOfNotebook, nb.id)) endLinkViewers(a, nb.id, c.id);
    sql.run(Q.codesOfNotebookEnd, nb.id);
    for (const r of waiting) sql.run(Q.joinDecide, 'declined', w.person.id, t, r.id);
    sql.run(Q.grantsKeepOnly, nb.id, `person:${nb.owner_id}`);
    touch(a, [nb.id]);
  });
  for (const r of waiting) a.wake(r.id);
  a.audit(w.person, w.device.id, 'notebook.share.stop', `notebook:${nb.id}`, { declined: waiting.length });
  return json({ people: peopleOf(a, nb) });
}

// ---- Adding someone who is already on the server (owner, 26 Dec 2026) ----

/** Searches one person may make in an hour: a teacher adding a class of several hundred, with a search
 * every few letters, is well inside it. Whom they may find is decided before any of this, so it is a
 * brake on a stuck or hostile client, not on a person. */
const FIND_PER_HOUR = 5000;
const FIND_SHOWN = 8;
const FIND_MIN = 2;

function findRate(a: OrgActor, person: string): void {
  const key = `find:${person}`;
  const now = a.env.clock.now();
  const row = a.env.sql.one<{ window_start: number; count: number }>(Q.rateGet, key);
  const fresh = !row || now - row.window_start >= 3_600_000;
  const count = fresh ? 0 : row!.count;
  const start = fresh ? now : row!.window_start;
  if (count >= FIND_PER_HOUR) fail('rate_limited', 'too many searches', { retryAfter: Math.ceil((start + 3_600_000 - now) / 1000) });
  a.env.sql.run(Q.ratePut, key, start, count + 1);
}

/** Whom [w] may find: everyone on a personal server (the owner let each one in) and for an admin;
 * everyone where members may see each other; a team lead only the people in the teams they lead; a
 * member on a server that keeps members apart, no one. Null means everyone. */
export function findable(a: OrgActor, w: Who): Set<string> | null {
  if (a.org().kind === 'personal' || w.person.role === 'admin' || a.setting<boolean>('spaces.membersSeeEachOther')) return null;
  const out = new Set<string>();
  for (const s of a.env.sql.all<{ space_id: string }>(Q.spacesLedBy, w.person.id)) {
    for (const m of a.env.sql.all<{ person_id: string }>(Q.spaceMembers, s.space_id)) out.add(m.person_id);
  }
  return out;
}

const likeOf = (q: string) => `%${q.replace(/[\\%_]/g, (c) => `\\${c}`)}%`;
/** a***@school.example: enough to tell two people of one name apart, not enough to learn the address. */
const masked = (email: string | null): string | null => {
  const at = email ? email.indexOf('@') : -1;
  return email && at > 0 ? `${email[0]}***${email.slice(at)}` : null;
};

function alreadyIn(a: OrgActor, nb: NotebookRow): Set<string> {
  return new Set(a.env.sql.all<{ subject: string }>(Q.grantsOf, nb.id).map((g) => g.subject.replace(/^person:/, '')));
}

/** `GET /notebooks/:id/people/find?q=`: people already on this server who match what was typed, among
 * those the caller may find, not yet in the notebook. A name matches in any part (two letters or more);
 * an email address or member id only when typed in full, so the list cannot be read by guessing. */
export function peopleFind(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const nb = managed(a, call, id);
  const q = (call.url.searchParams.get('q') ?? '').trim().toLowerCase().slice(0, 100);
  if (q.length < FIND_MIN) return json({ people: [] });
  findRate(a, w.person.id);
  const may = findable(a, w);
  if (may && may.size === 0) return json({ people: [] });
  const have = alreadyIn(a, nb);
  const people = [];
  for (const p of a.env.sql.all<PersonRow>(Q.personFind, likeOf(q), q, q)) {
    if (p.id === w.person.id || have.has(p.id) || (may && !may.has(p.id))) continue;
    people.push({ person: p.id, name: p.name, hint: masked(p.email as string | null) });
    if (people.length >= FIND_SHOWN) break;
  }
  return json({ people });
}

/** `POST /notebooks/:id/people`: gives someone who is already on the server a notebook at once, to view
 * or to edit. Only a person the caller may find; to anyone else, not_found, as if they were not there.
 * Giving the right to share too stays with the owner (the tick on the person). */
export function personAdd(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const nb = managed(a, call, id);
  shareable(a, nb);
  const b = call.json<{ person?: unknown; level?: unknown }>();
  if (typeof b.person !== 'string') fail('bad_request', 'person is a person id', { field: 'person' });
  if (b.level !== 'read' && b.level !== 'write') fail('bad_request', 'level is read or write', { field: 'level' });
  const p = a.env.sql.one<PersonRow>(Q.personGet, b.person as string);
  const may = findable(a, w);
  if (!p || p.status !== 'active' || p.id === w.person.id || (may && !may.has(p.id))) fail('not_found');
  const sql = a.env.sql;
  if (!alreadyIn(a, nb).has(p!.id)) {
    sql.tx(() => {
      sql.run(Q.grantPut, nb.id, `person:${p!.id}`, b.level as string, w.person.id, a.env.clock.now());
      touch(a, [nb.id]);
    });
    a.audit(w.person, w.device.id, 'notebook.share.add', `notebook:${nb.id}`, { person: p!.id, level: b.level });
  }
  return json({ people: peopleOf(a, nb) });
}
