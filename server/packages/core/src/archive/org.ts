// The organisation archive, Org side (docs/server/05 §8): an admin signed in on a device asks for it
// a page at a time, and a new, empty server takes it back with its setup code. The server never keeps
// the archive or its key; the app writes the lines to a file and shows the key once.
import { INTERNAL_PREFIX } from '../internal.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { requireAdmin } from '../org/manage.js';
import { ORG_MIGRATIONS } from '../org/schema.js';
import { Q } from '../org/queries.js';
import { setupAllowed } from '../org/pages.js';
import type { OrgActor } from '../org/actor.js';
import type { Call } from '../org/gate.js';
import { SERVER_VERSION } from '../version.js';
import { ARCHIVE_FORMAT, lockPage, openPage } from './lock.js';
import { dumpRows, loadRows, PAGE_BYTES, tablesOf, wipe, type NbCursor, type Rec, type TableCursor } from './pages.js';

export interface Cursor {
  id: string;
  n: number;
  stage: 'o' | 'n';
  o?: TableCursor;
  nb?: string;
  c?: NbCursor | null;
}

const UUID = /^[0-9a-f-]{36}$/;
const IMPORT = 'import';

const nextNotebook = (a: OrgActor, after: string | null): string | null =>
  a.env.sql.one<{ id: string }>("SELECT id FROM notebook WHERE state != 'deleted' AND id > ? ORDER BY id LIMIT 1", after ?? '')?.id ?? null;

async function askNotebook(a: OrgActor, id: string, route: string, body: unknown): Promise<Record<string, unknown>> {
  const res = await a.env.actors.call(
    'notebook',
    id,
    new Request(`https://internal/api/v1/n/${id}/${route}`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', [`${INTERNAL_PREFIX}caller`]: 'org' },
      body: JSON.stringify(body),
    }),
  );
  if (res.status === 400 && route === '_export') fail('bad_request', 'cursor', { field: 'cursor' });
  if (!res.ok) fail('busy', `a notebook did not answer (${res.status})`);
  return (await res.json()) as Record<string, unknown>;
}

/** `POST /api/v1/org/archive` `{key, cursor?}`: the next locked page, and where to carry on (null after the last). */
export async function archiveExport(a: OrgActor, call: Call): Promise<Response> {
  requireAdmin(call.who!);
  const body = call.json<{ key?: string; cursor?: Cursor | null }>();
  if (typeof body.key !== 'string') fail('bad_request', 'key', { field: 'key' });
  const page = await exportPage(a, body.key!, body.cursor ?? null, () => a.audit(call.who!.person, call.who!.device.id, 'org.archive', `org:${a.org().id}`));
  return json(page);
}

/** One locked page from `cursor` (null for the first) and where to carry on. Also what the off-server copy uses. */
export async function exportPage(a: OrgActor, key: string, from: Cursor | null, onLast: () => void): Promise<{ line: unknown; next: Cursor | null }> {
  const cur: Cursor = from ?? { id: crypto.randomUUID(), n: 0, stage: 'o', o: { t: 0, r: 0 } };
  const place = (v: unknown) => typeof v === 'number' && Number.isSafeInteger(v) && v >= 0;
  if (typeof cur !== 'object' || cur === null || typeof cur.id !== 'string' || cur.id.length > 64 || !place(cur.n)) fail('bad_request', 'cursor', { field: 'cursor' });
  const sql = a.env.sql;
  const records: Rec[] = [];
  let next: Cursor | null;
  if (cur.stage === 'o') {
    if (cur.n === 0) {
      const o = a.org();
      records.push({ t: 'head', format: ARCHIVE_FORMAT, name: o.name, kind: o.kind, at: a.env.clock.now(), server: SERVER_VERSION, orgSchema: ORG_MIGRATIONS.length });
    }
    if (cur.o != null && !(typeof cur.o === 'object' && place(cur.o.t) && place(cur.o.r))) fail('bad_request', 'cursor', { field: 'cursor' });
    const d = dumpRows(sql, tablesOf(sql, 'org'), cur.o ?? { t: 0, r: 0 }, PAGE_BYTES);
    records.push(...d.records);
    if (d.next) next = { id: cur.id, n: cur.n + 1, stage: 'o', o: d.next };
    else {
      const first = nextNotebook(a, null);
      next = first ? { id: cur.id, n: cur.n + 1, stage: 'n', nb: first, c: null } : null;
    }
  } else {
    const nb = cur.nb;
    const row = typeof nb === 'string' && UUID.test(nb) ? sql.one<{ state: string }>('SELECT state FROM notebook WHERE id = ?', nb) : undefined;
    if (!row) fail('bad_request', 'cursor', { field: 'cursor' });
    // Deleted since the last page: the rest of it is left out, and the last page says it is deleted.
    const got = row!.state === 'deleted' ? { records: [], next: null } : ((await askNotebook(a, nb!, '_export', { cursor: cur.c ?? null })) as { records: Rec[]; next: NbCursor | null });
    records.push(...got.records);
    if (got.next) next = { id: cur.id, n: cur.n + 1, stage: 'n', nb: nb!, c: got.next };
    else {
      const following = nextNotebook(a, nb!);
      next = following ? { id: cur.id, n: cur.n + 1, stage: 'n', nb: following, c: null } : null;
    }
  }
  if (next === null) {
    // One deleted after its row went in must not come back.
    const deleted = dumpRows(sql, ['notebook'], { t: 0, r: 0 }, Number.MAX_SAFE_INTEGER, { notebook: "state = 'deleted'" });
    records.push(...deleted.records);
    onLast();
  }
  const line = await lockPage(key, cur.id, cur.n, next === null, { records });
  return { line, next };
}

/** Leaves nothing of an archive that was begun and given up, for a server that is set up as a new one instead. */
export function dropHalfImport(a: OrgActor): void {
  const sql = a.env.sql;
  if (!sql.one(Q.secretHashGet, IMPORT)) return;
  sql.tx(() => {
    wipe(sql, 'org');
    a.ensureOrg();
  });
}

/**
 * `POST /api/v1/org/archive/import` `{code, key, line}`: one page of an archive into a server that has
 * only just been started and not yet set up. Pages go in order; the server becomes this organisation
 * only when the last one is in and every notebook has its new epoch.
 */
export async function archiveImport(a: OrgActor, call: Call): Promise<Response> {
  const body = call.json<{ code?: string; key?: string; line?: unknown }>();
  await setupAllowed(a, typeof body.code === 'string' ? body.code : null);
  if (typeof body.key !== 'string') fail('bad_request', 'key', { field: 'key' });
  const page = await openPage(body.key!, body.line);
  const sql = a.env.sql;
  const now = a.env.clock.now();
  const seen = sql.one<{ hash: string }>(Q.secretHashGet, IMPORT)?.hash;
  const [seenId, seenN] = seen ? seen.split(':') : ['', ''];
  if (page.n === 0) {
    const head = (page.plain.records as Rec[] | undefined)?.[0];
    if (!head || head.t !== 'head') fail('bad_request', 'This archive is damaged.');
    if (Number(head!.format) > ARCHIVE_FORMAT || Number(head!.orgSchema) > ORG_MIGRATIONS.length) fail('bad_request', 'This archive is from a newer Openote. Update this server first.');
    sql.tx(() => wipe(sql, 'org', ['org', 'secret_hash']));
    sql.run("DELETE FROM secret_hash WHERE name != ?", IMPORT);
  } else if (!(seenId === page.id && (Number(seenN) === page.n - 1 || Number(seenN) === page.n))) {
    fail('bad_request', 'The pages of this archive came in the wrong order. Start again from the first page.');
  }
  /**
   * A notebook whose pages are all in gets its new epoch. The organisation's number for who may use it goes ahead
   * of the notebook's own (they were read at different moments), or the notebook would ignore the next change:
   * someone removed later would stay. `-1` says it is done here and makes the server send it again once it runs.
   */
  const finish = async (id: string) => {
    const got = await askNotebook(a, id, '_import', { finish: true });
    sql.run('UPDATE notebook SET access_version = MAX(access_version, ?) + 1, access_pushed = -1 WHERE id = ?', Number(got.aclVersion) || 0, id);
  };
  const forNotebooks = new Map<string, Rec[]>();
  for (const rec of (page.plain.records as Rec[] | undefined) ?? []) {
    if (typeof rec !== 'object' || rec === null) fail('bad_request', 'This archive is damaged.');
    if (rec.t === 'head') continue;
    if (typeof rec.nb === 'string') {
      if (!UUID.test(rec.nb)) fail('bad_request', 'This archive is damaged.');
      const list = forNotebooks.get(rec.nb) ?? [];
      list.push(rec);
      forNotebooks.set(rec.nb, list);
    } else if (rec.t === 'rows') {
      sql.tx(() => {
        if (rec.table === 'org') {
          sql.run('DELETE FROM org');
          loadRows(sql, 'org', 'org', rec.rows);
          // Not this organisation yet: only once everything is in.
          sql.run("UPDATE org SET state = 'setup', moved_to = NULL");
        } else {
          loadRows(sql, 'org', rec.table, rec.rows);
        }
      });
    } else {
      fail('bad_request', 'This archive is damaged.');
    }
  }
  // A notebook made while the archive was being taken has pages but may have no row: it is not in this archive.
  for (const id of [...forNotebooks.keys()]) if (!sql.one('SELECT 1 AS x FROM notebook WHERE id = ?', id)) forNotebooks.delete(id);
  for (const [id, records] of forNotebooks) {
    // Its first page: the one before it is complete. Done as they come, so the last page is not left with thousands.
    if (records[0]?.t === 'nb') {
      const before = sql.one<{ id: string }>("SELECT id FROM notebook WHERE state != 'deleted' AND id < ? AND access_pushed != -1 ORDER BY id DESC LIMIT 1", id)?.id;
      if (before) await finish(before);
    }
    await askNotebook(a, id, '_import', { records });
  }
  if (page.last) {
    if (sql.one<{ n: number }>(Q.countActiveAdmins)!.n < 1) fail('bad_request', 'This archive has no admin who can sign in.');
    for (const r of sql.all<{ id: string }>("SELECT id FROM notebook WHERE state != 'deleted' AND access_pushed != -1")) await finish(r.id);
    // Nothing that was let in on the old server and had not joined yet is let in here.
    sql.run("UPDATE code SET state = 'replaced' WHERE bound_key IS NOT NULL AND state = 'active'");
    sql.run("UPDATE org SET state = 'active', updated_at = ?", now);
    sql.run("DELETE FROM secret_hash WHERE name = ?", IMPORT);
    a.audit(null, null, 'org.restored', `org:${a.org().id}`);
    await a.env.scheduler.setAlarm(now); // sends every notebook who may use it
  } else {
    sql.run(Q.secretHashPut, IMPORT, `${page.id}:${page.n}`, now);
  }
  return json({ ok: true, last: page.last, ...(page.last ? { name: a.org().name } : {}) });
}
