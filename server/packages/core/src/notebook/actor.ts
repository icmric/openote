// The Notebook actor: one per server notebook (02 §1, §4; spec 15 §6 to §8; build plan 12 §11).
// It stores and relays batches without reading them (spec §1), and decides every request alone from
// its access copy.
import type { ActorEnv } from '../ports.js';
import { Router, type Route } from '../http/router.js';
import { ApiError, fail, type ErrorCode } from '../http/errors.js';
import { json, readBytes, readJson } from '../http/respond.js';
import { INTERNAL_PREFIX } from '../internal.js';
import { b64url, sha256 } from '../auth/bytes.js';
import { parseSessionKeys, readToken } from '../auth/token.js';
import { decodeFrames, encodeFrame, FRAME_BODY_LIMIT, FRAME_HEADER_LIMIT } from '../util/frames.js';
import { migrate } from '../util/migrate.js';
import { validate } from '@openote/protocol';
import { NOTEBOOK_MIGRATIONS } from './schema.js';
import { Q } from './queries.js';

export type Level = 'read' | 'write' | 'manage';

export interface AccessCopy {
  aclVersion: number;
  kind: string;
  state: 'active' | 'paused' | 'archived' | 'deleted';
  generation: number;
  seeEachOther: boolean;
  people: { id: string; level: Level; name: string; role: 'lead' | 'member' }[];
  devices: { id: string; person: string }[];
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
  generation: number;
  see_each_other: number;
}

/** Who is asking, as the notebook's own copy says (04 §5). */
export interface Caller {
  device: string;
  person: string;
  level: Level;
  role: 'lead' | 'member';
}

interface BatchRow {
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
  { method: 'GET', path: '/api/v1/n/:id/since', auth: 'session', handle: (a, req, _p, c) => a.since(req, c!) },
  { method: 'GET', path: '/api/v1/n/:id/wait', auth: 'session', handle: (a, req, _p, c) => a.waitFor(req, c!) },
  { method: 'POST', path: '/api/v1/n/:id/push', auth: 'session', handle: (a, req, _p, c) => a.pushHttp(req, c!) },
  { method: 'PUT', path: '/api/v1/n/:id/device', auth: 'session', handle: (a, req, _p, c) => a.deviceHttp(req, c!) },
];

const router = new Router<NotebookActor, Caller | null>(routes, (a, req, auth) => a.gate(req, auth));

export class NotebookActor {
  /** Long-polls waiting for a position above theirs (spec §6.6). */
  private readonly waiters = new Set<{ pos: number; wake: () => void }>();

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
    if (auth !== 'session') fail('unauthorised');
    const h = req.headers.get('Authorization');
    const token = h?.startsWith('Bearer ') ? h.slice(7).trim() : null;
    return this.callerFromToken(token);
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
    return { device: t!.d, person: row!.person_id, level: row!.level, role: row!.role };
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
      sql.run(Q.accessClear);
      sql.run(Q.accessDeviceClear);
      for (const p of copy.people) sql.run(Q.accessInsert, p.id, p.level, p.name ?? '', p.role ?? 'member');
      for (const d of copy.devices) sql.run(Q.accessDeviceInsert, d.id, d.person);
      sql.run(Q.metaSetAccess, copy.aclVersion, copy.state, copy.generation ?? 0, copy.seeEachOther ? 1 : 0);
      return true;
    });
    // Step 5: tell live connections of their new level, and close those no longer listed.
    return json({ applied, aclVersion: this.meta()!.acl_version });
  }

  // ------------------------------------------------------------ welcome and catching up

  /** Spec §6.2. `people` follows 04 §4: who this person may see named here. */
  welcome(c: Caller) {
    const meta = this.meta()!;
    const sql = this.env.sql;
    const people = sql.all<{ person_id: string; name: string; role: 'lead' | 'member' }>(Q.accessAll);
    const writers = new Set(sql.all<{ person_id: string }>(Q.logWriters).map((r) => r.person_id));
    const seesAll = c.role === 'lead' || meta.see_each_other === 1 || meta.kind === 'personal';
    const named = new Map(
      people
        .filter((p) => seesAll || p.person_id === c.person || p.role === 'lead' || ((meta.kind === 'shared' || meta.kind === 'group') && writers.has(p.person_id)))
        .map((p) => [p.person_id, p]),
    );
    const devices = sql.all<{ device_id: string; person_id: string }>(Q.accessDevicesAll);
    return {
      t: 'welcome',
      epoch: meta.epoch,
      level: c.level,
      state: meta.state,
      lastPos: meta.last_pos,
      sendEvery: 2000,
      logs: sql.all<{ log_id: string; device_id: string; last_seq: number; withdrawn_at: number | null }>(Q.logsAll)
        .filter((l) => l.withdrawn_at === null)
        .map((l) => ({ log: l.log_id, device: l.device_id, lastSeq: l.last_seq, retired: !devices.some((d) => d.device_id === l.device_id) })),
      people: devices
        .filter((d) => named.has(d.person_id))
        .map((d) => ({ device: d.device_id, name: named.get(d.person_id)!.name, role: named.get(d.person_id)!.role })),
      devices: sql.all<{ device_id: string; pos: number }>(Q.deviceDocPositions).map((d) => ({ device: d.device_id, pos: d.pos })),
    };
  }

  /**
   * Everything after `have`, in position order: batch frames and device documents (spec §6.2). Stops
   * after `limit` items or about 8 MB; `upTo` is the last position included.
   */
  itemsAfter(have: number, limit: number): { frames: Uint8Array[]; upTo: number } {
    const sql = this.env.sql;
    const batches = sql.all<BatchRow>(Q.batchesAfter, have, limit);
    const docs = sql.all<{ device_id: string; doc: string; pos: number }>(Q.deviceDocsAfter, have, limit);
    const items = [
      ...batches.map((b) => ({ pos: b.pos, frame: () => encodeFrame(batchHeader(b), b.bytes!) })),
      ...docs.map((d) => ({ pos: d.pos, frame: () => encodeFrame({ t: 'device', device: d.device_id, doc: JSON.parse(d.doc), pos: d.pos }) })),
    ].sort((x, y) => x.pos - y.pos);
    // Both lists were cut at `limit`; only positions below the first cut are complete.
    const cut = Math.min(batches.length === limit ? batches.at(-1)!.pos : Infinity, docs.length === limit ? docs.at(-1)!.pos : Infinity);
    const frames: Uint8Array[] = [];
    let bytes = 0;
    let upTo = have;
    for (const item of items) {
      if (item.pos > cut || frames.length >= limit) break;
      const f = item.frame();
      if (frames.length > 0 && bytes + f.length > SINCE_BYTES) break;
      frames.push(f);
      bytes += f.length;
      upTo = item.pos;
    }
    if (frames.length < limit && cut === Infinity) upTo = Math.max(upTo, this.meta()!.last_pos);
    return { frames, upTo };
  }

  /** `GET …/since` (spec §6.6): the HTTP form of hello and catch-up. */
  since(req: Request, c: Caller): Response {
    const url = new URL(req.url);
    const meta = this.meta()!;
    let have = Number(url.searchParams.get('have') ?? '0');
    if (!Number.isSafeInteger(have) || have < 0) fail('bad_request', 'have', { field: 'have' });
    const epoch = url.searchParams.get('epoch');
    // Storage went back in time, or this is another storage: start again from 0 (spec §7.7).
    if ((epoch && epoch !== meta.epoch) || have > meta.last_pos) have = 0;
    const limit = Math.min(500, Math.max(1, Number(url.searchParams.get('limit') ?? '500') || 500));
    const { frames, upTo } = this.itemsAfter(have, limit);
    const parts = [encodeFrame(this.welcome(c)), ...frames, encodeFrame({ t: 'caughtUp', pos: upTo })];
    return new Response(concatAll(parts) as Uint8Array<ArrayBuffer>, { headers: { 'Content-Type': 'application/x-openote-frames' } });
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
    if (h.import) return nack('forbidden'); // import is step 4e
    if (h.log !== c.device) return nack('forbidden');
    const meta = this.meta()!;
    // Spec §7.2 rule 3: level and state.
    if (RANK[c.level] < RANK.write) return nack('forbidden');
    if (meta.state === 'archived' || meta.state === 'deleted') return nack('forbidden');
    if (meta.state === 'paused' && c.level !== 'manage') return nack('forbidden');
    const digest = await sha256(body);
    if (b64url(digest) !== h.digest) return nack('digest_mismatch');
    if (h.lastSeq < h.firstSeq) return nack('bad_request');

    const sql = this.env.sql;
    const now = this.env.clock.now();
    const out = sql.tx(() => {
      // Rule 2: a resend is not a conflict.
      const same = sql.one<{ pos: number }>(Q.batchSame, h.log, h.firstSeq, h.lastSeq, digest);
      if (same) return { t: 'ack', ref, pos: same.pos };
      let log = sql.one<{ last_seq: number; person_id: string }>(Q.logGet, h.log);
      if (!log) {
        sql.run(Q.logInsert, h.log, c.device, c.person, 'live', now);
        log = { last_seq: 0, person_id: c.person };
      }
      // Rule 1: compare-and-append.
      if (h.firstSeq !== log.last_seq + 1) return nack('seq_conflict', { lastSeq: log.last_seq });
      const pos = sql.one<{ last_pos: number }>(Q.metaNextPos)!.last_pos;
      sql.run(Q.batchInsert, pos, h.log, h.firstSeq, h.lastSeq, h.codec, h.keyId, null, body.length, digest, JSON.stringify(h.refs), now, body);
      sql.run(Q.logAdvance, h.lastSeq, body.length, h.log);
      for (const f of h.refs) sql.run(Q.fileRefInsert, f, h.log);
      return { t: 'ack', ref, pos };
    });
    if (out.t === 'ack') this.wakeWaiters();
    return out;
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
    const pos = sql.tx(() => {
      const p = sql.one<{ last_pos: number }>(Q.metaNextPos)!.last_pos;
      sql.run(Q.deviceDocPut, c.device, text, p, this.env.clock.now());
      return p;
    });
    this.wakeWaiters();
    return { t: 'ack', ref, pos };
  }
}

export function batchHeader(b: BatchRow) {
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

function concatAll(parts: Uint8Array[]): Uint8Array {
  const out = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
  let at = 0;
  for (const p of parts) {
    out.set(p, at);
    at += p.length;
  }
  return out;
}
