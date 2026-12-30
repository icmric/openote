// Files in a notebook (spec 15 §9; 02 §4.5; build plan 12 §13, 4c).
// Uploads are hashed as they pass and never held whole in memory. A blob's id is its SHA-256, checked
// before the file is recorded; a file that does not match is deleted again and refused.
import { ApiError, fail } from '../http/errors.js';
import { json, readJson } from '../http/respond.js';
import { hex } from '../auth/bytes.js';
import { passThrough } from '../util/sha256.js';
import { validate } from '@openote/protocol';
import type { Caller, NotebookActor } from './actor.js';
import { Q } from './queries.js';
import { wantAlarm } from './seal.js';

export const SINGLE_LIMIT = 50 * 1024 * 1024;
const MAX_OPEN_UPLOADS = 8;
/** A resumable upload nobody has touched for this long is dropped, with its parts. */
export const UPLOAD_KEEP_MS = 3 * 86_400_000;
/** A file is let go no sooner than this after it was stored, and its bytes go this long after that:
 * longer than a server can go back in time (29 days), so an earlier state still finds its files. */
export const LET_GO_MS = 30 * 86_400_000;
const RETRY_MS = 10 * 60_000;
export const PART_SIZE = 8 * 1024 * 1024;
const BLOB_ID = /^[0-9a-f]{64}$/;
const MEDIA_ID = /^[A-Za-z0-9._-]{1,128}$/;
const MIME = /^[\w.+-]+\/[\w.+-]+$/;

interface FileRow {
  [k: string]: string | number | null;
  id: string;
  kind: 'blob' | 'media';
  mime: string;
  size: number;
  state: 'uploading' | 'ready';
  uploaded_by: string;
  upload_id: string | null;
  parts: number;
}

export const fileKey = (nb: string, id: string) => `file/${nb}/${id}`;
const partKey = (nb: string, upload: string, n: number) => `upload/${nb}/${upload}/${n}`;

function checkId(id: string): void {
  if (id === '.' || id === '..' || !MEDIA_ID.test(id)) fail('bad_request', 'file id', { field: 'id' });
}

/** Uploads need write, in a notebook that takes writing (spec §7.2 rule 3 applies to files too). */
export function requireWrite(a: NotebookActor, c: Caller): void {
  const meta = a.meta()!;
  if (c.level === 'read') fail('forbidden');
  if (meta.state === 'archived' || meta.state === 'deleted') fail('forbidden');
  if (meta.state === 'paused' && c.level !== 'manage') fail('forbidden');
}

const ready = (a: NotebookActor, id: string) => a.env.sql.one<FileRow>(Q.fileGet, id);

/** `POST …/files/missing`. */
export async function missing(a: NotebookActor, req: Request, c: Caller): Promise<Response> {
  requireWrite(a, c);
  const body = await readJson(req);
  if (validate('http', 'filesMissingRequest', body).length) fail('bad_request', 'ids', { field: 'ids' });
  const ids = (body as { ids: string[] }).ids;
  // One that was let go still has its bytes for a while: the push that refers to it takes it back
  // (`takeBack`). On its last day it is missing like any other, so it is sent again before it could go.
  return json({ missing: ids.filter((id) => ready(a, id)?.state !== 'ready' && !held(a, id, 86_400_000)) });
}

interface LetGoRow {
  [k: string]: string | number | null;
  id: string;
  kind: 'blob' | 'media';
  mime: string;
  size: number;
  uploaded_by: string;
  created_at: number;
  let_go_at: number;
}
/** A file that was let go and whose bytes are sure to be here for `forMs` more. */
function held(a: NotebookActor, id: string, forMs = 0): LetGoRow | null {
  const g = a.env.sql.one<LetGoRow>(Q.letGoGet, id);
  return g && g.let_go_at + LET_GO_MS > a.env.clock.now() + forMs ? g : null;
}

/**
 * `POST …/files/let-go` (spec §9.4): versions of a file that were replaced long ago. They stop counting
 * at once; their bytes stay for `LET_GO_MS`, and an edit that refers to one takes it back.
 *
 * Only a person's own files, unless they manage the notebook; never one stored recently (unless the
 * caller sets `now`, for a person who deleted the file on purpose: it skips only that age check); and never one
 * an edit the caller has not seen (after `pos`) refers to. What is asked for wrongly is left alone, not
 * an error: the answer says which were let go.
 */
export async function letGo(a: NotebookActor, req: Request, c: Caller): Promise<Response> {
  requireWrite(a, c);
  const body = await readJson(req);
  if (validate('http', 'filesLetGoRequest', body).length) fail('bad_request', 'ids', { field: 'ids' });
  const { ids, epoch, pos, now: asked } = body as { ids: string[]; epoch: string; pos: number; now?: boolean };
  const now = a.env.clock.now();
  const done: string[] = [];
  a.env.sql.tx(() => {
    // The caller read another history: it cannot know what is used in this one.
    const meta = a.meta()!;
    if (epoch !== meta.epoch || pos > meta.last_pos) return;
    const unseen = new Set(a.env.sql.all<{ refs: string }>(Q.refsAfter, pos).flatMap((r) => JSON.parse(r.refs) as string[]));
    for (const id of new Set(ids)) {
      const f = ready(a, id);
      if (!f || f.state !== 'ready' || (!asked && (f.created_at as number) > now - LET_GO_MS) || unseen.has(id)) continue;
      if (a.env.sql.one(Q.filePinned, id)) continue; // handed in: kept (feedback design)
      if (f.uploaded_by !== c.person && c.level !== 'manage') continue;
      a.env.sql.run(Q.letGoPut, id, f.kind!, f.mime!, f.size!, f.uploaded_by!, f.created_at!, now);
      a.env.sql.run(Q.fileDelete, id);
      done.push(id);
    }
  });
  if (done.length) {
    a.env.log.event('notebook.files-let-go', { notebook: a.env.id, files: done.length });
    await a.usageChanged();
    await wantAlarm(a, now + LET_GO_MS);
  }
  return json({ letGo: done });
}

/** An edit that refers to files let go takes them back, whatever the limit is: refusing would lose them. Runs inside the push. */
export function takeBack(a: NotebookActor, refs: string[]): void {
  for (const id of refs) {
    const g = held(a, id);
    if (!g) continue;
    a.env.sql.run(Q.fileBack, id, g.kind, g.mime, g.size, g.uploaded_by, g.created_at);
    a.env.sql.run(Q.letGoForget, id);
  }
}

/** A stream that refuses more than `size` bytes. */
function atMost(size: number): TransformStream<Uint8Array, Uint8Array> {
  let seen = 0;
  return new TransformStream({
    transform(chunk, ctl) {
      seen += chunk.length;
      if (seen > size) ctl.error(new ApiError('bad_request', 'more bytes than Content-Length'));
      else ctl.enqueue(chunk);
    },
  });
}

/**
 * Stores `body` at the file's key, checking its size and (for a blob) its hash. On any mismatch the
 * stored copy is deleted and the upload refused, so a wrong file is never kept under a blob's id.
 */
async function store(a: NotebookActor, id: string, body: ReadableStream<Uint8Array>, size: number, blob: boolean): Promise<void> {
  const m = moving(a);
  if (m.removing.has(id)) fail('busy', 'being removed', { retryAfter: 5 });
  m.storing.set(id, (m.storing.get(id) ?? 0) + 1);
  try {
    await storeNow(a, id, body, size, blob);
  } finally {
    const n = m.storing.get(id)! - 1;
    if (n) m.storing.set(id, n);
    else m.storing.delete(id);
  }
}

/** Files being stored and removed right now, so a removal never takes bytes that have just come back. */
interface Moving {
  storing: Map<string, number>;
  removing: Set<string>;
}
const moves = new WeakMap<NotebookActor, Moving>();
function moving(a: NotebookActor): Moving {
  let m = moves.get(a);
  if (!m) moves.set(a, (m = { storing: new Map(), removing: new Set() }));
  return m;
}

async function storeNow(a: NotebookActor, id: string, body: ReadableStream<Uint8Array>, size: number, blob: boolean): Promise<void> {
  const h = passThrough(body.pipeThrough(atMost(size)), blob);
  const key = fileKey(a.env.id, id);
  try {
    await a.env.blobs.put(key, h.stream, size);
  } catch (e) {
    if (e instanceof ApiError) throw e;
    a.env.log.event('notebook.file-store-failed', { notebook: a.env.id, file: id, error: String(e) });
    fail('busy', 'file store unreachable', { retryAfter: 60 });
  }
  const got = await h.result();
  const wrong = got.size !== size ? 'size' : blob && hex(got.digest!) !== id ? 'digest' : null;
  if (wrong) {
    await a.env.blobs.delete([key]);
    if (wrong === 'size') fail('bad_request', 'fewer bytes than Content-Length');
    fail('digest_mismatch');
  }
}

/** Records a stored file, unless another upload of the same id finished first. */
async function record(a: NotebookActor, c: Caller, id: string, kind: 'blob' | 'media', mime: string, size: number): Promise<void> {
  a.env.sql.tx(() => {
    // Sent again on purpose after it was let go: it is a file like any other.
    a.env.sql.run(Q.letGoForget, id);
    a.env.sql.run(Q.fileReady, id, kind, mime, size, c.person, a.env.clock.now());
  });
  await a.usageChanged(c.person, size);
}

/** `PUT …/files/<id>`: one upload up to 50 MiB. */
export async function putFile(a: NotebookActor, req: Request, c: Caller, id: string): Promise<Response> {
  requireWrite(a, c);
  checkId(id);
  const sha = req.headers.get('Openote-Sha256')?.toLowerCase() ?? null;
  // An id that looks like a hash is always checked against its bytes, header or not; otherwise any
  // bytes could be stored under a picture's id and the real upload skipped as already there.
  const blob = sha !== null || BLOB_ID.test(id);
  if (sha !== null && (!BLOB_ID.test(sha) || sha !== id)) fail('digest_mismatch');
  if (ready(a, id)?.state === 'ready') return json({ id, stored: false });
  const size = Number(req.headers.get('Content-Length'));
  if (!req.headers.has('Content-Length') || !Number.isSafeInteger(size) || size < 0) fail('bad_request', 'Content-Length', { field: 'Content-Length' });
  if (size > SINGLE_LIMIT) fail('too_large', 'single upload', { limit: SINGLE_LIMIT });
  const mime = (req.headers.get('Content-Type') ?? 'application/octet-stream').split(';')[0]!.trim();
  if (!MIME.test(mime)) fail('bad_request', 'Content-Type', { field: 'Content-Type' });
  await a.checkUpload(c, size);
  await store(a, id, req.body ?? new Response(new Uint8Array(0)).body!, size, blob);
  await record(a, c, id, blob ? 'blob' : 'media', mime, size);
  return json({ id, stored: true }, 201);
}

/** `POST …/files/<id>/upload`: starts a resumable upload. */
export async function startUpload(a: NotebookActor, req: Request, c: Caller, id: string): Promise<Response> {
  requireWrite(a, c);
  checkId(id);
  const body = await readJson(req);
  if (validate('http', 'uploadStart', body).length) fail('bad_request', 'upload');
  const { size, mime } = body as { size: number; mime: string };
  if (!MIME.test(mime)) fail('bad_request', 'mime', { field: 'mime' });
  if (ready(a, id)?.state === 'ready') return json({ id, stored: false, upload: null, partSize: PART_SIZE });
  // What a person has promised to upload and not yet finished counts against their limit, and only a
  // few uploads may be open at once, so abandoned ones cannot pile up unseen.
  const open = a.env.sql.one<{ n: number; bytes: number }>(Q.uploadsOfPerson, c.person)!;
  if (open.n >= MAX_OPEN_UPLOADS) fail('busy', 'too many uploads open', { retryAfter: 60 });
  await a.checkUpload(c, size + open.bytes);
  const upload = crypto.randomUUID();
  a.env.sql.run(Q.uploadInsert, upload, id, size, mime, c.person, a.env.clock.now());
  await wantAlarm(a, a.env.clock.now() + UPLOAD_KEEP_MS);
  return json({ upload, partSize: PART_SIZE }, 201);
}

interface UploadRow {
  [k: string]: string | number | null;
  id: string;
  file_id: string;
  size: number;
  mime: string;
  person_id: string;
}

function uploadOf(a: NotebookActor, c: Caller, id: string, upload: string): UploadRow {
  const u = a.env.sql.one<UploadRow>(Q.uploadGet, upload);
  if (!u || u.file_id !== id || u.person_id !== c.person) fail('not_found');
  return u!;
}

const partCount = (size: number) => Math.max(1, Math.ceil(size / PART_SIZE));

/** `PUT …/upload/<upload>/<n>`: one part, 8 MiB except the last. */
export async function putPart(a: NotebookActor, req: Request, c: Caller, id: string, upload: string, nText: string): Promise<Response> {
  requireWrite(a, c);
  const u = uploadOf(a, c, id, upload);
  const n = Number(nText);
  const count = partCount(u.size);
  if (!Number.isSafeInteger(n) || n < 1 || n > count) fail('bad_request', 'part', { field: 'part' });
  const want = n < count ? PART_SIZE : u.size - PART_SIZE * (count - 1);
  if (Number(req.headers.get('Content-Length')) !== want) fail('bad_request', `part ${n} is ${want} bytes`, { field: 'Content-Length' });
  const h = passThrough((req.body ?? new Response(new Uint8Array(0)).body!).pipeThrough(atMost(want)), false);
  try {
    await a.env.blobs.put(partKey(a.env.id, upload, n), h.stream, want);
  } catch (e) {
    if (e instanceof ApiError) throw e;
    fail('busy', 'file store unreachable', { retryAfter: 60 });
  }
  if ((await h.result()).size !== want) fail('bad_request', 'part size');
  a.env.sql.run(Q.uploadPartPut, upload, n, want);
  return json({ part: n });
}

/** `GET …/upload/<upload>`: which parts have arrived. */
export function parts(a: NotebookActor, c: Caller, id: string, upload: string): Response {
  uploadOf(a, c, id, upload);
  return json({ parts: a.env.sql.all<{ n: number }>(Q.uploadParts, upload).map((r) => r.n) });
}

/** `POST …/upload/<upload>/done`: joins the parts into the file, checks it, and tidies up. */
export async function finish(a: NotebookActor, c: Caller, id: string, upload: string): Promise<Response> {
  requireWrite(a, c);
  const u = uploadOf(a, c, id, upload);
  const count = partCount(u.size);
  const have = new Set(a.env.sql.all<{ n: number }>(Q.uploadParts, upload).map((r) => r.n));
  const lacking = [...Array(count).keys()].map((i) => i + 1).filter((n) => !have.has(n));
  if (lacking.length) fail('bad_request', `parts missing: ${lacking.slice(0, 20).join(', ')}`);
  if (ready(a, id)?.state !== 'ready') {
    const blobs = a.env.blobs;
    const nb = a.env.id;
    let n = 0;
    let current: ReadableStreamDefaultReader<Uint8Array> | null = null;
    const joined = new ReadableStream<Uint8Array>({
      async pull(ctl) {
        for (;;) {
          if (!current) {
            if (n >= count) return ctl.close();
            n++;
            const part = await blobs.get(partKey(nb, upload, n));
            if (!part) return ctl.error(new Error(`part ${n} not stored`));
            current = part.body.getReader();
          }
          const r = await current.read();
          if (r.done) {
            current = null;
            continue;
          }
          return ctl.enqueue(r.value);
        }
      },
    });
    await store(a, id, joined, u.size, BLOB_ID.test(id));
    await record(a, c, id, BLOB_ID.test(id) ? 'blob' : 'media', u.mime, u.size);
  }
  await a.env.blobs.delete([...Array(count).keys()].map((i) => partKey(a.env.id, upload, i + 1)));
  a.env.sql.run(Q.uploadDelete, upload);
  a.env.sql.run(Q.uploadPartsDelete, upload);
  return json({ id, stored: true });
}

/** `GET …/files/<id>`, with one `Range`; served so nothing uploaded can run here (spec §9.2). */
export async function download(a: NotebookActor, req: Request, id: string): Promise<Response> {
  checkId(id);
  const now = ready(a, id);
  const f = now?.state === 'ready' ? now : held(a, id);
  if (!f) fail('not_found');
  const size = f!.size;
  const headers: Record<string, string> = {
    'Content-Type': f!.mime,
    'Content-Disposition': 'attachment',
    'Content-Security-Policy': "sandbox; default-src 'none'",
    'Accept-Ranges': 'bytes',
    ETag: `"${f!.id.slice(0, 64)}"`,
    'Cache-Control': 'private, max-age=31536000, immutable',
  };
  let range: { offset: number; length: number } | undefined;
  const asked = req.headers.get('Range');
  if (asked) {
    const m = /^bytes=(\d*)-(\d*)$/.exec(asked.trim());
    let start = -1;
    let end = -1;
    if (m && (m[1] || m[2])) {
      if (m[1] === '') {
        start = Math.max(0, size - Number(m[2]));
        end = size - 1;
      } else {
        start = Number(m[1]);
        end = m[2] === '' ? size - 1 : Math.min(Number(m[2]), size - 1);
      }
    }
    if (start < 0 || start >= size || end < start) {
      return new Response(null, { status: 416, headers: { ...headers, 'Content-Range': `bytes */${size}` } });
    }
    range = { offset: start, length: end - start + 1 };
    headers['Content-Range'] = `bytes ${start}-${end}/${size}`;
  }
  let got;
  try {
    got = await a.env.blobs.get(fileKey(a.env.id, id), range);
  } catch (e) {
    a.env.log.event('notebook.file-unreadable', { notebook: a.env.id, file: id, error: String(e) });
    fail('busy', 'file store unreachable', { retryAfter: 60 });
  }
  if (!got) {
    a.env.log.event('notebook.file-missing', { notebook: a.env.id, file: id });
    fail('busy', 'file unavailable', { retryAfter: 60 });
  }
  headers['Content-Length'] = String(range ? range.length : size);
  return new Response(got!.body, { status: range ? 206 : 200, headers });
}

/** The alarm's part: removes uploads begun long ago and never finished, and their stored parts. */
export async function pruneUploads(a: NotebookActor): Promise<void> {
  if (!a.meta()) return;
  const sql = a.env.sql;
  const now = a.env.clock.now();
  for (;;) {
    const old = sql.all<{ id: string; size: number }>(Q.uploadsOlder, now - UPLOAD_KEEP_MS);
    if (!old.length) break;
    for (const u of old) {
      try {
        await a.env.blobs.delete([...Array(partCount(u.size)).keys()].map((i) => partKey(a.env.id, u.id, i + 1)));
      } catch (e) {
        a.env.log.event('notebook.upload-prune-failed', { notebook: a.env.id, error: String(e) });
        await wantAlarm(a, now + 10 * 60_000);
        return;
      }
      sql.run(Q.uploadDelete, u.id);
      sql.run(Q.uploadPartsDelete, u.id);
    }
  }
  const next = sql.one<{ at: number | null }>(Q.uploadOldest);
  if (next?.at != null) await wantAlarm(a, next.at + UPLOAD_KEEP_MS);
}

/** The alarm's part: removes the bytes of files let go long ago. */
export async function pruneLetGo(a: NotebookActor): Promise<void> {
  if (!a.meta()) return;
  const sql = a.env.sql;
  const now = a.env.clock.now();
  const m = moving(a);
  for (;;) {
    const all = sql.all<{ id: string }>(Q.letGoDue, now - LET_GO_MS).map((r) => r.id);
    // One being sent again right now stays: storing it forgets that it was let go.
    const due = all.filter((id) => !m.storing.has(id));
    if (!due.length) {
      if (all.length) return wantAlarm(a, now + RETRY_MS);
      break;
    }
    for (const id of due) m.removing.add(id);
    try {
      await a.env.blobs.delete(due.map((id) => fileKey(a.env.id, id)));
      sql.tx(() => {
        for (const id of due) sql.run(Q.letGoForget, id);
      });
    } catch (e) {
      a.env.log.event('notebook.let-go-prune-failed', { notebook: a.env.id, error: String(e) });
      return wantAlarm(a, now + RETRY_MS);
    } finally {
      for (const id of due) m.removing.delete(id);
    }
  }
  const next = sql.one<{ at: number | null }>(Q.letGoNext);
  if (next?.at != null) await wantAlarm(a, next.at + LET_GO_MS);
}

/** Org only: keeps a file for a hand-in, and says what it is. Not found unless the file is stored and ready. */
export function pinFile(a: NotebookActor, id: string, reason: string): { size: number; mime: string } | null {
  const f = ready(a, id);
  if (!f || f.state !== 'ready') return null;
  a.env.sql.run(Q.filePin, id, reason, a.env.clock.now());
  return { size: f.size as number, mime: f.mime as string };
}
