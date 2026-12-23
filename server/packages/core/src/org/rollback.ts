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
// The audit trail survives: what was written in it after the time chosen is carried across, then
// "server.rollback" says who went back, to when, and from where.
import { INTERNAL_PREFIX } from '../internal.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { fromUtf8, sameBytes, sameText, sha256 } from '../auth/bytes.js';
import { normaliseRecoveryCode } from '../auth/codes.js';
import { requireAdmin } from './manage.js';
import { Q } from './queries.js';
import type { OrgActor } from './actor.js';
import type { Call } from './gate.js';

const DAY = 86_400_000;
/** Cloudflare keeps 30 days; a day less, so the earliest offered is still there when it is used. */
export const KEEP_MS = 29 * DAY;
const PENDING = 'org/rollback/pending';
const DONE = 'org/rollback/done/';

interface Undo {
  org: string;
  notebooks: Record<string, string>;
}
type AuditRow = { at: number; actor: string | null; device: string | null; action: string; target: string; detail: string };
interface Record_ {
  v: 1;
  /** The time that was gone back to. */
  to: number;
  /** When it was asked for. */
  at: number;
  by: { id: string | null; name: string };
  device: string | null;
  /** What undoes it, until `until`. */
  undo: Undo;
  until: number;
  /** What the audit trail held after `to`, put back after. */
  audit: AuditRow[];
  /** Notebooks that were put back. */
  notebooks: number;
}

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

/** `GET /api/v1/org/rollback`: whether this server can go back, how far, and whether an earlier state is being kept. */
export async function rollbackGet(a: OrgActor, call: Call): Promise<Response> {
  requireAdmin(call.who!);
  const h = a.env.history;
  const now = a.env.clock.now();
  const last = h ? await lastDone(a) : null;
  const created = Number(a.org().created_at);
  return json({
    available: !!h,
    ...(h ? { earliest: Math.max(h.earliest(now), created), latest: now } : {}),
    last: last
      ? { to: last.r.to, at: last!.r.at, by: last.r.by.name, kept: last.r.until > now, keptUntil: last.r.until }
      : null,
  });
}

async function askNotebook(a: OrgActor, id: string, body: unknown): Promise<string | null> {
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
  return ((await res.json()) as { undo?: string }).undo ?? null;
}

/**
 * Puts every notebook and then the organisation back to `to`. The notebooks are asked first and the
 * record is written before the organisation's own storage goes, so nothing is lost if one step fails:
 * a failed step leaves the record unapplied and the server as it was.
 */
async function goBack(a: OrgActor, to: number, by: Record_['by'], device: string | null): Promise<Record_> {
  const h = a.env.history!;
  const now = a.env.clock.now();
  if (!Number.isFinite(to) || to >= now || to < Math.max(h.earliest(now), Number(a.org().created_at))) fail('bad_request', 'at', { field: 'at' });
  a.audit(null, device, 'server.rollback-asked', `org:${a.org().id}`, { to, by: by.name });
  // Everything this can fail on comes before anything is changed.
  const orgBookmark = await h.at(to);
  // Every notebook the earlier state knew (also one deleted since). One made after `to` is not in it, so it is left alone.
  const ids = a.env.sql.all<{ id: string }>('SELECT id FROM notebook WHERE created_at <= ?', to).map((r) => r.id);
  const audit = a.env.sql.all<AuditRow>('SELECT at, actor, device, action, target, detail FROM audit WHERE at > ? ORDER BY id', to);
  const rec: Record_ = { v: 1, to, at: now, by, device, undo: { org: '', notebooks: {} }, until: now + 30 * DAY, audit, notebooks: ids.length };
  // The record first (with what is known), so the audit rows are safe before anything moves.
  await writeRecord(a, PENDING, rec);
  try {
    // First only ask whether each can be put back, so a notebook that cannot stops it before anything has moved.
    for (const id of ids) await askNotebook(a, id, { to, check: true });
    for (const id of ids) rec.undo.notebooks[id] = (await askNotebook(a, id, { to })) as string;
    rec.undo.org = await h.restoreOnNextStart(orgBookmark);
    await writeRecord(a, PENDING, rec);
  } catch (e) {
    await a.env.blobs.delete([PENDING]).catch(() => undefined);
    throw e;
  }
  h.restart();
  return rec;
}

/** `POST /api/v1/org/rollback` `{at, confirm}`: put the whole server back to an earlier time. */
export async function rollbackStart(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  if (!a.env.history) fail('maintenance', 'this host keeps no history', { retryAfter: 0 });
  const body = call.json<{ at?: unknown; confirm?: unknown }>();
  if (typeof body.at !== 'number') fail('bad_request', 'at', { field: 'at' });
  if (typeof body.confirm !== 'string' || body.confirm.trim() !== a.org().name) fail('confirm_required', 'type the name of this server', { field: 'confirm' });
  const rec = await goBack(a, body.at as number, { id: w.person.id, name: w.person.name }, w.device.id);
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
  const h = a.env.history!;
  const { undo } = last!.r;
  const rec: Record_ = { v: 1, to: last!.r.at, at: now, by: { id: null, name: 'setup and recovery codes' }, device: null, undo: { org: '', notebooks: {} }, until: now + 30 * DAY, audit: a.env.sql.all<AuditRow>('SELECT at, actor, device, action, target, detail FROM audit WHERE at > ? ORDER BY id', last!.r.at), notebooks: Object.keys(undo.notebooks).length };
  await writeRecord(a, PENDING, rec);
  try {
    for (const [id, bookmark] of Object.entries(undo.notebooks)) await askNotebook(a, id, { bookmark, check: true });
    for (const [id, bookmark] of Object.entries(undo.notebooks)) rec.undo.notebooks[id] = (await askNotebook(a, id, { bookmark })) as string;
    rec.undo.org = await h.restoreOnNextStart(undo.org);
    await writeRecord(a, PENDING, rec);
  } catch (e) {
    await a.env.blobs.delete([PENDING]).catch(() => undefined);
    throw e;
  }
  h.restart();
  return json({ ok: true }, 202);
}

/**
 * The first request after a start: if a rollback has just happened, carry the audit trail across and say it happened.
 * The record then moves to where `undo` finds it.
 */
export async function afterStart(a: OrgActor): Promise<void> {
  if (!a.env.history) return;
  const rec = await readRecord(a, PENDING);
  if (!rec || !rec.undo.org) return;
  const sql = a.env.sql;
  // Only once the storage really is the earlier one: until then the audit still holds what the record carries
  // (the record always carries at least the request itself).
  if (sql.one<{ n: number }>('SELECT COUNT(*) AS n FROM audit WHERE at > ?', rec.to)!.n >= rec.audit.length) return;
  sql.tx(() => {
    for (const r of rec.audit) {
      let detail: Record<string, unknown> = {};
      try {
        detail = JSON.parse(r.detail) as Record<string, unknown>;
      } catch {
        /* kept as it was, below */
      }
      sql.run(Q.auditInsert, r.at, r.actor, r.device, r.action, r.target, JSON.stringify({ ...detail, keptAcrossRollback: true }));
    }
    sql.run(Q.auditInsert, a.env.clock.now(), rec.by.id, rec.device, 'server.rollback', `org:${a.org().id}`, JSON.stringify({ to: rec.to, by: rec.by.name, keptUntil: rec.until, notebooks: rec.notebooks }));
  });
  await writeRecord(a, `${DONE}${String(rec.at).padStart(15, '0')}`, rec);
  await a.env.blobs.delete([PENDING]);
}
