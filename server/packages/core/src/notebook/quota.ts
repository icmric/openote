// Limits and use, on the notebook's side (spec 15 §7.2 rule 4, §9.3; build plan 12 §13, 4d).
import { ApiError, fail } from '../http/errors.js';
import { INTERNAL_PREFIX } from '../internal.js';
import type { Caller, NotebookActor } from './actor.js';
import { Q } from './queries.js';
import { wantAlarm } from './seal.js';

export interface Quota {
  limit: number | null;
  used: number;
  personalLimit: number | null;
  personalUsed: number;
  maxFile: number;
}

const KEEP = 60_000;
const REPORT_AFTER = 60_000;

interface Memory {
  quotas: Map<string, { at: number; q: Quota }>;
  /** Use changed since the last report. Lost if the actor sleeps; the next change reports again. */
  dirty: boolean;
  /** Bytes stored since the Org actor last heard, per person: its answer is up to a minute behind. */
  added: Map<string, number>;
}
const memory = new WeakMap<NotebookActor, Memory>();
const mem = (a: NotebookActor): Memory => {
  let m = memory.get(a);
  if (!m) memory.set(a, (m = { quotas: new Map(), dirty: false, added: new Map() }));
  return m;
};

const internal = (url: string, init: RequestInit = {}) =>
  new Request(url, { ...init, headers: { 'Content-Type': 'application/json', [`${INTERNAL_PREFIX}caller`]: 'notebook' } });

/** The person's limit and use, from the Org actor, kept a minute. Throws if it cannot be asked. */
async function quotaOf(a: NotebookActor, person: string): Promise<Quota> {
  const m = mem(a);
  const now = a.env.clock.now();
  const kept = m.quotas.get(person);
  const extra = () => m.added.get(person) ?? 0;
  if (kept && now - kept.at < KEEP) return { ...kept.q, used: kept.q.used + extra(), personalUsed: kept.q.personalUsed + extra() };
  const res = await a.env.actors.call('org', 'org', internal(`https://internal/api/v1/org/_quota?person=${encodeURIComponent(person)}`));
  if (!res.ok) throw new Error(`quota: ${res.status}`);
  const q = (await res.json()) as Quota;
  m.quotas.set(person, { at: now, q });
  return { ...q, used: q.used + extra(), personalUsed: q.personalUsed + extra() };
}

function overBy(a: NotebookActor, q: Quota, size: number): ApiError | null {
  if (q.limit !== null && q.used + size > q.limit) return new ApiError('over_limit', 'storage limit', { limit: q.limit, used: q.used });
  const personal = a.meta()!.kind === 'personal';
  if (personal && q.personalLimit !== null && q.personalUsed + size > q.personalLimit) {
    return new ApiError('over_limit', 'personal notebooks limit', { limit: q.personalLimit, used: q.personalUsed });
  }
  return null;
}

/**
 * Before an upload. Refused on a known answer, and also when the Org actor cannot be asked, since the
 * app keeps the file and tries again: nothing is lost by waiting.
 */
export async function checkUpload(a: NotebookActor, c: Caller, size: number): Promise<void> {
  let q: Quota;
  try {
    q = await quotaOf(a, c.person);
  } catch (e) {
    a.env.log.event('notebook.quota-unknown', { notebook: a.env.id, error: String(e) });
    fail('busy', 'limits unknown', { retryAfter: 30 });
  }
  if (size > q!.maxFile) fail('file_too_large', 'largest file', { limit: q!.maxFile, used: q!.used });
  const over = overBy(a, q!, size);
  if (over) throw over;
}

/** Before a push: refused only on a known answer (a passing failure must not stop everyone writing). */
export async function pushRefusal(a: NotebookActor, c: Caller, size: number): Promise<ApiError | null> {
  try {
    return overBy(a, await quotaOf(a, c.person), size);
  } catch {
    return null;
  }
}

/** Something was stored: report use within a minute. `person` and `bytes` count it at once, so a burst cannot pass the limit before the report. */
export async function changed(a: NotebookActor, person?: string, bytes = 0): Promise<void> {
  const m = mem(a);
  if (person && bytes > 0) m.added.set(person, (m.added.get(person) ?? 0) + bytes);
  if (m.dirty) return;
  m.dirty = true;
  await wantAlarm(a, a.env.clock.now() + REPORT_AFTER);
}

/** The alarm's part: send this notebook's use per person to the Org actor. */
export async function reportDue(a: NotebookActor): Promise<void> {
  const m = mem(a);
  if (!m.dirty || !a.meta()) return;
  const sql = a.env.sql;
  const logs = sql.all<{ person_id: string; n: number }>(Q.usageLogsByPerson);
  const files = sql.all<{ uploaded_by: string; n: number }>(Q.usageFilesByPerson);
  const people = new Map<string, { person: string; log: number; file: number }>();
  for (const r of logs) people.set(r.person_id, { person: r.person_id, log: r.n, file: 0 });
  for (const r of files) people.set(r.uploaded_by, { ...(people.get(r.uploaded_by) ?? { person: r.uploaded_by, log: 0 }), file: r.n });
  m.dirty = false;
  const reported = new Map(m.added);
  try {
    const res = await a.env.actors.call(
      'org',
      'org',
      internal('https://internal/api/v1/org/_usage', { method: 'PUT', body: JSON.stringify({ notebook: a.env.id, people: [...people.values()] }) }),
    );
    if (!res.ok) throw new Error(`usage: ${res.status}`);
    m.quotas.clear();
    for (const [p, n] of reported) {
      const left = (m.added.get(p) ?? 0) - n;
      if (left > 0) m.added.set(p, left);
      else m.added.delete(p);
    }
  } catch (e) {
    m.dirty = true;
    a.env.log.event('notebook.usage-report-failed', { notebook: a.env.id, error: String(e) });
    await wantAlarm(a, a.env.clock.now() + REPORT_AFTER);
  }
}
