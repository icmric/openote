// Collections (Eric, 25 Dec 2026): a named group of notebooks and teams on an organisation's server, one
// inside another at most (two levels). It organises, and a role can be given what is in one
// (roles.ts). Otherwise it does not decide who can see a notebook.
// Arranging them is a permission (`collections.arrange`); who a notebook shows to comes from its own sharing.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import { isAdmin, type Call, type Who } from './gate.js';
import { can, requireCan } from './permissions.js';
import { Q } from './queries.js';
import type { SpaceRow } from './rows.js';
import { notebooksFor, notebooksInCollection, notebooksOfSpace, touch, type NotebookRow } from './access.js';

type CollectionRow = { id: string; name: string; parent_id: string | null; created_by: string; created_at: number; updated_at: number };

const now = (a: OrgActor) => a.env.clock.now();

function cleanName(v: unknown): string {
  const name = typeof v === 'string' ? v.trim() : '';
  if (!name || name.length > 80) fail('bad_request', 'name is 1 to 80 characters', { field: 'name' });
  return name;
}

function collectionOr404(a: OrgActor, id: string): CollectionRow {
  const c = a.env.sql.one<CollectionRow>(Q.collectionGet, id);
  if (!c) fail('not_found');
  return c!;
}

const out = (c: CollectionRow) => ({ id: c.id, name: c.name, parent: c.parent_id });

/** `GET /collections`: all of them for whoever arranges them; for anyone else only those that hold (or lead to) a notebook or team they have. */
export function collectionsList(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const all = a.env.sql.all<CollectionRow>(Q.collectionsAll);
  if (can(a, w.person, 'collections.arrange')) return json({ items: all.map(out) });
  const seen = new Set<string>();
  for (const n of notebooksFor(a, w.person.id)) if (n.collection) seen.add(n.collection);
  for (const s of a.env.sql.all<SpaceRow>(Q.spacesOfMember, w.person.id)) if (s.collection_id) seen.add(s.collection_id);
  const byId = new Map(all.map((c) => [c.id, c]));
  for (const id of [...seen]) {
    const parent = byId.get(id)?.parent_id;
    if (parent) seen.add(parent);
  }
  return json({ items: all.filter((c) => seen.has(c.id)).map(out) });
}

/** Whether a role opens what is in [id], by itself or through the collection it sits in. */
const opensToRole = (a: OrgActor, id: string | null): boolean => id !== null && a.env.sql.one(Q.collectionRoles, id, id) !== undefined;

/** Putting something where a role opens it gives that role access, so only an admin does (docs/server/30 §5). */
function mayPutIn(a: OrgActor, w: Who, to: string | null, from: string | null): void {
  if (to !== from && opensToRole(a, to) && !isAdmin(w)) fail('forbidden', 'a role opens that collection', { reason: 'role_opens' });
}

/** A parent for [id] (null: top level). One level of collections may sit inside another, no more. */
function checkParent(a: OrgActor, id: string | null, parent: unknown): string | null {
  if (parent === null || parent === undefined) return null;
  if (typeof parent !== 'string') fail('bad_request', 'parent is a collection id or null', { field: 'parent' });
  const p = collectionOr404(a, parent as string);
  if (p.id === id) fail('bad_request', 'a collection cannot be inside itself', { field: 'parent' });
  if (p.parent_id) fail('bad_request', 'collections go two levels deep', { field: 'parent' });
  if (id && a.env.sql.one(Q.collectionHasChildren, id)) fail('bad_request', 'it holds collections, so it stays at the top', { field: 'parent' });
  return p.id;
}

/** `POST /collections`: a new one, at the top or inside another. */
export function collectionCreate(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireCan(a, w, 'collections.arrange');
  const b = call.json<{ name?: unknown; parent?: unknown }>();
  const name = cleanName(b.name);
  const parent = checkParent(a, null, b.parent);
  mayPutIn(a, w, parent, null);
  const id = crypto.randomUUID();
  const t = now(a);
  a.env.sql.run(Q.collectionInsert, id, name, parent, w.person.id, t, t);
  a.audit(w.person, w.device.id, 'collection.create', `collection:${id}`, { name, parent });
  return json(out(collectionOr404(a, id)), 201);
}

/** `PATCH /collections/:id`: its name, or where it sits. */
export function collectionPatch(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireCan(a, w, 'collections.arrange');
  const c = collectionOr404(a, id);
  const b = call.json<{ name?: unknown; parent?: unknown }>();
  const name = b.name === undefined ? c.name : cleanName(b.name);
  const parent = b.parent === undefined ? c.parent_id : checkParent(a, id, b.parent);
  mayPutIn(a, w, parent, c.parent_id);
  a.env.sql.tx(() => {
    a.env.sql.run(Q.collectionUpdate, name, parent, now(a), id);
    if (parent !== c.parent_id && (opensToRole(a, parent) || opensToRole(a, c.parent_id))) touch(a, notebooksInCollection(a, id));
  });
  a.audit(w.person, w.device.id, 'collection.update', `collection:${id}`, { name, parent });
  return json(out(collectionOr404(a, id)));
}

/** `DELETE /collections/:id`: what is inside moves up to where it was; nothing inside is deleted. */
export function collectionDelete(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireCan(a, w, 'collections.arrange');
  const c = collectionOr404(a, id);
  const sql = a.env.sql;
  const open = opensToRole(a, id);
  sql.tx(() => {
    if (open) touch(a, notebooksInCollection(a, id));
    sql.run(Q.collectionRolesClear, id);
    sql.run(Q.collectionChildrenMove, c.parent_id, id);
    sql.run(Q.collectionNotebooksMove, c.parent_id, id);
    sql.run(Q.collectionSpacesMove, c.parent_id, id);
    sql.run(Q.collectionDelete, id);
  });
  a.audit(w.person, w.device.id, 'collection.delete', `collection:${id}`, { name: c.name });
  return json({ ok: true });
}

function target(a: OrgActor, v: unknown): string | null {
  if (v === null || v === undefined) return null;
  if (typeof v !== 'string') fail('bad_request', 'collection is an id or null', { field: 'collection' });
  return collectionOr404(a, v as string).id;
}

/** `PUT /notebooks/:id/collection`: puts a notebook in a collection, or (null) in none. */
export function notebookCollectionPut(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireCan(a, w, 'collections.arrange');
  const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, id);
  if (!nb || nb.state === 'deleted') fail('not_found');
  // A team's notebooks sit with their team.
  if (nb!.space_id) fail('bad_request', 'a team notebook goes with its team', { field: 'collection' });
  const to = target(a, call.json<{ collection?: unknown }>().collection);
  mayPutIn(a, w, to, nb!.collection_id);
  if (to !== nb!.collection_id) {
    a.env.sql.tx(() => {
      a.env.sql.run(Q.notebookSetCollection, to, id);
      // What its owner agreed to was for where it was.
      a.env.sql.run(Q.agreedClear, id);
      if (opensToRole(a, to) || opensToRole(a, nb!.collection_id)) touch(a, [id]);
    });
  }
  a.audit(w.person, w.device.id, 'notebook.collection', `notebook:${id}`, { collection: to });
  return json({ collection: to });
}

/** `PUT /spaces/:id/collection`: puts a team in a collection, or (null) in none. */
export function spaceCollectionPut(a: OrgActor, call: Call, id: string): Response {
  const w = call.who!;
  requireCan(a, w, 'collections.arrange');
  const s = a.env.sql.one<SpaceRow>(Q.spaceGet, id);
  if (!s || s.state === 'deleted') fail('not_found');
  const to = target(a, call.json<{ collection?: unknown }>().collection);
  const from = s!.collection_id ?? null;
  mayPutIn(a, w, to, from);
  a.env.sql.tx(() => {
    a.env.sql.run(Q.spaceSetCollection, to, id);
    if (opensToRole(a, to) || opensToRole(a, from)) touch(a, notebooksOfSpace(a, id));
  });
  a.audit(w.person, w.device.id, 'space.collection', `space:${id}`, { collection: to });
  return json({ collection: to });
}
