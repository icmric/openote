// Storage use and limits (02 §2, §3.7; spec 15 §9.3; build plan 12 §13, 4d).
// Notebooks report use here; they ask here before an upload. Both routes are internal.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import type { Call } from './gate.js';
import { Q } from './queries.js';

/** A person's limit in bytes: their own if set, else their role's; null is no limit. */
export function limitOf(a: OrgActor, person: { role: string; storage_limit: number | null }): number | null {
  if (person.storage_limit !== null) return person.storage_limit;
  return a.setting<number | null>(person.role === 'member' ? 'storage.limit.member' : 'storage.limit.lead');
}

/** `GET /api/v1/org/_quota?person=`: what a notebook needs to decide an upload. */
export function quota(a: OrgActor, call: Call): Response {
  const id = call.url.searchParams.get('person') ?? '';
  const p = a.env.sql.one<{ role: string; storage_limit: number | null; status: string }>(Q.personGet, id);
  if (!p) fail('not_found');
  const used = a.env.sql.one<{ n: number }>(Q.usageOfPerson, id)!.n;
  const personalUsed = a.env.sql.one<{ n: number }>(Q.usagePersonalOfPerson, id)!.n;
  return json({
    limit: limitOf(a, p!),
    used,
    personalLimit: a.setting<number | null>('storage.limit.personal'),
    personalUsed,
    maxFile: a.setting<number>('storage.maxFile'),
  });
}

/** `PUT /api/v1/org/_usage`: one notebook's use, per person, replacing what it said before. */
export function report(a: OrgActor, call: Call): Response {
  const body = call.json<Record<string, unknown>>() as unknown as { notebook: string; people: { person: string; log: number; file: number }[] };
  if (typeof body.notebook !== 'string' || !Array.isArray(body.people)) fail('bad_request');
  const sql = a.env.sql;
  sql.tx(() => {
    // Only what changed is written: a class writing in one notebook reports everyone in it every minute.
    const had = new Map(sql.all<{ person_id: string; log_bytes: number; file_bytes: number }>(Q.usageOfNotebookEach, body.notebook).map((r) => [r.person_id, r]));
    for (const p of body.people) {
      if (typeof p.person !== 'string' || !Number.isSafeInteger(p.log) || !Number.isSafeInteger(p.file)) continue;
      const was = had.get(p.person);
      had.delete(p.person);
      if (was?.log_bytes !== p.log || was.file_bytes !== p.file) sql.run(Q.usagePut, p.person, body.notebook, p.log, p.file);
    }
    for (const gone of had.keys()) sql.run(Q.usageClear, gone, body.notebook);
  });
  return json({ ok: true });
}
