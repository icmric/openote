// Where an off-server copy goes: S3-compatible stores, WebDAV, Google Drive and OneDrive. Nothing here reads a copy back: restoring is the
// admin's, with the pages fetched by hand or with the app.
import { sha256Hex, signV4, uriEncode } from './sigv4.js';
import type { DriveApp, DriveKind } from './apps.js';
import { refresh } from './oauth.js';

export type Fetch = (url: string, init?: RequestInit) => Promise<Response>;

export interface Config {
  kind: 's3' | 'webdav' | DriveKind;
  /** S3: the endpoint (https://s3.us-east-1.amazonaws.com, https://<id>.r2.cloudflarestorage.com). WebDAV: the folder's URL. */
  url: string;
  /** S3 only. */
  bucket: string;
  region: string;
  /** Folder inside the bucket or WebDAV folder, no slashes at the ends. */
  path: string;
  user: string;
  /** Google and Microsoft: the refresh token. */
  secret: string;
}

/** What a target wants kept between steps; it changes it and the caller saves it. */
export interface Memory {
  /** The set whose folder has been made. */
  set?: string;
  token?: string;
  tokenUntil?: number;
  /** A newer refresh token, to be kept instead of the config's. */
  refresh?: string;
  /** Google: ids of the folders. */
  root?: string;
  setId?: string;
}

/**
 * A place that holds sets of files, one folder each. Everything here is safe to do again: a step that was cut
 * off is simply repeated.
 */
export interface Target {
  /** Puts one file in a set, making the set when needed. `again` when an earlier try may have got through. */
  put(set: string, name: string, bytes: Uint8Array, again?: boolean): Promise<void>;
  /** The names of the sets there that match `mine`. Nothing else in the place is looked into. */
  sets(mine: RegExp): Promise<string[]>;
  has(set: string, name: string): Promise<boolean>;
  /** Removes a set, `DONE` first, with about `room` calls at most. False when some is left. */
  drop(set: string, room: number): Promise<boolean>;
}

/**
 * Why a place failed. For S3 and WebDAV it is for the server's own log only (see `FAILED` in run.ts);
 * `signin` and `full` from Google and Microsoft are told to the admin.
 */
export class TargetError extends Error {
  constructor(readonly code: 'address' | 'refused' | 'unreachable' | 'bad_answer' | 'signin' | 'full', message: string, /** ms to wait, when the place said. */ readonly wait = 0) {
    super(message);
  }
}

/** `Retry-After` in ms: seconds or a date; at most a day. */
function waitOf(res: Response, now: number): number {
  const v = res.headers.get('retry-after');
  if (!v) return 0;
  const ms = /^\d+$/.test(v.trim()) ? Number(v) * 1000 : Date.parse(v) - now;
  return Number.isFinite(ms) ? Math.min(Math.max(ms, 0), 86_400_000) : 0;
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

/** A place that takes a call and never answers must not hold the server's timer up. */
const ANSWER_MS = 60_000;

async function run(f: Fetch, url: string, init: RequestInit): Promise<Response> {
  let res: Response;
  try {
    // Never followed: a redirect comes back as its own status, which every caller takes as a failure.
    // Not 'error': Cloudflare Workers reject that before sending anything.
    res = await f(url, { ...init, redirect: 'manual', signal: AbortSignal.timeout(ANSWER_MS) });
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
  async put(set: string, name: string, bytes: Uint8Array): Promise<void> {
    const res = await this.call('PUT', this.base(pathOf(this.c.path, set, name)), bytes);
    if (!res.ok) throw new TargetError('bad_answer', `put ${res.status}`, waitOf(res, this.now()));
  }
  /** One page of a listing: the names under `prefix`, or (`folders`) what comes before the next slash. */
  private async page(prefix: string, folders: boolean, token: string | null): Promise<{ names: string[]; next: string | null }> {
    const q = `?${token ? `continuation-token=${uriEncode(token)}&` : ''}${folders ? 'delimiter=%2F&' : ''}list-type=2&prefix=${uriEncode(prefix)}`;
    const res = await this.call('GET', `${this.c.url.replace(/\/+$/, '')}/${encodePath(this.c.bucket)}${q}`);
    if (!res.ok) throw new TargetError('bad_answer', `list ${res.status}`, waitOf(res, this.now()));
    const xml = await res.text();
    const names = [...xml.matchAll(folders ? /<CommonPrefixes>\s*<Prefix>([^<]*)<\/Prefix>/g : /<Key>([^<]*)<\/Key>/g)].map((m) => unxml(m[1]!));
    const next = /<NextContinuationToken>([^<]*)<\/NextContinuationToken>/.exec(xml);
    return { names, next: next ? unxml(next[1]!) : null };
  }
  async sets(mine: RegExp): Promise<string[]> {
    const root = this.c.path ? `${this.c.path}/` : '';
    const out: string[] = [];
    let token: string | null = null;
    for (let i = 0; i < 10; i++) {
      const p: { names: string[]; next: string | null } = await this.page(`${root}openote-`, true, token);
      out.push(...p.names.map((n) => n.slice(root.length).replace(/\/$/, '')));
      token = p.next;
      if (!token) break;
    }
    return out.filter((n) => mine.test(n));
  }
  async has(set: string, name: string): Promise<boolean> {
    const key = pathOf(this.c.path, set, name);
    return (await this.page(key, false, null)).names.includes(key);
  }
  async drop(set: string, room: number): Promise<boolean> {
    const p = await this.page(`${pathOf(this.c.path, set)}/`, false, null);
    const done = `${pathOf(this.c.path, set)}/DONE`;
    const keys = [done, ...p.names.filter((n) => n !== done)];
    for (const k of keys.slice(0, Math.max(room - 1, 1))) {
      const res = await this.call('DELETE', this.base(k));
      if (!res.ok && res.status !== 404) throw new TargetError('bad_answer', `delete ${res.status}`, waitOf(res, this.now()));
    }
    return keys.length <= Math.max(room - 1, 1) && !p.next;
  }
}

class WebDav implements Target {
  constructor(private readonly c: Config, private readonly f: Fetch, private readonly m: Memory, private readonly now: () => number) {}
  private auth(): Record<string, string> {
    return { Authorization: `Basic ${btoa(String.fromCharCode(...new TextEncoder().encode(`${this.c.user}:${this.c.secret}`)))}` };
  }
  private url(name: string): string {
    return `${this.c.url.replace(/\/+$/, '')}/${encodePath(pathOf(this.c.path, name))}`;
  }
  private async call(method: string, url: string, init: RequestInit = {}): Promise<Response> {
    const res = await run(this.f, url, { method, ...init, headers: { ...this.auth(), ...(init.headers as Record<string, string> | undefined) } });
    if (res.status === 401 || res.status === 403) throw new TargetError('refused', `${res.status}`);
    return res;
  }
  private async makeFolders(set: string): Promise<void> {
    let acc = '';
    for (const d of pathOf(this.c.path, set).split('/').filter(Boolean)) {
      acc = pathOf(acc, d);
      const res = await this.call('MKCOL', `${this.c.url.replace(/\/+$/, '')}/${encodePath(acc)}`);
      // 405 or 409 is "already there" on most servers.
      if (!res.ok && res.status !== 405 && res.status !== 409 && res.status !== 301) throw new TargetError('bad_answer', `folder ${res.status}`, waitOf(res, this.now()));
    }
    this.m.set = set;
  }
  async put(set: string, name: string, bytes: Uint8Array): Promise<void> {
    const send = () => this.call('PUT', this.url(pathOf(set, name)), { body: bytes as Uint8Array<ArrayBuffer>, headers: { 'Content-Type': 'application/octet-stream' } });
    if (this.m.set !== set) await this.makeFolders(set);
    let res = await send();
    // Someone removed the folder meanwhile.
    if (res.status === 404 || res.status === 409) {
      await this.makeFolders(set);
      res = await send();
    }
    if (!res.ok) throw new TargetError('bad_answer', `put ${res.status}`, waitOf(res, this.now()));
  }
  private async inside(dir: string): Promise<string[]> {
    const res = await this.call('PROPFIND', `${this.url(dir).replace(/\/+$/, '')}/`, { headers: { Depth: '1', 'Content-Type': 'application/xml' }, body: '<?xml version="1.0" encoding="utf-8"?><propfind xmlns="DAV:"><prop><resourcetype/></prop></propfind>' });
    if (res.status === 404) return [];
    if (res.status !== 207) throw new TargetError('bad_answer', `list ${res.status}`, waitOf(res, this.now()));
    const root = plain(new URL(this.url(dir)).pathname);
    const out: string[] = [];
    for (const m of (await res.text()).matchAll(/<(?:[A-Za-z0-9_-]+:)?href[^>]*>([^<]*)<\//g)) {
      const p = plain(unxml(m[1]!).trim().replace(/^https?:\/\/[^/]+/i, ''));
      const rel = p.startsWith(`${root}/`) ? p.slice(root.length + 1) : '';
      if (rel && !rel.includes('/')) out.push(rel);
    }
    return out;
  }
  async sets(mine: RegExp): Promise<string[]> {
    return (await this.inside('')).filter((n) => mine.test(n));
  }
  async has(set: string, name: string): Promise<boolean> {
    return (await this.inside(set)).includes(name);
  }
  async drop(set: string): Promise<boolean> {
    for (const url of [this.url(pathOf(set, 'DONE')), `${this.url(set)}/`]) {
      const res = await this.call('DELETE', url);
      // 207 lists what could not be removed.
      if ((!res.ok && res.status !== 404) || res.status === 207) throw new TargetError('bad_answer', `delete ${res.status}`, waitOf(res, this.now()));
    }
    return true;
  }
}

/** A path with its escapes undone and no slash at the end; one that is badly escaped is left as it is. */
function plain(p: string): string {
  try {
    p = decodeURIComponent(p);
  } catch {
    /* as it is */
  }
  return p.replace(/\/+$/, '');
}

/** What Google and Microsoft have in common: a token that is renewed, and answers that say why. */
abstract class Drive {
  constructor(protected readonly c: Config, protected readonly f: Fetch, protected readonly m: Memory, protected readonly now: () => number, private readonly app: DriveApp) {}
  private async token(fresh = false): Promise<string> {
    if (fresh || !this.m.token || (this.m.tokenUntil ?? 0) < this.now() + 120_000) {
      const t = await refresh(this.f, this.c.kind as DriveKind, this.app, this.m.refresh ?? this.c.secret);
      this.m.token = t.access;
      this.m.tokenUntil = this.now() + t.expiresIn * 1000;
      if (t.refresh) this.m.refresh = t.refresh;
    }
    return this.m.token!;
  }
  protected async call(method: string, url: string, init: { headers?: Record<string, string>; body?: Uint8Array | string } = {}): Promise<Response> {
    const go = async (fresh: boolean) =>
      run(this.f, url, { method, headers: { ...init.headers, Authorization: `Bearer ${await this.token(fresh)}` }, ...(init.body === undefined ? {} : { body: init.body as Uint8Array<ArrayBuffer> | string }) });
    let res = await go(false);
    if (res.status === 401) res = await go(true);
    if (res.ok || res.status === 404) return res;
    const why = await res.text().catch(() => '');
    const wait = waitOf(res, this.now());
    if (res.status === 401) throw new TargetError('signin', '401');
    if (res.status === 507 || /storageQuotaExceeded|quotaLimitReached|insufficientStorage/i.test(why)) throw new TargetError('full', `${res.status}`);
    if (res.status === 429 || res.status >= 500 || /rateLimitExceeded/i.test(why)) throw new TargetError('unreachable', `${method} ${res.status}`, wait);
    throw new TargetError(res.status === 403 ? 'refused' : 'bad_answer', `${method} ${res.status}`);
  }
}

const G = 'https://www.googleapis.com/drive/v3/files';
const FOLDER = 'application/vnd.google-apps.folder';
/** The folder people see in their Drive. Found again by the mark on it, so it can be renamed or moved. */
const ROOT_NAME = 'Openote backups';

class GoogleDrive extends Drive implements Target {
  private async find(q: string): Promise<{ id: string; name: string }[]> {
    const out: { id: string; name: string }[] = [];
    let token = '';
    for (let i = 0; i < 10; i++) {
      const res = await this.call('GET', `${G}?${new URLSearchParams({ q: `${q} and trashed = false`, fields: 'nextPageToken,files(id,name)', pageSize: '200', spaces: 'drive', ...(token ? { pageToken: token } : {}) })}`);
      if (!res.ok) throw new TargetError('bad_answer', `find ${res.status}`);
      const b = (await res.json()) as { files?: { id: string; name: string }[]; nextPageToken?: string };
      out.push(...(b.files ?? []));
      token = b.nextPageToken ?? '';
      if (!token) break;
    }
    return out;
  }
  private async folder(meta: Record<string, unknown>): Promise<string> {
    const res = await this.call('POST', `${G}?fields=id`, { headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ ...meta, mimeType: FOLDER }) });
    if (!res.ok) throw new TargetError('bad_answer', `folder ${res.status}`);
    return ((await res.json()) as { id: string }).id;
  }
  private async root(make: boolean): Promise<string | null> {
    if (this.m.root) return this.m.root;
    const there = await this.find(`appProperties has { key='openote' and value='backups' } and mimeType = '${FOLDER}'`);
    const id = there[0]?.id ?? (make ? await this.folder({ name: ROOT_NAME, appProperties: { openote: 'backups' } }) : null);
    if (id) this.m.root = id;
    return id;
  }
  private async setIds(set: string): Promise<string[]> {
    const root = await this.root(false);
    return root ? (await this.find(`'${root}' in parents and name = '${set}' and mimeType = '${FOLDER}'`)).map((f) => f.id) : [];
  }
  async put(set: string, name: string, bytes: Uint8Array, again = false): Promise<void> {
    if (this.m.set !== set || !this.m.setId) {
      // Looked for afresh once a copy: the person may have put the folder in the bin since the last one.
      delete this.m.root;
      const root = (await this.root(true))!;
      this.m.setId = (await this.setIds(set))[0] ?? (await this.folder({ name: set, parents: [root] }));
      this.m.set = set;
    }
    // Drive takes two files of one name, so a second try writes over the first.
    const old = again ? (await this.find(`'${this.m.setId}' in parents and name = '${name}'`))[0]?.id : undefined;
    const edge = 'openote-part';
    const meta = JSON.stringify(old ? {} : { name, parents: [this.m.setId] });
    const enc = new TextEncoder();
    const head = enc.encode(`--${edge}\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n${meta}\r\n--${edge}\r\nContent-Type: application/octet-stream\r\n\r\n`);
    const tail = enc.encode(`\r\n--${edge}--\r\n`);
    const body = new Uint8Array(head.length + bytes.length + tail.length);
    body.set(head);
    body.set(bytes, head.length);
    body.set(tail, head.length + bytes.length);
    const res = await this.call(old ? 'PATCH' : 'POST', `https://www.googleapis.com/upload/drive/v3/files${old ? `/${old}` : ''}?uploadType=multipart&fields=id`, { headers: { 'Content-Type': `multipart/related; boundary=${edge}` }, body });
    if (!res.ok) throw new TargetError('bad_answer', `put ${res.status}`);
  }
  async sets(mine: RegExp): Promise<string[]> {
    const root = await this.root(false);
    if (!root) return [];
    return [...new Set((await this.find(`'${root}' in parents and mimeType = '${FOLDER}'`)).map((f) => f.name).filter((n) => mine.test(n)))];
  }
  async has(set: string, name: string): Promise<boolean> {
    for (const id of await this.setIds(set)) if ((await this.find(`'${id}' in parents and name = '${name}'`)).length) return true;
    return false;
  }
  async drop(set: string): Promise<boolean> {
    // A folder goes with everything in it.
    for (const id of await this.setIds(set)) await this.call('DELETE', `${G}/${id}`);
    return true;
  }
}

/** Openote's own folder in the person's OneDrive (Apps/Openote); the permission reaches nothing else. */
const MS = 'https://graph.microsoft.com/v1.0/me/drive/special/approot';

class OneDrive extends Drive implements Target {
  async put(set: string, name: string, bytes: Uint8Array): Promise<void> {
    // Makes the folder, and writes over a file of the same name.
    const res = await this.call('PUT', `${MS}:/${set}/${name}:/content`, { headers: { 'Content-Type': 'application/octet-stream' }, body: bytes });
    if (!res.ok) throw new TargetError('bad_answer', `put ${res.status}`);
  }
  async sets(mine: RegExp): Promise<string[]> {
    const out: string[] = [];
    let url: string | undefined = `${MS}/children?$select=name&$top=200`;
    for (let i = 0; i < 10 && url?.startsWith('https://graph.microsoft.com/'); i++) {
      const res: Response = await this.call('GET', url);
      if (!res.ok) return [];
      const b = (await res.json()) as { value?: { name: string }[]; '@odata.nextLink'?: string };
      out.push(...(b.value ?? []).map((f) => f.name));
      url = b['@odata.nextLink'];
    }
    return out.filter((n) => mine.test(n));
  }
  async has(set: string, name: string): Promise<boolean> {
    return (await this.call('GET', `${MS}:/${set}/${name}?$select=id`)).ok;
  }
  async drop(set: string): Promise<boolean> {
    await this.call('DELETE', `${MS}:/${set}/DONE`);
    await this.call('DELETE', `${MS}:/${set}`);
    return true;
  }
}

const unxml = (s: string) => s.replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&apos;/g, "'").replace(/&amp;/g, '&');

/** The place copies go, of whichever kind was set up. */
export function makeTarget(c: Config, f: Fetch, now: () => number, m: Memory, app: DriveApp | null): Target {
  if (c.kind === 's3') return new S3(c, f, now);
  if (c.kind === 'webdav') return new WebDav(c, f, m, now);
  if (!app) throw new TargetError('signin', 'no registration for this kind');
  return c.kind === 'google' ? new GoogleDrive(c, f, m, now, app) : new OneDrive(c, f, m, now, app);
}
