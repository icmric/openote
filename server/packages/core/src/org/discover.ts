// Notebooks anyone on the server can find (owner, 19 Dec 2026; docs/server/14 §3.6). A notebook is
// **private** (only its share code lets someone in, and it is listed nowhere) or **discoverable**
// (listed to everyone already on the server, who can join it from the app). Joining still goes
// through the notebook's own rule: the owner lets each person in unless they chose otherwise.
//
// Underneath, a discoverable notebook has one "discover code": an ordinary notebook code (level and
// mode) that is never shown and cannot be typed or linked, so joining makes the same join request,
// approved the same way, as a share code does.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import type { Call, Who } from './gate.js';
import { Q } from './queries.js';
import type { CodeRow, JoinRow, PersonRow, SpaceRow } from './rows.js';
import { resolve, type Level, type NotebookRow } from './access.js';
import { approve, makeCode } from './identity.js';
import { managesNotebook } from './manage.js';

export interface Discover {
  level: 'read' | 'write';
  mode: 'approve' | 'open';
  /** The team whose members may find it; absent means everyone the server lets see it (see [mayFind]). */
  audience?: string;
}

const isAdmin = (w: Who) => w.person.role === 'admin';

/** How notebook [id] can be found: null when it is private. */
export function discoverOf(a: OrgActor, id: string): Discover | null {
  const c = a.env.sql.one<CodeRow>(Q.codeDiscoverOf, id);
  return c ? { level: c.level === 'manage' ? 'write' : c.level!, mode: c.mode!, ...(c.space_id ? { audience: c.space_id } : {}) } : null;
}

/** Whether [w] may be told that discoverable notebook [nb] exists, by its code [c]. Fail safe: the answer
 * comes from the server, so a person who may not find it is never sent its title or its owner. On a
 * personal server everyone was let in by its owner. On an organisation server an admin sees all, a
 * notebook with an audience goes to that team's members only, and one for everyone goes to team leads,
 * and to members only where members may see each other (otherwise members are kept apart). */
export function mayFind(a: OrgActor, w: Who, nb: NotebookRow, c: CodeRow): boolean {
  if (a.org().kind === 'personal' || isAdmin(w) || nb.owner_id === w.person.id) return true;
  if (c.space_id) {
    const space = a.env.sql.one<SpaceRow>(Q.spaceGet, c.space_id);
    return Boolean(space && space.state === 'active' && a.env.sql.one(Q.spaceMembership, c.space_id, w.person.id));
  }
  return w.person.role === 'lead' || a.setting<boolean>('spaces.membersSeeEachOther');
}

/** Whether [w] may name team [spaceId] as who finds a notebook: an admin any team, a lead their own. */
function mayAimAt(a: OrgActor, w: Who, spaceId: string): boolean {
  const space = a.env.sql.one<SpaceRow>(Q.spaceGet, spaceId);
  if (!space || space.state !== 'active') return false;
  return isAdmin(w) || a.env.sql.one<{ space_role: string }>(Q.spaceMembership, spaceId, w.person.id)?.space_role === 'lead';
}

/** Whether [w] may make their own notebook findable: anyone on a personal server, and on an organisation
 * server a team lead or admin, or anyone where members may share. */
function mayList(a: OrgActor, w: Who): boolean {
  return a.org().kind === 'personal' || w.person.role !== 'member' || a.setting<boolean>('personal.membersMayShare');
}

/** Private or discoverable, for the notebook's manager. Only a notebook someone owns (a class's
 * notebooks are found through the class). */
export async function discoverPut(a: OrgActor, call: Call, id: string): Promise<Response> {
  const w = call.who!;
  const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, id);
  if (!nb || nb.state === 'deleted' || !managesNotebook(a, w, id)) fail('not_found');
  if (!nb!.owner_id) fail('forbidden', 'only a notebook someone owns');
  const b = call.body.length ? call.json<{ discoverable?: unknown; level?: unknown; mode?: unknown; audience?: unknown }>() : {};
  if (typeof b.discoverable !== 'boolean') fail('bad_request', 'discoverable is true or false', { field: 'discoverable' });
  const level = b.level ?? 'read';
  const mode = b.mode ?? 'approve';
  if (level !== 'read' && level !== 'write') fail('bad_request', 'level is read or write', { field: 'level' });
  if (mode !== 'approve' && mode !== 'open') fail('bad_request', 'mode is approve or open', { field: 'mode' });
  if (b.discoverable && !mayList(a, w)) fail('forbidden', 'notebooks cannot be listed here by members');
  // Who may find it: a team of this server, or (absent) everyone the server lets see it.
  if (b.audience != null && typeof b.audience !== 'string') fail('bad_request', 'audience is a team id', { field: 'audience' });
  const audience: string | null = typeof b.audience === 'string' ? b.audience : null;
  if (audience !== null && (a.org().kind === 'personal' || !mayAimAt(a, w, audience))) fail('forbidden', 'not a team you can choose');

  const sql = a.env.sql;
  const was = discoverOf(a, id);
  if (b.discoverable && was && was.level === level && was.mode === mode && (was.audience ?? null) === audience) return json({ discover: was });
  sql.run(Q.codesDiscoverEnd, id);
  if (b.discoverable) {
    const m = await makeCode(a, call.origin, { scope: 'notebook', notebookId: id, level: level as Discover['level'], mode: mode as Discover['mode'], by: w.person.id });
    sql.run(Q.codeMarkDiscover, m.row.id);
    if (audience) sql.run(Q.codeSetSpace, audience, m.row.id);
  }
  a.audit(w.person, w.device.id, 'notebook.discover', `notebook:${id}`, b.discoverable ? { level, mode, ...(audience ? { audience } : {}) } : { discoverable: false });
  return json({ discover: discoverOf(a, id) });
}

const covers = (have: Level | undefined, want: 'read' | 'write') => have === 'manage' || have === want || (have === 'write' && want === 'read');

/** Every notebook on the server anyone here can find, with what the caller has of it. */
export function discoverList(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const sql = a.env.sql;
  const rows = sql.all<{ code_id: string; level: 'read' | 'write'; mode: 'approve' | 'open'; id: string; title: string; owner_id: string | null }>(Q.discoverList);
  const sees = a.org().kind === 'personal' || w.person.role !== 'member' || a.setting<boolean>('spaces.membersSeeEachOther');
  const items = rows.flatMap((r) => {
    const nb = sql.one<NotebookRow>(Q.notebookGet, r.id)!;
    if (!mayFind(a, w, nb, sql.one<CodeRow>(Q.codeDiscoverOf, r.id)!)) return [];
    const have = resolve(a, nb).get(w.person.id) ?? null;
    const owner = r.owner_id ? sql.one<PersonRow>(Q.personGet, r.owner_id) : null;
    return [{
      id: r.id,
      title: r.title,
      // Members who are kept apart are not told who owns it, except their own.
      owner: owner && owner.status !== 'erased' && (sees || owner.id === w.person.id) ? owner.name : null,
      level: r.level,
      mode: r.mode,
      have,
      waiting: !covers(have ?? undefined, r.level) && Boolean(sql.one(Q.joinPendingForPersonAndCode, w.person.id, r.code_id)),
    }];
  });
  return json({ items });
}

/** Joins a discoverable notebook as the caller, on this device: let in at once when the notebook
 * lets anyone in, otherwise waiting for its owner, exactly as with a share code. */
export function discoverJoin(a: OrgActor, call: Call, id: string): Response {
  a.requireActive();
  const w = call.who!;
  const sql = a.env.sql;
  const code = sql.one<CodeRow>(Q.codeDiscoverOf, id);
  // Private, gone or unknown all look the same: a private notebook is not revealed.
  if (!code) fail('not_found');
  const nb = sql.one<NotebookRow>(Q.notebookGet, id);
  if (!nb || nb.state !== 'active' || !mayFind(a, w, nb, code!)) fail('not_found');
  if (covers(resolve(a, nb!).get(w.person.id), code!.level === 'manage' ? 'write' : code!.level!)) fail('already_member');
  const again = sql.one<JoinRow>(Q.joinPendingForPersonAndCode, w.person.id, code!.id);
  if (again) return json({ request: again.id, state: 'pending' });

  const rid = crypto.randomUUID();
  const d = w.device;
  sql.run(Q.joinInsert, rid, code!.id, d.id, d.public_key, d.box_key, w.person.name, null, null, w.person.id, null, d.platform, d.app_version, 'pending', a.env.clock.now(), d.label);
  a.audit(w.person, d.id, 'join.request', `request:${rid}`, { scope: 'notebook', notebook: id, discover: true });
  if (code!.mode === 'open') approve(a, rid, null);
  const r = sql.one<JoinRow>(Q.joinGet, rid)!;
  return json({ request: r.id, state: r.state === 'approved' ? 'approved' : 'pending' }, 201);
}
