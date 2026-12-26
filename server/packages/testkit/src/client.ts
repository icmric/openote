// A test client: an app's device with its own Ed25519 key, speaking spec 15 over a fetch function.
// Used by the tests on every host (and the basis of `openote-try`, build plan 12 §7).
import { decodeFrames, encodeFrame, type Frame } from '@openote/core';
import { LiveClient, type WsLike } from './live.js';

export type Fetch = (path: string, init?: RequestInit) => Promise<Response>;

// No Node APIs here: this client also runs inside Cloudflare's runtime in the host tests.
const b64url = (b: Uint8Array) => {
  let s = '';
  for (const x of b) s += String.fromCharCode(x);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
};
const hex = (b: ArrayBuffer) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');

export interface SavedKeys {
  id: string;
  publicKey: string;
  privateKey: string;
}

const fromB64url = (s: string): Uint8Array<ArrayBuffer> => {
  const bin = atob(s.replace(/-/g, '+').replace(/_/g, '/'));
  const out = new Uint8Array(bin.length);
  for (let i = 0; i < bin.length; i++) out[i] = bin.charCodeAt(i);
  return out;
};

/** A device: it signs, joins, pushes and pulls as the app does. */
export class TestDevice {
  token: string | null = null;
  person: { id: string; name: string; role: string } | null = null;
  private constructor(
    readonly fetchFn: Fetch,
    readonly origin: string,
    readonly id: string,
    private readonly keys: CryptoKeyPair,
    readonly publicKey: string,
    readonly now: () => number,
    private readonly socketOf: (res: Response) => WsLike | null,
  ) {}

  static async make(fetchFn: Fetch, origin: string, opts: { id?: string; now?: () => number; socketOf?: (res: Response) => WsLike | null } = {}): Promise<TestDevice> {
    const keys = (await crypto.subtle.generateKey({ name: 'Ed25519' }, true, ['sign', 'verify'])) as CryptoKeyPair;
    const raw = new Uint8Array((await crypto.subtle.exportKey('raw', keys.publicKey)) as ArrayBuffer);
    return new TestDevice(fetchFn, origin, opts.id ?? crypto.randomUUID(), keys, b64url(raw), opts.now ?? Date.now, opts.socketOf ?? cloudflareSocket);
  }

  /** A device from keys saved earlier with `saveKeys` (the try tool keeps them in a file). */
  static async fromKeys(fetchFn: Fetch, origin: string, saved: SavedKeys, opts: { now?: () => number; socketOf?: (res: Response) => WsLike | null } = {}): Promise<TestDevice> {
    const privateKey = await crypto.subtle.importKey('pkcs8', fromB64url(saved.privateKey), { name: 'Ed25519' }, true, ['sign']);
    const publicKey = await crypto.subtle.importKey('raw', fromB64url(saved.publicKey), { name: 'Ed25519' }, true, ['verify']);
    return new TestDevice(fetchFn, origin, saved.id, { privateKey, publicKey }, saved.publicKey, opts.now ?? Date.now, opts.socketOf ?? cloudflareSocket);
  }

  async saveKeys(): Promise<SavedKeys> {
    const pkcs8 = new Uint8Array((await crypto.subtle.exportKey('pkcs8', this.keys.privateKey)) as ArrayBuffer);
    return { id: this.id, publicKey: this.publicKey, privateKey: b64url(pkcs8) };
  }

  async sign(text: string): Promise<string> {
    return b64url(new Uint8Array(await crypto.subtle.sign({ name: 'Ed25519' }, this.keys.privateKey, new TextEncoder().encode(text) as Uint8Array<ArrayBuffer>)));
  }

  /** A request, signed (spec §3.2) and with the session token when there is one. */
  async req(method: string, path: string, body?: unknown, opts: { sign?: boolean; session?: boolean; time?: number; headers?: Record<string, string> } = {}): Promise<Response> {
    const bytes = body === undefined ? new Uint8Array(0) : new TextEncoder().encode(JSON.stringify(body));
    const headers: Record<string, string> = { 'Openote-Protocol': '1', 'Openote-App': '1.1.0 linux', ...(opts.headers ?? {}) };
    if (body !== undefined) headers['Content-Type'] = 'application/json';
    if (opts.sign !== false) {
      const t = opts.time ?? this.now();
      const text = `openote-req-v1\n${this.origin}\n${method}\n${path}\n${t}\n${hex(await crypto.subtle.digest('SHA-256', bytes))}`;
      headers['Openote-Signature'] = `t=${t},d=${this.id},s=${await this.sign(text)}`;
    }
    if (opts.session !== false && this.token) headers['Authorization'] = `Bearer ${this.token}`;
    return this.fetchFn(path, { method, headers, ...(body === undefined ? {} : { body: bytes }) });
  }

  /** Asks to join with a code; returns the answer. */
  async join(code: string, name: string, extra: Record<string, unknown> = {}, time?: number): Promise<Response> {
    return this.req('POST', '/api/v1/join', { code, device: this.id, publicKey: this.publicKey, boxKey: null, name, platform: 'linux', appVersion: '1.1.0', ...extra }, time === undefined ? {} : { time });
  }

  /** Signs in (challenge, then session) and keeps the token. */
  async signIn(): Promise<Response> {
    const c = await this.fetchFn('/api/v1/session/challenge', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ device: this.id }) });
    const { nonce } = (await c.json()) as { nonce: string };
    const signature = await this.sign(`openote-session-v1\n${this.origin}\n${nonce}`);
    const res = await this.fetchFn('/api/v1/session', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ device: this.id, nonce, signature }) });
    if (res.ok) {
      const body = (await res.clone().json()) as { token: string; person: TestDevice['person'] };
      this.token = body.token;
      this.person = body.person;
    }
    return res;
  }

  /** Pushes one batch over HTTP (spec §6.6, §7.2); `seq` is where this device's log stands. */
  async push(notebook: string, body: Uint8Array, opts: { firstSeq: number; lastSeq?: number; ref?: number; codec?: string; refs?: string[]; log?: string; digest?: string; import?: boolean }): Promise<Response> {
    const digest = opts.digest ?? b64url(new Uint8Array(await crypto.subtle.digest('SHA-256', body as Uint8Array<ArrayBuffer>)));
    const header = {
      t: 'push', ref: opts.ref ?? 1, log: opts.log ?? this.id, firstSeq: opts.firstSeq, lastSeq: opts.lastSeq ?? opts.firstSeq,
      size: body.length, codec: opts.codec ?? 'jsonl', digest, refs: opts.refs ?? [], keyId: null, nonce: null, import: opts.import ?? false,
    };
    const frame = encodeFrame(header, body);
    const headers: Record<string, string> = { 'Openote-Protocol': '1', 'Content-Type': 'application/x-openote-frames' };
    if (this.token) headers['Authorization'] = `Bearer ${this.token}`;
    return this.fetchFn(`/api/v1/n/${notebook}/push`, { method: 'POST', headers, body: frame as Uint8Array<ArrayBuffer> });
  }

  /** `GET …/since`, decoded into frames (spec §6.6). */
  async since(notebook: string, have = 0, extra = ''): Promise<{ status: number; frames: Frame[]; error?: string }> {
    const headers: Record<string, string> = { 'Openote-Protocol': '1' };
    if (this.token) headers['Authorization'] = `Bearer ${this.token}`;
    const res = await this.fetchFn(`/api/v1/n/${notebook}/since?have=${have}${extra}`, { headers });
    if (!res.ok) return { status: res.status, frames: [], error: ((await res.json()) as { error: string }).error };
    return { status: res.status, frames: decodeFrames(new Uint8Array(await res.arrayBuffer())) };
  }

  /** Opens a live connection (spec §6.2). `hello` is not sent; call `hello` on the result. */
  async live(notebook: string, opts: { token?: string | null; origin?: string } = {}): Promise<LiveClient> {
    const token = opts.token === undefined ? this.token : opts.token;
    const headers: Record<string, string> = { Upgrade: 'websocket', 'Sec-WebSocket-Protocol': `openote.v1${token ? `, bearer.${token}` : ''}` };
    if (opts.origin) headers.Origin = opts.origin;
    const res = await this.fetchFn(`/api/v1/n/${notebook}/live`, { headers });
    const ws = this.socketOf(res);
    if (!ws) throw new Error(`no socket: ${res.status} ${await res.text()}`);
    return new LiveClient(ws);
  }

  /**
   * Everything in a notebook, as a client would apply it: `since` page by page, segments fetched and
   * checked against their digest (spec §8). Batches in position order, each once.
   */
  async readAll(notebook: string): Promise<{ welcome: Record<string, unknown>; batches: (Record<string, unknown> & { pos: number; body: Uint8Array })[] }> {
    const batches: (Record<string, unknown> & { pos: number; body: Uint8Array })[] = [];
    let have = 0;
    let welcome: Record<string, unknown> = {};
    for (;;) {
      const r = await this.since(notebook, have);
      if (r.error) throw new Error(r.error);
      welcome = r.frames[0]!.header;
      let upTo = have;
      for (const f of r.frames.slice(1)) {
        const h = f.header as Record<string, unknown> & { t: string; pos?: number };
        if (h.t === 'batch' && h.pos! > have) batches.push({ ...h, pos: h.pos!, body: f.body });
        else if (h.t === 'segment') {
          const res = await this.nb('GET', String(h.url));
          if (!res.ok) throw new Error(`segment ${res.status}`);
          const bytes = new Uint8Array(await res.arrayBuffer());
          const digest = b64url(new Uint8Array(await crypto.subtle.digest('SHA-256', bytes)));
          if (digest !== h.digest || bytes.length !== h.bytes) throw new Error('segment digest');
          if (String.fromCharCode(...bytes.subarray(0, 4)) !== 'OSEG') throw new Error('segment magic');
          for (const sf of decodeFrames(bytes.subarray(8))) {
            const sh = sf.header as unknown as Record<string, unknown> & { pos: number };
            if (sh.pos > have) batches.push({ ...sh, body: sf.body });
          }
        } else if (h.t === 'caughtUp') upTo = h.pos!;
      }
      if (upTo <= have || upTo >= Number(welcome.lastPos)) break;
      have = upTo;
    }
    return { welcome, batches };
  }

  /** `PUT …/files/<id>` (spec §9.1). `blob` sends the hash header with the id. */
  async putFile(notebook: string, id: string, bytes: Uint8Array, opts: { mime?: string; blob?: boolean; length?: number } = {}): Promise<Response> {
    const headers: Record<string, string> = { 'Openote-Protocol': '1', 'Content-Type': opts.mime ?? 'image/png', 'Content-Length': String(opts.length ?? bytes.length) };
    if (opts.blob !== false) headers['Openote-Sha256'] = id;
    if (this.token) headers['Authorization'] = `Bearer ${this.token}`;
    return this.fetchFn(`/api/v1/n/${notebook}/files/${id}`, { method: 'PUT', headers, body: bytes as Uint8Array<ArrayBuffer> });
  }

  /** One part of a resumable upload. */
  async putPart(notebook: string, id: string, upload: string, n: number, bytes: Uint8Array): Promise<Response> {
    const headers: Record<string, string> = { 'Openote-Protocol': '1', 'Content-Length': String(bytes.length) };
    if (this.token) headers['Authorization'] = `Bearer ${this.token}`;
    return this.fetchFn(`/api/v1/n/${notebook}/files/${id}/upload/${upload}/${n}`, { method: 'PUT', headers, body: bytes as Uint8Array<ArrayBuffer> });
  }

  /** `GET …/files/<id>`, with an optional `Range`. */
  async getFile(notebook: string, id: string, range?: string): Promise<Response> {
    const headers: Record<string, string> = { 'Openote-Protocol': '1' };
    if (range) headers.Range = range;
    if (this.token) headers['Authorization'] = `Bearer ${this.token}`;
    return this.fetchFn(`/api/v1/n/${notebook}/files/${id}`, { headers });
  }

  /** A notebook request with the session token only (notebook routes are not signed). */
  async nb(method: string, path: string, body?: unknown): Promise<Response> {
    return this.req(method, path, body, { sign: false });
  }
}

/** Cloudflare's runtime: the client end comes on the answer, and must be accepted. */
function cloudflareSocket(res: Response): WsLike | null {
  const ws = (res as Response & { webSocket?: (WsLike & { accept(): void }) | null }).webSocket;
  if (!ws) return null;
  ws.accept();
  // Binary messages as ArrayBuffer, not Blob, so they can be read in order.
  (ws as unknown as { binaryType: string }).binaryType = 'arraybuffer';
  return ws;
}
