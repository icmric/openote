// The server's own updates (docs/server/20-updates.md, 05 §4, spec 15 /api/v1/org/updates).
//
// The server installs its own updates: automatically once a day at `updates.time` when
// `updates.auto` is on (the default), or when an admin presses Install in the app. Either way the
// same steps run here, and the host's Updater does only the host's part:
//   1. find the newest release, check its signature and the file's hash (nothing unsigned, ever);
//   2. never go backwards, and never past what the release says this server can jump from;
//   3. keep a way back (the build running now, and a data backup where the host can);
//   4. install. The running build may stop here, so everything needed afterwards is saved first;
//   5. the new build, when it starts, checks itself: it opened its database and migrated, so it
//      records the update as done; if it could not migrate, it goes back to the previous build.
// Installing runs from the alarm, never inside a request, so a restart cannot cut off an answer.
import { abandoned, carryWithKept } from './kept.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { SERVER_VERSION } from '../version.js';
import { compareVersions, newestRelease, releaseFile, RELEASE_KEYS, RELEASES, UpdateProblem, type CheckedRelease } from '../update/release.js';
import type { Backups } from '../ports.js';
import type { OrgActor } from './actor.js';
import { requireAdmin, type Call } from './gate.js';
import { Q } from './queries.js';
import { putSetting } from './settings.js';

const MINUTE = 60_000;
const DAY = 86_400_000;
/** How long a started install may take before the build still running calls it failed. */
const INSTALL_WAIT = 15 * MINUTE;

export interface UpdateRow {
  [k: string]: string | number | null;
  phase: 'idle' | 'queued' | 'downloading' | 'installing' | 'done' | 'failed' | 'rolled_back';
  from_version: string | null;
  to_version: string | null;
  by_person: string | null;
  previous: string | null;
  backup: string | null;
  error: string | null;
  started_at: number | null;
  finished_at: number | null;
  available: string | null;
  checked_at: number | null;
  next_check: number | null;
}

/** What is known about updates; the one row, made when missing. */
export function updateRow(a: OrgActor): UpdateRow {
  a.env.sql.run(Q.updateEnsure);
  return a.env.sql.one<UpdateRow>(Q.updateGet)!;
}

/** Minutes the clock in `timeZone` is ahead of UTC at `now`. */
export function zoneOffsetMinutes(now: number, timeZone: string): number {
  const p = Object.fromEntries(
    new Intl.DateTimeFormat('en-GB', { timeZone, hourCycle: 'h23', year: 'numeric', month: 'numeric', day: 'numeric', hour: 'numeric', minute: 'numeric', second: 'numeric' })
      .formatToParts(now)
      .map((x) => [x.type, Number(x.value)]),
  ) as Record<string, number>;
  return Math.round((Date.UTC(p.year!, p.month! - 1, p.day!, p.hour!, p.minute!, p.second!) - Math.floor(now / 1000) * 1000) / 60000);
}

/** The next time the clock in `timeZone` reads `hhmm`, after `now`. */
export function nextLocalTime(now: number, timeZone: string, hhmm: string): number {
  const [h, m] = hhmm.split(':').map(Number) as [number, number];
  const parts = (t: number) => {
    const p = Object.fromEntries(
      new Intl.DateTimeFormat('en-GB', { timeZone, hourCycle: 'h23', year: 'numeric', month: 'numeric', day: 'numeric', hour: 'numeric', minute: 'numeric', second: 'numeric' })
        .formatToParts(t)
        .map((x) => [x.type, Number(x.value)]),
    ) as Record<string, number>;
    return p;
  };
  const offsetAt = (t: number) => {
    const p = parts(t);
    return Date.UTC(p.year!, p.month! - 1, p.day!, p.hour!, p.minute!, p.second!) - Math.floor(t / 1000) * 1000;
  };
  const today = parts(now);
  for (let d = 0; d < 3; d++) {
    const guess = Date.UTC(today.year!, today.month! - 1, today.day! + d, h, m) - offsetAt(now);
    const at = Date.UTC(today.year!, today.month! - 1, today.day! + d, h, m) - offsetAt(guess);
    if (at > now) return at;
  }
  return now + DAY;
}

const isAuto = (a: OrgActor) => a.setting<boolean>('updates.auto');
const timeOf = (a: OrgActor) => a.setting<string>('updates.time');

/** A spread of up to half an hour, the same every day for one server, so servers do not all ask at once. */
function spread(a: OrgActor): number {
  let h = 0;
  for (const c of a.org().id) h = (h * 31 + c.charCodeAt(0)) >>> 0;
  return h % (30 * MINUTE);
}

function scheduleCheck(a: OrgActor): number {
  const at = nextLocalTime(a.env.clock.now(), a.org().time_zone, timeOf(a)) + spread(a);
  a.env.sql.run(Q.updateNext, at);
  return at;
}

/**
 * Makes sure the alarm wakes the server for its next update check and any queued install.
 * Returns false while there is nothing to wake for yet (a server still being set up).
 */
export async function ensureUpdateAlarm(a: OrgActor): Promise<boolean> {
  const r = updateRow(a);
  let want: number | null = null;
  if (r.phase === 'queued') want = a.env.clock.now();
  else if (r.phase === 'installing' && r.started_at !== null) want = r.started_at + INSTALL_WAIT;
  else if (a.org().state === 'active' && isAuto(a)) want = r.next_check ?? scheduleCheck(a);
  if (want === null) return a.org().state === 'active';
  const have = await a.env.scheduler.getAlarm();
  if (have === null || want < have) await a.env.scheduler.setAlarm(want);
  return true;
}

function history(a: OrgActor, action: string, version: string | null, detail: Record<string, unknown> = {}): void {
  a.audit(null, null, `server.update.${action}`, `server:${version ?? SERVER_VERSION}`, { version, ...detail });
}

/** What the new build does first, once: settle an install that was under way when it started. */
export async function afterStart(a: OrgActor): Promise<void> {
  const r = updateRow(a);
  const now = a.env.clock.now();
  if (r.phase !== 'installing') return;
  if (r.to_version === SERVER_VERSION) {
    // This build is the one being installed, and it opened and migrated its database: done.
    a.env.sql.run(Q.updatePhase, 'done', null, now);
    history(a, 'installed', SERVER_VERSION, { from: r.from_version, by: r.by_person, backup: r.backup });
    a.env.log.event('update.done', { from: r.from_version, to: SERVER_VERSION });
  } else if (r.started_at !== null && now - r.started_at > INSTALL_WAIT) {
    // The old build is still the one running long after the install: it did not take.
    a.env.sql.run(Q.updatePhase, 'failed', 'did_not_start', now);
    history(a, 'failed', r.to_version, { why: 'did_not_start' });
  }
}

/**
 * The database could not be opened by this build, just after an update installed it: go back to the
 * build before. Called before anything else touches the database, with what the old build saved.
 */
export async function rollBackAfterBadStart(a: { env: OrgActor['env'] }, previous: string | null, why: string): Promise<boolean> {
  const u = a.env.updater;
  if (!u) return false;
  a.env.log.event('update.rollback', { why });
  await u.rollback(previous);
  return true;
}

function available(r: UpdateRow): { version: string; urgent: boolean; notes: string; released?: string } | null {
  if (!r.available) return null;
  const v = JSON.parse(r.available) as { version: string; urgent: boolean; notes: string; released?: string };
  return compareVersions(v.version, SERVER_VERSION) > 0
    ? { version: v.version, urgent: v.urgent, notes: v.notes, ...(v.released ? { released: v.released } : {}) }
    : null;
}

/** Checks the newest release and remembers what it offers. */
async function check(a: OrgActor): Promise<CheckedRelease> {
  const u = a.env.updater!;
  const rel = await newestRelease((url) => u.fetch(url), u.releases ?? RELEASES, u.keys ?? RELEASE_KEYS);
  const m = rel.manifest;
  a.env.sql.run(Q.updateChecked, JSON.stringify({ version: m.server, urgent: m.urgent === true, notes: m.notes ?? '', ...(m.released ? { released: m.released } : {}), minServer: m.minServer }), a.env.clock.now());
  return rel;
}

/** Steps 1 to 4. Returns quietly when there is nothing newer; throws UpdateProblem when it cannot. */
async function install(a: OrgActor, by: string | null): Promise<void> {
  const u = a.env.updater;
  if (!u) throw new UpdateProblem('blocked', 'no_updater');
  const blocked = await u.blocked();
  if (blocked) throw new UpdateProblem('blocked', blocked);
  const rel = await check(a);
  const m = rel.manifest;
  if (compareVersions(m.server, SERVER_VERSION) <= 0) return; // never backwards, never the same again
  if (compareVersions(SERVER_VERSION, m.minServer) < 0) throw new UpdateProblem('too_old', m.minServer);
  const now = a.env.clock.now();
  a.env.sql.run(Q.updateStart, SERVER_VERSION, m.server, now);
  const file = await releaseFile((url) => u.fetch(url), u.releases ?? RELEASES, rel, u.build === 'cloudflare' ? m.cloudflare.file : m.docker.file);
  const previous = await u.current();
  const backup = await u.backup();
  a.env.sql.run(Q.updateInstalling, previous, backup, by);
  a.env.log.event('update.install', { from: SERVER_VERSION, to: m.server, by });
  await u.install(file, m);
}

/** Runs from the alarm: a queued install, or the daily automatic one. */
export async function onUpdateAlarm(a: OrgActor): Promise<void> {
  if (a.org().state !== 'active') return;
  await afterStart(a);
  const r = updateRow(a);
  const now = a.env.clock.now();
  const auto = isAuto(a) && r.next_check !== null && r.next_check <= now;
  if (r.phase !== 'queued' && !auto) return;
  if (auto) scheduleCheck(a);
  if (!a.env.updater) {
    if (r.phase === 'queued') a.env.sql.run(Q.updatePhase, 'failed', 'blocked:no_updater', now);
    return;
  }
  try {
    await install(a, r.phase === 'queued' ? r.by_person : null);
    // Nothing newer: an admin's press ends here; the automatic check leaves no trace.
    if (updateRow(a).phase === 'queued') a.env.sql.run(Q.updatePhase, 'idle', null, a.env.clock.now());
  } catch (e) {
    const code = e instanceof UpdateProblem ? e.message : 'install_failed';
    a.env.sql.run(Q.updatePhase, 'failed', code, a.env.clock.now());
    history(a, 'failed', updateRow(a).to_version, { why: code });
    a.env.log.event('update.failed', { why: code, error: String(e) });
  }
}

// ------------------------------------------------------------------ the admin's routes

function out(a: OrgActor) {
  const r = updateRow(a);
  const rows = a.env.sql.all<{ at: number; action: string; detail: string }>(Q.updateHistory);
  const kinds: Record<string, string> = { installed: 'installed', failed: 'failed', 'rolled-back': 'rolled-back', skipped: 'skipped' };
  return {
    auto: isAuto(a),
    time: timeOf(a),
    version: SERVER_VERSION,
    available: available(r),
    history: rows
      .map((x) => {
        const d = JSON.parse(x.detail) as { version?: string | null; why?: string };
        const kind = kinds[x.action.slice('server.update.'.length)];
        return kind ? { at: x.at, kind, version: d.version ?? null, urgent: false, detail: d.why ?? '' } : null;
      })
      .filter((x) => x !== null),
    // Beyond the schema's required fields: where an install is, and whether this server can.
    state: { phase: r.phase, to: r.to_version, error: r.error, checkedAt: r.checked_at },
    canInstall: a.env.updater ? null : 'no_updater',
    // For the admin only (this answer is): which kind of host this is, and whether it carries the web viewer, so the app
    // offers the right way to update it and does not guess from the address.
    platform: a.env.updater?.build ?? null,
    viewer: a.env.viewer === true,
  };
}

/** `GET /org/updates`: this version, the newest, and how installing is going. */
export async function updatesGet(a: OrgActor, call: Call): Promise<Response> {
  requireAdmin(call.who!);
  const u = a.env.updater;
  const body = out(a);
  if (u) body.canInstall = await u.blocked();
  return json(body);
}

/** Looks for a newer release now. */
export async function updatesCheck(a: OrgActor, call: Call): Promise<Response> {
  requireAdmin(call.who!);
  if (!a.env.updater) fail('maintenance', 'this server cannot update itself', { retryAfter: 0 });
  try {
    await check(a);
  } catch (e) {
    const code = e instanceof UpdateProblem ? e.code : 'offline';
    fail('busy', `could not check: ${code}`, { retryAfter: 60, why: code });
  }
  return updatesGet(a, call);
}

/** Installs the newer release now: queued for the alarm, which runs straight away. */
export async function updatesInstall(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const r = updateRow(a);
  if (!available(r)) fail('not_found', 'no newer release; check first');
  if (r.phase === 'queued' || r.phase === 'downloading' || r.phase === 'installing') return updatesGet(a, call);
  const u = a.env.updater;
  const blocked = u ? await u.blocked() : 'no_updater';
  if (blocked) fail('maintenance', `this server cannot update itself: ${blocked}`, { retryAfter: 0, why: blocked });
  a.env.sql.run(Q.updateQueue, w.person.id, a.env.clock.now());
  a.audit(w.person, w.device.id, 'server.update-started', `server:${SERVER_VERSION}`, { to: available(r)!.version });
  await ensureUpdateAlarm(a);
  return updatesGet(a, call);
}

/** Automatic updates on or off (off is a confirmed action, spec §12), and their time. */
export async function updatesPatch(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const b = call.body.length ? call.json<{ auto?: unknown; time?: unknown; confirm?: unknown }>() : {};
  if (b.auto !== undefined && typeof b.auto !== 'boolean') fail('bad_request', 'auto must be true or false', { field: 'auto' });
  if (b.time !== undefined && (typeof b.time !== 'string' || !/^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(b.time))) fail('bad_request', 'time is HH:MM', { field: 'time' });
  if (b.auto === false && isAuto(a) && b.confirm !== a.org().name) fail('confirm_required', 'confirm with the name');
  const now = a.env.clock.now();
  if (typeof b.auto === 'boolean') putSetting(a.env.sql, 'updates.auto', b.auto, w.person.id, now);
  if (typeof b.time === 'string') putSetting(a.env.sql, 'updates.time', b.time, w.person.id, now);
  a.audit(w.person, w.device.id, 'server.updates-settings', `server:${SERVER_VERSION}`, { auto: b.auto ?? null, time: b.time ?? null });
  scheduleCheck(a);
  await ensureUpdateAlarm(a);
  return updatesGet(a, call);
}

/** A long job of the host's under way, or the restore that failed after its answer had gone. */
interface BackupJob {
  kind: 'backup' | 'restore';
  state: 'running' | 'failed';
}
const jobs = new WeakMap<OrgActor, BackupJob>();
/** How long an answer waits for such a job. Past it the app is told it is under way, and asks again. */
const JOB_ANSWER_MS = 20_000;
const LATE = Symbol('late');
function soon<T>(p: Promise<T>): Promise<T | typeof LATE> {
  let timer: ReturnType<typeof setTimeout>;
  return Promise.race([p, new Promise<typeof LATE>((r) => (timer = setTimeout(() => r(LATE), JOB_ANSWER_MS)))]).finally(() => clearTimeout(timer));
}

async function backupsOut(a: OrgActor, b: Backups) {
  const job = jobs.get(a);
  const last = await b.last();
  // Until a first backup exists: when it is first due, so the app can say "not yet" before then and "late" after.
  const setUp = a.env.sql.one<{ at: number | null }>("SELECT MAX(at) AS at FROM audit WHERE action IN ('org.setup', 'org.restored')")?.at ?? Number(a.org().created_at);
  const time = a.setting<string>('backup.time');
  const firstDue = last || !/^\d\d:\d\d$/.test(time ?? '') ? null : nextLocalTime(setUp, a.org().time_zone, time);
  const problem = (await b.restoreProblem?.()) ?? null;
  return {
    supported: true,
    time: a.setting<string>('backup.time'),
    // The zone that time is in, and its offset now, so the app can say "2am Sydney time" when the reader's clock differs.
    timeZone: a.org().time_zone,
    zoneOffset: zoneOffsetMinutes(a.env.clock.now(), a.org().time_zone),
    keep: a.setting<number>('backup.keep'),
    last,
    firstDue,
    key: await b.key(),
    list: await b.list(),
    running: job?.state === 'running' ? job.kind : (await b.busy?.()) ? 'backup' : null,
    restoreFailed: problem !== null || (job?.kind === 'restore' && job.state === 'failed'),
  };
}

/** `GET /api/v1/org/backups`: when the last backup was and how it went; null on a host that keeps none. */
export async function backupsGet(a: OrgActor, call: Call): Promise<Response> {
  requireAdmin(call.who!);
  const b = a.env.backups;
  return json(b ? await backupsOut(a, b) : { supported: false });
}

/** `POST /api/v1/org/backups/now`: one backup now. A long one goes on after the answer, which says `running`. */
export async function backupsNow(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const b = a.env.backups;
  if (!b) fail('maintenance', 'this host keeps no backups', { retryAfter: 0 });
  if (jobs.get(a)?.state === 'running' || (await b!.busy?.())) fail('busy', 'a backup is already being made or opened', { retryAfter: 30 });
  jobs.set(a, { kind: 'backup', state: 'running' });
  const done = b!
    .now()
    .then((r) => a.audit(w.person, w.device.id, 'server.backup', `server:${SERVER_VERSION}`, { ok: r.ok }))
    .finally(() => jobs.delete(a));
  done.catch(() => undefined);
  await soon(done);
  return json(await backupsOut(a, b!));
}

/**
 * `POST /api/v1/org/backups/restore` `{name, key?, confirm}`: replaces everything on this server with a
 * backup. `confirm` is the organisation's name, typed. The backup is opened and checked first, so a wrong
 * key or a damaged file refuses it with nothing touched; the swap is when the server restarts, and what
 * it replaces is kept aside on the host.
 */
export async function backupsRestore(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const b = a.env.backups;
  if (!b) fail('maintenance', 'this host keeps no backups', { retryAfter: 0 });
  const body = call.json<{ name?: unknown; key?: unknown; confirm?: unknown }>();
  if (typeof body.name !== 'string') fail('bad_request', 'name', { field: 'name' });
  if (typeof body.confirm !== 'string' || body.confirm.trim() !== a.org().name) fail('confirm_required', 'type the name of this server', { field: 'confirm' });
  const key = typeof body.key === 'string' && body.key.trim() ? body.key.trim() : undefined;
  if (jobs.get(a)?.state === 'running' || (await b!.busy?.())) fail('busy', 'a backup is already being made or opened', { retryAfter: 30 });
  // When the copy was made: what it holds after that is nothing, and a restore of a newer one later must not take it for removed.
  const backupAt = (await b!.list().catch(() => [])).find((x) => x.name === body.name)?.at;
  // A copy made in a stretch of history that was put aside by a restore or a going back is not offered: go back to the time wanted with that one undone, or use the restore command on the host.
  if (backupAt !== undefined && abandoned(a, backupAt)) fail('bad_request', 'that copy is from before the last restore', { field: 'name', reason: 'abandoned_time' });
  // The log is written first and kept aside whole: the restored database holds an older log, and what is
  // missing from it is put back at start-up, so a restore can never remove what happened (docs/server/23).
  a.audit(w.person, w.device.id, 'server.restore', `server:${SERVER_VERSION}`, { backup: body.name, ...(backupAt === undefined ? {} : { backupAt }) });
  await b!.keepAudit(carryWithKept(a, { person: w.person.id, device: w.device.id, ...(backupAt === undefined ? {} : { to: backupAt }) }));
  jobs.set(a, { kind: 'restore', state: 'running' });
  const work = b!.restore(body.name as string, key).then(
    async (r) => {
      if (r.ok) {
        jobs.delete(a);
        await b!.keepAudit(carryWithKept(a, { person: w.person.id, device: w.device.id, ...(backupAt === undefined ? {} : { to: backupAt }) })); // what was written while it was being opened too
      } else {
        jobs.set(a, { kind: 'restore', state: 'failed' });
        await b!.keepAudit('');
        a.audit(w.person, w.device.id, 'server.restore-failed', `server:${SERVER_VERSION}`, { backup: body.name });
      }
      return r;
    },
    (e) => {
      jobs.set(a, { kind: 'restore', state: 'failed' });
      throw e;
    },
  );
  work.catch(() => undefined);
  const r = await soon(work);
  // Still opening it: the server restarts by itself when it is ready, and `GET` says if it was not.
  if (r === LATE) return json({ ok: true, restarting: true, opening: true }, 202);
  if (!r.ok) {
    jobs.delete(a); // told here
    fail('bad_request', r.message, { field: r.problem === 'key' ? 'key' : 'name' });
  }
  return json({ ok: true, restarting: (r as { restarting: boolean }).restarting }, 202);
}

/** `POST /api/v1/org/backups/key`: a new backup key, shown once. Backups made from now on need it to be restored. */
export async function backupsKey(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const b = a.env.backups;
  if (!b) fail('maintenance', 'this host keeps no backups', { retryAfter: 0 });
  const key = await b!.makeKey();
  a.audit(w.person, w.device.id, 'server.backup-key', `server:${SERVER_VERSION}`);
  return json({ key }, 201);
}
