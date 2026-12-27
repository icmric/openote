// Ready-made layouts people add to the three built into the app (Eric, 26 Dec 2026). An admin can make one for
// everybody; a team lead can make their own. Who may do which is decided in ONE place, `mayMakeLayout`, so the role
// editor (Eric's dad) can replace it with a real permission without touching anything else.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import type { Call, Who } from './gate.js';
import { Q } from './queries.js';

type LayoutRow = { id: string; name: string; kind: 'notebook' | 'team'; sections: string; owner_id: string | null; created_by: string; created_at: number };

/** Permission `layouts.makeShared`: admins. Permission `layouts.makeOwn`: admins and team leads (staff). */
export function mayMakeLayout(w: Who, shared: boolean): boolean {
  if (w.person.role === 'admin') return true;
  return !shared && w.person.role === 'lead';
}

const out = (l: LayoutRow) => ({ id: l.id, name: l.name, kind: l.kind, sections: JSON.parse(l.sections) as string[], shared: l.owner_id === null });

/** `GET /layouts`: the ones made for everybody, and this person's own. */
export function layoutsList(a: OrgActor, call: Call): Response {
  const w = call.who!;
  return json({ items: a.env.sql.all<LayoutRow>(Q.layoutsFor, w.person.id).map(out) });
}

/** `POST /layouts`: a name, `notebook` or `team`, the section names, and whether it is for everybody. */
export function layoutCreate(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const b = call.json<{ name?: unknown; kind?: unknown; sections?: unknown; shared?: unknown }>();
  const name = typeof b.name === 'string' ? b.name.trim() : '';
  if (!name || name.length > 60) fail('bad_request', 'name is 1 to 60 characters', { field: 'name' });
  if (b.kind !== 'notebook' && b.kind !== 'team') fail('bad_request', 'kind is notebook or team', { field: 'kind' });
  if (!Array.isArray(b.sections) || b.sections.length > 30 || !b.sections.every((s) => typeof s === 'string' && s.trim().length > 0 && s.length <= 80)) {
    fail('bad_request', 'sections are up to 30 names of up to 80 characters', { field: 'sections' });
  }
  const shared = b.shared === true;
  if (!mayMakeLayout(w, shared)) fail('forbidden');
  const count = a.env.sql.one<{ n: number }>(Q.layoutCountOf, w.person.id)!.n;
  if (!shared && Number(count) >= 50) fail('bad_request', 'too many layouts');
  const id = crypto.randomUUID();
  a.env.sql.run(Q.layoutInsert, id, name, b.kind as string, JSON.stringify((b.sections as string[]).map((s) => s.trim())), shared ? null : w.person.id, w.person.id, a.env.clock.now());
  a.audit(w.person, w.device.id, 'layout.create', `layout:${id}`, { shared });
  return json(out(a.env.sql.one<LayoutRow>(Q.layoutGet, id)!), 201);
}

/** `DELETE /layouts/:id`: the person's own, or one for everybody when they may make those. */
export function layoutDelete(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  const l = a.env.sql.one<LayoutRow>(Q.layoutGet, id);
  if (!l) fail('not_found');
  const shared = l!.owner_id === null;
  if (shared ? !mayMakeLayout(w, true) : l!.owner_id !== w.person.id && w.person.role !== 'admin') fail('forbidden');
  a.env.sql.run(Q.layoutDelete, id);
  a.audit(w.person, w.device.id, 'layout.delete', `layout:${id}`, { shared });
  return json({ ok: true });
}
