// A copy of the server kept somewhere else (docs/server/05 §8c): an S3-compatible store, a WebDAV folder
// (which covers Nextcloud and most office suites' file stores), Google Drive or OneDrive. About once a day
// the server makes the same locked archive an admin can save by hand, a page at a time, and puts each page
// there. The archive key is shown once to the admin who set it up and kept by the server only to lock each
// page; the place the copies go to reads nothing. Credentials and the key are never sent back out.
//
// A run is spread over alarms, within what one run of the host may call out (Cloudflare's free plan: 50
// calls), and remembers how far it got. A step that fails is tried again from there for about two hours; then
// the run is given up, the admin is told, and a new one starts later. A copy counts once its `DONE` is there.
// Tidying is its own step afterwards, so trouble with an old copy never spoils a new one: it removes only
// this server's own sets, only when `keep` finished ones are there, and half-made ones left by a failed run.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { exportPage, type Cursor } from '../archive/org.js';
import { newRecoveryCode, normaliseRecoveryCode } from '../auth/codes.js';
import { requireAdmin } from '../org/manage.js';
import { randomBytes } from '../auth/bytes.js';
import type { PersonRow } from '../org/rows.js';
import type { OrgActor } from '../org/actor.js';
import type { Call } from '../org/gate.js';
import { appFor, type DriveKind } from './apps.js';
import { pollDevice, startDevice } from './oauth.js';
import { addressProblem, makeTarget, TargetError, type Config, type Fetch, type Memory, type Target } from './target.js';

const MINUTE = 60_000;
const HOUR = 60 * MINUTE;
export const EVERY = 22 * HOUR;
const STEP_MS = 15_000;
/** Waits between tries of one step. After the last, the run is given up. */
const AGAIN = [MINUTE, 5 * MINUTE, 15 * MINUTE, 30 * MINUTE, HOUR];
/** Pages and calls for one run of a host that has no limit of its own. */
const BUDGET = { calls: 200, pages: 20 };

interface Row {
  kind: Config['kind'];
  /** Marks this server's sets, so two servers can share one place. */
  tag: string;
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
  /** Tries of the current step, and when the next one is. */
  tries: number;
  next_at: number;
  /** 1 while old copies are to be looked through. */
  tidy: number;
  /** Sets known to be finished, as JSON. */
  known: string;
  memory: string;
  /** The account's name, where it is known. */
  account: string;
  [k: string]: string | number | null;
}

const row = (a: OrgActor) => a.env.sql.one<Row>('SELECT * FROM copy_place WHERE id = 1');
const fetcher = (a: OrgActor): Fetch => a.env.fetch ?? ((u, i) => fetch(u, i));
const isDrive = (k: string): k is DriveKind => k === 'google' || k === 'microsoft';
/** A target whose calls are counted. */
function targetOf(a: OrgActor, r: Row | Config, memory: Memory): { t: Target; calls: () => number } {
  let n = 0;
  const f = fetcher(a);
  const counted: Fetch = (u, i) => (n++, f(u, i));
  const c: Config = { kind: r.kind, url: r.url, bucket: r.bucket, region: r.region, path: r.path, user: r.user, secret: r.secret };
  return { t: makeTarget(c, counted, () => a.env.clock.now(), memory, isDrive(r.kind) ? appFor(r.kind, a.env.driveApps) : null), calls: () => n };
}
const setName = (r: Row, ms: number) => `openote-archive-${stamp(ms)}-${r.tag}`;
const mineOf = (r: Row) => new RegExp(`^openote-archive-[0-9]{8}-[0-9]{6}-${r.tag}$`);
const stamp = (ms: number) => new Date(ms).toISOString().replace(/[-:]/g, '').replace(/\.\d{3}Z/, '').replace('T', '-');

/** What an admin sees: where, how it went, never the credentials or the key. */
function out(a: OrgActor) {
  const r = row(a);
  // Which kinds this server can offer.
  const kinds = ['s3', 'webdav', ...(['google', 'microsoft'] as const).filter((k) => appFor(k, a.env.driveApps))];
  if (!r) return { configured: false, kinds };
  return {
    configured: true,
    kinds,
    kind: r.kind,
    where: isDrive(r.kind) ? r.account : `${new URL(r.url).host}${r.kind === 's3' ? `/${r.bucket}` : ''}${r.path ? `/${r.path}` : ''}`,
    keep: r.keep,
    last: r.last_at === null ? null : { at: r.last_at, ok: r.last_ok === 1, ...(r.last_ok === 1 ? { pages: r.last_pages } : { error: r.last_error }) },
    running: r.run_set !== null,
    // The last try did not get through; it is tried again by itself.
    waiting: r.run_set !== null && r.tries > 0,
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
/** Google's and Microsoft's addresses are fixed, so what they said can be told. */
const toldOf = (kind: string, e: unknown): string => (isDrive(kind) && (reasonOf(e) === 'signin' || reasonOf(e) === 'full') ? reasonOf(e) : FAILED);

/** The key the app made and shows the admin itself, or a new one. */
function keyFrom(b: Record<string, unknown>): string {
  if (b.key === undefined) return newRecoveryCode();
  const k = typeof b.key === 'string' ? normaliseRecoveryCode(b.key) : null;
  if (!k) fail('bad_request', 'key', { field: 'key' });
  return k!;
}
const keepFrom = (b: Record<string, unknown>) => (typeof b.keep === 'number' && Number.isInteger(b.keep) && b.keep >= 1 && b.keep <= 60 ? b.keep : 7);

/** Puts a small file there and takes it away again. */
async function probe(a: OrgActor, c: Config, memory: Memory): Promise<void> {
  const { t } = targetOf(a, c, memory);
  const set = `openote-test-${stamp(a.env.clock.now())}`;
  await t.put(set, 'DONE', new TextEncoder().encode('openote'));
  await t.drop(set, 10);
  delete memory.set;
  delete memory.setId;
}

async function keepPlace(a: OrgActor, p: { c: Config; key: string; keep: number; memory: Memory; account: string; person: PersonRow; device: string }): Promise<void> {
  const { c } = p;
  const tag = [...randomBytes(3)].map((x) => x.toString(16).padStart(2, '0')).join('');
  a.env.sql.tx(() => {
    a.env.sql.run('DELETE FROM copy_place');
    a.env.sql.run(
      'INSERT INTO copy_place (id, kind, tag, url, bucket, region, path, user, secret, archive_key, keep, memory, account, updated_by, updated_at) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      c.kind, tag, c.url, c.bucket, c.region, c.path, c.user, c.secret, p.key, p.keep, JSON.stringify(p.memory), p.account, p.person.id, a.env.clock.now(),
    );
  });
  a.audit(p.person, p.device, 'offsite.set', `org:${a.org().id}`, { kind: c.kind, ...(isDrive(c.kind) ? {} : { host: new URL(c.url).host }) });
  await arm(a);
}

/**
 * `PUT /api/v1/org/offsite` `{kind, url, bucket?, region?, path?, user, secret, keep?, key?, confirm}`: sets the place and
 * tries it with a small file before keeping it. Returns the archive key, once. Typed server name to confirm.
 */
export async function offsitePut(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const b = call.json<Record<string, unknown>>();
  if (typeof b.confirm !== 'string' || b.confirm.trim() !== a.org().name) fail('confirm_required', 'type the name of this server', { field: 'confirm' });
  const c = configFrom(a, b);
  const key = keyFrom(b);
  const memory: Memory = {};
  try {
    await probe(a, c, memory);
  } catch (e) {
    a.env.log.event('offsite.refused', { code: reasonOf(e) });
    fail('bad_request', 'the place could not be used', { field: 'url', why: FAILED });
  }
  await keepPlace(a, { c, key, keep: keepFrom(b), memory, account: '', person: w.person, device: w.device.id });
  return json({ ...out(a), key }, 201);
}

interface SignIn {
  kind: DriveKind;
  device_code: string;
  user_code: string;
  url: string;
  interval_ms: number;
  expires_at: number;
  next_at: number;
  archive_key: string;
  keep: number;
  person_id: string;
  [k: string]: string | number | null;
}
const signInRow = (a: OrgActor) => a.env.sql.one<SignIn>('SELECT * FROM copy_signin WHERE id = 1');

/**
 * `POST /api/v1/org/offsite/sign-in` `{kind: 'google' | 'microsoft', keep?, key?, confirm}`: starts signing in to a Drive or
 * OneDrive. Answers with the code and the page to type it at; `offsiteSignInGet` says when it is done.
 */
export async function offsiteSignIn(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const b = call.json<Record<string, unknown>>();
  if (typeof b.confirm !== 'string' || b.confirm.trim() !== a.org().name) fail('confirm_required', 'type the name of this server', { field: 'confirm' });
  const kind = isDrive(String(b.kind)) ? (b.kind as DriveKind) : fail('bad_request', 'kind', { field: 'kind' });
  const app = appFor(kind as DriveKind, a.env.driveApps);
  if (!app) fail('bad_request', 'this server cannot do that', { field: 'kind' });
  const key = keyFrom(b);
  // Approved for a new admin: a code made now would be old by the time they look, so they start again and need not ask.
  if (call.approved) return json({ approved: true });
  try {
    const d = await startDevice(fetcher(a), kind as DriveKind, app!);
    const now = a.env.clock.now();
    a.env.sql.run('DELETE FROM copy_signin');
    a.env.sql.run(
      'INSERT INTO copy_signin (id, kind, device_code, user_code, url, interval_ms, expires_at, next_at, archive_key, keep, person_id) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
      kind as string, d.deviceCode, d.userCode, d.url, d.interval * 1000, now + d.expiresIn * 1000, now + d.interval * 1000, key, keepFrom(b), w.person.id,
    );
    return json({ state: 'waiting', code: d.userCode, url: d.url, expires: now + d.expiresIn * 1000, interval: d.interval }, 201);
  } catch (e) {
    a.env.log.event('offsite.sign-in-failed', { code: reasonOf(e), error: String(e) });
    return fail('busy', 'the sign-in could not be started', { retryAfter: 60 });
  }
}

/** `GET /api/v1/org/offsite/sign-in`: `waiting`, `done`, `declined`, `expired`, `failed` or `none`. Only for the admin who started it. */
export async function offsiteSignInGet(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const s = signInRow(a);
  if (!s || s.person_id !== w.person.id) return json({ state: 'none' });
  const now = a.env.clock.now();
  const end = (state: string) => {
    a.env.sql.run('DELETE FROM copy_signin WHERE device_code = ?', s.device_code);
    return json({ state });
  };
  if (now >= s.expires_at) return end('expired');
  const waiting = () => json({ state: 'waiting', code: s.user_code, url: s.url, expires: s.expires_at, interval: s.interval_ms / 1000 });
  if (now < s.next_at) return waiting();
  // Before asking, so two looks at once ask once.
  a.env.sql.run('UPDATE copy_signin SET next_at = ? WHERE id = 1', now + s.interval_ms);
  const app = appFor(s.kind, a.env.driveApps);
  if (!app) return end('failed');
  try {
    const got = await pollDevice(fetcher(a), s.kind, app, s.device_code);
    if (got.state === 'waiting') return waiting();
    if (got.state === 'slower') {
      // Asked to go slower: five seconds more each time, as the standard says.
      a.env.sql.run('UPDATE copy_signin SET interval_ms = interval_ms + 5000, next_at = ? WHERE id = 1', now + s.interval_ms + 5000);
      return waiting();
    }
    if (got.state !== 'done') return end(got.state);
    // A second look may have come while this one was asking: one of them keeps the place.
    if (a.env.sql.run('DELETE FROM copy_signin WHERE device_code = ?', s.device_code).changes === 0) return json({ state: 'done' });
    const c: Config = { kind: s.kind, url: '', bucket: '', region: '', path: '', user: '', secret: got.tokens.refresh };
    const memory: Memory = { token: got.tokens.access, tokenUntil: now + got.tokens.expiresIn * 1000 };
    try {
      await probe(a, c, memory);
    } catch (e) {
      a.env.log.event('offsite.refused', { code: reasonOf(e) });
      return json({ state: 'failed', why: toldOf(s.kind, e) });
    }
    await keepPlace(a, { c, key: s.archive_key, keep: s.keep, memory, account: '', person: w.person, device: w.device.id });
    return json({ state: 'done' });
  } catch (e) {
    a.env.log.event('offsite.sign-in-failed', { code: reasonOf(e), error: String(e) });
    if (reasonOf(e) === 'unreachable') return waiting();
    return end('failed');
  }
}

/** `DELETE /api/v1/org/offsite`: stops. Copies already there stay. */
export function offsiteDelete(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  a.env.sql.run('DELETE FROM copy_place');
  a.audit(w.person, w.device.id, 'offsite.off', `org:${a.org().id}`);
  return json({ configured: false });
}

/** `POST /api/v1/org/offsite/now`: starts a copy now. */
export async function offsiteNow(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  if (!row(a)) fail('not_found');
  begin(a);
  // One waiting to be tried again is tried now.
  a.env.sql.run('UPDATE copy_place SET next_at = 0 WHERE id = 1');
  await arm(a);
  a.audit(w.person, w.device.id, 'offsite.now', `org:${a.org().id}`);
  return json(out(a), 202);
}

function begin(a: OrgActor): void {
  const r = row(a);
  if (!r || r.run_set !== null) return;
  const now = a.env.clock.now();
  a.env.sql.run('UPDATE copy_place SET run_set = ?, run_cursor = NULL, run_pages = 0, run_started = ?, tries = 0, next_at = 0, tidy = 0 WHERE id = 1', setName(r, now), now);
}

/** When the next copy is due. */
function dueAt(r: Row): number {
  if (r.last_at === null) return 0;
  return r.last_at + (r.last_ok === 1 ? EVERY : Math.min(HOUR * Math.pow(2, r.fails), EVERY));
}

// Each change names the place's tag: an admin may have set another place while a call was out.

/** Alarm hook: starts a copy when one is due, and carries a run, or the tidying after it, a step further. */
export async function onAlarm(a: OrgActor): Promise<void> {
  let r = row(a);
  if (!r) return;
  const now = a.env.clock.now();
  if (r.run_set === null && now >= dueAt(r)) {
    begin(a);
    r = row(a)!;
  }
  if ((r.run_set === null && !r.tidy) || now < r.next_at) return;
  const running = r.run_set !== null;
  const memory = JSON.parse(r.memory) as Memory;
  let failed: unknown = null;
  try {
    await (running ? step(a, r, memory) : tidy(a, r, memory));
  } catch (e) {
    failed = e;
  }
  // Microsoft's sign-in changes with each use, so it is kept even when the step failed.
  a.env.sql.run('UPDATE copy_place SET memory = ? WHERE id = 1 AND tag = ?', JSON.stringify(memory), r.tag);
  if (failed === null) return;
  const code = reasonOf(failed);
  a.env.log.event(running ? 'offsite.trouble' : 'offsite.tidy-trouble', { code, tries: r.tries + 1, error: String(failed) });
  const wait = AGAIN[r.tries];
  if (wait !== undefined && code !== 'signin' && (code !== 'full' || r.tries < 1)) {
    a.env.sql.run('UPDATE copy_place SET tries = tries + 1, next_at = ? WHERE id = 1 AND tag = ?', a.env.clock.now() + Math.max(wait, failed instanceof TargetError ? failed.wait : 0), r.tag);
    return;
  }
  if (!running) return void a.env.sql.run('UPDATE copy_place SET tidy = 0, tries = 0, next_at = 0 WHERE id = 1 AND tag = ?', r.tag);
  const told = toldOf(r.kind, failed);
  // What this run left half done is removed next, or a place that is full would only get fuller.
  a.env.sql.run('UPDATE copy_place SET run_set = NULL, run_cursor = NULL, run_pages = 0, last_at = ?, last_ok = 0, last_error = ?, fails = fails + 1, tries = 0, next_at = 0, tidy = ? WHERE id = 1 AND tag = ?', a.env.clock.now(), told, told === 'signin' ? 0 : 1, r.tag);
  a.env.log.event('offsite.failed', { code });
  a.audit(null, null, 'offsite.failed', `org:${a.org().id}`, { code: told });
}

/** Wakes the server when the next page or the next copy is due, without moving any other alarm later. */
export async function arm(a: OrgActor): Promise<void> {
  const r = row(a);
  if (!r) return;
  const now = a.env.clock.now();
  const at = Math.max(r.run_set !== null || r.tidy ? Math.max(now + 2000, r.next_at) : dueAt(r), now + 500);
  const have = await a.env.scheduler.getAlarm();
  if (have === null || at < have) await a.env.scheduler.setAlarm(at);
}

async function step(a: OrgActor, r: Row, memory: Memory): Promise<void> {
  const { t, calls } = targetOf(a, r, memory);
  const max = a.env.outgoing ?? BUDGET;
  const started = a.env.clock.now();
  let cursor: Cursor | null = r.run_cursor ? (JSON.parse(r.run_cursor) as Cursor) : null;
  let pages = r.run_pages;
  const set = r.run_set!;
  let again = r.tries > 0;
  // Pages done but not the last word: only `DONE` is left to put.
  let done = r.run_cursor === 'null';
  if (done) cursor = null;
  for (let i = 0; i < max.pages && !done; i++) {
    const page = await exportPage(a, r.archive_key, cursor, () => undefined);
    await t.put(set, `${String(pages + 1).padStart(6, '0')}.jsonl`, new TextEncoder().encode(`${JSON.stringify(page.line)}\n`), again);
    again = false;
    pages++;
    cursor = page.next;
    done = cursor === null;
    a.env.sql.run('UPDATE copy_place SET run_cursor = ?, run_pages = ?, tries = 0, next_at = 0 WHERE id = 1 AND tag = ?', JSON.stringify(cursor), pages, r.tag);
    // The most one page takes: a renewed sign-in, a folder and the page itself.
    if (calls() + 6 > max.calls || a.env.clock.now() - started > STEP_MS) break;
  }
  if (!done || calls() + 6 > max.calls) return;
  await t.put(set, 'DONE', new TextEncoder().encode(JSON.stringify({ pages, at: a.env.clock.now() })), again);
  a.env.sql.run('UPDATE copy_place SET run_set = NULL, run_cursor = NULL, run_pages = 0, last_at = ?, last_ok = 1, last_error = NULL, last_pages = ?, fails = 0, tries = 0, next_at = 0, tidy = 1, known = ? WHERE id = 1 AND tag = ?', a.env.clock.now(), pages, JSON.stringify([...(JSON.parse(r.known) as string[]), set]), r.tag);
}

/** Removes this server's copies beyond the newest `keep` finished ones, and half-made ones. */
async function tidy(a: OrgActor, r: Row, memory: Memory): Promise<void> {
  const { t, calls } = targetOf(a, r, memory);
  const max = (a.env.outgoing ?? BUDGET).calls;
  const there = (await t.sets(mineOf(r))).sort().reverse();
  const known = new Set((JSON.parse(r.known) as string[]).filter((s) => there.includes(s)));
  let finished = 0;
  for (const set of there) {
    if (calls() + 6 > max) return void a.env.sql.run('UPDATE copy_place SET known = ? WHERE id = 1 AND tag = ?', JSON.stringify([...known]), r.tag);
    if (finished < r.keep && (known.has(set) || (await t.has(set, 'DONE')))) {
      finished++;
      known.add(set);
      continue;
    }
    // Half-made, or older than the ones kept.
    known.delete(set);
    a.env.sql.run('UPDATE copy_place SET known = ? WHERE id = 1 AND tag = ?', JSON.stringify([...known]), r.tag);
    if (!(await t.drop(set, max - calls() - 1))) return;
  }
  a.env.sql.run('UPDATE copy_place SET tidy = 0, tries = 0, next_at = 0, known = ? WHERE id = 1 AND tag = ?', JSON.stringify([...known]), r.tag);
}
