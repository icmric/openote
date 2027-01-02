// Going back to an earlier time on a host that keeps the server's history (Cloudflare: 30 days).
//
// What is kept, and from whom. Before anything is put back, every actor's own bookmark of the
// moment before is taken (Cloudflare's point-in-time recovery: a pointer into its own history, not
// a copy anyone can read). Those pointers are written to a record in the file store, outside every
// actor's database, so going back does not erase them. NO route of a signed-in person reads that
// record or uses a bookmark in it: not the admin who went back, and not an attacker who got admin
// access. Putting the earlier state back again (`undo`) needs the server's SETUP_TOKEN, which is a
// secret in the Cloudflare account, and the recovery code, which the owner holds. The admin window
// only says that a copy exists and until when.
//
// It goes in steps, and the record says which one it is at, so a step that fails puts back what had moved
// and a server that stops part-way carries on when it next starts: every notebook is first asked whether
// it can go back, then each goes, then the organisation, and then every notebook gets a new epoch (so
// devices send again what the earlier state lacks, and no edit lands on a position used before). A large
// server takes several alarms, because a host allows only so many calls in one run.
//
// The audit trail survives: what was written in it after the time chosen is carried across, then
// "server.rollback" says who went back, to when, and from where.
import { INTERNAL_PREFIX } from '../internal.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { fromUtf8, sameBytes, sameText, sha256 } from '../auth/bytes.js';
import { normaliseRecoveryCode } from '../auth/codes.js';
import { append as appendAudit, carryIn, type AuditRow as AuditChainRow } from './audit.js';
import { Q } from './queries.js';
import type { OrgActor } from './actor.js';
import { requireAdmin, type Call } from './gate.js';
import { SETTLE_MS } from '../util/history.js';
import { touch } from './access.js';
import { abandoned, hold, keep, NobodyStands, type Kept } from './kept.js';

const DAY = 86_400_000;
/** Cloudflare keeps 30 days; a day less, so the earliest offered is still there when it is used. */
export const KEEP_MS = 29 * DAY;
const PENDING = 'org/rollback/pending';
const DONE = 'org/rollback/done/';

/** Calls to notebooks in one run: well under the 1,000 Cloudflare's free plan allows, with room for the file store's. */
const CALLS = 300;
/** Notebooks asked at once. */
const TOGETHER = 6;
/** Notebooks moved between two writes of the record. */
const STEP = 24;
const NEXT_MS = 1000;
/** How often a notebook that does not answer, or has not restarted yet, is asked again before it is left. */
const TRIES = 60;

interface Undo {
  org: string;
  notebooks: Record<string, string>;
}
type AuditRow = AuditChainRow;
type Phase = 'check' | 'move' | 'org' | 'renew';
interface Record_ {
  v: 2;
  phase: Phase;
  /** Notebooks still to do in this phase. */
  left: string[];
  /** Where each goes: a time, or (undoing) its own bookmark. */
  marks: Record<string, string> | null;
  orgMark: string;
  /** Which run of each notebook was told to restart, so a new epoch is given only to the one after it. */
  runs: Record<string, string>;
  tries: number;
  /** Notebooks found empty after going back, and put where they were. Once each. */
  returned?: string[];
  /** Set when a stop interrupted `move`: a notebook still in `left` may already have gone. */
  resumed?: boolean;
  /** The time that was gone back to. */
  to: number;
  /** When it was asked for. */
  at: number;
  by: { id: string | null; name: string };
  device: string | null;
  /** What undoes it, until `until`. */
  undo: Undo;
  until: number;
  /** The whole audit trail as it was, chain and all: after the rollback it is carried back over the earlier copy (audit.ts `carryIn`), so the log is never cut. */
  audit: AuditRow[];
  /** Notebooks that were put back. */
  notebooks: number;
  /** What was taken away before the organisation went back, to be taken away again (kept.ts). */
  kept?: Kept;
  /** Set when undoing: the state it goes back to is the newer one. */
  asOf?: number;
}

/** The rollback under way, for this run of the actor; the record in the file store is what lasts. */
const running = new WeakMap<OrgActor, Record_>();

const enc = (v: unknown) => new TextEncoder().encode(JSON.stringify(v));
async function readRecord(a: OrgActor, key: string): Promise<Record_ | null> {
  const got = await a.env.blobs.get(key);
  if (!got) return null;
  const bytes = new Uint8Array(await new Response(got.body).arrayBuffer());
  return JSON.parse(fromUtf8(bytes)) as Record_;
}
async function writeRecord(a: OrgActor, key: string, r: Record_): Promise<void> {
  const b = enc(r);
  await a.env.blobs.put(key, b, b.length);
}

async function lastDone(a: OrgActor): Promise<{ key: string; r: Record_ } | null> {
  let newest: string | null = null;
  let cursor: string | undefined;
  do {
    const page = await a.env.blobs.list(DONE, cursor);
    for (const k of page.keys) if (!newest || k > newest) newest = k;
    cursor = page.cursor ?? undefined;
  } while (cursor);
  if (!newest) return null;
  const r = await readRecord(a, newest);
  return r ? { key: newest, r } : null;
}

/** The oldest time that can be chosen: inside the history, and after this server was set up or restored from an archive. */
function earliest(a: OrgActor, now: number): number {
  const ready = a.env.sql.one<{ at: number | null }>("SELECT MAX(at) AS at FROM audit WHERE action IN ('org.setup', 'org.restored')")?.at;
  return Math.max(a.env.history!.earliest(now), Number(ready ?? a.org().created_at) + SETTLE_MS);
}

/** `GET /api/v1/org/rollback`: whether this server can go back, how far, and whether an earlier state is being kept. */
export async function rollbackGet(a: OrgActor, call: Call): Promise<Response> {
  requireAdmin(call.who!);
  const h = a.env.history;
  const now = a.env.clock.now();
  const last = h ? await lastDone(a) : null;
  const going = running.get(a);
  const first = h ? earliest(a, now) : 0;
  return json({
    available: !!h && first < now,
    running: !!going && going.phase !== 'renew',
    ...(h && first < now ? { earliest: first, latest: now } : {}),
    last: last
      ? { to: last.r.to, at: last!.r.at, by: last.r.by.name, kept: last.r.until > now, keptUntil: last.r.until }
      : null,
  });
}

interface Answer {
  undo?: string;
  run?: string;
  /** This notebook holds nothing, or is too new to have an earlier state: it is left as it is. */
  empty?: boolean;
  /** The run that was to end is still going. */
  same?: boolean;
  aclVersion?: number;
}

async function askNotebook(a: OrgActor, id: string, body: unknown): Promise<Answer> {
  const res = await a.env.actors.call(
    'notebook',
    id,
    new Request(`https://internal/api/v1/n/${id}/_rollback`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', [`${INTERNAL_PREFIX}caller`]: 'org' },
      body: JSON.stringify(body),
    }),
  );
  if (!res.ok) fail('busy', `a notebook did not answer (${res.status})`);
  return (await res.json()) as Answer;
}

/** The same, asked up to three times: one dropped call must not undo a whole server's worth of work. */
async function askFirmly(a: OrgActor, id: string, body: unknown): Promise<Answer> {
  for (let i = 0; ; i++) {
    try {
      return await askNotebook(a, id, body);
    } catch (e) {
      if (i >= 2) throw e;
    }
  }
}

/** Runs `each` for the notebooks left in this phase, a few at once, up to `max` of them. A failure stops it. */
async function some(rec: Record_, max: number, each: (id: string) => Promise<void>): Promise<void> {
  for (let n = 0; n < max && rec.left.length; ) {
    const now = rec.left.slice(0, Math.min(TOGETHER, max - n));
    const got = await Promise.allSettled(now.map(each));
    n += now.length;
    const bad = got.find((g) => g.status === 'rejected');
    rec.left = rec.left.filter((id) => { const i = now.indexOf(id); return i < 0 || got[i]!.status === 'rejected'; });
    if (bad) throw (bad as PromiseRejectedResult).reason;
  }
}

const later = async (a: OrgActor) => {
  const at = a.env.clock.now() + NEXT_MS;
  const have = await a.env.scheduler.getAlarm();
  if (have === null || have > at) await a.env.scheduler.setAlarm(at);
};

/** Keeps the next step's wake-up when something else has set a later one. */
export async function arm(a: OrgActor): Promise<void> {
  const rec = running.get(a);
  if (rec && rec.phase !== 'org') await later(a);
}

/** What a notebook is told: go back to its bookmark or to the time. */
const where = (rec: Record_, id: string) => (rec.marks ? { bookmark: rec.marks[id] } : { to: rec.to });

/** Carries the rollback on as far as one run may. Throws when it cannot be done; whatever had moved is then back. */
async function advance(a: OrgActor, rec: Record_): Promise<void> {
  const h = a.env.history!;
  let calls = CALLS;
  running.set(a, rec);
  try {
    if (rec.phase === 'check') {
      const before = rec.left.length;
      // First only ask whether each can be put back, so a notebook that cannot stops it before anything has moved.
      await some(rec, calls, async (id) => {
        const r = await askFirmly(a, id, { ...where(rec, id), check: true });
        rec.undo.notebooks[id] = r.empty ? '' : r.undo!;
      });
      calls -= before - rec.left.length;
      if (!rec.left.length) {
        const all = rec.marks ? Object.keys(rec.marks) : idsAt(a, rec.to);
        rec.left = all.filter((id) => rec.undo.notebooks[id] !== '');
        for (const id of all) if (rec.undo.notebooks[id] === '') delete rec.undo.notebooks[id];
        rec.notebooks = rec.left.length;
        rec.phase = 'move';
      }
      await writeRecord(a, PENDING, rec);
    }
    if (rec.phase === 'move') {
      while (rec.left.length && calls > 0) {
        const before = rec.left.length;
        try {
          await some(rec, Math.min(calls, STEP), async (id) => {
            const r = await askFirmly(a, id, where(rec, id));
            // After a stop it may already have gone back, and what it calls "before" is then the earlier state:
            // the one taken by the check is the right one.
            if (!rec.resumed) rec.undo.notebooks[id] = r.undo!;
            rec.runs[id] = r.run!;
          });
        } finally {
          await writeRecord(a, PENDING, rec);
        }
        calls -= before - rec.left.length;
      }
      if (!rec.left.length) {
        rec.phase = 'org';
        // What is written from here on is lost if the organisation goes back, so this is the last thing it does.
        rec.audit = a.env.sql.all<AuditRow>(Q.auditAfter, 0, 1_000_000);
        rec.kept = keep(a, rec.asOf !== undefined);
        rec.undo.org = await h.current();
        await writeRecord(a, PENDING, rec);
      }
    }
    if (rec.phase === 'org') {
      await h.restoreOnNextStart(rec.orgMark);
      h.restart();
      return;
    }
  } catch (e) {
    await unwind(a, rec, e);
    throw e;
  }
  await later(a);
}

/** Puts back every notebook that had moved, and forgets the rollback. */
async function unwind(a: OrgActor, rec: Record_, why: unknown): Promise<void> {
  // Those told to go, and the few being told when it failed: they may have gone though no answer came. The
  // rest never left and are not touched.
  const maybe = new Set(rec.phase === 'move' ? rec.left.slice(0, STEP) : []);
  const moved = rec.phase === 'check' ? [] : Object.entries(rec.undo.notebooks).filter(([id, mark]) => mark && (rec.runs[id] || maybe.has(id)));
  a.env.log.event('rollback.failed', { phase: rec.phase, moved: moved.length, error: String(why) });
  const back: Record_ = { ...rec, phase: 'renew', left: [], runs: {}, tries: 0 };
  let lost = 0;
  for (const [id, mark] of moved) {
    try {
      const r = await askFirmly(a, id, { bookmark: mark });
      back.runs[id] = r.run!;
      back.left.push(id);
    } catch (e) {
      lost++;
      a.env.log.event('rollback.unwind-failed', { notebook: id, error: String(e) });
    }
  }
  a.audit(null, rec.device, 'server.rollback-failed', `org:${a.org().id}`, { to: rec.to, by: rec.by.name, ...(lost ? { notPutBack: lost } : {}) });
  if (lost) {
    // Their earlier state is still kept: the owner's undo (setup and recovery codes) reaches it.
    back.undo = { org: await a.env.history!.current().catch(() => ''), notebooks: rec.undo.notebooks };
    if (back.undo.org) await writeRecord(a, doneKey(rec), back).catch(() => undefined);
  }
  if (back.left.length) {
    // They get a new epoch too: a device may have written while they were back.
    back.undo = { org: '', notebooks: {} };
    running.set(a, back);
    await writeRecord(a, PENDING, back).catch(() => undefined);
    await later(a);
    return;
  }
  running.delete(a);
  await a.env.blobs.delete([PENDING]).catch(() => undefined);
}

const doneKey = (rec: Record_) => `${DONE}${String(rec.at).padStart(15, '0')}`;

/** Every notebook the earlier state knew (also one deleted since). One made after `to` is not in it, so it is left alone. */
const idsAt = (a: OrgActor, to: number): string[] => a.env.sql.all<{ id: string }>('SELECT id FROM notebook WHERE created_at <= ?', to).map((r) => r.id);

async function begin(a: OrgActor, r: { to: number; orgMark: string; marks: Record<string, string> | null; by: Record_['by']; device: string | null; asOf?: number }): Promise<Record_> {
  const now = a.env.clock.now();
  const left = r.marks ? Object.keys(r.marks) : idsAt(a, r.to);
  const rec: Record_ = { v: 2, phase: 'check', left, marks: r.marks, orgMark: r.orgMark, runs: {}, tries: 0, to: r.to, at: now, by: r.by, device: r.device, undo: { org: '', notebooks: {} }, until: now + 30 * DAY, audit: [], notebooks: left.length, ...(r.asOf === undefined ? {} : { asOf: r.asOf }) };
  await writeRecord(a, PENDING, rec);
  await advance(a, rec);
  return rec;
}

/** One at a time: a second one would take the first one's half-way state for the state to keep. */
async function notRunning(a: OrgActor): Promise<void> {
  if (running.has(a) || (await readRecord(a, PENDING))) fail('busy', 'already going back', { retryAfter: 60 });
}

/** `POST /api/v1/org/rollback` `{at, confirm}`: put the whole server back to an earlier time. */
export async function rollbackStart(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  if (!a.env.history) fail('maintenance', 'this host keeps no history', { retryAfter: 0 });
  const body = call.json<{ at?: unknown; confirm?: unknown }>();
  if (typeof body.at !== 'number') fail('bad_request', 'at', { field: 'at' });
  if (typeof body.confirm !== 'string' || body.confirm.trim() !== a.org().name) fail('confirm_required', 'type the name of this server', { field: 'confirm' });
  const to = body.at as number;
  const h = a.env.history!;
  const now = a.env.clock.now();
  if (!Number.isFinite(to) || to >= now || to < earliest(a, now)) fail('bad_request', 'at', { field: 'at' });
  // A time from before the last going back, between the time it went back to and the going back itself: undo that first.
  if (abandoned(a, to)) fail('bad_request', 'that time was put aside by the last going back', { field: 'at', reason: 'abandoned_time' });
  // Someone who was not an admin then, with no admin of then still in good standing: they would be the only one left out, and a suspended admin the only one in.
  const was = (p: { created_at: number; admin_since: number | null }) => p.created_at <= to && (p.admin_since === null || p.admin_since <= to);
  if (!was(w.person) && !a.env.sql.all<{ created_at: number; admin_since: number | null; id: string }>("SELECT id, created_at, admin_since FROM person WHERE role = 'admin' AND status = 'active'").some((p) => was(p) && a.env.sql.one('SELECT 1 FROM device WHERE person_id = ? AND revoked_at IS NULL AND created_at <= ?', p.id, to))) fail('forbidden', 'no admin of that time is left', { reason: 'no_admin_then' });
  await notRunning(a);
  let orgMark = '';
  try {
    orgMark = await h.at(to);
  } catch (e) {
    a.env.log.event('rollback.no-bookmark', { error: String(e) });
    fail('bad_request', 'at', { field: 'at' });
  }
  a.audit(w.person, w.device.id, 'server.rollback-asked', `org:${a.org().id}`, { to, by: w.person.name });
  const rec = await begin(a, { to, orgMark, marks: null, by: { id: w.person.id, name: w.person.name }, device: w.device.id });
  return json({ ok: true, to: rec.to, keptUntil: rec.until, notebooks: rec.notebooks }, 202);
}

/**
 * `POST /api/v1/org/rollback/undo` `{code, recovery}`: puts the state from before the last rollback
 * back. Not for a signed-in person: it needs the setup code (a secret of the hosting account) and the
 * recovery code, so whoever went back, or took an admin's place, cannot use the earlier state.
 */
export async function rollbackUndo(a: OrgActor, call: Call): Promise<Response> {
  a.rate('rollback-undo', call.ip, 'check', 5);
  if (!a.env.history) fail('not_found');
  const body = call.json<{ code?: unknown; recovery?: unknown }>();
  const token = await a.env.secrets.get('SETUP_TOKEN');
  const given = normaliseRecoveryCode(typeof body.recovery === 'string' ? body.recovery : '');
  const stored = a.env.sql.one<{ hash: Uint8Array }>(Q.secretHashGet, 'recovery');
  const ok = !!token && typeof body.code === 'string' && sameText(body.code, token) && !!given && !!stored && sameBytes(await sha256(given), stored.hash);
  if (!ok) {
    a.rate('rollback-undo', call.ip, 'hit', 5);
    fail('forbidden', 'codes');
  }
  const last = await lastDone(a);
  const now = a.env.clock.now();
  if (!last || last.r.until <= now) fail('not_found', 'nothing kept');
  await notRunning(a);
  const { undo } = last!.r;
  await begin(a, { to: last!.r.at, orgMark: undo.org, marks: undo.notebooks, by: { id: null, name: 'setup and recovery codes' }, device: null, asOf: last!.r.to });
  return json({ ok: true }, 202);
}

/**
 * At a start, before anything is answered: when the organisation has just gone back, the audit trail is
 * carried across and says so. A rollback that a stop interrupted carries on by alarm.
 */
export async function afterStart(a: OrgActor): Promise<void> {
  const h = a.env.history;
  if (!h) return;
  const rec = await readRecord(a, PENDING);
  if (!rec) return;
  running.set(a, rec);
  if (rec.phase === 'org') {
    const sql = a.env.sql;
    const org = a.org() as ReturnType<OrgActor['org']> | undefined;
    if (!org || org.state === 'setup') {
      // The time chosen turns out to be before there was a server here. Never left like that: forward again, and
      // the next start finds an organisation that did not go back.
      a.env.log.event('rollback.org-empty', { to: rec.to });
      rec.orgMark = rec.undo.org;
      rec.tries = 3;
      await writeRecord(a, PENDING, rec);
      await h.restoreOnNextStart(rec.undo.org);
      h.restart();
      return;
    }
    // Only once the storage really is the earlier one: until then the log still holds everything the record carries.
    const lastId = sql.one<{ id: number }>(Q.auditLast)?.id ?? 0;
    if (lastId >= (rec.audit[rec.audit.length - 1]?.id ?? 0)) {
      // Stopped between saying so and doing it: once more, a few times at most.
      rec.tries++;
      await writeRecord(a, PENDING, rec);
      if (rec.tries > 3) return unwind(a, rec, 'the organisation did not go back');
      await h.restoreOnNextStart(rec.orgMark);
      h.restart();
      return;
    }
    try {
      sql.tx(() => {
        carryIn(a, JSON.stringify(rec.audit));
        appendAudit(a, rec.by.id, rec.device, 'server.rollback', `org:${a.org().id}`, JSON.stringify({ to: rec.to, at: rec.at, by: rec.by.name, keptUntil: rec.until, notebooks: rec.notebooks, ...(rec.asOf === undefined ? {} : { undo: true }) }));
        // What had been taken away since stays taken away, and nobody who asked for this is cut off by it.
        if (rec.kept) hold(a, rec.kept, { person: rec.by.id, device: rec.device, strict: true }, a.env.clock.now());
      });
    } catch (e) {
      if (!(e instanceof NobodyStands)) throw e;
      // What is kept off would leave nobody who can sign in: forward again, and the going back is given up (the log says it did not work).
      a.env.log.event('rollback.nobody-stands', { to: rec.to });
      rec.kept = undefined;
      rec.orgMark = rec.undo.org;
      rec.tries = 4;
      await writeRecord(a, PENDING, rec);
      await h.restoreOnNextStart(rec.undo.org);
      h.restart();
      return;
    }
    rec.kept = undefined;
    // Kept where `undo` finds it. The rest is only the notebooks' new epochs.
    await writeRecord(a, doneKey(rec), { ...rec, left: [], runs: {}, marks: null, phase: 'renew' });
    rec.phase = 'renew';
    rec.tries = 0;
    rec.left = Object.keys(rec.undo.notebooks);
    rec.audit = [];
    await writeRecord(a, PENDING, rec);
    // The earlier state may have no wake-up set for its copies and alerts: this one sets them all again.
    await later(a);
  } else if (rec.phase === 'move') rec.resumed = true;
  await onAlarm(a);
}

/** The alarm's part: carries on a rollback that needs more than one run. */
export async function onAlarm(a: OrgActor): Promise<void> {
  const rec = running.get(a);
  if (!rec || !a.env.history) return;
  if (rec.phase === 'org') return;
  if (rec.phase !== 'renew') return void (await advance(a, rec).catch(() => undefined)); // said in the log and the audit trail
  const waiting: string[] = [];
  const todo = rec.left;
  rec.left = todo.slice(0, CALLS);
  const rest = todo.slice(CALLS);
  await some(rec, CALLS, async (id) => {
    try {
      const r = await askNotebook(a, id, { renew: rec.runs[id] ?? '' });
      if (r.same) return void waiting.push(id);
      if (r.empty && rec.undo.notebooks[id] && !rec.returned?.includes(id)) {
        // The organisation knows it, but its own earlier state is from before it held anything: back where it was.
        (rec.returned ??= []).push(id);
        const f = await askNotebook(a, id, { bookmark: rec.undo.notebooks[id] });
        rec.runs[id] = f.run!;
        return void waiting.push(id);
      }
      // The notebook's list of who may use it can be newer than the organisation's idea of it: sent again, above both.
      const have = a.env.sql.one<{ access_version: number }>('SELECT access_version FROM notebook WHERE id = ?', id);
      if (have) {
        if ((r.aclVersion ?? 0) > have.access_version) a.env.sql.run('UPDATE notebook SET access_version = ? WHERE id = ?', r.aclVersion!, id);
        touch(a, [id]);
      }
    } catch (e) {
      a.env.log.event('rollback.renew-failed', { notebook: id, error: String(e) });
      waiting.push(id);
    }
  });
  rec.left = [...rest, ...waiting];
  if (rec.left.length && (rest.length || ++rec.tries < TRIES)) {
    await writeRecord(a, PENDING, rec);
    return later(a);
  }
  if (rec.left.length) a.env.log.event('rollback.renew-left', { notebooks: rec.left.length });
  running.delete(a);
  await a.env.blobs.delete([PENDING]);
}
