// A copy of the server kept somewhere else (docs/server/05 §8c): an S3-compatible store or a WebDAV
// folder (which covers Nextcloud and most office suites' file stores). About once a day the server
// makes the same locked archive an admin can save by hand, a page at a time, and puts each page there.
// The archive key is made here, shown once to the admin who set it up and kept by the server only to
// lock each page; the place the copies go to reads nothing. Credentials and the key are never sent back
// out. A run is spread over alarms so no one run holds a server up; a failed run says why and is tried
// again, then each day.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { exportPage, type Cursor } from '../archive/org.js';
import { newRecoveryCode } from '../auth/codes.js';
import { requireAdmin } from '../org/manage.js';
import type { OrgActor } from '../org/actor.js';
import type { Call } from '../org/gate.js';
import { addressProblem, makeTarget, TargetError, type Config, type Fetch, type Target } from './target.js';

const HOUR = 3_600_000;
export const EVERY = 22 * HOUR;
const PAGES_PER_STEP = 20;
const STEP_MS = 15_000;
const SET = /^openote-archive-[0-9]{8}-[0-9]{6}$/;

interface Row {
  kind: 's3' | 'webdav';
  url: string;
  bucket: string;
  region: string;
  path: string;
  user: string;
  secret: string;
  archive_key: string;
  keep: number;
  last_at: number | null;
  last_ok: number | null;
  last_error: string | null;
  last_pages: number | null;
  run_set: string | null;
  run_cursor: string | null;
  run_pages: number;
  run_started: number | null;
  fails: number;
  [k: string]: string | number | null;
}

const row = (a: OrgActor) => a.env.sql.one<Row>('SELECT * FROM offsite WHERE id = 1');
const fetcher = (a: OrgActor): Fetch => a.env.fetch ?? ((u, i) => fetch(u, i));
const targetOf = (a: OrgActor, r: Row | Config): Target => makeTarget({ kind: r.kind, url: r.url, bucket: r.bucket, region: r.region, path: r.path, user: r.user, secret: r.secret }, fetcher(a), () => a.env.clock.now());
const stamp = (ms: number) => new Date(ms).toISOString().replace(/[-:]/g, '').replace(/\.\d{3}Z/, '').replace('T', '-');

/** What an admin sees: where, how it went, never the credentials or the key. */
function out(a: OrgActor) {
  const r = row(a);
  if (!r) return { configured: false };
  return {
    configured: true,
    kind: r.kind,
    where: `${new URL(r.url).host}${r.kind === 's3' ? `/${r.bucket}` : ''}${r.path ? `/${r.path}` : ''}`,
    keep: r.keep,
    last: r.last_at === null ? null : { at: r.last_at, ok: r.last_ok === 1, ...(r.last_ok === 1 ? { pages: r.last_pages } : { error: r.last_error }) },
    running: r.run_set !== null,
  };
}

/** `GET /api/v1/org/offsite`. */
export function offsiteGet(a: OrgActor, call: Call): Response {
  requireAdmin(call.who!);
  return json(out(a));
}

function configFrom(a: OrgActor, b: Record<string, unknown>): Config {
  const text = (k: string, max = 300): string => {
    const v = b[k];
    if (typeof v !== 'string' || v.length > max) fail('bad_request', k, { field: k });
    return (v as string).trim();
  };
  const kind = b.kind === 's3' || b.kind === 'webdav' ? b.kind : fail('bad_request', 'kind', { field: 'kind' });
  const url = text('url', 500);
  const why = addressProblem(url, !!a.env.allowPrivateOffsite);
  if (why) fail('bad_request', why, { field: 'url' });
  const path = text('path', 200).replace(/^\/+|\/+$/g, '');
  if (path.split('/').some((p) => p === '..' || p === '.')) fail('bad_request', 'path', { field: 'path' });
  const bucket = kind === 's3' ? text('bucket', 100) : '';
  if (kind === 's3' && !/^[A-Za-z0-9._-]{1,100}$/.test(bucket)) fail('bad_request', 'bucket', { field: 'bucket' });
  const user = text('user');
  const secret = text('secret', 500);
  if (!user || !secret) fail('bad_request', 'secret', { field: user ? 'secret' : 'user' });
  return { kind: kind as 's3' | 'webdav', url, bucket, region: kind === 's3' ? text('region', 40) || 'us-east-1' : '', path, user, secret };
}

/**
 * The one answer an admin gets when a place does not work, whatever went wrong there. Telling "no answer",
 * "wrong answer" and "sign-in refused" apart would let an admin use the server to find out what is listening
 * where. Which it was goes to the server's own log.
 */
const FAILED = 'unreachable';
const reasonOf = (e: unknown): string => (e instanceof TargetError ? e.code : 'other');

/**
 * `PUT /api/v1/org/offsite` `{kind, url, bucket?, region?, path?, user, secret, keep?, confirm}`: sets the place and
 * tries it with a small file before keeping it. Returns the archive key, once. Typed server name to confirm.
 */
export async function offsitePut(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const b = call.json<Record<string, unknown>>();
  if (typeof b.confirm !== 'string' || b.confirm.trim() !== a.org().name) fail('confirm_required', 'type the name of this server', { field: 'confirm' });
  const c = configFrom(a, b);
  const keep = typeof b.keep === 'number' && Number.isInteger(b.keep) && b.keep >= 1 && b.keep <= 60 ? b.keep : 7;
  const t = targetOf(a, c);
  const probe = `.openote-test-${stamp(a.env.clock.now())}`;
  try {
    await t.put(probe, new TextEncoder().encode('openote'));
    await t.remove([probe]);
  } catch (e) {
    a.env.log.event('offsite.refused', { code: reasonOf(e) });
    fail('bad_request', 'the place could not be used', { field: 'url', why: FAILED });
  }
  const key = newRecoveryCode();
  const now = a.env.clock.now();
  a.env.sql.run('DELETE FROM offsite');
  a.env.sql.run(
    'INSERT INTO offsite (id, kind, url, bucket, region, path, user, secret, archive_key, keep, updated_by, updated_at) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
    c.kind, c.url, c.bucket, c.region, c.path, c.user, c.secret, key, keep, w.person.id, now,
  );
  a.audit(w.person, w.device.id, 'offsite.set', `org:${a.org().id}`, { kind: c.kind, host: new URL(c.url).host });
  await arm(a);
  return json({ ...out(a), key }, 201);
}

/** `DELETE /api/v1/org/offsite`: stops. Copies already there stay. */
export function offsiteDelete(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  a.env.sql.run('DELETE FROM offsite');
  a.audit(w.person, w.device.id, 'offsite.off', `org:${a.org().id}`);
  return json({ configured: false });
}

/** `POST /api/v1/org/offsite/now`: starts a copy now. */
export async function offsiteNow(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  if (!row(a)) fail('not_found');
  await begin(a);
  await arm(a);
  a.audit(w.person, w.device.id, 'offsite.now', `org:${a.org().id}`);
  return json(out(a), 202);
}

async function begin(a: OrgActor): Promise<void> {
  const r = row(a);
  if (!r || r.run_set !== null) return;
  const now = a.env.clock.now();
  a.env.sql.run('UPDATE offsite SET run_set = ?, run_cursor = NULL, run_pages = 0, run_started = ? WHERE id = 1', `openote-archive-${stamp(now)}`, now);
}

/** Alarm hook: starts a copy when one is due, and carries a run on a few pages at a time. */
export async function onAlarm(a: OrgActor): Promise<void> {
  let r = row(a);
  if (!r) return;
  const now = a.env.clock.now();
  if (r.run_set === null) {
    const wait = r.last_ok === 1 ? EVERY : Math.min(HOUR * Math.pow(2, r.fails), EVERY);
    if (r.last_at !== null && now - r.last_at < wait) return;
    await begin(a);
    r = row(a)!;
  }
  try {
    await step(a, r);
  } catch (e) {
    a.env.sql.run('UPDATE offsite SET run_set = NULL, run_cursor = NULL, run_pages = 0, last_at = ?, last_ok = 0, last_error = ?, fails = fails + 1 WHERE id = 1', a.env.clock.now(), FAILED);
    a.env.log.event('offsite.failed', { code: reasonOf(e) });
    a.audit(null, null, 'offsite.failed', `org:${a.org().id}`, { code: FAILED });
  }
}

/** Wakes the server when the next page or the next copy is due, without moving any other alarm later. */
export async function arm(a: OrgActor): Promise<void> {
  const r = row(a);
  if (!r) return;
  const now = a.env.clock.now();
  const at = r.run_set !== null ? now + 2000 : (r.last_at ?? now) + (r.last_ok === 1 || r.last_at === null ? (r.last_at === null ? 0 : EVERY) : Math.min(HOUR * Math.pow(2, r.fails), EVERY));
  const have = await a.env.scheduler.getAlarm();
  if (have === null || at < have) await a.env.scheduler.setAlarm(Math.max(at, now + 500));
}

async function step(a: OrgActor, r: Row): Promise<void> {
  const t = targetOf(a, r);
  const started = a.env.clock.now();
  let cursor: Cursor | null = r.run_cursor ? (JSON.parse(r.run_cursor) as Cursor) : null;
  let pages = r.run_pages;
  const set = r.run_set!;
  for (let i = 0; i < PAGES_PER_STEP; i++) {
    const page = await exportPage(a, r.archive_key, cursor, () => undefined);
    pages++;
    await t.put(`${set}/${String(pages).padStart(6, '0')}.jsonl`, new TextEncoder().encode(`${JSON.stringify(page.line)}\n`));
    cursor = page.next;
    if (cursor === null) {
      await t.put(`${set}/DONE`, new TextEncoder().encode(JSON.stringify({ pages, at: a.env.clock.now(), server: a.org().name })));
      await prune(a, r, t);
      a.env.sql.run('UPDATE offsite SET run_set = NULL, run_cursor = NULL, run_pages = 0, last_at = ?, last_ok = 1, last_error = NULL, last_pages = ?, fails = 0 WHERE id = 1', a.env.clock.now(), pages);
      return;
    }
    a.env.sql.run('UPDATE offsite SET run_cursor = ?, run_pages = ? WHERE id = 1', JSON.stringify(cursor), pages);
    if (a.env.clock.now() - started > STEP_MS) break;
  }
}

/** Drops the oldest finished copies beyond `keep`: only sets this made (by name), only ones with a DONE marker. */
async function prune(a: OrgActor, r: Row, t: Target): Promise<void> {
  const names = await t.list('');
  const sets = new Map<string, string[]>();
  for (const n of names) {
    const [set, ...rest] = n.split('/');
    if (set && rest.length === 1 && SET.test(set)) sets.set(set, [...(sets.get(set) ?? []), n]);
  }
  const finished = [...sets.entries()].filter(([, files]) => files.some((f) => f.endsWith('/DONE'))).map(([s]) => s).sort();
  const drop = finished.slice(0, Math.max(0, finished.length - r.keep));
  for (const s of drop) await t.remove([...(sets.get(s) ?? [])].sort().reverse());
}
