// Who may use a notebook: grants resolved into an access copy, and sending it to the notebook
// (02 §3.6, §4.2; 04 §3, §5; build plan 12 §10).
import { INTERNAL_PREFIX } from '../internal.js';
import { b64url } from '../auth/bytes.js';
import type { OrgActor } from './actor.js';
import { Q } from './queries.js';
import { webAllowed } from './settings.js';
import { editsMemberPages } from './permissions.js';
import type { PersonRow, SpaceRow } from './rows.js';

export type Level = 'read' | 'write' | 'manage';
const RANK: Record<Level, number> = { read: 1, write: 2, manage: 3 };
const max = (a: Level | undefined, b: Level): Level => (a && RANK[a] >= RANK[b] ? a : b);
const cap = (l: Level, top: Level): Level => (RANK[l] > RANK[top] ? top : l);

export interface NotebookRow {
  [k: string]: string | number | null;
  id: string;
  title: string;
  kind: 'material' | 'shared' | 'part' | 'group' | 'personal';
  space_id: string | null;
  owner_id: string | null;
  state: 'active' | 'paused' | 'archived' | 'deleted';
  access_version: number;
  access_pushed: number;
  web_view: number;
  collection_id: string | null;
  purpose: string | null;
}

/** The grants a kind starts with (01 §4). */
export function defaultGrants(kind: NotebookRow['kind'], spaceId: string | null, ownerId: string | null): { subject: string; level: Level }[] {
  const lead = { subject: `space:${spaceId}:lead`, level: 'manage' as Level };
  switch (kind) {
    case 'material':
      return [lead, { subject: `space:${spaceId}:member`, level: 'read' }];
    case 'shared':
      return [lead, { subject: `space:${spaceId}:member`, level: 'write' }];
    case 'part':
      // Leads read a member's work and give feedback in a notebook of its own; writing to it is a permission (04 §3).
      return [{ subject: `space:${spaceId}:lead`, level: 'read' }, { subject: `person:${ownerId}`, level: 'write' }];
    case 'group':
      return [lead];
    case 'personal':
      return [{ subject: `person:${ownerId}`, level: 'manage' }];
  }
}

/**
 * Checks a set of grants against the kind's fixed rules (04 §3), which even `manage` cannot pass.
 * Returns why not, or null.
 */
export function kindRuleBroken(nb: NotebookRow, grants: { subject: string; level: Level }[], ownerMayShare: boolean): string | null {
  const lead = `space:${nb.space_id}:lead`;
  const member = `space:${nb.space_id}:member`;
  for (const g of grants) {
    switch (nb.kind) {
      case 'part':
        if (g.subject === `person:${nb.owner_id}`) {
          if (g.level !== 'write') return "the owner always has write";
        } else if (g.subject === lead) {
          if (g.level !== 'read') return 'leads read a member’s work';
        } else return 'nobody else may be granted anything';
        break;
      case 'group':
        if (g.subject !== lead && !g.subject.startsWith('group:') && !g.subject.startsWith('person:')) return 'only group members and leads';
        break;
      case 'material':
        if (g.subject === member && g.level !== 'read') return 'members have at most read';
        if (g.subject.startsWith('space:') && !g.subject.startsWith(`space:${nb.space_id}:`)) return 'another space';
        break;
      case 'shared':
        if (g.subject.startsWith('space:') && !g.subject.startsWith(`space:${nb.space_id}:`)) return 'another space';
        break;
      case 'personal':
        if (g.subject !== `person:${nb.owner_id}`) {
          if (!ownerMayShare) return 'the owner may not share';
          if (g.subject.startsWith('space:') || g.subject.startsWith('group:')) return 'personal notebooks are shared with people';
        }
        break;
    }
  }
  if (nb.kind === 'part' && !grants.some((g) => g.subject === lead)) return 'leads read a member’s work';
  if (nb.kind === 'part' && !grants.some((g) => g.subject === `person:${nb.owner_id}`)) return 'the owner always has write';
  if (nb.kind === 'personal' && !grants.some((g) => g.subject === `person:${nb.owner_id}` && g.level === 'manage')) return "manage is the owner's alone";
  return null;
}

/** Turns a notebook's grants into each active person's level (12 §10 item 2). */
export function resolve(a: OrgActor, nb: NotebookRow): Map<string, Level> {
  const sql = a.env.sql;
  const out = new Map<string, Level>();
  if (nb.state === 'deleted') return out;
  const space = nb.space_id ? sql.one<SpaceRow>(Q.spaceGet, nb.space_id) : undefined;
  if (nb.space_id && (!space || space.state === 'deleted')) return out;
  for (const g of sql.all<{ subject: string; level: Level }>(Q.grantsOf, nb.id)) {
    const parts = g.subject.split(':');
    let people: string[] = [];
    if (parts[0] === 'person' && parts.length === 2) people = [parts[1]!];
    else if (parts[0] === 'space' && parts.length === 3 && parts[1] === nb.space_id && (parts[2] === 'lead' || parts[2] === 'member')) {
      people = sql.all<{ person_id: string }>(Q.spaceMembersByRole, parts[1]!, parts[2]!).map((r) => r.person_id);
    } else continue; // group:… and anything unknown give nothing (fail closed)
    let level = g.level;
    // Kind caps, again here, so a bad row can never open more than the rules allow (04 §3).
    if (nb.kind === 'material' && parts[0] === 'space' && parts[2] === 'member') level = cap(level, 'read');
    if (nb.kind === 'part' && g.subject !== `person:${nb.owner_id}` && !(parts[0] === 'space' && parts[2] === 'lead')) continue;
    // Leads read a member's own pages, whatever an older row says. Writing is a permission (`members.edit`), off
    // unless an admin gives it; it never reaches manage (rename, pause, bin stay the member's).
    const partLead = nb.kind === 'part' && parts[0] === 'space' && parts[2] === 'lead';
    // A member who has left keeps read of their own work, nothing more (PROGRESS: choice made).
    if (nb.kind === 'part' && g.subject === `person:${nb.owner_id}` && !sql.one(Q.spaceMembership, nb.space_id!, nb.owner_id!)) level = cap(level, 'read');
    for (const p of people) {
      if (!sql.one(Q.personActive, p)) continue;
      if (partLead) level = editsMemberPages(a, sql.one<PersonRow>(Q.personGet, p)!) ? 'write' : 'read';
      out.set(p, max(out.get(p), level));
    }
  }
  const readOnly = nb.state === 'archived' || space?.state === 'archived';
  for (const [p, l] of out) {
    if (readOnly) out.set(p, 'read');
    else if (nb.state === 'paused' && l !== 'manage') out.set(p, 'read');
  }
  return out;
}

/** Marks notebooks whose access may have changed; they are sent before the request answers. */
export function touch(a: OrgActor, notebookIds: Iterable<string>): void {
  for (const id of notebookIds) {
    a.env.sql.run(Q.notebookBumpAccess, id);
    a.dirty.add(id);
  }
}

export const notebooksOfPerson = (a: OrgActor, personId: string): string[] =>
  a.env.sql.all<{ id: string }>(Q.notebooksOfPerson, `person:${personId}`, personId).map((r) => r.id);

export const notebooksOfSpace = (a: OrgActor, spaceId: string): string[] => a.env.sql.all<NotebookRow>(Q.notebooksOfSpace, spaceId).map((r) => r.id);

/** What a notebook needs to know about who may do what in it, so it can check requests by itself. */
export function copyOf(a: OrgActor, nb: NotebookRow) {
  const levels = resolve(a, nb);
  // Each device's public key goes too, so a notebook can check signed requests itself (12 §13, 4e).
  // A browser is let in only where the manager has turned web viewing on and the server allows it
  // (docs/server/27); the notebook then reads for it and never writes.
  const webOk = nb.web_view === 1 && webAllowed(a);
  const devices: { id: string; person: string; key: string; web?: boolean }[] = [];
  for (const p of levels.keys()) {
    for (const d of a.env.sql.all<{ id: string; public_key: Uint8Array; platform: string }>(Q.devicesOfPersonIds, p)) {
      if (d.platform === 'web') {
        if (webOk) devices.push({ id: d.id, person: p, key: b64url(d.public_key), web: true });
      } else devices.push({ id: d.id, person: p, key: b64url(d.public_key) });
    }
  }
  const sql = a.env.sql;
  return {
    aclVersion: nb.access_version,
    kind: nb.kind,
    state: nb.state,
    generation: a.org().generation,
    seeEachOther: a.setting<boolean>('spaces.membersSeeEachOther'),
    people: [...levels].map(([id, level]) => {
      const p = sql.one<{ name: string }>(Q.personGet, id)!;
      const role = nb.space_id ? (sql.one<{ space_role: string }>(Q.spaceMembership, nb.space_id, id)?.space_role ?? 'member') : id === nb.owner_id ? 'lead' : 'member';
      return { id, level, name: p.name, role };
    }),
    devices,
  };
}

/** Sends every marked notebook its copy. A failure is left for the alarm to retry (12 §10 item 3). */
export async function flush(a: OrgActor, ids: Iterable<string> = a.dirty): Promise<boolean> {
  const list = [...ids];
  if (ids === a.dirty) a.dirty.clear();
  let ok = true;
  await Promise.all(
    list.map(async (id) => {
      const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, id);
      if (!nb) return;
      const copy = copyOf(a, nb);
      try {
        const res = await a.env.actors.call(
          'notebook',
          id,
          new Request(`https://internal/api/v1/n/${id}/_access`, {
            method: 'PUT',
            headers: { 'Content-Type': 'application/json', [`${INTERNAL_PREFIX}caller`]: 'org' },
            body: JSON.stringify(copy),
          }),
        );
        if (res.ok) a.env.sql.run(Q.notebookPushed, copy.aclVersion, id, copy.aclVersion);
        else {
          ok = false;
          a.env.log.event('access.push-failed', { notebook: id, status: res.status });
        }
      } catch (e) {
        ok = false;
        a.env.log.event('access.push-failed', { notebook: id, error: String(e) });
      }
    }),
  );
  // A copy that could not be sent is tried again in 10 seconds, not at the daily run.
  if (!ok) {
    const soon = a.env.clock.now() + 10_000;
    const at = await a.env.scheduler.getAlarm();
    if (at === null || at > soon) await a.env.scheduler.setAlarm(soon);
  }
  return ok;
}

/** For the alarm: any notebook whose last copy was not sent. */
export async function retryUnpushed(a: OrgActor): Promise<boolean> {
  return flush(a, a.env.sql.all<{ id: string }>(Q.notebookUnpushed).map((r) => r.id));
}

/** Every notebook a person can use, with their level (for the session answer). */
export function notebooksFor(a: OrgActor, personId: string, browser = false) {
  const out: { id: string; title: string; kind: string; purpose: string | null; space: string | null; collection: string | null; level: Level; state: string; mine: boolean; sharedBy?: string; sharedAt?: number }[] = [];
  for (const id of notebooksOfPerson(a, personId)) {
    const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, id);
    if (!nb) continue;
    let level = resolve(a, nb).get(personId);
    // A browser is told only of notebooks opened to it, and reads them (docs/server/27).
    if (browser) {
      if (nb.web_view !== 1 || !webAllowed(a)) continue;
      level = level ? 'read' : undefined;
    }
    if (level) {
      const mine = nb.owner_id === personId;
      // Who gave it, and when, for a notebook someone shared or let this person into (so the app can say it is new).
      const g = mine ? undefined : a.env.sql.one<{ granted_by: string | null; granted_at: number | null }>(Q.grantGet, nb.id, `person:${personId}`);
      const by = g?.granted_by ? a.env.sql.one<{ name: string }>(Q.personGet, g.granted_by)?.name : undefined;
      out.push({ id: nb.id, title: nb.title, kind: nb.kind, purpose: nb.purpose ?? null, space: nb.space_id, collection: nb.collection_id, level, state: nb.state, mine, ...(by ? { sharedBy: by, sharedAt: g!.granted_at ?? 0 } : {}) });
    }
  }
  return out.sort((x, y) => x.title.localeCompare(y.title));
}
