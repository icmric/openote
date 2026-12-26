// The server's own updates (docs/server/20-updates.md): only a signed release is installed, never an
// older one, only by an admin or the daily automatic check, and the new build settles it on start.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { describe, expect, it } from 'vitest';
import { validate } from '@openote/protocol';
import { NodeSql, TestServer } from '@openote/testkit';
import { MANIFEST, RELEASE_KEYS, SERVER_VERSION, compareVersions, migrate, toHex, type ReleaseManifest, type Updater } from '@openote/core';
import { nextLocalTime } from '../src/org/update.js';
import { parseManifest } from '../src/update/release.js';
import { FILES, manifest as releaseManifest } from '../../../tools/release-manifest.mjs';
import { j } from './fixtures.js';

const here = path.dirname(fileURLToPath(import.meta.url));
const BASE = 'https://releases.test/';

async function keyPair() {
  const k = (await crypto.subtle.generateKey({ name: 'Ed25519' }, true, ['sign', 'verify'])) as CryptoKeyPair;
  return { priv: k.privateKey, pub: toHex(await crypto.subtle.exportKey('raw', k.publicKey)) };
}

const sha = async (b: Uint8Array) => toHex(await crypto.subtle.digest('SHA-256', b as Uint8Array<ArrayBuffer>));
const enc = (s: string) => new TextEncoder().encode(s);

function manifest(server: string, minServer = '0.0.1'): ReleaseManifest {
  return {
    server,
    minServer,
    cloudflare: { file: 'update-server-cloudflare.js', compatibilityDate: '2026-11-15', migrations: [{ tag: 'v1' }, { tag: 'v2' }], bindings: [] },
    docker: { file: 'update-server-docker.mjs' },
  };
}

/** A release in memory: its files, SHA256SUMS over them, and a signature by `priv`. */
async function release(priv: CryptoKey, m: ReleaseManifest, opts: { tamper?: boolean } = {}) {
  const files: Record<string, Uint8Array> = {
    'update-server.json': enc(JSON.stringify(m)),
    'update-server-cloudflare.js': enc('export default {} // cloudflare ' + m.server),
    'update-server-docker.mjs': enc('// docker ' + m.server),
  };
  const sums = enc(
    (await Promise.all(Object.entries(files).map(async ([n, b]) => `${await sha(b)}  ${n}`))).join('\n') + '\n',
  );
  const sig = new Uint8Array(await crypto.subtle.sign({ name: 'Ed25519' }, priv, sums));
  files.SHA256SUMS = sums;
  files['SHA256SUMS.sig'] = sig;
  if (opts.tamper) files['update-server-docker.mjs'] = enc('// something else');
  return files;
}

class FakeUpdater implements Updater {
  readonly build = 'docker' as const;
  readonly releases = BASE;
  files: Record<string, Uint8Array> = {};
  installed: { file: string; to: string }[] = [];
  rolledBack: (string | null)[] = [];
  why: string | null = null;
  constructor(readonly keys: readonly string[]) {}
  async fetch(url: string): Promise<Response> {
    const f = this.files[url.slice(BASE.length)];
    return f ? new Response(f as Uint8Array<ArrayBuffer>) : new Response('no', { status: 404 });
  }
  async blocked() {
    return this.why;
  }
  async current() {
    return 'build-before';
  }
  async backup() {
    return 'backup-1';
  }
  async install(file: Uint8Array, m: ReleaseManifest) {
    this.installed.push({ file: new TextDecoder().decode(file), to: m.server });
  }
  async rollback(previous: string | null) {
    this.rolledBack.push(previous);
  }
}

async function server(updater: FakeUpdater) {
  const s = new TestServer();
  s.updater = updater;
  const { admin } = await s.setUp();
  return { s, admin };
}

describe('server updates', () => {
  it('builds in the same release keys as packaging/signing', () => {
    for (const [i, f] of ['openote-signing.pub.pem', 'openote-spare.pub.pem'].entries()) {
      const pem = fs.readFileSync(path.resolve(here, '../../../../packaging/signing', f), 'utf8');
      const der = Buffer.from(pem.replace(/-----[^-]+-----|\s/g, ''), 'base64');
      expect(der.subarray(der.length - 32).toString('hex')).toBe(RELEASE_KEYS[i]);
    }
  });

  it("the release's own manifest is one this server accepts, for this version, with the same file names", () => {
    const m = parseManifest(JSON.stringify(releaseManifest()))!;
    expect(m).not.toBeNull();
    expect(m.server).toBe(SERVER_VERSION);
    expect(compareVersions(SERVER_VERSION, m.minServer)).toBeGreaterThanOrEqual(0);
    expect([m.cloudflare.file, m.docker.file]).toEqual([FILES.cloudflare, FILES.docker]);
    expect(m.cloudflare.migrations.map((x) => x.tag)).toEqual(['v1', 'v2']);
    expect(MANIFEST).toBe(FILES.manifest);
  });

  it('compares versions by their numbers', () => {
    expect(compareVersions('0.10.0', '0.9.9')).toBe(1);
    expect(compareVersions('1.0.0', '1.0.0')).toBe(0);
    expect(compareVersions('0.2.0', '0.10.0')).toBe(-1);
    // The launch version (owner, 19 Dec 2026) is newer than every server before it.
    expect(compareVersions('1.0.0', '0.2.0')).toBe(1);
    expect(compareVersions('1.0.0', '0.10.0')).toBe(1);
    expect(compareVersions('0.1.0', '1.0.0')).toBe(-1);
  });

  it('finds the next update time in the server time zone', () => {
    const now = Date.UTC(2026, 11, 18, 5, 0); // 4 PM in Sydney (UTC+11)
    expect(new Date(nextLocalTime(now, 'Australia/Sydney', '00:00')).toISOString()).toBe('2026-12-18T13:00:00.000Z');
    expect(new Date(nextLocalTime(now, 'UTC', '04:30')).toISOString()).toBe('2026-12-19T04:30:00.000Z');
  });

  it('an admin checks, sees the newer version, presses install, and the signed file is installed', async () => {
    const { pub, priv } = await keyPair();
    const u = new FakeUpdater([pub]);
    u.files = await release(priv, { ...manifest('9.0.0'), notes: 'Faster sync', released: '2026-12-20' });
    const { s, admin } = await server(u);
    const before = await j(await admin.req('GET', '/api/v1/org/updates'));
    expect(before.body).toMatchObject({ auto: true, time: '00:00', version: SERVER_VERSION, available: null, canInstall: null });
    // An admin is told what kind of host this is and whether it carries the web viewer; a person who is not an admin is told nothing.
    expect(before.body).toMatchObject({ platform: u.build, viewer: true });

    const checked = await j(await admin.req('POST', '/api/v1/org/updates/check', {}));
    expect(checked.status).toBe(200);
    expect(checked.body.available).toEqual({ version: '9.0.0', urgent: false, notes: 'Faster sync', released: '2026-12-20' });
    expect(validate('management', 'updates', checked.body)).toEqual([]);

    const started = await j(await admin.req('POST', '/api/v1/org/updates/install', {}));
    expect(started.status).toBe(200);
    expect(started.body.state.phase).toBe('queued');
    expect(u.installed).toEqual([]); // never inside the request
    await s.runAlarms();
    expect(u.installed).toEqual([{ file: '// docker 9.0.0', to: '9.0.0' }]);
    const row = s.sqlOf('org', 'org').one<{ phase: string; previous: string; backup: string; to_version: string }>('SELECT * FROM server_update');
    expect(row).toMatchObject({ phase: 'installing', previous: 'build-before', backup: 'backup-1', to_version: '9.0.0' });
  });

  it('only admins see or start updates', async () => {
    const { pub, priv } = await keyPair();
    const u = new FakeUpdater([pub]);
    u.files = await release(priv, manifest('9.0.0'));
    const { s, admin } = await server(u);
    const staff = await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
    const teacher = await s.device();
    const asked = await j(await teacher.join(staff.body.short, 'Ms Patel'));
    await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
    await teacher.signIn();
    for (const [m, p] of [
      ['GET', '/api/v1/org/updates'],
      ['POST', '/api/v1/org/updates/check'],
      ['POST', '/api/v1/org/updates/install'],
      ['PATCH', '/api/v1/org/updates'],
    ] as const) {
      expect((await teacher.req(m, p, m === 'GET' ? undefined : {})).status).toBe(403);
    }
  });

  it('refuses a release signed by any other key, and a file that does not match its listed hash', async () => {
    const { pub } = await keyPair();
    const other = await keyPair();
    const u = new FakeUpdater([pub]);
    u.files = await release(other.priv, manifest('9.0.0'));
    const { s, admin } = await server(u);
    const r = await j(await admin.req('POST', '/api/v1/org/updates/check', {}));
    expect(r.status).toBe(503);
    expect(r.body.why).toBe('not_signed');

    const good = await keyPair();
    const u2 = new FakeUpdater([good.pub]);
    u2.files = await release(good.priv, manifest('9.0.0'), { tamper: true });
    const t = await server(u2);
    await t.admin.req('POST', '/api/v1/org/updates/check', {});
    await t.admin.req('POST', '/api/v1/org/updates/install', {});
    await t.s.runAlarms();
    expect(u2.installed).toEqual([]);
    const after = await j(await t.admin.req('GET', '/api/v1/org/updates'));
    expect(after.body.state).toMatchObject({ phase: 'failed' });
    expect(after.body.state.error).toMatch(/^bad_file/);
    expect(after.body.history[0]).toMatchObject({ kind: 'failed' });
    void s;
  });

  it('never installs an older or the same version, nor one this server is too old to jump to', async () => {
    const { pub, priv } = await keyPair();
    const u = new FakeUpdater([pub]);
    u.files = await release(priv, manifest(SERVER_VERSION));
    const { s, admin } = await server(u);
    const r = await j(await admin.req('POST', '/api/v1/org/updates/check', {}));
    expect(r.body.available).toBeNull();
    expect((await admin.req('POST', '/api/v1/org/updates/install', {})).status).toBe(404);

    u.files = await release(priv, manifest('9.0.0', '8.0.0'));
    s.clock.advance(1); // the same signed request twice would be refused as a replay
    await admin.req('POST', '/api/v1/org/updates/check', {});
    await admin.req('POST', '/api/v1/org/updates/install', {});
    await s.runAlarms();
    expect(u.installed).toEqual([]);
    expect((await j(await admin.req('GET', '/api/v1/org/updates'))).body.state.error).toBe('too_old: 8.0.0');
  });

  it('does not offer to install when the host cannot, and says why', async () => {
    const { pub, priv } = await keyPair();
    const u = new FakeUpdater([pub]);
    u.files = await release(priv, manifest('9.0.0'));
    u.why = 'no_key';
    const { admin } = await server(u);
    await admin.req('POST', '/api/v1/org/updates/check', {});
    const g = await j(await admin.req('GET', '/api/v1/org/updates'));
    expect(g.body.canInstall).toBe('no_key');
    const r = await j(await admin.req('POST', '/api/v1/org/updates/install', {}));
    expect(r.status).toBe(503);
    expect(r.body.why).toBe('no_key');
  });

  it('updates automatically at the update time, and not when automatic updates are off', async () => {
    const { pub, priv } = await keyPair();
    const u = new FakeUpdater([pub]);
    u.files = await release(priv, manifest('9.0.0'));
    const { s, admin } = await server(u);
    await admin.req('GET', '/api/v1/org/updates'); // the alarm is set from the first request
    const next = s.sqlOf('org', 'org').one<{ next_check: number }>('SELECT next_check FROM server_update')!.next_check;
    expect(next).toBeGreaterThan(s.clock.now());
    s.clock.t = next;
    await s.runAlarms();
    expect(u.installed.map((x) => x.to)).toEqual(['9.0.0']);

    // Off: a confirmed action; then the update time passes and nothing happens.
    const u2 = new FakeUpdater([pub]);
    u2.files = u.files;
    const t = await server(u2);
    expect((await t.admin.req('PATCH', '/api/v1/org/updates', { auto: false })).status).toBe(403);
    const off = await j(await t.admin.req('PATCH', '/api/v1/org/updates', { auto: false, confirm: 'Riverside High School' }));
    expect(off.body.auto).toBe(false);
    t.s.clock.advance(3 * 86_400_000);
    await t.s.runAlarms();
    expect(u2.installed).toEqual([]);
  });

  it('the new build records the update as done when it starts', async () => {
    const { pub, priv } = await keyPair();
    const u = new FakeUpdater([pub]);
    u.files = await release(priv, manifest('9.0.0'));
    const { s, admin } = await server(u);
    // As if the build before had installed this one.
    s.sqlOf('org', 'org').run("UPDATE server_update SET phase = 'installing', from_version = '0.0.9', to_version = ?, started_at = ?", SERVER_VERSION, s.clock.now());
    s.sleep('org', 'org');
    const g = await j(await admin.req('GET', '/api/v1/org/updates'));
    expect(g.body.state.phase).toBe('done');
    expect(g.body.history[0]).toMatchObject({ kind: 'installed', version: SERVER_VERSION });
  });

  it('a build that cannot open its database just after an update goes back to the one before', async () => {
    const { pub } = await keyPair();
    const u = new FakeUpdater([pub]);
    const { s, admin } = await server(u);
    const sql = s.sqlOf('org', 'org');
    sql.run("UPDATE server_update SET phase = 'installing', to_version = ?, previous = 'build-before', started_at = ?", SERVER_VERSION, s.clock.now());
    // A step this build does not know, and that did not only add.
    sql.run('UPDATE schema_version SET version = version + 1');
    sql.run('INSERT INTO schema_step (version, additive) SELECT version, 0 FROM schema_version');
    s.sleep('org', 'org');
    const r = await admin.req('GET', '/api/v1/org/updates');
    expect(r.status).toBe(503);
    expect(u.rolledBack).toEqual(['build-before']);
  });
});

describe('migrations an older build can live with', () => {
  it('opens a database moved on by additive steps only, and refuses one with any other step', async () => {
    const sql = new NodeSql();
    const v1 = ['CREATE TABLE a (x INTEGER)'];
    migrate(sql, [...v1, '-- additive\nCREATE TABLE b (y INTEGER)']);
    expect(migrate(sql, v1)).toBe(2); // the older build carries on
    migrate(sql, [...v1, '-- additive\nCREATE TABLE b (y INTEGER)', 'DROP TABLE a']);
    expect(() => migrate(sql, v1)).toThrow(/version 3/);
  });
});
