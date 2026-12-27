// A copy of the server kept somewhere else (docs/server/05 §8c): S3-compatible and WebDAV places, the
// address rules, that credentials and the key never come back out, that a run is spread over alarms, only
// finished copies of its own are pruned, and that the pages put back together restore a server.
import { describe, expect, it } from 'vitest';
import { TestServer, TEST_SECRETS } from '@openote/testkit';
import { showRecoveryCode } from '../src/index.js';
import { signV4 } from '../src/offsite/sigv4.js';
import { addressProblem } from '../src/offsite/target.js';
import { Place } from './places.js';
import { j } from './fixtures.js';

const DAY = 86_400_000;

async function server(place: Place, more: Partial<TestServer> = {}) {
  const s = new TestServer();
  Object.assign(s, more);
  s.offsiteFetch = place.fetch;
  const { admin, recoveryCode } = await s.setUp('Eric', 'Eric notebooks', 'personal');
  const nb = crypto.randomUUID();
  await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' });
  await admin.push(nb, new TextEncoder().encode('{"op":"x"}\n'), { firstSeq: 1 });
  return { s, admin, recoveryCode, nb };
}
const s3 = { kind: 's3', url: 'https://s3.example.com', bucket: 'backups', region: 'us-east-1', path: 'openote', user: 'AKIA', secret: 'shh', confirm: 'Eric notebooks' };
const dav = { kind: 'webdav', url: 'https://dav.example.com/remote.php/dav/files/eric', path: 'openote', user: 'AKIA', secret: 'shh', confirm: 'Eric notebooks' };

/** Runs a copy to its end, tidying and all; `step` of the clock is long enough for a try after a failure. */
async function runAll(s: TestServer, admin: Awaited<ReturnType<typeof server>>['admin'], step = 3000) {
  for (let i = 0; i < 400; i++) {
    s.clock.advance(step);
    await s.runAlarms();
    await admin.signIn();
    const st = (await j(await admin.req('GET', '/api/v1/org/offsite'))).body;
    if (!st.running && !s.sqlOf('org', 'org').one<{ tidy: number }>('SELECT tidy FROM copy_place')?.tidy) return st;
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
    const sets = new Set([...place.files.keys()].map((k) => /openote-archive-\d{8}-\d{6}-[0-9a-f]{6}/.exec(k)?.[0]).filter(Boolean));
    expect(sets.size).toBe(2);
    expect([...place.files.keys()].some((k) => k.endsWith('keep-me.jpg'))).toBe(true);
    expect([...place.files.keys()].some((k) => k.endsWith('readme.txt'))).toBe(true);
  });

  it('says why a failed copy failed, and tries again later', async () => {
    const place = new Place(kind);
    const { s, admin } = await server(place);
    expect((await admin.req('PUT', '/api/v1/org/offsite', cfg)).status).toBe(201);
    place.down = true;
    s.clock.advance(3000);
    await s.runAlarms();
    await admin.signIn();
    expect((await j(await admin.req('GET', '/api/v1/org/offsite'))).body).toMatchObject({ running: true, waiting: true });
    const st = await runAll(s, admin, 10 * 60_000);
    expect(st.last).toMatchObject({ ok: false, error: 'unreachable' });
    place.down = false;
    s.clock.advance(3 * 3_600_000);
    expect((await runAll(s, admin)).last).toMatchObject({ ok: true });
  });
});

describe.each([['s3', s3], ['webdav', dav]] as const)('trouble on the way, on %s', (kind, cfg) => {
  const sets = (place: Place) => [...new Set([...place.files.keys()].map((k) => /openote-archive-[^/]+/.exec(k)?.[0]).filter((x): x is string => !!x))].sort();

  it('a break in the middle picks up where it was, and the copy is whole', async () => {
    const place = new Place(kind);
    const { s, admin, nb } = await server(place, { outgoing: { calls: 40, pages: 2 } });
    for (let i = 2; i < 6; i++) await admin.push(nb, new TextEncoder().encode(`${JSON.stringify({ i, pad: 'x'.repeat(400_000) })}\n`), { firstSeq: i });
    await admin.req('PUT', '/api/v1/org/offsite', cfg);
    // Every third file is refused once, and once the answer is lost though the file got there.
    let n = 0;
    place.before = (method) => {
      if (method !== 'PUT') return null;
      n++;
      return n % 3 === 0 ? 'fail' : n % 5 === 0 ? 'lose' : null;
    };
    const st = await runAll(s, admin, 20 * 60_000);
    expect(st.last.ok).toBe(true);
    const files = place.names().filter((k) => k.endsWith('.jsonl'));
    expect(files).toHaveLength(st.last.pages);
    expect(sets(place)).toHaveLength(1);
    const fresh = new TestServer();
    const key = s.sqlOf('org', 'org').one<{ archive_key: string }>('SELECT archive_key FROM copy_place')!.archive_key;
    for (const p of files) {
      const r = await fresh.fetch('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, key, line: JSON.parse(new TextDecoder().decode(place.read(p)!)) }) });
      expect(r.status).toBe(200);
    }
    expect(fresh.sqlOf('notebook', nb).one<{ n: number }>('SELECT COUNT(*) AS n FROM batch')!.n).toBe(5);
  });

  it('stays inside what the host may call out, however many old copies there are', async () => {
    const place = new Place(kind);
    const { s, admin, nb } = await server(place, { outgoing: { calls: 40, pages: 4 } });
    for (let i = 2; i < 30; i++) await admin.push(nb, new TextEncoder().encode(`${JSON.stringify({ i, pad: 'x'.repeat(300_000) })}\n`), { firstSeq: i });
    await admin.req('PUT', '/api/v1/org/offsite', { ...cfg, keep: 1 });
    let most = 0;
    const alarm = s.runAlarms.bind(s);
    s.runAlarms = async () => {
      const before = place.calls.length;
      await alarm();
      most = Math.max(most, place.calls.length - before);
    };
    for (let i = 0; i < 3; i++) {
      expect((await runAll(s, admin)).last.ok).toBe(true);
      s.clock.advance(DAY);
    }
    await runAll(s, admin);
    expect(most).toBeLessThanOrEqual(40);
    expect(sets(place)).toHaveLength(1);
  }, 60_000);

  it('trouble tidying never spoils a good copy, and nothing finished goes before its replacement is there', async () => {
    const place = new Place(kind);
    const { s, admin } = await server(place);
    await admin.req('PUT', '/api/v1/org/offsite', { ...cfg, keep: 1 });
    await runAll(s, admin);
    const [first] = sets(place);
    s.clock.advance(DAY);
    place.before = (method) => (method === 'DELETE' ? 'fail' : null);
    expect((await runAll(s, admin, 70 * 60_000)).last.ok).toBe(true);
    expect(sets(place)).toHaveLength(2);
    // A copy that never gets finished takes nothing away.
    s.clock.advance(DAY);
    place.before = (method, path) => (method === 'PUT' && path.endsWith('/DONE') ? 'fail' : null);
    expect((await runAll(s, admin, 70 * 60_000)).last.ok).toBe(false);
    const left = sets(place).filter((x) => [...place.files.keys()].some((k) => k.endsWith(`${x}/DONE`)));
    expect(left).toHaveLength(1);
    expect(left[0]).not.toBe(first);
    expect(sets(place)).toHaveLength(1); // the half-made one is gone too
  });

  it('two servers can share one place', async () => {
    const place = new Place(kind);
    const one = await server(place);
    const two = await server(place);
    await one.admin.req('PUT', '/api/v1/org/offsite', { ...cfg, keep: 1 });
    await two.admin.req('PUT', '/api/v1/org/offsite', { ...cfg, keep: 1 });
    for (let i = 0; i < 2; i++) {
      await runAll(one.s, one.admin);
      await runAll(two.s, two.admin);
      one.s.clock.advance(DAY);
      two.s.clock.advance(DAY);
    }
    expect(sets(place)).toHaveLength(2);
  });

  it('a change of place while a copy is running leaves the new one alone', async () => {
    const place = new Place(kind);
    const { s, admin } = await server(place, { outgoing: { calls: 40, pages: 1 } });
    await admin.req('PUT', '/api/v1/org/offsite', cfg);
    s.clock.advance(3000);
    await s.runAlarms();
    s.clock.advance(1000);
    await admin.signIn();
    expect((await admin.req('PUT', '/api/v1/org/offsite', { ...cfg, path: 'elsewhere' })).status).toBe(201);
    expect((await runAll(s, admin)).last.ok).toBe(true);
    const files = place.names().filter((k) => k.includes('elsewhere/') && k.endsWith('.jsonl')).map((k) => k.slice(-12));
    expect(files[0]).toBe('000001.jsonl');
  });
});

describe('Google Drive and OneDrive', () => {
  const apps = { google: { id: 'gid', secret: 'gsecret' }, microsoft: { id: 'mid' } };
  const start = async (kind: 'google' | 'microsoft', keep = 7) => {
    const place = new Place(kind);
    const x = await server(place, { driveApps: apps, outgoing: { calls: 40, pages: 4 } });
    const begun = await j(await x.admin.req('POST', '/api/v1/org/offsite/sign-in', { kind, keep, key: 'ABCD-EFGH-JKMN-PQRS-TUVW-XYZ2', confirm: 'Eric notebooks' }));
    expect(begun, JSON.stringify(begun)).toMatchObject({ status: 201, body: { state: 'waiting', code: 'WXYZ-1234' } });
    const look = async () => {
      x.s.clock.advance(6000);
      return (await j(await x.admin.req('GET', '/api/v1/org/offsite/sign-in'))).body;
    };
    return { ...x, place, look };
  };

  it('are offered only where the server is registered', async () => {
    const place = new Place('google');
    const { admin } = await server(place);
    expect((await j(await admin.req('GET', '/api/v1/org/offsite'))).body.kinds).toEqual(['s3', 'webdav']);
    expect((await admin.req('POST', '/api/v1/org/offsite/sign-in', { kind: 'google', confirm: 'Eric notebooks' })).status).toBe(400);
  });

  it.each(['google', 'microsoft'] as const)('%s: sign in by code, copy daily, keep the newest, and restore from it', async (kind) => {
    const { s, admin, place, look } = await start(kind, 2);
    expect((await look()).state).toBe('waiting');
    place.approved = true;
    expect(await look()).toEqual({ state: 'done' });
    expect(place.names()).toEqual([]); // the test file is gone
    for (let i = 0; i < 4; i++) {
      const st = await runAll(s, admin);
      expect(st).toMatchObject({ kind, last: { ok: true } });
      expect(JSON.stringify(st)).not.toMatch(/refresh|access-|ABCD/);
      s.clock.advance(DAY);
    }
    const names = place.names();
    const sets = [...new Set(names.map((n) => n.split('/').at(-2)))];
    expect(sets).toHaveLength(2);
    const files = names.filter((n) => n.includes(sets[1]!) && n.endsWith('.jsonl'));
    const fresh = new TestServer();
    for (const p of files) {
      const r = await fresh.fetch('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, key: 'ABCD-EFGH-JKMN-PQRS-TUVW-XYZ2', line: JSON.parse(new TextDecoder().decode(place.read(p)!)) }) });
      expect(r.status).toBe(200);
    }
    expect((await j(await fresh.fetch('/.well-known/openote'))).body.state).toBe('active');
  });

  it.each(['google', 'microsoft'] as const)('%s: a lost answer leaves one of each file', async (kind) => {
    const { s, admin, place, look } = await start(kind);
    place.approved = true;
    await look();
    let n = 0;
    place.before = (method, path) => ((method === 'PUT' || path.startsWith('upload/')) && ++n % 2 === 0 ? 'lose' : null);
    const st = await runAll(s, admin, 20 * 60_000);
    expect(st.last.ok).toBe(true);
    const names = place.names();
    expect(new Set(names).size).toBe(names.length);
    expect(names).toHaveLength(st.last.pages + 1);
  });

  it.each(['google', 'microsoft'] as const)('%s: taken back, full, declined and expired are each told', async (kind) => {
    const { s, admin, place, look } = await start(kind);
    place.approved = true;
    await look();
    place.full = true;
    expect((await runAll(s, admin, 20 * 60_000)).last).toMatchObject({ ok: false, error: 'full' });
    place.full = false;
    place.revoked = true;
    s.clock.advance(DAY);
    expect((await runAll(s, admin)).last).toMatchObject({ ok: false, error: 'signin' });
    place.revoked = false;
    place.approved = false;
    s.clock.advance(1);
    const again = { kind, confirm: 'Eric notebooks' };
    await admin.signIn();
    expect((await admin.req('POST', '/api/v1/org/offsite/sign-in', again)).status).toBe(201);
    place.declined = true;
    expect((await look()).state).toBe('declined');
    place.declined = false;
    s.clock.advance(1);
    expect((await admin.req('POST', '/api/v1/org/offsite/sign-in', again)).status).toBe(201);
    s.clock.advance(3_600_000);
    await admin.signIn();
    expect((await look()).state).toBe('expired');
    // The place set up before is still there.
    expect((await j(await admin.req('GET', '/api/v1/org/offsite'))).body.configured).toBe(true);
  });

  it('Google: a person who unticks the permission has not signed in', async () => {
    const { place, look } = await start('google');
    place.approved = true;
    place.unticked = true;
    expect((await look()).state).toBe('declined');
  });

  it('the folder put in the bin is made again', async () => {
    const { s, admin, place, look } = await start('google');
    place.approved = true;
    await look();
    await runAll(s, admin);
    place.binAll();
    s.clock.advance(DAY);
    expect((await runAll(s, admin)).last.ok).toBe(true);
    expect(place.names().some((n) => n.endsWith('DONE'))).toBe(true);
  });

  it('a new admin asks first, and can then sign in', async () => {
    const place = new Place('google');
    const { s, admin } = await server(place, { driveApps: apps });
    const sql = s.sqlOf('org', 'org');
    const me = sql.one<{ id: string }>("SELECT id FROM person WHERE role = 'admin'")!.id;
    const code = await j(await admin.req('POST', `/api/v1/org/people/${me}/sign-in-code`, {}));
    void code;
    sql.run("INSERT INTO person (id, name, status, role, created_at, updated_at) SELECT 'p2', 'Old', 'active', 'admin', created_at, updated_at FROM person WHERE id = ?", me);
    sql.run('UPDATE person SET admin_since = ?, trusted = 0 WHERE id = ?', s.clock.now(), me);
    const ask = () => (s.clock.advance(1), admin.req('POST', '/api/v1/org/offsite/sign-in', { kind: 'google', confirm: 'Eric notebooks' }).then(j));
    const asked = await ask();
    expect(asked).toMatchObject({ status: 202, body: { state: 'open' } });
    expect(place.calls).toEqual([]);
    expect(await j(await admin.req('PUT', '/api/v1/org/offsite', s3))).toMatchObject({ status: 202, body: { state: 'open' } });
    sql.run("UPDATE admin_request SET state = 'done', decided_at = ? WHERE id = ?", s.clock.now(), asked.body.request);
    expect(await ask()).toMatchObject({ status: 201, body: { state: 'waiting' } });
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
