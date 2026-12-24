// A copy of the server kept somewhere else (docs/server/05 §8c): S3-compatible and WebDAV places, the
// address rules, that credentials and the key never come back out, that a run is spread over alarms, only
// finished copies of its own are pruned, and that the pages put back together restore a server.
import { describe, expect, it } from 'vitest';
import { TestServer, TEST_SECRETS } from '@openote/testkit';
import { showRecoveryCode } from '../src/index.js';
import { signV4 } from '../src/offsite/sigv4.js';
import { addressProblem } from '../src/offsite/target.js';
import { j } from './fixtures.js';

const DAY = 86_400_000;

/** A place that keeps what it is given, like S3 (path style, SigV4 header required) or WebDAV (basic auth). */
class Place {
  readonly files = new Map<string, Uint8Array>();
  readonly dirs = new Set<string>(['']);
  calls: string[] = [];
  down = false;
  /** Set to answer every call this way instead. */
  always: (() => Promise<Response>) | null = null;
  constructor(readonly kind: 's3' | 'webdav', readonly user = 'AKIA', readonly secret = 'shh') {}
  fetch = async (url: string, init: RequestInit = {}): Promise<Response> => {
    if (this.down) throw new Error('down');
    if (this.always) return this.always();
    const u = new URL(url);
    const method = init.method ?? 'GET';
    const h = new Headers(init.headers);
    this.calls.push(`${method} ${u.pathname}${u.search}`);
    if (this.kind === 's3') {
      if (!/^AWS4-HMAC-SHA256 Credential=AKIA\//.test(h.get('authorization') ?? '')) return new Response('no', { status: 403 });
      if (h.get('authorization')!.includes(this.secret)) throw new Error('the secret key is never sent');
    } else if (h.get('authorization') !== `Basic ${btoa(`${this.user}:${this.secret}`)}`) return new Response('no', { status: 401 });
    const path = decodeURIComponent(u.pathname).replace(/^\/+/, '');
    if (method === 'PUT') {
      this.files.set(path, new Uint8Array(await new Response(init.body as BodyInit).arrayBuffer()));
      return new Response(null, { status: 201 });
    }
    if (method === 'DELETE') {
      for (const k of [...this.files.keys()]) if (k === path || k.startsWith(`${path}/`)) this.files.delete(k);
      return new Response(null, { status: 204 });
    }
    if (method === 'MKCOL') {
      this.dirs.add(path);
      return new Response(null, { status: this.dirs.has(path) ? 201 : 405 });
    }
    if (method === 'GET' && u.searchParams.get('list-type') === '2') {
      const prefix = u.searchParams.get('prefix') ?? '';
      const bucket = path;
      const keys = [...this.files.keys()].filter((k) => k.startsWith(`${bucket}/`)).map((k) => k.slice(bucket.length + 1)).filter((k) => k.startsWith(prefix));
      return new Response(`<ListBucketResult>${keys.map((k) => `<Contents><Key>${k}</Key></Contents>`).join('')}</ListBucketResult>`, { status: 200 });
    }
    if (method === 'PROPFIND') {
      const dir = path.replace(/\/$/, '');
      const kids = new Set<string>();
      for (const k of this.files.keys()) if (k.startsWith(`${dir}/`)) kids.add(k.slice(dir.length + 1).split('/')[0]! + (k.slice(dir.length + 1).includes('/') ? '/' : ''));
      const hrefs = [`/${dir}/`, ...[...kids].map((k) => `/${dir}/${k}`)];
      return new Response(`<d:multistatus xmlns:d="DAV:">${hrefs.map((x) => `<d:response><d:href>${x}</d:href></d:response>`).join('')}</d:multistatus>`, { status: 207 });
    }
    return new Response('?', { status: 400 });
  };
}

async function server(place: Place) {
  const s = new TestServer();
  s.offsiteFetch = place.fetch;
  const { admin, recoveryCode } = await s.setUp('Eric', 'Eric notebooks', 'personal');
  const nb = crypto.randomUUID();
  await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' });
  await admin.push(nb, new TextEncoder().encode('{"op":"x"}\n'), { firstSeq: 1 });
  return { s, admin, recoveryCode, nb };
}
const s3 = { kind: 's3', url: 'https://s3.example.com', bucket: 'backups', region: 'us-east-1', path: 'openote', user: 'AKIA', secret: 'shh', confirm: 'Eric notebooks' };
const dav = { kind: 'webdav', url: 'https://dav.example.com/remote.php/dav/files/eric', path: 'openote', user: 'AKIA', secret: 'shh', confirm: 'Eric notebooks' };

async function runAll(s: TestServer, admin: Awaited<ReturnType<typeof server>>['admin']) {
  for (let i = 0; i < 60; i++) {
    s.clock.advance(3000);
    await s.runAlarms();
    await admin.signIn();
    const st = (await j(await admin.req('GET', '/api/v1/org/offsite'))).body;
    if (!st.running) return st;
  }
  throw new Error('never finished');
}

describe('signing', () => {
  it('matches the published AWS example (get-vanilla)', async () => {
    const h = await signV4({
      method: 'GET', url: 'https://example.amazonaws.com/', headers: {}, payloadHash: 'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      accessKey: 'AKIDEXAMPLE', secretKey: 'wJalrXUtnFEMI/K7MDENG+bPxRfiCYEXAMPLEKEY', region: 'us-east-1', service: 'service', amzDate: '20150830T123600Z',
    });
    expect(h.Authorization).toBe('AWS4-HMAC-SHA256 Credential=AKIDEXAMPLE/20150830/us-east-1/service/aws4_request, SignedHeaders=host;x-amz-date, Signature=5fa00fa31553b73ebf1942676e86291e8372ff2a2260956d9b8aae1d763fbf31');
  });
});

describe('where a copy may go', () => {
  it('is https only, and never a private address', () => {
    expect(addressProblem('https://s3.example.com', false)).toBeNull();
    for (const bad of ['http://s3.example.com', 'https://localhost', 'https://127.0.0.1', 'https://169.254.169.254', 'https://10.1.2.3', 'https://192.168.0.5', 'https://172.20.0.1', 'https://[::1]', 'https://thing.internal', 'ftp://x.example.com', 'https://user:pw@x.example.com', 'nonsense']) {
      expect(addressProblem(bad, false), bad).not.toBeNull();
    }
    expect(addressProblem('http://minio.lan:9000', true)).toBeNull();
  });
});

describe.each([['s3', s3], ['webdav', dav]] as const)('a copy on %s', (kind, cfg) => {
  it('is tried before it is kept, runs in steps, never sends the key or secret back, and the pages restore a server', async () => {
    const place = new Place(kind);
    const { s, admin, nb } = await server(place);
    // A wrong secret is refused and nothing is kept.
    const wrong = await j(await admin.req('PUT', '/api/v1/org/offsite', { ...cfg, user: 'WRONG' }));
    expect(wrong.status).toBe(400);
    // A refused sign-in, a wrong answer and no answer all look the same, so this cannot map a network.
    for (const answer of [() => Promise.resolve(new Response('', { status: 500 })), () => Promise.resolve(new Response('', { status: 302 })), () => Promise.reject(new Error('ECONNREFUSED'))]) {
      place.always = answer;
      s.clock.advance(1);
      expect(await j(await admin.req('PUT', '/api/v1/org/offsite', cfg))).toEqual(wrong);
    }
    place.always = null;
    s.clock.advance(1);
    expect((await j(await admin.req('GET', '/api/v1/org/offsite'))).body.configured).toBe(false);
    // The name is typed.
    expect((await j(await admin.req('PUT', '/api/v1/org/offsite', { ...cfg, confirm: 'x' }))).body.error).toBe('confirm_required');

    const made = await j(await admin.req('PUT', '/api/v1/org/offsite', cfg));
    expect(made.status).toBe(201);
    const key = made.body.key as string;
    expect(typeof key).toBe('string');
    const got = JSON.stringify((await j(await admin.req('GET', '/api/v1/org/offsite'))).body);
    for (const secret of [key, 'shh', 'AKIA']) expect(got).not.toContain(secret);
    expect(place.files.size).toBe(0); // the probe file was removed

    const done = await runAll(s, admin);
    expect(done.last).toMatchObject({ ok: true });
    const names = [...place.files.keys()].sort();
    expect(names.some((n) => n.endsWith('/DONE'))).toBe(true);
    const pages = names.filter((n) => n.endsWith('.jsonl'));
    expect(pages.length).toBeGreaterThan(1);
    // Nothing a person could read in what was put there.
    for (const p of pages) expect(new TextDecoder().decode(place.files.get(p)!)).not.toContain('Eric notebooks');

    // Put back together, the pages are an archive an empty server takes.
    const lines = pages.map((p) => JSON.parse(new TextDecoder().decode(place.files.get(p)!)) as unknown);
    const fresh = new TestServer();
    for (let i = 0; i < lines.length; i++) {
      const r = await fresh.fetch('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, key: showRecoveryCode(key), line: lines[i] }) });
      expect(r.status, `page ${i + 1}`).toBe(200);
    }
    expect((await j(await fresh.fetch('/.well-known/openote'))).body.state).toBe('active');
    void nb;
  });

  it('keeps only the newest copies, touches nothing else there, and does not run again within a day', async () => {
    const place = new Place(kind);
    const { s, admin } = await server(place);
    place.files.set(kind === 's3' ? 'backups/openote/photos/keep-me.jpg' : 'remote.php/dav/files/eric/openote/photos/keep-me.jpg', new Uint8Array([1]));
    place.files.set(kind === 's3' ? 'backups/openote/readme.txt' : 'remote.php/dav/files/eric/openote/readme.txt', new Uint8Array([2]));
    expect((await admin.req('PUT', '/api/v1/org/offsite', { ...cfg, keep: 2 })).status).toBe(201);
    await runAll(s, admin);
    const before = place.calls.length;
    s.clock.advance(3 * 3_600_000);
    await s.runAlarms();
    expect(place.calls.length).toBe(before); // not due yet
    for (let i = 0; i < 3; i++) {
      s.clock.advance(DAY);
      await admin.signIn();
      await admin.req('POST', '/api/v1/org/offsite/now');
      await runAll(s, admin);
    }
    const sets = new Set([...place.files.keys()].map((k) => /openote-archive-\d{8}-\d{6}/.exec(k)?.[0]).filter(Boolean));
    expect(sets.size).toBe(2);
    expect([...place.files.keys()].some((k) => k.endsWith('keep-me.jpg'))).toBe(true);
    expect([...place.files.keys()].some((k) => k.endsWith('readme.txt'))).toBe(true);
  });

  it('says why a failed copy failed, and tries again later', async () => {
    const place = new Place(kind);
    const { s, admin } = await server(place);
    expect((await admin.req('PUT', '/api/v1/org/offsite', cfg)).status).toBe(201);
    place.down = true;
    const st = await runAll(s, admin);
    expect(st.last).toMatchObject({ ok: false, error: 'unreachable' });
    place.down = false;
    await runAll(s, admin);
    s.clock.advance(3 * 3_600_000);
    await s.runAlarms();
    await admin.signIn();
    expect((await j(await admin.req('GET', '/api/v1/org/offsite'))).body.last).toMatchObject({ ok: true });
  });
});

describe('who may', () => {
  it('only an admin, and not on a host with the address rules broken', async () => {
    const place = new Place('s3');
    const { s, admin, nb } = await server(place);
    const code = await j(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' }));
    const kim = await s.device();
    await kim.join(code.body.code ?? code.body.short, 'Kim');
    await kim.signIn();
    expect((await kim.req('PUT', '/api/v1/org/offsite', s3)).status).toBe(403);
    expect((await kim.req('GET', '/api/v1/org/offsite')).status).toBe(403);
    expect((await j(await admin.req('PUT', '/api/v1/org/offsite', { ...s3, url: 'https://169.254.169.254' }))).body.field).toBe('url');
  });
});
