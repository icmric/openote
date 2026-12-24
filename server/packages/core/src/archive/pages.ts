// What goes in an organisation archive, and how it is read back (docs/server/05 §8).
//
// The archive is every table of the Org actor and of each Notebook actor (rows as JSON, bytes as
// base64url) and every file and sealed segment of each notebook, in pages the app asks for one at a
// time. It does not hold the server's own secrets, sessions, replay memory or update history: a new
// server makes its own, and every device signs in again with the key it already has.
import { b64url, fromB64url } from '../auth/bytes.js';
import { fail } from '../http/errors.js';
import { NOTEBOOK_MIGRATIONS } from '../notebook/schema.js';
import type { ActorEnv, Sql, SqlValue } from '../ports.js';

/** About this much goes into one page before it is cut (the page may pass it by one row or one file piece). */
export const PAGE_BYTES = 512 * 1024;
const CHUNK = 256 * 1024;
/** The largest file an archive may hold: more than any notebook file, and few enough pieces to join. */
const MAX_BLOB = 64 * 1024 ** 3;

export type Rec = Record<string, unknown>;

const ORG_SKIP = new Set(['schema_version', 'schema_step', 'challenge', 'seen_signature', 'rate_limit', 'server_update', 'release_event', 'backup_event', 'offsite', 'mail', 'mail_queue']);
const NB_SKIP = new Set(['schema_version', 'schema_step', 'seen_signature', 'upload', 'upload_part']);
/** Rows left out of a table: unfinished uploads, and every secret hash but the recovery one and the organisation's signing key. */
const WHERE: Record<string, string> = { file: "state = 'ready'", secret_hash: "name IN ('recovery', 'org-key')" };

export function tablesOf(sql: Sql, who: 'org' | 'notebook'): string[] {
  const skip = who === 'org' ? ORG_SKIP : NB_SKIP;
  return sql
    .all<{ name: string }>("SELECT name FROM sqlite_master WHERE type = 'table' ORDER BY rowid")
    .map((r) => r.name)
    .filter((n) => !n.startsWith('sqlite_') && !skip.has(n) && !n.endsWith('_aside'));
}

const q = (name: string) => `"${name.replace(/"/g, '""')}"`;
const IDENT = /^[A-Za-z_][A-Za-z0-9_]{0,63}$/;

const encodeValue = (v: unknown): unknown => (v instanceof Uint8Array ? { $b: b64url(v) } : v);
function decodeValue(v: unknown): SqlValue {
  if (v === null || typeof v === 'string' || typeof v === 'number') return v;
  if (typeof v === 'object' && v !== null && typeof (v as { $b?: unknown }).$b === 'string') {
    const b = fromB64url((v as { $b: string }).$b);
    if (b) return b;
  }
  return fail('bad_request', 'This archive is damaged.');
}

export interface TableCursor {
  t: number;
  r: number;
}

/** Reads rows of the tables from the cursor on, until about a page is full. `next` is null when every table is done. */
export function dumpRows(sql: Sql, tables: string[], cur: TableCursor, budget: number): { records: Rec[]; next: TableCursor | null } {
  const records: Rec[] = [];
  let used = 0;
  let { t, r } = cur;
  while (t < tables.length) {
    const table = tables[t]!;
    const where = WHERE[table] ? ` AND ${WHERE[table]}` : '';
    const rows = sql.all(`SELECT rowid AS "_r", * FROM ${q(table)} WHERE rowid > ?${where} ORDER BY rowid LIMIT 200`, r);
    if (rows.length === 0) {
      t++;
      r = 0;
      continue;
    }
    const out: Rec[] = [];
    for (const row of rows) {
      const { _r, ...rest } = row as Record<string, unknown>;
      const enc: Rec = {};
      for (const [k, v] of Object.entries(rest)) enc[k] = encodeValue(v);
      out.push(enc);
      r = Number(_r);
      used += JSON.stringify(enc).length;
      if (used >= budget) break;
    }
    records.push({ t: 'rows', table, rows: out });
    if (used >= budget) return { records, next: { t, r } };
  }
  return { records, next: null };
}

/** Puts rows back into tables that exist here, keeping only the columns this build knows. */
export function loadRows(sql: Sql, who: 'org' | 'notebook', table: unknown, rows: unknown): void {
  if (typeof table !== 'string' || !IDENT.test(table) || !tablesOf(sql, who).includes(table) || !Array.isArray(rows)) fail('bad_request', 'This archive is damaged.');
  const cols = new Set(sql.all<{ name: string }>(`PRAGMA table_info(${q(table as string)})`).map((c) => c.name));
  for (const row of rows as Record<string, unknown>[]) {
    if (typeof row !== 'object' || row === null) fail('bad_request', 'This archive is damaged.');
    const keys = Object.keys(row).filter((k) => cols.has(k));
    if (keys.length === 0) continue;
    sql.run(`INSERT OR REPLACE INTO ${q(table as string)} (${keys.map(q).join(', ')}) VALUES (${keys.map(() => '?').join(', ')})`, ...keys.map((k) => decodeValue(row[k])));
  }
}

export function wipe(sql: Sql, who: 'org' | 'notebook', except: string[] = []): void {
  // Newest table first, so a row is gone before the rows it points to.
  for (const t of tablesOf(sql, who).reverse()) if (!except.includes(t)) sql.run(`DELETE FROM ${q(t)}`);
}

// ------------------------------------------------------------ one notebook

export type NbCursor =
  | { s: 't'; t: number; r: number }
  | { s: 'b'; p: number; more: boolean; lc: string | null; keys: string[]; key: string | null; off: number; total: number };

const prefixes = (id: string) => [`file/${id}/`, `seg/${id}/`];

async function readAll(body: ReadableStream<Uint8Array>): Promise<Uint8Array> {
  const parts: Uint8Array[] = [];
  let n = 0;
  const reader = body.getReader();
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    parts.push(value);
    n += value.length;
  }
  const out = new Uint8Array(new ArrayBuffer(n));
  let at = 0;
  for (const p of parts) {
    out.set(p, at);
    at += p.length;
  }
  return out;
}

/** One page of a notebook: its tables, then its files and sealed segments in pieces. */
export async function exportNotebook(env: ActorEnv, cursor: NbCursor | null): Promise<{ records: Rec[]; next: NbCursor | null }> {
  if (cursor !== null) checkNbCursor(env.id, cursor);
  const tables = tablesOf(env.sql, 'notebook');
  const records: Rec[] = [];
  if (cursor === null) records.push({ t: 'nb', nb: env.id, schema: env.sql.one<{ version: number }>('SELECT version FROM schema_version')?.version ?? 0 });
  if (cursor === null || cursor.s === 't') {
    const c = cursor ?? { s: 't' as const, t: 0, r: 0 };
    const d = dumpRows(env.sql, tables, c, PAGE_BYTES);
    for (const r of d.records) records.push({ ...r, nb: env.id });
    if (d.next) return { records, next: { s: 't', ...d.next } };
    cursor = { s: 'b', p: 0, more: true, lc: null, keys: [], key: null, off: 0, total: 0 };
    if (records.length > 1) return { records, next: cursor };
  }
  const c = { ...cursor, keys: [...cursor.keys] } as Extract<NbCursor, { s: 'b' }>;
  let used = 0;
  while (used < PAGE_BYTES) {
    if (c.key !== null) {
      const length = Math.min(CHUNK, c.total - c.off);
      let bytes: Uint8Array = new Uint8Array(0);
      if (length > 0) {
        const got = await env.blobs.get(c.key, { offset: c.off, length });
        if (!got) fail('busy', 'A file went missing while the archive was being made.');
        bytes = await readAll(got!.body);
        if (bytes.length !== length) fail('busy', 'A file changed while the archive was being made.');
      }
      records.push({ t: 'blob', nb: env.id, key: c.key, off: c.off, total: c.total, b: b64url(bytes) });
      used += length;
      c.off += length;
      if (c.off >= c.total) c.key = null;
    } else if (c.keys.length) {
      const key = c.keys.shift()!;
      const head = await env.blobs.head(key);
      if (!head) continue;
      c.key = key;
      c.off = 0;
      c.total = head.size;
    } else if (c.more) {
      const r = await env.blobs.list(prefixes(env.id)[c.p]!, c.lc ?? undefined);
      c.keys = r.keys;
      c.lc = r.cursor;
      c.more = r.cursor !== null;
    } else if (c.p + 1 < prefixes(env.id).length) {
      c.p++;
      c.more = true;
      c.lc = null;
    } else {
      return { records, next: null };
    }
  }
  return { records, next: c };
}

const nat = (v: unknown, max = Number.MAX_SAFE_INTEGER) => typeof v === 'number' && Number.isSafeInteger(v) && v >= 0 && v <= max;

/** A cursor comes back from the app, so it is checked: it may only name this notebook's own files and real places in the lists. */
export function checkNbCursor(id: string, c: unknown): asserts c is NbCursor {
  const x = c as Record<string, unknown> | null;
  const bad = () => fail('bad_request', 'cursor', { field: 'cursor' });
  if (typeof x !== 'object' || x === null) return bad();
  if (x.s === 't') {
    if (!nat(x.t) || !nat(x.r)) bad();
    return;
  }
  const own = BLOB_KEY(id);
  const key = (k: unknown) => typeof k === 'string' && own.test(k);
  if (x.s !== 'b' || !nat(x.p, 1) || typeof x.more !== 'boolean' || !(x.lc === null || (typeof x.lc === 'string' && x.lc.length <= 400))) return bad();
  if (!Array.isArray(x.keys) || x.keys.length > 1000 || !x.keys.every(key)) return bad();
  if (!(x.key === null || key(x.key)) || !nat(x.off) || !nat(x.total) || (x.off as number) > (x.total as number)) return bad();
}

const BLOB_KEY = (id: string) => new RegExp(`^(file|seg)/${id}/[A-Za-z0-9._-]{1,200}$`);
const tmpKey = (key: string, off: number) => `import-tmp/${key}/${off}`;

/** Takes one page of a notebook's records. A `nb` record starts it over, so a page sent again is harmless. */
export async function importNotebook(env: ActorEnv, records: unknown): Promise<void> {
  if (!Array.isArray(records)) fail('bad_request', 'This archive is damaged.');
  for (const rec of records as Rec[]) {
    if (typeof rec !== 'object' || rec === null) fail('bad_request', 'This archive is damaged.');
    if (rec.t === 'nb') {
      if (rec.nb !== env.id) fail('bad_request', 'This archive is damaged.');
      if (Number(rec.schema) > NOTEBOOK_MIGRATIONS.length) fail('bad_request', 'This archive is from a newer Openote. Update this server first.');
      env.sql.tx(() => wipe(env.sql, 'notebook'));
    } else if (rec.t === 'rows') {
      if (rec.nb !== env.id) fail('bad_request', 'This archive is damaged.');
      env.sql.tx(() => loadRows(env.sql, 'notebook', rec.table, rec.rows));
    } else if (rec.t === 'blob') {
      if (rec.nb !== env.id || typeof rec.key !== 'string' || !BLOB_KEY(env.id).test(rec.key) || typeof rec.b !== 'string') fail('bad_request', 'This archive is damaged.');
      const key = rec.key as string;
      const off = Number(rec.off);
      const total = Number(rec.total);
      const bytes = fromB64url(rec.b as string);
      if (!bytes || !Number.isSafeInteger(off) || !Number.isSafeInteger(total) || off < 0 || total > MAX_BLOB || off + bytes.length > total) fail('bad_request', 'This archive is damaged.');
      if (off === 0 && bytes!.length === total) {
        await env.blobs.put(key, bytes!, total);
      } else if (off + bytes!.length < total) {
        await env.blobs.put(tmpKey(key, off), bytes!, bytes!.length);
      } else {
        const pieces: string[] = [];
        for (let o = 0; o < off; o += CHUNK) pieces.push(tmpKey(key, o));
        let at = 0;
        const stream = new ReadableStream<Uint8Array>({
          async pull(ctl) {
            if (at < pieces.length) {
              const got = await env.blobs.get(pieces[at++]!);
              if (!got) return ctl.error(new Error('a piece of a file is missing'));
              ctl.enqueue(await readAll(got.body));
            } else {
              if (bytes!.length) ctl.enqueue(bytes!);
              ctl.close();
            }
          },
        });
        await env.blobs.put(key, stream, total);
        await env.blobs.delete(pieces);
      }
    } else {
      fail('bad_request', 'This archive is damaged.');
    }
  }
}

/** Once every page is in: a new epoch, so every device starts its sync again from what is here. */
export function finishNotebook(env: ActorEnv): void {
  env.sql.run('UPDATE meta SET epoch = ?, importing = 0', crypto.randomUUID());
}
