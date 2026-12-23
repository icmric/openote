// The organisation archive (docs/server/05 §8): out of one server, into an empty one, locked.
import nodeCrypto from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { TestDevice, TestServer, TEST_SECRETS } from '@openote/testkit';
import { newRecoveryCode, showRecoveryCode } from '../src/index.js';
import { aClass, j, notebooks } from './fixtures.js';

const sha = (b: Uint8Array) => nodeCrypto.createHash('sha256').update(b).digest('hex');
const bytes = (n: number, seed = 1) => {
  const b = new Uint8Array(n);
  for (let i = 0; i < n; i++) b[i] = (i * 31 + seed) & 255;
  return b;
};
const enc = new TextEncoder();
const DOCX = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

async function make() {
  const c = await aClass();
  const sam = await c.student('Sam Lee');
  const part = (await notebooks(sam)).find((n) => n.kind === 'part')!.id;
  const push = await sam.push(part, enc.encode('{"t":"op","n":1}\n{"t":"op","n":2}\n'), { firstSeq: 1, lastSeq: 2, ref: 1 });
  expect(push.status).toBe(200);
  const file = bytes(700_000, 3);
  expect((await sam.putFile(part, sha(file), file, { mime: DOCX })).status).toBe(201);
  return { ...c, sam, part, file };
}

/** What the app does: ask for pages until there is no next, keeping every line. */
async function takeArchive(admin: TestDevice, key: string): Promise<unknown[]> {
  const lines: unknown[] = [];
  let cursor: unknown = null;
  for (let i = 0; i < 200; i++) {
    const r = await j(await admin.req('POST', '/api/v1/org/archive', { key, cursor }));
    expect(r.status).toBe(200);
    lines.push(r.body.line);
    if (!r.body.next) return lines;
    cursor = r.body.next;
  }
  throw new Error('no end');
}

const put = (s: TestServer, key: string, line: unknown, code = TEST_SECRETS.SETUP_TOKEN) =>
  s.fetch('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code, key, line }) }).then(j);

describe('organisation archive', () => {
  it('moves a whole server, files and all, to an empty one; devices sign in again with their own keys', async () => {
    const { s, admin, sam, part, file } = await make();
    const key = showRecoveryCode(newRecoveryCode());
    const lines = await takeArchive(admin, key);
    expect(lines.length).toBeGreaterThan(2);
    // Nothing in the file is readable without the key.
    expect(JSON.stringify(lines)).not.toContain('Year 10 Physics');
    expect(JSON.stringify(lines)).not.toContain('Sam Lee');

    const fresh = new TestServer();
    for (const l of lines) {
      const r = await put(fresh, key, l);
      expect(r.status).toBe(200);
    }
    const samKeys = await sam.saveKeys();
    const adminKeys = await admin.saveKeys();
    const sam2 = await TestDevice.fromKeys((p, i) => fresh.fetch(p, i), fresh.origin, samKeys, { now: () => fresh.clock.now() });
    const admin2 = await TestDevice.fromKeys((p, i) => fresh.fetch(p, i), fresh.origin, adminKeys, { now: () => fresh.clock.now() });
    expect((await admin2.signIn()).status).toBe(200);
    const mine = await notebooks(sam2);
    expect(mine.map((n) => n.title).sort()).toEqual((await notebooks(sam)).map((n) => n.title).sort());
    const got = await sam2.readAll(part);
    expect(got.batches.length).toBe(1);
    const back = await sam2.getFile(part, sha(file));
    expect(back.status).toBe(200);
    expect(back.headers.get('Content-Type')).toBe(DOCX);
    expect(sha(new Uint8Array(await back.arrayBuffer()))).toBe(sha(file));
    // The server it came from is not changed by being archived.
    expect((await notebooks(sam)).length).toBe(mine.length);
    // Done once: the setup page no longer works, and a second import is refused.
    expect((await put(fresh, key, lines[0])).status).toBe(404);
  });

  it('refuses a wrong key, a missing page, a page out of order, a changed page and a wrong setup code', async () => {
    const { s, admin } = await make();
    const key = showRecoveryCode(newRecoveryCode());
    const lines = (await takeArchive(admin, key)) as Record<string, unknown>[];
    const other = showRecoveryCode(newRecoveryCode());

    const a = new TestServer();
    expect((await put(a, other, lines[0])).status).toBe(400);
    expect((await put(a, key, lines[0], 'nope')).status).toBe(403);
    expect((await put(a, key, lines[0])).status).toBe(200);
    expect((await put(a, key, lines[2])).status).toBe(400);
    const changed = { ...lines[1], n: 5 };
    expect((await put(a, key, changed)).status).toBe(400);
    const flipped = { ...lines[1], ct: (lines[1]!.ct as string).replace(/^./, (c) => (c === 'A' ? 'B' : 'A')) };
    expect((await put(a, key, flipped)).status).toBe(400);
    // A page sent twice is harmless; the next one carries on.
    const again = await put(a, key, lines[0]);
    expect(again.status).toBe(200);
    // A page from another archive does not fit this one.
    s.clock.advance(1000);
    const b = await takeArchive(admin, key);
    expect((await put(a, key, b[1])).status).toBe(400);
    // Left unfinished, the server is still not an organisation: it can be set up or restored afresh.
    expect((await a.fetch('/status')).status).not.toBe(500);
    for (const l of lines.slice(1)) expect((await put(a, key, l)).status).toBe(200);
  });

  it('cuts nothing short: an archive without its last page does not make the server an organisation', async () => {
    const { admin } = await make();
    const key = showRecoveryCode(newRecoveryCode());
    const lines = await takeArchive(admin, key);
    const a = new TestServer();
    for (const l of lines.slice(0, -1)) expect((await put(a, key, l)).status).toBe(200);
    const d = await TestDevice.fromKeys((p, i) => a.fetch(p, i), a.origin, await admin.saveKeys(), { now: () => a.clock.now() });
    expect((await d.signIn()).status).not.toBe(200);
  });

  it('is for admins only, and asks for a key of the right shape', async () => {
    const { admin, sam } = await make();
    expect((await j(await sam.req('POST', '/api/v1/org/archive', { key: showRecoveryCode(newRecoveryCode()) }))).status).toBe(403);
    expect((await j(await admin.req('POST', '/api/v1/org/archive', { key: 'short' }))).status).toBe(400);
  });

  it('a moved server proves it holds the organisation: the same key, a proof tied to the address that answers', async () => {
    const { s, admin } = await make();
    const about = await j(await s.fetch('/.well-known/openote'));
    const key = about.body.key as string;
    expect(key).toMatch(/^[A-Za-z0-9_-]{43}$/);
    expect((await j(await admin.signIn())).body.org.key).toBe(key);
    const verify = async (publicKey: string, origin: string, nonce: string, signature: string) => {
      const raw = Uint8Array.from(atob(publicKey.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));
      const sig = Uint8Array.from(atob(signature.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));
      const k = await crypto.subtle.importKey('raw', raw, { name: 'Ed25519' }, false, ['verify']);
      return crypto.subtle.verify({ name: 'Ed25519' }, k, sig, new TextEncoder().encode(`openote-org-v1\n${origin}\n${nonce}`));
    };
    const ask = (srv: TestServer, nonce: string) => srv.fetch('/api/v1/org/prove', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ nonce }) }).then(j);
    const nonce = 'abcdefghijklmnop0123';
    const proof = await ask(s, nonce);
    expect(await verify(key, s.origin, nonce, proof.body.signature)).toBe(true);
    // The answer is for this address only: it does not pass as an answer for another.
    expect(await verify(key, 'https://fake.example', nonce, proof.body.signature)).toBe(false);
    expect((await ask(s, 'short')).status).toBe(400);

    const fresh = new TestServer();
    expect((await j(await fresh.fetch('/.well-known/openote'))).body.key).toBeUndefined();
    expect((await ask(fresh, nonce)).status).toBe(404);
    const k = showRecoveryCode(newRecoveryCode());
    for (const l of await takeArchive(admin, k)) expect((await put(fresh, k, l)).status).toBe(200);
    expect((await j(await fresh.fetch('/.well-known/openote'))).body.key).toBe(key);
    expect(await verify(key, fresh.origin, nonce, (await ask(fresh, nonce)).body.signature)).toBe(true);
    // Another organisation's server cannot show the same key.
    const other = new TestServer();
    await other.setUp();
    expect((await j(await other.fetch('/.well-known/openote'))).body.key).not.toBe(key);
  });
});
