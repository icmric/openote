// An archive is taken while people work (docs/server/05 §8.2a). Whatever changes between two of its pages,
// what comes out must go back in and work: every one of these once broke the restored server.
import nodeCrypto from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { TestDevice, TestServer, TEST_SECRETS } from '@openote/testkit';
import { newRecoveryCode, showRecoveryCode } from '../src/index.js';
import { SEAL } from '../src/notebook/seal.js';
import { j } from './fixtures.js';

const key = showRecoveryCode(newRecoveryCode());
const enc = new TextEncoder();
/** One batch of about `size` bytes that is valid JSON lines. */
const lineOf = (n: number, size: number) => enc.encode(`${JSON.stringify({ n, pad: 'x'.repeat(size) })}\n`);
const sha = (b: Uint8Array) => nodeCrypto.createHash('sha256').update(b).digest('hex');

async function take(admin: TestDevice, between: (page: number) => Promise<void> = async () => {}): Promise<unknown[]> {
  const lines: unknown[] = [];
  let cursor: unknown = null;
  for (let i = 0; i < 500; i++) {
    const r = await j(await admin.req('POST', '/api/v1/org/archive', { key, cursor }));
    expect(r.status, JSON.stringify(r.body)).toBe(200);
    lines.push(r.body.line);
    if (!r.body.next) return lines;
    cursor = r.body.next;
    await between(i);
  }
  throw new Error('no end');
}
async function putBack(lines: unknown[]): Promise<TestServer> {
  const s = new TestServer();
  for (const [i, line] of lines.entries()) {
    const r = await s.fetch('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, key, line }) }).then(j);
    expect(r.status, `page ${i + 1}: ${JSON.stringify(r.body)}`).toBe(200);
  }
  return s;
}
async function same(d: TestDevice, s: TestServer): Promise<TestDevice> {
  const out = await TestDevice.fromKeys((p, i) => s.fetch(p, i), s.origin, await d.saveKeys(), { now: () => s.clock.now() });
  expect((await out.signIn()).status).toBe(200);
  return out;
}
async function server(notebooks = 1) {
  const s = new TestServer();
  const { admin } = await s.setUp('Eric', 'Notes', 'personal');
  const ids: string[] = [];
  for (let i = 0; i < notebooks; i++) {
    const id = crypto.randomUUID();
    ids.push(id);
    expect((await admin.req('POST', '/api/v1/notebooks', { id, title: `Notebook ${i}`, kind: 'personal' })).status).toBe(201);
  }
  return { s, admin, ids: ids.sort() };
}

describe('an archive taken while people work', () => {
  it('writing goes on during it: the restored notebook takes new edits, and says truly how far each device got', async () => {
    const { admin, ids } = await server();
    const nb = ids[0]!;
    let seq = 0;
    const write = async (size: number) => expect((await admin.push(nb, lineOf(seq + 1, size), { firstSeq: ++seq })).status).toBe(200);
    for (let i = 0; i < 6; i++) await write(300_000);
    const lines = await take(admin, () => write(1000));
    const s2 = await putBack(lines);
    const back = await same(admin, s2);
    const got = await back.readAll(nb);
    // The server's word on what it holds is what a device goes by to send the rest.
    const sql = s2.sqlOf('notebook', nb);
    const held = sql.one<{ n: number }>('SELECT max(last_seq) AS n FROM batch')!.n;
    expect(sql.one<{ n: number }>('SELECT last_seq AS n FROM log')!.n).toBe(held);
    expect(got.batches.length).toBe(held);
    expect(held).toBeGreaterThanOrEqual(6);
    for (let n = held + 1; n <= seq + 3; n++) expect((await back.push(nb, lineOf(n, 10), { firstSeq: n })).status, `edit ${n}`).toBe(200);
  });

  it('a device that starts writing part-way does not break the restore', async () => {
    const { s, admin, ids } = await server();
    const nb = ids[0]!;
    for (let i = 1; i <= 6; i++) await admin.push(nb, lineOf(i, 300_000), { firstSeq: i });
    const c = await j(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' }));
    const lines = await take(admin, async (page) => {
      if (page !== 1) return;
      const kim = await s.device();
      await kim.join(c.body.code ?? c.body.short, 'Kim');
      await kim.signIn();
      expect((await kim.push(nb, lineOf(1, 10), { firstSeq: 1 })).status).toBe(200);
    });
    const back = await same(admin, await putBack(lines));
    expect((await back.push(nb, lineOf(7, 10), { firstSeq: 7 })).status).toBe(200);
  });

  it('a notebook made or deleted part-way does not stop it, and what is left opens', async () => {
    const { admin, ids } = await server(4);
    for (const id of ids) await admin.push(id, lineOf(1, 700_000), { firstSeq: 1 });
    const made = 'ffffffff-ffff-4fff-bfff-ffffffffffff';
    let did = false;
    const lines = await take(admin, async (page) => {
      if (page !== 1 || did) return;
      did = true;
      expect((await admin.req('DELETE', `/api/v1/notebooks/${ids[2]}`)).status).toBe(200);
      expect((await admin.req('DELETE', `/api/v1/notebooks/${ids[0]}`)).status).toBe(200);
      expect((await admin.req('POST', '/api/v1/notebooks', { id: made, title: 'New', kind: 'personal' })).status).toBe(201);
      expect((await admin.push(made, lineOf(1, 10), { firstSeq: 1 })).status).toBe(200);
    });
    expect(did).toBe(true);
    const back = await same(admin, await putBack(lines));
    const open = (await j(await back.signIn())).body.notebooks as { id: string }[];
    for (const id of [ids[1]!, ids[3]!]) {
      expect(open.map((n) => n.id)).toContain(id);
      expect((await back.readAll(id)).batches).toHaveLength(1);
    }
    for (const n of open) expect((await back.readAll(n.id)).batches.length, n.id).toBeGreaterThan(0);
  });

  it('sealing during it loses nothing', async () => {
    const { s, admin, ids } = await server();
    const nb = ids[0]!;
    for (let i = 1; i <= 12; i++) await admin.push(nb, lineOf(i, 300_000), { firstSeq: i });
    const lines = await take(admin, async (page) => {
      if (page !== 2) return;
      s.clock.advance(SEAL.delay + 1000);
      await s.runAlarms();
      expect(s.sqlOf('notebook', nb).one<{ n: number }>('SELECT count(*) AS n FROM segment')!.n).toBeGreaterThan(0);
    });
    const s2 = await putBack(lines);
    const back = await same(admin, s2);
    const seen = (await back.readAll(nb)) as { batches: unknown[] };
    expect(seen.batches.length + 0).toBeGreaterThan(0);
    expect(s2.sqlOf('notebook', nb).one<{ n: number }>('SELECT count(*) AS n FROM batch')!.n).toBe(12);
    for (const g of s2.sqlOf('notebook', nb).all<{ id: string }>('SELECT DISTINCT segment_id AS id FROM batch WHERE segment_id IS NOT NULL')) expect(s2.blobs.items.has(`seg/${nb}/${g.id}`)).toBe(true);
  });

  it('the largest edits come out in pages a server takes back, without holding many at once', async () => {
    const { admin, ids } = await server();
    const nb = ids[0]!;
    for (let i = 1; i <= 5; i++) expect((await admin.push(nb, lineOf(i, 1024 * 1024 - 100), { firstSeq: i })).status).toBe(200);
    const lines = await take(admin);
    for (const l of lines) expect(JSON.stringify(l).length).toBeLessThan(4 * 1024 * 1024);
    const back = await same(admin, await putBack(lines));
    expect((await back.readAll(nb)).batches).toHaveLength(5);
  });

  it('files come back whole at every size round a piece, including files put aside', async () => {
    const { s, admin, ids } = await server();
    const nb = ids[0]!;
    const files = [1, 256 * 1024 - 1, 256 * 1024, 256 * 1024 + 1, 512 * 1024, 1_300_001].map((n, i) => new Uint8Array(n).fill(i + 1));
    for (const f of files) expect((await admin.putFile(nb, sha(f), f, { mime: 'image/png' })).status).toBe(201);
    // One let go: its bytes stay 30 days, for an edit that takes it back.
    s.sqlOf('notebook', nb).run('INSERT INTO file_let_go (id, kind, mime, size, uploaded_by, created_at, let_go_at) SELECT id, kind, mime, size, uploaded_by, created_at, ? FROM file WHERE id = ?', s.clock.now(), sha(files[0]!));
    s.sqlOf('notebook', nb).run('DELETE FROM file WHERE id = ?', sha(files[0]!));
    const s2 = await putBack(await take(admin));
    const back = await same(admin, s2);
    for (const f of files.slice(1)) expect(sha(new Uint8Array(await (await back.getFile(nb, sha(f))).arrayBuffer()))).toBe(sha(f));
    expect(s2.blobs.items.has(`file/${nb}/${sha(files[0]!)}`)).toBe(true);
    // No pieces are left lying about.
    expect([...s2.blobs.items.keys()].filter((k) => k.startsWith('import-tmp/'))).toEqual([]);
  });
});
