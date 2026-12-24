// Stand-ins for the places a copy of the server can go: an S3-compatible store (path style), a WebDAV folder,
// Google Drive and OneDrive, each answering as its documentation says, with ways to go wrong.

const xml = (s: string) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;');
const json = (body: unknown, status = 200, headers: Record<string, string> = {}) => new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json', ...headers } });
interface Item {
  id: string;
  name: string;
  parent: string;
  folder: boolean;
  bytes: Uint8Array;
  mark: boolean;
  binned: boolean;
}

export class Place {
  /** Path to contents (S3, WebDAV, OneDrive). */
  readonly files = new Map<string, Uint8Array>();
  readonly dirs = new Set<string>();
  /** Google Drive's items, by id. */
  readonly items = new Map<string, Item>();
  calls: string[] = [];
  down = false;
  /** Set to answer every call this way instead. */
  always: (() => Promise<Response>) | null = null;
  /** For one call: `fail` refuses it, `lose` does it and loses the answer. */
  before: ((method: string, path: string) => 'fail' | 'lose' | null) | null = null;
  approved = false;
  declined = false;
  unticked = false;
  revoked = false;
  full = false;
  private n = 0;
  private refresh = 'refresh-0';

  constructor(readonly kind: 's3' | 'webdav' | 'google' | 'microsoft', readonly user = 'AKIA', readonly secret = 'shh') {}

  /** Every file as a path. */
  names(): string[] {
    if (this.kind !== 'google') return [...this.files.keys()].sort();
    const path = (i: Item): string => {
      const up = this.items.get(i.parent);
      return `${up ? `${path(up)}/` : ''}${i.name}`;
    };
    return [...this.items.values()].filter((i) => !i.folder && !this.binned(i)).map(path).sort();
  }
  read(path: string): Uint8Array | undefined {
    if (this.kind !== 'google') return this.files.get(path);
    const name = path.split('/').pop();
    const set = path.split('/').at(-2);
    return [...this.items.values()].find((i) => i.name === name && this.items.get(i.parent)?.name === set && !this.binned(i))?.bytes;
  }
  binAll(): void {
    for (const i of this.items.values()) if (!i.parent) i.binned = true;
  }
  private binned(i: Item): boolean {
    const up = this.items.get(i.parent);
    return i.binned || (!!i.parent && (!up || this.binned(up)));
  }

  fetch = async (url: string, init: RequestInit = {}): Promise<Response> => {
    const u = new URL(url);
    const method = init.method ?? 'GET';
    const path = decodeURIComponent(u.pathname).replace(/^\/+/, '');
    this.calls.push(`${method} ${u.pathname}${u.search}`);
    if (this.down) throw new Error('down');
    if (this.always) return this.always();
    if (init.redirect !== 'manual') throw new Error('redirects must be manual');
    const h = new Headers(init.headers);
    const body = init.body == null ? new Uint8Array() : new Uint8Array(await new Response(init.body as BodyInit).arrayBuffer());
    const what = this.before?.(method, path) ?? null;
    if (what === 'fail') return new Response('', { status: 503 });
    const res = await this[this.kind](u, method, path, h, body);
    if (what === 'lose') throw new Error('connection reset');
    return res;
  };

  private s3 = async (u: URL, method: string, path: string, h: Headers, body: Uint8Array): Promise<Response> => {
    if (!/^AWS4-HMAC-SHA256 Credential=AKIA\//.test(h.get('authorization') ?? '')) return new Response('no', { status: 403 });
    if (h.get('authorization')!.includes(this.secret)) throw new Error('the secret key is never sent');
    if (method === 'PUT') return this.files.set(path, body), new Response(null, { status: 200 });
    if (method === 'DELETE') return this.files.delete(path), new Response(null, { status: 204 });
    if (method === 'GET' && u.searchParams.get('list-type') === '2') {
      const prefix = u.searchParams.get('prefix') ?? '';
      const cut = u.searchParams.get('delimiter');
      let keys = [...this.files.keys()].sort().filter((k) => k.startsWith(`${path}/`)).map((k) => k.slice(path.length + 1)).filter((k) => k.startsWith(prefix));
      const folder = (k: string) => (cut && k.indexOf(cut, prefix.length) >= 0 ? k.slice(0, k.indexOf(cut, prefix.length) + 1) : null);
      const all = [...new Set(keys.map((k) => folder(k) ?? k))];
      // Small pages, so the next-page part is used.
      const from = Number(u.searchParams.get('continuation-token') ?? 0);
      keys = all.slice(from, from + 20);
      return new Response(
        `<?xml version="1.0"?><ListBucketResult><Prefix>${xml(prefix)}</Prefix>${keys.map((k) => (cut && k.endsWith(cut) ? `<CommonPrefixes><Prefix>${xml(k)}</Prefix></CommonPrefixes>` : `<Contents><Key>${xml(k)}</Key></Contents>`)).join('')}${from + 20 < all.length ? `<NextContinuationToken>${from + 20}</NextContinuationToken>` : ''}</ListBucketResult>`,
      );
    }
    return new Response('?', { status: 400 });
  };

  private webdav = async (_u: URL, method: string, path: string, h: Headers, body: Uint8Array): Promise<Response> => {
    if (h.get('authorization') !== `Basic ${btoa(`${this.user}:${this.secret}`)}`) return new Response('no', { status: 401 });
    const BASE = 'remote.php/dav/files/eric';
    const p = path.replace(/\/$/, '');
    const up = p.split('/').slice(0, -1).join('/');
    const isDir = (d: string) => d === BASE || this.dirs.has(d) || [...this.files.keys()].some((k) => k.startsWith(`${d}/`));
    switch (method) {
      case 'PUT':
        if (!isDir(up)) return new Response('', { status: 409 });
        return this.files.set(p, body), new Response(null, { status: 201 });
      case 'MKCOL':
        if (isDir(p)) return new Response('', { status: 405 });
        if (!isDir(up)) return new Response('', { status: 409 });
        return this.dirs.add(p), new Response(null, { status: 201 });
      case 'DELETE': {
        const had = this.files.has(p) || isDir(p);
        for (const k of [...this.files.keys()]) if (k === p || k.startsWith(`${p}/`)) this.files.delete(k);
        for (const d of [...this.dirs]) if (d === p || d.startsWith(`${p}/`)) this.dirs.delete(d);
        return new Response(null, { status: had ? 204 : 404 });
      }
      case 'PROPFIND': {
        if (h.get('depth') !== '1') return new Response('', { status: 403 });
        if (!isDir(p)) return new Response('', { status: 404 });
        const kids = new Set([...this.files.keys(), ...[...this.dirs].map((d) => `${d}/`)].filter((k) => k.startsWith(`${p}/`) && k !== `${p}/`).map((k) => k.slice(p.length + 1)).map((k) => (k.includes('/') ? `${k.split('/')[0]}/` : k)));
        const hrefs = [`/${p}/`, ...[...kids].map((k) => `/${p}/${k}`)];
        return new Response(`<d:multistatus xmlns:d="DAV:">${hrefs.map((x) => `<d:response><d:href>${xml(encodeURI(x))}</d:href></d:response>`).join('')}</d:multistatus>`, { status: 207 });
      }
    }
    return new Response('?', { status: 400 });
  };

  /** The device sign-in and the token page, much the same at both. */
  private auth(path: string, body: Uint8Array): Response | null {
    const f = new URLSearchParams(new TextDecoder().decode(body));
    const google = this.kind === 'google';
    if (/device\/?code$/.test(path)) {
      const page = google ? { verification_url: 'https://www.google.com/device' } : { verification_uri: 'https://www.microsoft.com/link' };
      return json({ device_code: 'dev', user_code: 'WXYZ-1234', expires_in: 900, interval: 5, ...page });
    }
    if (!path.endsWith('token')) return null;
    if (google && f.get('client_secret') !== 'gsecret') return json({ error: 'invalid_client' }, 401);
    const scope = google ? (this.unticked ? 'openid' : 'https://www.googleapis.com/auth/drive.file') : 'Files.ReadWrite.AppFolder';
    if (f.get('grant_type') === 'refresh_token') {
      // Microsoft takes only the newest one here, which is stricter than it is.
      if (this.revoked || f.get('refresh_token') !== this.refresh) return json({ error: 'invalid_grant' }, 400);
    } else {
      if (this.declined) return google ? json({ error: 'access_denied' }, 403) : json({ error: 'authorization_declined' }, 400);
      if (!this.approved) return google ? json({ error: 'authorization_pending' }, 428) : json({ error: 'authorization_pending' }, 400);
    }
    const first = f.get('grant_type') !== 'refresh_token';
    if (first || !google) this.refresh = `refresh-${++this.n}`;
    return json({ access_token: `access-${this.n}`, expires_in: 3600, scope, ...(first || !google ? { refresh_token: this.refresh } : {}) });
  }

  private google = async (u: URL, method: string, path: string, h: Headers, body: Uint8Array): Promise<Response> => {
    const a = this.auth(path, body);
    if (a) return a;
    if (this.revoked || !h.get('authorization')?.startsWith('Bearer access-')) return json({ error: { code: 401 } }, 401);
    const make = (m: { name?: string; parents?: string[]; mimeType?: string; appProperties?: unknown }, bytes: Uint8Array) => {
      const id = `id${++this.n}`;
      if (m.parents?.[0] && !this.items.has(m.parents[0])) return json({ error: { code: 404 } }, 404);
      this.items.set(id, { id, name: m.name!, parent: m.parents?.[0] ?? '', folder: m.mimeType === 'application/vnd.google-apps.folder', bytes, mark: !!m.appProperties, binned: false });
      return json({ id });
    };
    if (path.startsWith('upload/drive/v3/files')) {
      if (this.full) return json({ error: { code: 403, errors: [{ reason: 'storageQuotaExceeded' }] } }, 403);
      const edge = /boundary=(.+)$/.exec(h.get('content-type') ?? '')![1]!;
      const text = Buffer.from(body).toString('latin1');
      const parts = text.split(`--${edge}`);
      const inner = (p: string) => p.slice(p.indexOf('\r\n\r\n') + 4, -2);
      const meta = JSON.parse(Buffer.from(inner(parts[1]!), 'latin1').toString('utf8')) as { name?: string; parents?: string[] };
      const bytes = new Uint8Array(Buffer.from(inner(parts[2]!), 'latin1'));
      const id = path.split('/')[4];
      if (method === 'PATCH') return (this.items.get(id!)!.bytes = bytes), json({ id });
      return make(meta, bytes);
    }
    if (method === 'POST') return make(JSON.parse(new TextDecoder().decode(body)), new Uint8Array());
    if (method === 'DELETE') {
      const id = path.split('/').pop()!;
      if (!this.items.delete(id)) return json({ error: { code: 404 } }, 404);
      const gone = (i: Item): boolean => !!i.parent && (!this.items.has(i.parent) || gone(this.items.get(i.parent)!));
      for (const i of [...this.items.values()]) if (gone(i)) this.items.delete(i.id);
      return new Response(null, { status: 204 });
    }
    const q = u.searchParams.get('q')!;
    const got = [...this.items.values()].filter((i) => {
      const parent = /'([^']+)' in parents/.exec(q)?.[1];
      const name = /name = '([^']+)'/.exec(q)?.[1];
      return (!parent || i.parent === parent) && (!name || i.name === name) && (!q.includes('appProperties') || i.mark) && (!q.includes('mimeType') || i.folder) && (!q.includes('trashed = false') || !this.binned(i));
    });
    return json({ files: got.map((i) => ({ id: i.id, name: i.name })) });
  };

  private microsoft = async (u: URL, method: string, path: string, h: Headers, body: Uint8Array): Promise<Response> => {
    const a = this.auth(path, body);
    if (a) return a;
    if (this.revoked || !h.get('authorization')?.startsWith('Bearer access-')) return json({ error: { code: 'InvalidAuthenticationToken' } }, 401);
    const root = 'v1.0/me/drive/special/approot';
    if (path === `${root}/children`) {
      const all = [...new Set([...this.files.keys()].map((k) => k.split('/')[0]!))].sort();
      const from = Number(u.searchParams.get('skip') ?? 0);
      return json({ value: all.slice(from, from + 1).map((name) => ({ name })), ...(from + 1 < all.length ? { '@odata.nextLink': `https://graph.microsoft.com/${root}/children?skip=${from + 1}` } : {}) });
    }
    const file = new RegExp(`^${root}:/([^:]+)(:/content)?$`).exec(path);
    if (!file) return json({ error: {} }, 400);
    if (method === 'PUT') {
      if (this.full) return json({ error: { code: 'quotaLimitReached' } }, 507);
      return this.files.set(file[1]!, body), json({ id: 'x' }, 201);
    }
    const hit = [...this.files.keys()].filter((k) => k === file[1] || k.startsWith(`${file[1]}/`));
    if (!hit.length) return json({ error: { code: 'itemNotFound' } }, 404);
    if (method === 'DELETE') return hit.forEach((k) => this.files.delete(k)), new Response(null, { status: 204 });
    return json({ id: 'x' });
  };
}
