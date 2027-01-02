// The admin audit trail (docs/server/23-new-admin-probation.md §9). Every entry holds the hash of the one
// before it, so changing, removing or cutting any entry breaks every entry after it. The server signs the
// latest hash with the organisation key whenever it is asked, and each admin's app keeps the newest signed
// head and checks, on every connection, that the log still continues from it. Nothing in the server deletes
// or edits an entry, and a restore never rolls the log back (see `carry`).
import { b64url, hex, utf8 } from '../auth/bytes.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { Sha256 } from '../util/sha256.js';
import type { OrgActor } from './actor.js';
import { requireAdmin, type Call } from './gate.js';
import { orgPublicKey, signText } from './orgkey.js';
import * as panel from './panel.js';
import { Q } from './queries.js';

/** What an entry's hash covers: the hash of the entry before, then all of its fields, one to a line, in this order. */
export interface AuditRow {
  [k: string]: string | number | null;
  id: number;
  at: number;
  actor: string | null;
  device: string | null;
  action: string;
  target: string;
  detail: string;
  prev: string | null;
  hash: string | null;
}

export const GENESIS = '0'.repeat(64);

/** The hash of one entry (hex). The same text is rebuilt by the app, so it must never change. */
export function entryHash(prev: string, r: Pick<AuditRow, 'id' | 'at' | 'actor' | 'device' | 'action' | 'target' | 'detail'>): string {
  // Plain lines, so that the app rebuilds exactly the same text (detail is JSON text with no raw line break).
  const text = [prev, r.id, r.at, r.actor ?? '', r.device ?? '', r.action, r.target, r.detail].join('\n');
  return hex(new Sha256().update(utf8(text)).digest());
}

/** Writes one entry at the end of the chain. Called by `OrgActor.audit` and nothing else. */
export function append(a: OrgActor, actor: string | null, device: string | null, action: string, target: string, detail: string): void {
  const sql = a.env.sql;
  const last = sql.one<{ id: number; hash: string | null }>(Q.auditLast);
  const id = (last?.id ?? 0) + 1;
  const prev = last?.hash ?? GENESIS;
  const at = a.env.clock.now();
  sql.run(Q.auditInsertChained, id, at, actor, device, action, target, detail, prev, entryHash(prev, { id, at, actor, device, action, target, detail }));
}

const headText = (n: number, hash: string, at: number) => `openote-audit-v1\n${n}\n${hash}\n${at}`;

/** The newest entry's number and hash, signed by the organisation now. */
async function signedHead(a: OrgActor): Promise<{ n: number; hash: string; at: number; key: string | null; signature: string | null }> {
  const last = a.env.sql.one<{ id: number; hash: string | null }>(Q.auditLast);
  const n = last?.id ?? 0;
  const hash = last?.hash ?? GENESIS;
  const at = a.env.clock.now();
  const key = await orgPublicKey(a);
  return { n, hash, at, key, signature: key ? await signText(a, headText(n, hash, at)) : null };
}

/**
 * `GET /api/v1/org/audit/chain?after=<n>&limit=<k>` (admins): the entries after number `n`, oldest first,
 * with each one's `prev` and `hash`, and the signed head. An app that holds a head checks the entries
 * continue from it and that the last one is the head.
 */
export async function chain(a: OrgActor, call: Call): Promise<Response> {
  requireAdmin(call.who!);
  const after = Math.max(0, Number(call.url.searchParams.get('after') ?? '0') || 0);
  const limit = Math.min(500, Math.max(1, Number(call.url.searchParams.get('limit') ?? '200') || 200));
  const rows = a.env.sql.all<AuditRow>(Q.auditAfter, after, limit + 1);
  return json({
    items: rows.slice(0, limit).map((r) => ({ id: r.id, at: r.at, actor: r.actor, device: r.device, action: r.action, target: r.target, detail: r.detail, prev: r.prev, hash: r.hash, ...(r.device && panel.of(a, r.device) ? { browser: true } : {}) })),
    more: rows.length > limit,
    head: await signedHead(a),
  });
}

/**
 * A restore replaces the database with an older copy. The log only ever grows, so the copy's log is the
 * start of the live log: what the live log holds beyond it is carried over, and the restore itself is
 * written at the end. Returns the entries to hand to the host with the restore.
 */
export function carryOut(a: OrgActor): string {
  return JSON.stringify(a.env.sql.all<AuditRow>(Q.auditAfter, 0, 1_000_000));
}

/** After a restore, at start-up: puts back what the restored copy lacks. Only when the copy's log is a start of the carried one. */
export function carryIn(a: OrgActor, carried: string): void {
  let rows: AuditRow[];
  try {
    rows = JSON.parse(carried) as AuditRow[];
  } catch {
    return;
  }
  const sql = a.env.sql;
  const last = sql.one<{ id: number; hash: string | null }>(Q.auditLast);
  const have = last?.id ?? 0;
  const lastHash = last?.hash ?? GENESIS;
  const at = rows.find((r) => r.id === have);
  if (have > 0 && (!at || at.hash !== lastHash)) {
    // Not the same log (a copy from another server): nothing is merged, and the gap is written down.
    a.audit(null, null, 'audit.carry-skipped', `org:${a.org().id}`, { copyEnds: have, carried: rows.length });
    return;
  }
  for (const r of rows) if (r.id > have && r.hash) sql.run(Q.auditInsertChained, r.id, r.at, r.actor, r.device, r.action, r.target, r.detail, r.prev, r.hash);
  a.audit(null, null, 'audit.carried', `org:${a.org().id}`, { from: have, to: rows.length ? rows[rows.length - 1]!.id : have });
}

/** Whether the log's own links hold, from entry `from` on. Used by tests and by the status of the log. */
export function verify(a: OrgActor, from = 0): { ok: boolean; badAt: number | null } {
  let prev: string | null = null;
  for (const r of a.env.sql.all<AuditRow>(Q.auditAfter, from, 1_000_000)) {
    if (!r.hash) continue; // entries from before the chain was started
    const want = r.prev ?? GENESIS;
    if (prev !== null && want !== prev) return { ok: false, badAt: r.id };
    if (entryHash(want, r) !== r.hash) return { ok: false, badAt: r.id };
    prev = r.hash;
  }
  return { ok: true, badAt: null };
}

void b64url;
void fail;
