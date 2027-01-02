// Sharing one notebook with other people on a personal server (docs/server/14 §3.2, §3.3): its
// share codes, who has it, and taking it back. Every route is session + signed and needs `manage`
// of the notebook; to anyone else the notebook does not exist (not_found, as 04 §3).
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import { bodyOf, type Call, type Who } from './gate.js';
import { can } from './permissions.js';
import { Q } from './queries.js';
import type { CodeRow, PersonRow } from './rows.js';
import { webAllowed } from './settings.js';
import { touch, type NotebookRow } from './access.js';
import { endLinkViewers, isGuest, linkViewerCount, makeCode, notebookLink } from './identity.js';
import { linkPasscode } from './orgkey.js';
import * as linkends from './linkends.js';
import { codeOut, managesNotebook, requestOut, type PendingRow } from './manage.js';
import { discoverOf } from './discover.js';
import { roleGrantBroken, rolesWith } from './roles.js';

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

/**
 * People and roles can be given a notebook by name on any server, as long as its owner may share. An owner who may
 * not share cannot have another manager do it for them.
 */
function givable(a: OrgActor, nb: NotebookRow): void {
  const owner = nb.owner_id ? a.env.sql.one<PersonRow>(Q.personGet, nb.owner_id) : undefined;
  const may = nb.kind === 'personal' && owner && (a.org().kind === 'personal' || can(a, owner, 'notebooks.share'));
  if (!may) fail('forbidden', 'this notebook is not shared by name', { reason: 'no_share' });
}

const ROLE = 'role:';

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
    codes: await Promise.all(sql.all<CodeRow>(Q.codesOfNotebook, nb.id).map(async (c) => codeOut(a, c, await notebookLink(a, c, call.origin), c.passcode ? await linkPasscode(a, nb.id, c.passcode) : null))),
    people: peopleOf(a, nb),
    // The roles that have it, shared with or through its collection (30).
    roles: rolesWith(a, nb),
    requests: sql.all<PendingRow>(Q.joinPendingForNotebook, a.env.clock.now() - PENDING_WINDOW_MS, nb.id).map(requestOut),
    // Private (null) or how anyone on the server can join it (14 §3.6).
    discover: discoverOf(a, nb.id),
    // Whether people can read it in a web browser, and whether this server allows that at all (27).
    web: { on: nb.web_view === 1, allowed: webAllowed(a), viewer: a.env.viewer === true, watching: linkViewerCount(a, sql.all<CodeRow>(Q.codesOfNotebook, nb.id).filter((c) => c.expires_at === null || c.expires_at > a.env.clock.now()).map((c) => c.id)) },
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
  // What the link was set to (its end and its passcode) carries over to the new one, the other level's too, so
  // "New code" never quietly takes the passcode away. An end time already past is not carried.
  const kin = old ?? sql.all<CodeRow>(Q.codesOfNotebook, nb.id)[0];
  const m = await makeCode(a, call.origin, { scope: 'notebook', notebookId: nb.id, level: b.level, mode: b.mode ?? 'approve', by: w.person.id });
  if (kin?.passcode) sql.run(Q.codeSetPasscode, kin.passcode, m.row.id);
  if (kin?.expires_at && kin.expires_at > a.env.clock.now()) sql.run(Q.codeSetEnds, kin.expires_at, m.row.id);
  m.row = sql.one<CodeRow>(Q.codeGet, m.row.id)!;
  await linkends.arm(a);
  a.audit(w.person, w.device.id, 'code.make', `code:${m.row.id}`, { scope: 'notebook', notebook: nb.id, level: b.level, mode: b.mode ?? 'approve' });
  return json(codeOut(a, m.row, m.link, m.row.passcode ? await linkPasscode(a, nb.id, m.row.passcode) : null), 201);
}

/** *Can manage* is given by the notebook's owner only, so it can't be passed along or taken from them. */
function onlyOwnerGivesManage(nb: NotebookRow, me: string, level: string): void {
  if (level === 'manage' && nb.owner_id !== me) fail('forbidden', 'only the owner gives manage');
}

/** [who] is a person's id, or `role:` and a role's. */
function otherPerson(a: OrgActor, nb: NotebookRow, who: string): string {
  if (who === nb.owner_id) fail('forbidden', "the owner's access is fixed");
  const subject = who.startsWith(ROLE) ? who : `person:${who}`;
  if (!a.env.sql.one(Q.grantGet, nb.id, subject)) fail('not_found');
  return subject;
}

const named = (who: string) => (who.startsWith(ROLE) ? { role: who.slice(ROLE.length) } : { person: who });

/** `PATCH /notebooks/:id/people/:person`: changes what one person may do in it. */
export function personPatch(a: OrgActor, call: Call, id: string, personId: string): Response {
  const w = call.who!;
  const nb = managed(a, call, id);
  const subject = otherPerson(a, nb, personId);
  const b = bodyOf<{ level: 'read' | 'write' | 'manage' }>(call, 'management', 'sharePersonPatch');
  onlyOwnerGivesManage(nb, w.person.id, b.level);
  if (subject.startsWith(ROLE) && b.level === 'manage') fail('forbidden', 'a role can view or edit');
  const sql = a.env.sql;
  // Giving more is sharing; giving less is always allowed.
  const more = { read: 0, write: 1, manage: 2 };
  const has = sql.one<{ level: 'read' | 'write' | 'manage' }>(Q.grantGet, nb.id, subject)!.level;
  if (nb.kind === 'personal' && more[b.level] > more[has]) givable(a, nb);
  sql.tx(() => {
    sql.run(Q.grantPut, nb.id, subject, b.level, w.person.id, a.env.clock.now());
    touch(a, [nb.id]);
  });
  a.audit(w.person, w.device.id, 'notebook.share.level', `notebook:${nb.id}`, { ...named(personId), level: b.level });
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
  a.audit(w.person, w.device.id, 'notebook.share.remove', `notebook:${nb.id}`, named(personId));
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
    // And what the owner agreed to for the roles that open its collection.
    sql.run(Q.agreedClear, nb.id);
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
  if (a.org().kind === 'personal' || can(a, w.person, 'people.see')) return null;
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
  givable(a, nb);
  const b = call.json<{ person?: unknown; role?: unknown; level?: unknown }>();
  if (b.level !== 'read' && b.level !== 'write') fail('bad_request', 'level is read or write', { field: 'level' });
  const { role } = b;
  if (typeof role === 'string' && b.person === undefined) return roleAdd(a, call, nb, role, b.level as 'read' | 'write');
  if (typeof b.person !== 'string') fail('bad_request', 'person is a person id', { field: 'person' });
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

/** The same for everyone who holds a role, now and later. */
function roleAdd(a: OrgActor, call: Call, nb: NotebookRow, role: string, level: 'read' | 'write'): Response {
  const w = call.who!;
  const subject = ROLE + role;
  if (roleGrantBroken(a, [{ subject }])) fail('not_found');
  const sql = a.env.sql;
  if (!sql.one(Q.grantGet, nb.id, subject)) {
    sql.tx(() => {
      sql.run(Q.grantPut, nb.id, subject, level, w.person.id, a.env.clock.now());
      touch(a, [nb.id]);
    });
    a.audit(w.person, w.device.id, 'notebook.share.add', `notebook:${nb.id}`, { role, level });
  }
  return json({ people: peopleOf(a, nb), roles: rolesWith(a, nb) });
}

/** Longest a link may be set to last from now: a year. */
const LINK_MAX_MS = 366 * 24 * 3_600_000;

/**
 * `PUT /notebooks/:id/link` `{ends?, passcode?}`: when the notebook's link ends and whether it needs a passcode (owner,
 * 30 Dec 2026). `ends` is a time in ms, or null for never. `passcode` is `on`, `off` or `new` (the next one: browsers
 * that came in with the old one stop). Both apply to every link of the notebook. People already added keep their access.
 */
export async function linkPut(a: OrgActor, call: Call, id: string): Promise<Response> {
  const w = call.who!;
  const nb = managed(a, call, id);
  shareable(a, nb);
  const b = call.body.length ? call.json<{ ends?: unknown; passcode?: unknown }>() : {};
  const sql = a.env.sql;
  const now = a.env.clock.now();
  const codes = sql.all<CodeRow>(Q.codesOfNotebook, nb.id);
  if (codes.length === 0) fail('not_found', 'make a link first');
  if (b.ends !== undefined && b.ends !== null && (typeof b.ends !== 'number' || !Number.isFinite(b.ends) || b.ends <= now || b.ends > now + LINK_MAX_MS)) {
    fail('bad_request', 'ends is a time ahead, within a year, or null', { field: 'ends' });
  }
  if (b.passcode !== undefined && b.passcode !== 'on' && b.passcode !== 'off' && b.passcode !== 'new') fail('bad_request', 'passcode is on, off or new', { field: 'passcode' });
  const have = codes.reduce((n, c) => Math.max(n, c.passcode ?? 0), 0);
  sql.tx(() => {
    for (const c of codes) {
      if (b.ends !== undefined) sql.run(Q.codeSetEnds, b.ends === null ? null : Math.floor(b.ends as number), c.id);
      if (b.passcode === 'on') sql.run(Q.codeSetPasscode, have || 1, c.id);
      if (b.passcode === 'off') sql.run(Q.codeSetPasscode, null, c.id);
      if (b.passcode === 'new') {
        sql.run(Q.codeSetPasscode, have + 1, c.id);
        endLinkViewers(a, nb.id, c.id);
      }
    }
  });
  if (b.ends !== undefined) a.audit(w.person, w.device.id, 'link.expiry.set', `notebook:${nb.id}`, { ends: b.ends });
  if (b.passcode !== undefined) a.audit(w.person, w.device.id, b.passcode === 'new' ? 'link.passcode.new' : 'link.passcode.set', `notebook:${nb.id}`, { on: b.passcode !== 'off' });
  touch(a, [nb.id]);
  await linkends.arm(a);
  return sharing(a, call, id);
}
