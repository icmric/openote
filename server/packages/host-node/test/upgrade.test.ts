// An existing server, updated: what a person had before is all still there afterwards (owner,
// 22 Dec 2026). The old server is a bundle built from an earlier release's source and run as its own
// process on a temporary data folder; the new one is this source's bundle started on the same
// folder, which is what an update does. Skipped unless OPENOTE_OLD_BUNDLE names the old bundle
// (server/tools/upgrade-check.sh builds one from a git ref and sets it).
import { spawn, type ChildProcess } from 'node:child_process';
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
import { SERVER_VERSION } from '@openote/core';
import { TestDevice } from '../../testkit/src/client.js';
import { fetcher, freePort, socketOf, tempData, TEST_ENV } from './support.js';

const OLD = process.env.OPENOTE_OLD_BUNDLE;
const NEW = process.env.OPENOTE_NEW_BUNDLE ?? path.resolve(import.meta.dirname, '../dist/openote-server.mjs');
const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });
const sha = (b: Uint8Array) => createHash('sha256').update(b).digest('hex');

// OPENOTE_HOST=cloudflare runs the Cloudflare build in its own local runtime (wrangler dev, the same
// Durable Object storage kept between the two runs) instead of the Node one.
const CLOUDFLARE = process.env.OPENOTE_HOST === 'cloudflare';
const WRANGLER = path.resolve(import.meta.dirname, '../../../node_modules/.bin/wrangler');

const running: ChildProcess[] = [];
const folders: string[] = [];
afterEach(() => {
  for (const p of running.splice(0)) kill(p);
  for (const f of folders.splice(0)) fs.rmSync(f, { recursive: true, force: true });
});

async function run(bundle: string, data: string, port: number): Promise<string> {
  const origin = `http://127.0.0.1:${port}`;
  const p = CLOUDFLARE ? cloudflare(bundle, data, port) : spawn(process.execPath, [bundle], {
    env: { ...process.env, ...TEST_ENV, OPENOTE_ADDRESS: origin, OPENOTE_PORT: String(port), OPENOTE_DATA: data, OPENOTE_PROCESSES: '1', OPENOTE_TRUST_PROXY: 'false' },
    stdio: 'ignore',
  });
  running.push(p);
  for (let i = 0; i < 300; i++) {
    try {
      if ((await fetch(`${origin}/.well-known/openote`)).ok) return origin;
    } catch {
      /* not up yet */
    }
    await new Promise((r) => setTimeout(r, 100));
  }
  throw new Error('server did not start');
}

/** The Cloudflare build as a worker on this machine; `data` holds the config and the stored state. */
function cloudflare(bundle: string, data: string, port: number): ChildProcess {
  const cfg = path.join(data, 'wrangler.jsonc');
  fs.copyFileSync(bundle, path.join(data, 'worker.js'));
  fs.writeFileSync(cfg, JSON.stringify({
    name: 'openote-server', main: 'worker.js', compatibility_date: '2026-11-15', workers_dev: true,
    durable_objects: { bindings: [{ name: 'ORG', class_name: 'OrgObject' }, { name: 'NOTEBOOK', class_name: 'NotebookObject' }, { name: 'FILESTORE', class_name: 'FileObject' }] },
    migrations: [{ tag: 'v1', new_sqlite_classes: ['OrgObject', 'NotebookObject'] }, { tag: 'v2', new_sqlite_classes: ['FileObject'] }],
    vars: { FILE_STORE: 'objects' },
  }));
  return spawn(WRANGLER, ['dev', '--config', cfg, '--port', String(port), '--persist-to', path.join(data, 'state'), '--var', `SESSION_KEY:${TEST_ENV.OPENOTE_SESSION_KEY}`, '--var', `SETUP_TOKEN:${TEST_ENV.OPENOTE_SETUP_TOKEN}`], {
    cwd: data, env: { ...process.env, WRANGLER_SEND_METRICS: 'false' }, stdio: 'ignore', detached: true,
  });
}
const kill = (p: ChildProcess) => (CLOUDFLARE && p.pid ? process.kill(-p.pid, 'SIGTERM') : p.kill('SIGTERM'));
const stop = async (_origin: string) => {
  const p = running.pop()!;
  const gone = new Promise((r) => p.once('exit', r));
  kill(p);
  await gone;
};

describe.skipIf(!OLD)('updating a server that already holds people, devices, notebooks and pictures', () => {
  it(`keeps all of it${CLOUDFLARE ? ' (Cloudflare)' : ''}, devices carry on without joining again, and what was unsent is taken`, async () => {
    const data = tempData();
    folders.push(data);
    const port = await freePort();

    // ── Before: the old server, filled in ──────────────────────────────────────
    let origin = await run(OLD!, data, port);
    const f = fetcher(origin);
    const setup = await f('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ code: TEST_ENV.OPENOTE_SETUP_TOKEN, kind: 'personal', name: 'Eric notebooks', timeZone: 'Australia/Sydney', updatesTime: '03:00', adminName: 'Eric', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
    });
    expect(setup.status).toBe(201);
    const laptop = await TestDevice.make(f, origin, { socketOf });
    expect((await laptop.join((await j(setup)).body.code, 'Eric')).status).toBe(200);
    expect((await laptop.signIn()).status).toBe(200);

    const phoneCode = await j(await laptop.req('POST', '/api/v1/me/devices', {}));
    expect(phoneCode.status).toBe(201);
    const phone = await TestDevice.make(f, origin, { socketOf });
    const pj = await j(await phone.join(phoneCode.body.code, 'Eric phone'));
    expect(pj.body, JSON.stringify(pj)).toMatchObject({ state: 'approved' });
    expect((await phone.signIn()).status).toBe(200);

    const recipes = crypto.randomUUID();
    const maths = crypto.randomUUID();
    for (const [id, title] of [[recipes, 'Recipes'], [maths, 'Maths']]) {
      expect((await laptop.req('POST', '/api/v1/notebooks', { id, title, kind: 'personal' })).status).toBe(201);
    }
    const lines = (n: number, from: number) => new TextEncoder().encode(Array.from({ length: n }, (_, i) => JSON.stringify({ op: 'edit', n: from + i })).join('\n') + '\n');
    for (let k = 0; k < 5; k++) expect((await laptop.push(recipes, lines(1, k + 1), { firstSeq: k + 1 })).status).toBe(200);
    expect((await laptop.push(maths, lines(3, 1), { firstSeq: 1, lastSeq: 3 })).status).toBe(200);
    const picture = new Uint8Array(70_000).map((_, i) => (i * 7) % 251);
    expect((await laptop.putFile(recipes, sha(picture), picture)).status).toBe(201);

    // A person it is shared with, who writes too.
    const code = await j(await laptop.req('POST', `/api/v1/notebooks/${recipes}/codes`, { level: 'write', mode: 'open' }));
    expect(code.status).toBe(201);
    const kim = await TestDevice.make(f, origin, { socketOf });
    expect((await j(await kim.join(code.body.code ?? code.body.short, 'Kim'))).body.state).toBe('approved');
    expect((await kim.signIn()).status).toBe(200);
    expect((await kim.push(recipes, lines(1, 1), { firstSeq: 1 })).status).toBe(200);

    const before = {
      people: (await j(await laptop.signIn())).body.notebooks,
      audit: (await j(await laptop.req('GET', '/api/v1/org/audit'))).body,
      keys: [await laptop.saveKeys(), await phone.saveKeys(), await kim.saveKeys()],
    };
    expect(JSON.stringify(before.people)).toContain('Recipes');
    const oldWell = await j(await f('/.well-known/openote'));
    await stop(origin);

    // ── The update: this source on the same folder ─────────────────────────────
    origin = await run(NEW, data, port);
    const g = fetcher(origin);
    const well = await j(await g('/.well-known/openote'));
    expect(well.body.org).toBe(oldWell.body.org); // the same server
    expect(well.body.state).toBe('active');

    // Each device signs in with the keys it already has: nobody joins again.
    const [l2, p2, k2] = await Promise.all(before.keys.map((k) => TestDevice.fromKeys(g, origin, k, { socketOf })));
    for (const d of [l2!, p2!, k2!]) expect((await d.signIn()).status, 'signs in with its old key').toBe(200);
    expect(l2!.person!.id).toBe(p2!.person!.id);
    expect(k2!.person!.id).not.toBe(l2!.person!.id);

    // Notebooks, their histories, the picture.
    const titles = (await j(await l2!.signIn())).body.notebooks.map((n: { title: string }) => n.title).sort();
    expect(titles).toEqual(['Maths', 'Recipes']);
    const readR = await l2!.readAll(recipes);
    const bodiesR = readR.batches.map((b) => new TextDecoder().decode(b.body)).join('');
    expect(bodiesR.match(/"op":"edit"/g)).toHaveLength(6); // five from Eric, one from Kim
    expect((await l2!.readAll(maths)).batches.map((b) => new TextDecoder().decode(b.body)).join('').match(/"op":"edit"/g)).toHaveLength(3);
    const got = await k2!.getFile(recipes, sha(picture));
    expect(got.status).toBe(200);
    expect(sha(new Uint8Array(await got.arrayBuffer()))).toBe(sha(picture));
    const after = (await j(await l2!.req('GET', '/api/v1/org/audit'))).body;
    expect(JSON.stringify(after).length).toBeGreaterThanOrEqual(JSON.stringify(before.audit).length);

    // What a device had written but not yet sent is taken, in order, and the log carries on.
    expect((await l2!.push(recipes, lines(1, 6), { firstSeq: 6 })).status).toBe(200);
    expect((await k2!.push(recipes, lines(1, 2), { firstSeq: 2 })).status).toBe(200);
    expect((await l2!.readAll(recipes)).batches.map((b) => new TextDecoder().decode(b.body)).join('').match(/"op":"edit"/g)).toHaveLength(8);

    // The server now says it is newer than the one it replaced, and an update check can tell.
    expect(SERVER_VERSION).not.toBe(oldWell.body.server ?? oldWell.body.version);
  }, 180_000);
});
