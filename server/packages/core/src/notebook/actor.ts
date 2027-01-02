// The Notebook actor: one per server notebook (02 §1, §4; spec 15 §6 to §8; build plan 12 §11).
// It stores and relays batches without reading them (spec §1), and decides every request alone from
// its access copy.
import type { ActorEnv } from '../ports.js';
import { Router, type Route } from '../http/router.js';
import { ApiError, fail, type ErrorCode } from '../http/errors.js';
import { json, JSON_LIMIT, readBytes, readJson } from '../http/respond.js';
import { checkSignedRequest, clockExtra, parseSignatureHeader, REPLAY_MEMORY_MS } from '../auth/sign.js';
import { INTERNAL_PREFIX } from '../internal.js';
import { b64url, concat, fromB64url, sha256 } from '../auth/bytes.js';
import { parseSessionKeys, readToken } from '../auth/token.js';
import { decodeFrames, encodeFrame, FRAME_BODY_LIMIT, FRAME_HEADER_LIMIT } from '../util/frames.js';
import { bookmarkFor } from '../util/history.js';
import { migrate } from '../util/migrate.js';
import { validate } from '@openote/protocol';
import { NOTEBOOK_MIGRATIONS } from './schema.js';
import * as live from './live.js';
import * as seal from './seal.js';
import { exportNotebook, finishNotebook, importNotebook, type NbCursor } from '../archive/pages.js';
import * as files from './files.js';
import * as quota from './quota.js';
import type { LiveSocket } from '../ports.js';
import { Q } from './queries.js';

export type Level = 'read' | 'write' | 'manage';

export interface AccessCopy {
  aclVersion: number;
  kind: string;
  state: 'active' | 'paused' | 'archived' | 'deleted';
  generation: number;
  seeEachOther: boolean;
  people: { id: string; level: Level; name: string; role: 'lead' | 'member' }[];
  devices: { id: string; person: string; key?: string; web?: boolean }[];
}

export interface MetaRow {
  [k: string]: string | number | null;
  notebook_id: string;
  kind: string;
  last_pos: number;
  epoch: string;
  acl_version: number;
  state: 'active' | 'paused' | 'archived' | 'deleted';
  importing: number;
  import_device: string | null;
  generation: number;
  see_each_other: number;
}

/** Who is asking, as the notebook's own copy says (04 §5). */
export interface Caller {
  device: string;
  person: string;
  level: Level;
  role: 'lead' | 'member';
  /** The sign-out generation the token was made in. */
  gen: number;
}

/** One item after a position: a batch (with its body) or a device document. */
export interface Item {
  pos: number;
  /** For a segment: the last position it covers. */
  last?: number;
  header: Record<string, unknown>;
  body: Uint8Array | null;
}

export interface BatchRow {
  [k: string]: string | number | null | Uint8Array;
  pos: number;
  log_id: string;
  device_id: string;
  first_seq: number;
  last_seq: number;
  codec: string;
  key_id: string | null;
  nonce: Uint8Array | null;
  size: number;
  bytes: Uint8Array | null;
  segment_id: string | null;
}

const RANK: Record<Level, number> = { read: 1, write: 2, manage: 3 };
const SINCE_BYTES = 8 * 1024 * 1024;
const DEVICE_DOC_LIMIT = 64 * 1024;

type R = Route<NotebookActor, Caller | null>;
const routes: R[] = [
  { method: 'PUT', path: '/api/v1/n/:id/_access', auth: 'internal', handle: (a, req) => a.putAccess(req) },
  { method: 'POST', path: '/api/v1/n/:id/_pin', auth: 'internal', handle: async (a, req) => {
      const b = (await req.json()) as { file?: unknown; reason?: unknown };
      if (typeof b.file !== 'string' || typeof b.reason !== 'string') return json({ error: 'bad_request' }, 400);
      const f = files.pinFile(a, b.file, b.reason);
      return f ? json({ ok: true, ...f }) : json({ error: 'not_found' }, 404);
    } },
  { method: 'POST', path: '/api/v1/n/:id/_export', auth: 'internal', handle: async (a, req) => json(await exportNotebook(a.env, ((await req.json()) as { cursor: NbCursor | null }).cursor)) },
  { method: 'POST', path: '/api/v1/n/:id/_import', auth: 'internal', handle: async (a, req) => {
      const b = (await req.json()) as { records?: unknown; finish?: boolean };
      if (b.finish) finishNotebook(a.env);
      else await importNotebook(a.env, b.records);
      return json({ ok: true, aclVersion: a.meta()?.acl_version ?? 0 });
    } },
  { method: 'POST', path: '/api/v1/n/:id/_rollback', auth: 'internal', handle: async (a, req) => {
      // Org only (the internal caller header): go back to a time, or to a bookmark kept for undoing.
      const h = a.env.history;
      if (!h) return json({ error: 'not_found' }, 404);
      const b = (await req.json()) as { to?: number; bookmark?: string; check?: boolean; renew?: string };
      if (typeof b.renew === 'string') {
        // Afterwards: a new epoch, unless this is still the run that was to end (it would be lost with it).
        if (b.renew === a.run) return json({ same: true });
        if (a.meta()) {
          a.env.sql.run('UPDATE meta SET epoch = ?', crypto.randomUUID());
          live.closeAll(a, { t: 'bye', reason: 'busy', retryAfter: 0 });
        }
        return json(a.meta() ? { aclVersion: a.meta()!.acl_version } : { empty: true });
      }
      if (!a.meta() && typeof b.bookmark !== 'string') return json({ empty: true });
      if (typeof b.bookmark !== 'string' && typeof b.to !== 'number') return json({ error: 'bad_request' }, 400);
      const mark = typeof b.bookmark === 'string' ? b.bookmark : await bookmarkFor(h, b.to!, a.env.clock.now());
      if (!mark) return json({ empty: true });
      if (b.check) return json({ undo: await h.current() });
      const undo = await h.restoreOnNextStart(mark);
      h.restart();
      return json({ undo, run: a.run });
    } },
  { method: 'GET', path: '/api/v1/n/:id/since', auth: 'session', handle: (a, req, _p, c) => a.since(req, c!) },
  { method: 'GET', path: '/api/v1/n/:id/wait', auth: 'session', handle: (a, req, _p, c) => a.waitFor(req, c!) },
  { method: 'POST', path: '/api/v1/n/:id/push', auth: 'session', handle: (a, req, _p, c) => a.pushHttp(req, c!) },
  { method: 'GET', path: '/api/v1/n/:id/seg/:seg', auth: 'session', handle: (a, _req, p) => a.segmentFile(p.seg!) },
  { method: 'POST', path: '/api/v1/n/:id/files/missing', auth: 'session', handle: (a, req, _p, c) => files.missing(a, req, c!) },
  { method: 'POST', path: '/api/v1/n/:id/files/let-go', auth: 'session', handle: (a, req, _p, c) => files.letGo(a, req, c!) },
  { method: 'PUT', path: '/api/v1/n/:id/files/:file', auth: 'session', handle: (a, req, p, c) => files.putFile(a, req, c!, p.file!) },
  { method: 'GET', path: '/api/v1/n/:id/files/:file', auth: 'session', handle: (a, req, p) => files.download(a, req, p.file!) },
  { method: 'POST', path: '/api/v1/n/:id/files/:file/upload', auth: 'session', handle: (a, req, p, c) => files.startUpload(a, req, c!, p.file!) },
  { method: 'PUT', path: '/api/v1/n/:id/files/:file/upload/:upload/:part', auth: 'session', handle: (a, req, p, c) => files.putPart(a, req, c!, p.file!, p.upload!, p.part!) },
  { method: 'GET', path: '/api/v1/n/:id/files/:file/upload/:upload', auth: 'session', handle: (a, _req, p, c) => files.parts(a, c!, p.file!, p.upload!) },
  { method: 'POST', path: '/api/v1/n/:id/files/:file/upload/:upload/done', auth: 'session', handle: (a, _req, p, c) => files.finish(a, c!, p.file!, p.upload!) },
  { method: 'PUT', path: '/api/v1/n/:id/device', auth: 'session', handle: (a, req, _p, c) => a.deviceHttp(req, c!) },
  // The token comes in the WebSocket protocol header and a refusal is a close code (spec §6.2), so
  // the check is in live.open, which accepts nothing it has not checked.
  { method: 'GET', path: '/api/v1/n/:id/live', auth: 'open', handle: (a, req) => live.open(a, req) },
  { method: 'POST', path: '/api/v1/n/:id/import', auth: 'session+signed', handle: (a, _req, _p, c) => a.importOpen(c!) },
  { method: 'POST', path: '/api/v1/n/:id/import/done', auth: 'session+signed', handle: (a, _req, _p, c) => a.importDone(c!) },
];

const router = new Router<NotebookActor, Caller | null>(routes, (a, req, auth) => a.gate(req, auth));

/** One notebook: its edits, files and live connections. It stores what devices send and never opens it. */
export class NotebookActor {
  /** Long-polls waiting for a position above theirs (spec §6.6). */
  private readonly waiters = new Set<{ pos: number; wake: () => void }>();
  /** Names this run of the actor, so a caller can tell whether it has restarted. */
  readonly run = crypto.randomUUID();

  constructor(readonly env: ActorEnv) {
    migrate(env.sql, NOTEBOOK_MIGRATIONS);
  }

  meta(): MetaRow | undefined {
    return this.env.sql.one<MetaRow>(Q.metaGet);
  }

  fetch(req: Request): Promise<Response> {
    return router.handle(this, req, (e) => this.env.log.event('notebook.error', { error: String(e), stack: e instanceof Error ? e.stack : undefined }));
  }

  // ------------------------------------------------------------ access

  async gate(req: Request, auth: string): Promise<Caller | null> {
    if (auth === 'internal') {
      if (req.headers.get(`${INTERNAL_PREFIX}caller`) === null) fail('forbidden', 'internal only');
      return null;
    }
    if (auth === 'open') return null;
    if (auth !== 'session' && auth !== 'session+signed') fail('unauthorised');
    const h = req.headers.get('Authorization');
    const token = h?.startsWith('Bearer ') ? h.slice(7).trim() : null;
    const c = await this.callerFromToken(token);
    if (auth === 'session+signed') await this.checkSigned(req, c);
    // While an import is open, nobody else may use the notebook (spec §11).
    const meta = this.meta()!;
    if (meta.importing && c.device !== meta.import_device) fail('busy', 'being imported', { retryAfter: 60 });
    return c;
  }

  /** A signed request (spec §3.2), by the caller's own device, with the key from the access copy. */
  private async checkSigned(req: Request, c: Caller): Promise<void> {
    const header = parseSignatureHeader(req.headers.get('Openote-Signature'));
    if (!header || header.device !== c.device) fail('bad_signature');
    const key = this.env.sql.one<{ public_key: string | null }>(Q.accessDeviceKey, c.device)?.public_key;
    const publicKey = key ? fromB64url(key) : null;
    if (!publicKey) fail('bad_signature', 'no key');
    const url = new URL(req.url);
    const now = this.env.clock.now();
    const bad = await checkSignedRequest({ origin: url.origin, method: req.method, pathAndQuery: url.pathname + url.search, body: await readBytes(req, JSON_LIMIT), header: header!, publicKey: publicKey!, now });
    if (bad) fail('bad_signature', bad, bad === 'clock' ? clockExtra(now) : {});
    if (this.env.sql.run(Q.signatureSeen, header!.signature, now).changes === 0) fail('replayed');
    this.env.sql.run(Q.signaturePrune, now - REPLAY_MEMORY_MS);
  }

  // ------------------------------------------------------------ import (spec §11)

  /** `POST …/import`: only an empty personal notebook, by someone who manages it. */
  importOpen(c: Caller): Response {
    const meta = this.meta()!;
    if (c.level !== 'manage' || meta.kind !== 'personal') fail('forbidden');
    if (meta.importing) {
      if (meta.import_device === c.device) return json({ importing: true });
      fail('busy', 'being imported', { retryAfter: 60 });
    }
    if (meta.last_pos !== 0) fail('forbidden', 'not empty');
    this.env.sql.run(Q.importOpen, c.device);
    live.closeAll(this, { t: 'bye', reason: 'busy', retryAfter: 60 });
    return json({ importing: true });
  }

  /** `POST …/import/done`: closes the import with a new epoch, so every device starts from 0. */
  importDone(c: Caller): Response {
    const meta = this.meta()!;
    if (c.level !== 'manage') fail('forbidden');
    if (!meta.importing) fail('bad_request', 'no import open');
    const epoch = crypto.randomUUID();
    this.env.sql.run(Q.importClose, epoch);
    live.closeAll(this, { t: 'bye', reason: 'busy', retryAfter: 0 });
    return json({ epoch, lastPos: this.meta()!.last_pos });
  }

  /** The token, then the device in this notebook's copy, then its level (spec §6.2, 04 §5). */
  async callerFromToken(token: string | null): Promise<Caller> {
    const meta = this.meta();
    if (!meta) fail('not_found');
    if (!token) fail('unauthorised', 'no token');
    const keys = parseSessionKeys(await this.env.secrets.get('SESSION_KEY'));
    if (!keys) throw new Error('SESSION_KEY is not set');
    const t = await readToken(keys, token!, this.env.clock.now());
    if (!t || t.g < meta!.generation) fail('unauthorised', 'bad token');
    const row = this.env.sql.one<{ level: Level; person_id: string; role: 'lead' | 'member' }>(Q.accessOfDevice, t!.d);
    // A device not in the copy is told the notebook does not exist, so ids reveal nothing.
    if (!row || row.person_id !== t!.p) fail('not_found');
    return { device: t!.d, person: row!.person_id, level: row!.level, role: row!.role, gen: t!.g };
  }

  /** Applies an access copy from the Org actor, only if newer (02 §4.2). Makes the notebook on the first one. */
  async putAccess(req: Request): Promise<Response> {
    const copy = (await readJson(req, 4 * 1024 * 1024)) as AccessCopy;
    const sql = this.env.sql;
    const applied = sql.tx(() => {
      let m = this.meta();
      if (!m) {
        sql.run(Q.metaInsert, this.env.id, copy.kind, crypto.randomUUID(), copy.state, this.env.clock.now());
        m = this.meta()!;
      }
      if (copy.aclVersion <= m.acl_version) return false;
      // Only what differs is written: one person joining must not rewrite everyone in a notebook of thousands.
      const people = new Map(sql.all<{ person_id: string; level: string; name: string; role: string }>(Q.accessAll).map((r) => [r.person_id, r]));
      for (const p of copy.people) {
        const was = people.get(p.id);
        people.delete(p.id);
        const name = p.name ?? '';
        const role = p.role ?? 'member';
        if (was?.level !== p.level || was.name !== name || was.role !== role) sql.run(Q.accessPut, p.id, p.level, name, role);
      }
      for (const gone of people.keys()) sql.run(Q.accessDelete, gone);
      const devices = new Map(sql.all<{ device_id: string; person_id: string; public_key: string | null; web: number }>(Q.accessDevicesWhole).map((r) => [r.device_id, r]));
      for (const d of copy.devices) {
        const was = devices.get(d.id);
        devices.delete(d.id);
        const key = d.key ?? null;
        const web = d.web ? 1 : 0;
        if (was?.person_id !== d.person || was.public_key !== key || was.web !== web) sql.run(Q.accessDevicePut, d.id, d.person, key, web);
      }
      for (const gone of devices.keys()) sql.run(Q.accessDeviceDelete, gone);
      sql.run(Q.metaSetAccess, copy.aclVersion, copy.state, copy.generation ?? 0, copy.seeEachOther ? 1 : 0);
      return true;
    });
    if (applied) live.checkSockets(this);
    return json({ applied, aclVersion: this.meta()!.acl_version });
  }

  // ------------------------------------------------------------ welcome and catching up

  /** Spec §6.2. `people` follows 04 §4: who this person may see named here. */
  /** Whether everyone here may see everyone, whoever they are (04 §4). */
  private allSeen(meta: MetaRow): boolean {
    return meta.see_each_other === 1 || meta.kind === 'personal';
  }

  /** Whether people see who has written here, as they do in a notebook they share. */
  private writersSeen(meta: MetaRow): boolean {
    return meta.kind === 'shared' || meta.kind === 'group';
  }

  /** Whom this caller may see named, and see present (04 §4). */
  visibleTo(c: Pick<Caller, 'person' | 'role'>, people?: { person_id: string; role: string }[]): (person: string) => boolean {
    const meta = this.meta()!;
    if (c.role === 'lead' || this.allSeen(meta)) return () => true;
    const sql = this.env.sql;
    const leads = new Set((people ?? sql.all<{ person_id: string; role: string }>(Q.accessAll)).filter((p) => p.role === 'lead').map((p) => p.person_id));
    const writers = this.writersSeen(meta) ? new Set(sql.all<{ person_id: string }>(Q.logWriters).map((r) => r.person_id)) : new Set<string>();
    return (p) => p === c.person || leads.has(p) || writers.has(p);
  }

  /**
   * The same rule the other way round: who may see this person present. Asked for every move of a caret, for
   * everyone connected, so what it needs to know of the person is found once.
   */
  seenBy(person: string, device: string): (viewer: string, role: () => 'lead' | 'member' | undefined) => boolean {
    const meta = this.meta()!;
    const sql = this.env.sql;
    const everyone =
      this.allSeen(meta) ||
      sql.one<{ role: string }>(Q.accessRole, person)?.role === 'lead' ||
      (this.writersSeen(meta) && (sql.one(Q.logIsBy, device, person) ?? sql.one(Q.logAnyBy, person)) !== undefined);
    return (viewer, role) => everyone || viewer === person || role() === 'lead';
  }

  welcome(c: Caller) {
    const meta = this.meta()!;
    const sql = this.env.sql;
    const people = sql.all<{ person_id: string; name: string; role: 'lead' | 'member' }>(Q.accessAll);
    const sees = this.visibleTo(c, people);
    const named = new Map(
      people
        .filter((p) => sees(p.person_id))
        .map((p) => [p.person_id, p]),
    );
    const devices = sql.all<{ device_id: string; person_id: string }>(Q.accessDevicesAll);
    const known = new Set(devices.map((d) => d.device_id));
    return {
      t: 'welcome',
      epoch: meta.epoch,
      level: c.level,
      state: meta.state,
      lastPos: meta.last_pos,
      ...live.paceFor(this, c.device),
      logs: sql.all<{ log_id: string; device_id: string; last_seq: number; withdrawn_at: number | null; origin: string }>(Q.logsAll)
        .filter((l) => l.withdrawn_at === null)
        .map((l) => ({
          log: l.log_id,
          device: l.device_id,
          lastSeq: l.last_seq,
          retired: !known.has(l.device_id),
          // An imported log may have holes that never fill (spec §7.6); a client must know which.
          ...(l.origin === 'live' ? {} : { imported: true }),
          // This device may write its own imported log as its own and carry it on (`carriesOn`).
          ...(l.origin !== 'live' && l.log_id === c.device && this.carriesOn(c, l.log_id) ? { carryOn: true } : {}),
        })),
      people: devices
        .filter((d) => named.has(d.person_id))
        .map((d) => ({ device: d.device_id, name: named.get(d.person_id)!.name, role: named.get(d.person_id)!.role })),
      devices: sql.all<{ device_id: string; pos: number }>(Q.deviceDocPositions).map((d) => ({ device: d.device_id, pos: d.pos })),
    };
  }

  /**
   * Everything after `have`, in position order: batches and device documents (spec §6.2). Stops
   * after `limit` items or about `maxBytes`; `upTo` is the last position included.
   */
  itemsAfter(have: number, limit: number, maxBytes = SINCE_BYTES): { items: Item[]; upTo: number } {
    const sql = this.env.sql;
    const batches = sql.all<BatchRow>(Q.batchesAfter, have, limit);
    const docs = sql.all<{ device_id: string; doc: string; pos: number }>(Q.deviceDocsAfter, have, limit);
    const segs = new Map<string, Item>();
    const batchItems: Item[] = [];
    for (const b of batches) {
      if (b.segment_id === null) batchItems.push({ pos: b.pos, header: batchHeader(b), body: b.bytes! });
      else if (!segs.has(b.segment_id)) {
        // A sealed range goes as one segment message; a `have` inside it gets the whole segment.
        const s = sql.one<{ id: string; first_pos: number; last_pos: number; size: number }>(Q.segmentGet, b.segment_id)!;
        segs.set(b.segment_id, { pos: b.pos, last: s.last_pos, header: seal.segmentMessage(this.env.id, s), body: null });
      }
    }
    const all: Item[] = [
      ...batchItems,
      ...segs.values(),
      ...docs.map((d) => ({ pos: d.pos, header: { t: 'device', device: d.device_id, doc: JSON.parse(d.doc), pos: d.pos }, body: null })),
    ].sort((x, y) => x.pos - y.pos);
    // Both lists were cut at `limit`; only positions up to the first cut are complete.
    // A last row that is in a segment: the segment goes whole, so the documents beside it must go with it.
    const end = batches.at(-1);
    const upToBatch = end?.segment_id ? segs.get(end.segment_id)!.last! : end?.pos;
    const cut = Math.min(batches.length === limit ? upToBatch! : Infinity, docs.length === limit ? docs.at(-1)!.pos : Infinity);
    const items: Item[] = [];
    let bytes = 0;
    let upTo = have;
    for (const item of all) {
      const size = (item.body?.length ?? 0) + 256;
      if (item.pos > cut || items.length >= limit || (items.length > 0 && bytes + size > maxBytes)) {
        // A segment may reach past this one, which is still to come.
        upTo = Math.min(upTo, item.pos - 1);
        break;
      }
      items.push(item);
      bytes += size;
      upTo = Math.max(upTo, Math.min(item.last ?? item.pos, cut));
    }
    if (items.length === all.length && cut === Infinity) upTo = Math.max(upTo, this.meta()!.last_pos);
    return { items, upTo };
  }

  /** Where a client asking from `have` with `epoch` really starts (spec §7.7). */
  startFrom(have: number, epoch: string | null): number {
    const meta = this.meta()!;
    return (epoch && epoch !== meta.epoch) || have > meta.last_pos ? 0 : have;
  }

  /** `GET …/since` (spec §6.6): the HTTP form of hello and catch-up. */
  since(req: Request, c: Caller): Response {
    const url = new URL(req.url);
    const asked = Number(url.searchParams.get('have') ?? '0');
    if (!Number.isSafeInteger(asked) || asked < 0) fail('bad_request', 'have', { field: 'have' });
    const have = this.startFrom(asked, url.searchParams.get('epoch'));
    const limit = Math.min(500, Math.max(1, Number(url.searchParams.get('limit') ?? '500') || 500));
    const { items, upTo } = this.itemsAfter(have, limit);
    const parts = [encodeFrame(this.welcome(c)), ...items.map((i) => encodeFrame(i.header, i.body ?? undefined)), encodeFrame({ t: 'caughtUp', pos: upTo })];
    return new Response(concat(...parts) as Uint8Array<ArrayBuffer>, { headers: { 'Content-Type': 'application/x-openote-frames' } });
  }

  /** `GET …/wait` (spec §6.6): held until there is a position above `pos`, or the wait ends. */
  async waitFor(req: Request, _c: Caller): Promise<Response> {
    const url = new URL(req.url);
    const pos = Number(url.searchParams.get('pos') ?? '0');
    const seconds = Math.min(25, Math.max(0, Number(url.searchParams.get('wait') ?? '25') || 0));
    if (this.meta()!.last_pos <= pos && seconds > 0) {
      await new Promise<void>((resolve) => {
        const w = {
          pos,
          wake: () => {
            clearTimeout(timer);
            this.waiters.delete(w);
            resolve();
          },
        };
        const timer = setTimeout(w.wake, seconds * 1000);
        this.waiters.add(w);
      });
    }
    return json({ pos: this.meta()!.last_pos });
  }

  private wakeWaiters(): void {
    const last = this.meta()!.last_pos;
    for (const w of [...this.waiters]) if (last > w.pos) w.wake();
  }

  // ------------------------------------------------------------ pushing

  /** `POST …/push` (spec §6.6): one push frame; answers ack or nack. */
  async pushHttp(req: Request, c: Caller): Promise<Response> {
    // The live connection paces pushes (5 in 2 s); plain HTTP gets a wider, steady allowance.
    if (!live.recent(live.httpPushTimes, this, c.device, 5000, 30)) fail('rate_limited', 'too many pushes', { retryAfter: 5 });
    const bytes = await readBytes(req, 4 + FRAME_HEADER_LIMIT + FRAME_BODY_LIMIT);
    const frames = decodeFrames(bytes, 1);
    if (frames.length !== 1 || frames[0]!.header.t !== 'push') fail('bad_request', 'one push frame');
    return json(await this.push(c, frames[0]!.header, frames[0]!.body));
  }

  /**
   * Stores a batch (spec §7.2). Returns `ack` with its position, or `nack`. Stored and committed
   * before it answers; relayed after (step 5).
   */
  async push(c: Caller, header: Record<string, unknown>, body: Uint8Array): Promise<Record<string, unknown>> {
    const ref = typeof header.ref === 'number' ? header.ref : 0;
    const nack = (error: ErrorCode, extra: Record<string, unknown> = {}) => ({ t: 'nack', ref, error, ...extra });
    const errors = validate('live', 'push', header);
    if (errors.length) return nack('bad_request');
    const h = header as unknown as { log: string; firstSeq: number; lastSeq: number; size: number; codec: string; digest: string; refs: string[]; keyId: string | null; nonce: string | null; import?: boolean };
    if (h.size !== body.length) return nack('bad_request');
    if (h.codec === 'jsonl+deflate+xchacha20poly1305') return nack('bad_request'); // reserved (spec §7.1)
    // A plain batch is lines of JSON: refuse anything else, so one bad batch cannot sit in the log and
    // trip every device that catches up.
    if (h.codec === 'jsonl' && h.keyId === null && !plainBatch(body)) return nack('bad_request');
    const meta0 = this.meta()!;
    const importing = h.import === true;
    if (importing && !(meta0.importing && meta0.import_device === c.device)) return nack('forbidden');
    // A non-import log is the device's own (spec §7.2); an import may name any log (§11).
    if (!importing && h.log !== c.device) return nack('forbidden');
    const meta = this.meta()!;
    // Spec §7.2 rule 3: level and state.
    if (RANK[c.level] < RANK.write) return nack('forbidden');
    if (meta.state === 'archived' || meta.state === 'deleted') return nack('forbidden');
    if (meta.state === 'paused' && c.level !== 'manage') return nack('forbidden');
    const digest = await sha256(body);
    if (b64url(digest) !== h.digest) return nack('digest_mismatch');
    // Rule 4: the person's storage limit, on a known answer only. A resend is answered first (rule 2),
    // so a person at their limit can always have work they already sent acknowledged.
    const resent = this.env.sql.one<{ pos: number }>(Q.batchSame, h.log, h.firstSeq, h.lastSeq, digest);
    if (resent) return { t: 'ack', ref, pos: resent.pos };
    const over = await quota.pushRefusal(this, c, body.length);
    if (over) return nack(over.code, over.extra);
    if (h.lastSeq < h.firstSeq) return nack('bad_request');

    const sql = this.env.sql;
    const now = this.env.clock.now();
    let stored = 0;
    const out = sql.tx(() => {
      // Rule 2: a resend is not a conflict.
      const same = sql.one<{ pos: number }>(Q.batchSame, h.log, h.firstSeq, h.lastSeq, digest);
      if (same) return { t: 'ack', ref, pos: same.pos };
      let log = sql.one<{ last_seq: number; person_id: string; origin: string }>(Q.logGet, h.log);
      if (!log) {
        // An imported log's device is its id without a conflict copy's " (n)" (spec §2.1).
        sql.run(Q.logInsert, h.log, importing ? h.log.replace(/ \(\d{1,3}\)$/, '') : c.device, c.person, importing ? 'import' : 'live', now);
        log = { last_seq: 0, person_id: c.person, origin: importing ? 'import' : 'live' };
      }
      // A live push may carry on an imported log only where `carriesOn` allows it: its own device's.
      if (importing !== (log.origin === 'import') && !(!importing && this.carriesOn(c, h.log))) return nack('forbidden');
      // Rule 1: compare-and-append. An import may leave holes, but never goes back (spec §11).
      if (importing ? h.firstSeq <= log.last_seq : h.firstSeq !== log.last_seq + 1) return nack('seq_conflict', { lastSeq: log.last_seq });
      const pos = sql.one<{ last_pos: number }>(Q.metaNextPos)!.last_pos;
      sql.run(Q.batchInsert, pos, h.log, h.firstSeq, h.lastSeq, h.codec, h.keyId, null, body.length, digest, JSON.stringify(h.refs), now, body);
      sql.run(Q.logAdvance, h.lastSeq, body.length, h.log);
      for (const f of h.refs) sql.run(Q.fileRefInsert, f, h.log);
      files.takeBack(this, h.refs);
      stored = pos;
      return { t: 'ack', ref, pos };
    });
    // Stored and committed: now relay it (a resend relays nothing), at once, so that nothing that comes after a
    // wait can keep it from the others or let a later one pass it.
    if (stored) {
      this.wakeWaiters();
      const b = sql.all<BatchRow>(Q.batchesAfter, stored - 1, 1)[0]!;
      live.relay(this, { pos: stored, header: batchHeader(b), body: b.bytes! }, c.device);
      await seal.afterPush(this, stored, body.length);
      await this.usageChanged(c.person, body.length);
    }
    return out;
  }

  /**
   * Whether the caller's device may carry on the imported log `logId` with live pushes from its next
   * seq. A notebook moved here from a cloud folder brings in every device's log as imported (spec
   * §11); without this, the device that wrote one could never write again here.
   *
   * Only when all of these hold, so nothing is guessed: the import is closed; the log is the device's
   * own (its id, not a conflict copy's " (n)"); the person who imported it is this device's person,
   * so one person's devices only; and its batches cover every seq from 1 with no gap between them.
   * The app still checks each op inside them before it writes the log as its own.
   */
  carriesOn(c: Pick<Caller, 'device' | 'person'>, logId: string): boolean {
    if (logId !== c.device) return false;
    const meta = this.meta()!;
    if (meta.importing) return false;
    const log = this.env.sql.one<{ device_id: string; person_id: string; origin: string; last_seq: number; withdrawn_at: number | null; whole: number }>(Q.logGet, logId);
    if (!log || log.origin !== 'import' || log.device_id !== c.device || log.person_id !== c.person || log.withdrawn_at !== null) return false;
    // Live pushes only ever add to the end, so a log found whole stays whole and is not read through again.
    if (log.whole) return true;
    const r = this.env.sql.one<{ n: number; seqs: number; first: number }>(Q.logCoverage, logId)!;
    const whole = log.last_seq > 0 && r.n > 0 && r.first === 1 && r.seqs === log.last_seq;
    if (whole) this.env.sql.run(Q.logWhole, logId);
    return whole;
  }

  /** Limits before an upload (spec §9.3); the spec's own size limits are checked by the caller. */
  checkUpload(c: Caller, size: number): Promise<void> {
    return quota.checkUpload(this, c, size);
  }

  /** Use changed: reported to the Org actor within a minute. */
  usageChanged(person?: string, bytes?: number): Promise<void> {
    return quota.changed(this, person, bytes);
  }

  // ------------------------------------------------------------ live connections (step 5)

  liveMessage(socket: LiveSocket, data: string | Uint8Array): Promise<void> {
    return live.message(this, socket, data);
  }

  liveClose(socket: LiveSocket): void {
    live.closed(this, socket);
  }

  async alarm(): Promise<void> {
    await live.presenceSweep(this);
    await seal.sealDue(this);
    await quota.reportDue(this);
    await files.pruneUploads(this);
    await files.pruneLetGo(this);
  }

  /** `GET …/seg/<id>` (spec §8): a sealed segment, immutable. */
  async segmentFile(id: string): Promise<Response> {
    if (!/^[0-9a-f]{64}$/.test(id) || !this.env.sql.one(Q.segmentGet, id)) fail('not_found');
    let got: Awaited<ReturnType<typeof this.env.blobs.get>> = null;
    try {
      got = await this.env.blobs.get(seal.segmentKey(this.env.id, id));
    } catch (e) {
      this.env.log.event('notebook.segment-unreadable', { notebook: this.env.id, segment: id, error: String(e) });
      fail('busy', 'file store unreachable', { retryAfter: 60 });
    }
    if (!got) {
      this.env.log.event('notebook.segment-missing', { notebook: this.env.id, segment: id });
      fail('busy', 'segment unavailable', { retryAfter: 60 });
    }
    return new Response(got!.body, {
      headers: {
        'Content-Type': 'application/octet-stream',
        'Content-Length': String(got!.size),
        ETag: `"${id}"`,
        'Cache-Control': 'private, max-age=31536000, immutable',
      },
    });
  }

  // ------------------------------------------------------------ device documents

  /** `PUT …/device` (spec §7.5): this device's own document; takes the next position. */
  async deviceHttp(req: Request, c: Caller): Promise<Response> {
    const body = (await readJson(req, DEVICE_DOC_LIMIT + 1024)) as { doc?: unknown };
    return json(this.putDeviceDoc(c, 0, body.doc));
  }

  putDeviceDoc(c: Caller, ref: number, doc: unknown): Record<string, unknown> {
    if (typeof doc !== 'object' || doc === null || Array.isArray(doc)) throw new ApiError('bad_request', 'doc', { field: 'doc' });
    const text = JSON.stringify(doc);
    if (new TextEncoder().encode(text).length > DEVICE_DOC_LIMIT) throw new ApiError('too_large', 'doc', { limit: DEVICE_DOC_LIMIT });
    // Any level may write its own device document: a reader's format gate must count too (ADR-0009 §5).
    const sql = this.env.sql;
    // The same document again changes nothing, so it takes no position and wakes nobody.
    const same = sql.one<{ doc: string; pos: number }>(Q.deviceDocGet, c.device);
    if (same && same.doc === text) return { t: 'ack', ref, pos: same.pos };
    // Any level may write this, so it is paced: a person who can only read must not be able to make
    // every connected device receive a document for ever.
    if (!live.recent(live.deviceDocTimes, this, c.device, 10_000, 6)) throw new ApiError('rate_limited', 'too many device documents', { retryAfter: 10 });
    const pos = sql.tx(() => {
      const p = sql.one<{ last_pos: number }>(Q.metaNextPos)!.last_pos;
      sql.run(Q.deviceDocPut, c.device, text, p, this.env.clock.now());
      return p;
    });
    this.wakeWaiters();
    live.relay(this, { pos, header: { t: 'device', device: c.device, doc, pos }, body: null }, c.device);
    return { t: 'ack', ref, pos };
  }
}

/** A stored batch as it is described to a device; the bytes follow it. */
export function batchHeader(b: BatchRow): Record<string, unknown> {
  return {
    t: 'batch',
    pos: b.pos,
    log: b.log_id,
    device: b.device_id,
    firstSeq: b.first_seq,
    lastSeq: b.last_seq,
    size: b.size,
    codec: b.codec,
    keyId: b.key_id,
    nonce: b.nonce ? b64url(b.nonce) : null,
  };
}

/** True when the bytes are UTF-8 text of one or more lines, each a JSON value. */
function plainBatch(body: Uint8Array): boolean {
  let text: string;
  try {
    text = new TextDecoder('utf-8', { fatal: true, ignoreBOM: false }).decode(body);
  } catch {
    return false;
  }
  const lines = text.split('\n');
  if (lines[lines.length - 1] === '') lines.pop();
  if (lines.length === 0) return false;
  for (const l of lines) {
    try {
      JSON.parse(l);
    } catch {
      return false;
    }
  }
  return true;
}
