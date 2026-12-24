// Where an off-server copy goes: S3-compatible stores and WebDAV. A target puts a small object under a
// name, lists names under a prefix and removes them. Nothing here reads a copy back: restoring is the
// admin's, with the pages fetched by hand or with the app.
import { sha256Hex, signV4, uriEncode } from './sigv4.js';

export type Fetch = (url: string, init?: RequestInit) => Promise<Response>;

export interface Config {
  kind: 's3' | 'webdav';
  /** S3: the endpoint (https://s3.us-east-1.amazonaws.com, https://<id>.r2.cloudflarestorage.com). WebDAV: the folder's URL. */
  url: string;
  /** S3 only. */
  bucket: string;
  region: string;
  /** Folder inside the bucket or WebDAV folder, no slashes at the ends. */
  path: string;
  user: string;
  secret: string;
}

export interface Target {
  put(name: string, bytes: Uint8Array): Promise<void>;
  /** The names (not folders) below `prefix`, recursively. */
  list(prefix: string): Promise<string[]>;
  remove(names: string[]): Promise<void>;
}

/** `code` is for the server's own log only: see `FAILED` in run.ts. */
export class TargetError extends Error {
  constructor(readonly code: 'address' | 'refused' | 'unreachable' | 'bad_answer', message: string) {
    super(message);
  }
}

/** A private or loopback address is never a place to send a copy (a rogue admin must not aim the server at its own network). */
export function addressProblem(raw: string, allowHttp: boolean): string | null {
  let u: URL;
  try {
    u = new URL(raw);
  } catch {
    return 'not an address';
  }
  if (u.protocol !== 'https:' && !(allowHttp && u.protocol === 'http:')) return 'https only';
  if (u.username || u.password) return 'no sign-in in the address';
  const h = u.hostname.toLowerCase().replace(/^\[|\]$/g, '');
  if (allowHttp) return null;
  if (h === 'localhost' || h.endsWith('.localhost') || h.endsWith('.internal') || h.endsWith('.local')) return 'private address';
  if (/^\d+\.\d+\.\d+\.\d+$/.test(h)) {
    const [a, b] = h.split('.').map(Number) as [number, number];
    if (a === 10 || a === 127 || a === 0 || (a === 169 && b === 254) || (a === 172 && b >= 16 && b <= 31) || (a === 192 && b === 168) || a >= 224) return 'private address';
  }
  if (h.includes(':') && (h === '::1' || h.startsWith('fc') || h.startsWith('fd') || h.startsWith('fe80') || h === '::')) return 'private address';
  return null;
}

const amzNow = (ms: number) => new Date(ms).toISOString().replace(/[-:]/g, '').replace(/\.\d{3}/, '');
const pathOf = (...parts: string[]) => parts.filter(Boolean).join('/').replace(/\/+/g, '/');
const encodePath = (p: string) => p.split('/').map(uriEncode).join('/');

async function run(f: Fetch, url: string, init: RequestInit): Promise<Response> {
  let res: Response;
  try {
    // Never followed: a redirect comes back as its own status, which every caller takes as a failure.
    // Not 'error': Cloudflare Workers reject that before sending anything.
    res = await f(url, { ...init, redirect: 'manual' });
  } catch (e) {
    throw new TargetError('unreachable', String(e));
  }
  return res;
}

class S3 implements Target {
  constructor(private readonly c: Config, private readonly f: Fetch, private readonly now: () => number) {}
  private base(key: string, query = ''): string {
    const root = this.c.url.replace(/\/+$/, '');
    return `${root}/${encodePath(pathOf(this.c.bucket, key))}${query}`;
  }
  private async call(method: string, url: string, body?: Uint8Array): Promise<Response> {
    const payload = await sha256Hex(body ?? new Uint8Array(0));
    const headers = await signV4({ method, url, headers: { 'x-amz-content-sha256': payload }, payloadHash: payload, accessKey: this.c.user, secretKey: this.c.secret, region: this.c.region || 'us-east-1', service: 's3', amzDate: amzNow(this.now()) });
    delete headers.host;
    const res = await run(this.f, url, { method, headers, ...(body ? { body: body as Uint8Array<ArrayBuffer> } : {}) });
    if (res.status === 401 || res.status === 403) throw new TargetError('refused', `${res.status}`);
    return res;
  }
  async put(name: string, bytes: Uint8Array): Promise<void> {
    const res = await this.call('PUT', this.base(pathOf(this.c.path, name)), bytes);
    if (!res.ok) throw new TargetError('bad_answer', `put ${res.status}`);
  }
  async list(prefix: string): Promise<string[]> {
    const out: string[] = [];
    let token: string | null = null;
    const root = pathOf(this.c.path, prefix);
    for (let i = 0; i < 100; i++) {
      const q = `?list-type=2&prefix=${uriEncode(root)}${token ? `&continuation-token=${uriEncode(token)}` : ''}`;
      const res = await this.call('GET', `${this.c.url.replace(/\/+$/, '')}/${encodePath(this.c.bucket)}${q}`);
      if (!res.ok) throw new TargetError('bad_answer', `list ${res.status}`);
      const xml = await res.text();
      for (const m of xml.matchAll(/<Key>([^<]*)<\/Key>/g)) out.push(unxml(m[1]!).slice(this.c.path ? this.c.path.length + 1 : 0));
      const next = /<NextContinuationToken>([^<]*)<\/NextContinuationToken>/.exec(xml);
      if (!next) break;
      token = unxml(next[1]!);
    }
    return out;
  }
  async remove(names: string[]): Promise<void> {
    for (const n of names) {
      const res = await this.call('DELETE', this.base(pathOf(this.c.path, n)));
      if (!res.ok && res.status !== 404) throw new TargetError('bad_answer', `delete ${res.status}`);
    }
  }
}

class WebDav implements Target {
  constructor(private readonly c: Config, private readonly f: Fetch) {}
  private auth(): Record<string, string> {
    return { Authorization: `Basic ${btoa(`${this.c.user}:${this.c.secret}`)}` };
  }
  private url(name: string): string {
    return `${this.c.url.replace(/\/+$/, '')}/${encodePath(pathOf(this.c.path, name))}`;
  }
  private async call(method: string, url: string, init: RequestInit = {}): Promise<Response> {
    const res = await run(this.f, url, { method, ...init, headers: { ...this.auth(), ...(init.headers as Record<string, string> | undefined) } });
    if (res.status === 401 || res.status === 403) throw new TargetError('refused', `${res.status}`);
    return res;
  }
  private async folders(name: string): Promise<void> {
    const parts = pathOf(this.c.path, name).split('/').filter(Boolean);
    const dirs = parts.slice(0, -1);
    let acc = '';
    for (const d of dirs) {
      acc = pathOf(acc, d);
      const res = await this.call('MKCOL', `${this.c.url.replace(/\/+$/, '')}/${encodePath(acc)}`);
      // 405 or 409 is "already there" on most servers.
      if (!res.ok && res.status !== 405 && res.status !== 409 && res.status !== 301) throw new TargetError('bad_answer', `folder ${res.status}`);
    }
  }
  async put(name: string, bytes: Uint8Array): Promise<void> {
    await this.folders(name);
    const res = await this.call('PUT', this.url(name), { body: bytes as Uint8Array<ArrayBuffer>, headers: { 'Content-Type': 'application/octet-stream' } });
    if (!res.ok) throw new TargetError('bad_answer', `put ${res.status}`);
  }
  async list(prefix: string): Promise<string[]> {
    const out: string[] = [];
    const walk = async (dir: string, depth: number): Promise<void> => {
      const res = await this.call('PROPFIND', this.url(dir), { headers: { Depth: '1' } });
      if (res.status === 404) return;
      if (res.status !== 207 && !res.ok) throw new TargetError('bad_answer', `list ${res.status}`);
      const xml = await res.text();
      const root = new URL(this.url(dir)).pathname.replace(/\/+$/, '');
      for (const m of xml.matchAll(/<[A-Za-z0-9]*:?href>([^<]*)<\/[A-Za-z0-9]*:?href>/g)) {
        const p = decodeURIComponent(unxml(m[1]!)).replace(/^https?:\/\/[^/]+/, '');
        const trimmed = p.replace(/\/+$/, '');
        if (trimmed === decodeURIComponent(root)) continue;
        const rel = trimmed.slice(decodeURIComponent(root).length + 1);
        if (!rel || rel.includes('/')) continue;
        const name = pathOf(dir, rel);
        if (p.endsWith('/')) {
          if (depth < 3) await walk(name, depth + 1);
        } else out.push(name);
      }
    };
    await walk(prefix.replace(/\/+$/, ''), 0);
    return out;
  }
  async remove(names: string[]): Promise<void> {
    for (const n of names) {
      const res = await this.call('DELETE', this.url(n));
      if (!res.ok && res.status !== 404) throw new TargetError('bad_answer', `delete ${res.status}`);
    }
  }
}

const unxml = (s: string) => s.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, '&');

export function makeTarget(c: Config, f: Fetch, now: () => number): Target {
  return c.kind === 's3' ? new S3(c, f, now) : new WebDav(c, f);
}
