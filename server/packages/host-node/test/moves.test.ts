// A server moved by its archive between the two kinds of host, as real programs and both ways: Docker's
// server to Cloudflare's, work done there, and on to an empty Docker server, and the reverse (docs/server/05 §8).
// Skipped unless OPENOTE_MOVES is set (`npm run moves` builds both bundles and sets it).
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
import { newRecoveryCode, showRecoveryCode } from '@openote/core';
import { TestDevice } from '../../testkit/src/client.js';
import { startProgram, type Program } from './programs.js';
import { fetcher, freePort, socketOf, tempData, TEST_ENV } from './support.js';

const NODE = path.resolve(import.meta.dirname, '../dist/openote-server.mjs');
const CLOUDFLARE = path.resolve(import.meta.dirname, '../../../../app/assets/server/openote-server.js');
const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });
const sha = (b: Uint8Array) => createHash('sha256').update(b).digest('hex');
const line = (n: number) => new TextEncoder().encode(`{"op":"edit","n":${n}}\n`);

const running: Program[] = [];
const folders: string[] = [];
afterEach(async () => {
  for (const p of running.splice(0)) await p.stop();
  for (const f of folders.splice(0)) fs.rmSync(f, { recursive: true, force: true });
});
async function start(host: 'node' | 'cloudflare'): Promise<string> {
  const data = tempData();
  folders.push(data);
  const p = await startProgram(host, host === 'node' ? NODE : CLOUDFLARE, data, await freePort());
  running.push(p);
  return p.origin;
}

/** Everything at `from` into the empty server at `to`, with some pages sent twice; the devices follow. */
async function move(admin: TestDevice, to: string, devices: TestDevice[]): Promise<TestDevice[]> {
  const key = showRecoveryCode(newRecoveryCode());
  const g = fetcher(to);
  const lines: unknown[] = [];
  for (let cursor: unknown = null; ; ) {
    const r = await j(await admin.req('POST', '/api/v1/org/archive', { key, cursor }));
    expect(r.status, JSON.stringify(r.body).slice(0, 300)).toBe(200);
    lines.push(r.body.line);
    if (!r.body.next) break;
    cursor = r.body.next;
  }
  const put = (l: unknown) => g('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_ENV.OPENOTE_SETUP_TOKEN, key, line: l }) }).then(j);
  for (const [i, l] of lines.entries()) {
    const r = await put(l);
    expect(r.status, `page ${i}: ${JSON.stringify(r.body)}`).toBe(200);
    if (i < lines.length - 1 && i % 3 === 0) expect((await put(l)).status).toBe(200);
  }
  const moved = [];
  for (const d of devices) moved.push(await TestDevice.fromKeys(g, to, await d.saveKeys(), { socketOf }));
  for (const d of moved) expect((await d.signIn()).status, 'signs in with its own key').toBe(200);
  return moved;
}

const texts = async (d: TestDevice, nb: string) => (await d.readAll(nb)).batches.map((b) => new TextDecoder().decode(b.body)).join('').trim().split('\n').length;

describe.skipIf(!process.env.OPENOTE_MOVES).each([
  { first: 'node', then: 'cloudflare' },
  { first: 'cloudflare', then: 'node' },
] as const)('a server moved from $first to $then and back', ({ first, then }) => {
  it('everything arrives whole, people carry on writing, and access is still in the admin’s hands', async () => {
    const f1 = await start(first);
    const setup = await fetcher(f1)('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ code: TEST_ENV.OPENOTE_SETUP_TOKEN, kind: 'personal', name: 'Home', timeZone: 'Australia/Sydney', updatesTime: '03:00', adminName: 'Sam', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
    });
    let sam = await TestDevice.make(fetcher(f1), f1, { socketOf });
    await sam.join((await j(setup)).body.code, 'Sam');
    await sam.signIn();
    const books = Array.from({ length: 6 }, () => crypto.randomUUID());
    for (const [i, id] of books.entries()) {
      expect((await sam.req('POST', '/api/v1/notebooks', { id, title: `Book ${i}`, kind: 'personal' })).status).toBe(201);
      for (let n = 1; n <= 3; n++) expect((await sam.push(id, line(n), { firstSeq: n })).status).toBe(200);
    }
    const nb = books[0]!;
    // Small, just over one piece, and one that takes many pages.
    const files = [70_000, 262_145, 6_300_000].map((n, k) => new Uint8Array(n).map((_, i) => (i * 7 + k + (i >> 9)) & 255));
    for (const b of files) expect((await sam.putFile(nb, sha(b), b)).status).toBe(201);
    const code = (await j(await sam.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' }))).body;
    let kim = await TestDevice.make(fetcher(f1), f1, { socketOf });
    await kim.join(code.code ?? code.short, 'Kim');
    expect((await kim.signIn()).status).toBe(200);
    expect((await kim.push(nb, line(1), { firstSeq: 1 })).status).toBe(200);
    const about = (await j(await fetcher(f1)('/.well-known/openote'))).body;

    const f2 = await start(then);
    [sam, kim] = (await move(sam, f2, [sam, kim])) as [TestDevice, TestDevice];
    expect((await j(await fetcher(f2)('/.well-known/openote'))).body.key).toBe(about.key);
    expect(await texts(kim, nb)).toBe(4);
    for (const b of files) expect(sha(new Uint8Array(await (await kim.getFile(nb, sha(b))).arrayBuffer()))).toBe(sha(b));
    // Work goes on at the new place.
    expect((await sam.push(nb, line(4), { firstSeq: 4 })).status).toBe(200);
    expect((await kim.push(nb, line(2), { firstSeq: 2 })).status).toBe(200);
    const later = new Uint8Array(900_000).map((_, i) => (i * 13) & 255);
    expect((await kim.putFile(nb, sha(later), later)).status).toBe(201);

    const f3 = await start(first);
    [sam, kim] = (await move(sam, f3, [sam, kim])) as [TestDevice, TestDevice];
    expect(await texts(sam, nb)).toBe(6);
    for (const id of books.slice(1)) expect(await texts(sam, id)).toBe(3);
    for (const b of [...files, later]) expect(sha(new Uint8Array(await (await sam.getFile(nb, sha(b))).arrayBuffer()))).toBe(sha(b));
    const { people } = (await j(await sam.req('GET', `/api/v1/notebooks/${nb}/sharing`))).body;
    expect((await sam.req('DELETE', `/api/v1/notebooks/${nb}/people/${people.find((p: { name: string }) => p.name === 'Kim').person}`)).status).toBe(200);
    expect((await kim.push(nb, line(3), { firstSeq: 3 })).status).not.toBe(200);
    const log = JSON.stringify((await j(await sam.req('GET', '/api/v1/org/audit'))).body);
    expect(log.match(/org\.restored/g)?.length).toBeGreaterThanOrEqual(2);
  }, 240_000);
});
