// Step 4c on Cloudflare's own runtime: the No card store, sealing into it, and R2 through its binding.
import { describe, expect, it } from 'vitest';
import { SELF, env, runDurableObjectAlarm } from 'cloudflare:test';
import { TestDevice } from '../../testkit/src/client.js';
import { R2Blobs } from '../src/r2.js';
import { ObjectBlobs } from '../src/objects.js';

const ORIGIN = 'https://notes.test.example';
const f = (path: string, init?: RequestInit) => SELF.fetch(ORIGIN + path, init);
const body = async (r: Response) => (await r.json()) as Record<string, any>;
const hex = async (b: Uint8Array) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', b as Uint8Array<ArrayBuffer>))].map((x) => x.toString(16).padStart(2, '0')).join('');
const bytes = (n: number, seed = 1) => {
  const b = new Uint8Array(n);
  for (let i = 0; i < n; i++) b[i] = (i * 31 + seed + (i >> 10)) & 255;
  return b;
};
const stream = (b: Uint8Array) => new Response(b as Uint8Array<ArrayBuffer>).body!;
const read = async (s: ReadableStream<Uint8Array>) => new Uint8Array(await new Response(s).arrayBuffer());

async function admin() {
  const setup = await f('/setup', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: JSON.stringify({ code: 'test-setup-token-not-secret', kind: 'school', name: 'Riverside', timeZone: 'Australia/Sydney', updatesTime: '00:00', adminName: 'Alex', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
  });
  const { code } = await body(setup);
  const a = await TestDevice.make(f, ORIGIN);
  await a.join(code, 'Alex');
  await a.signIn();
  await a.req('POST', '/api/v1/spaces', { name: 'Physics', color: 'teal', layout: 'class' });
  const nbs = (await body(await a.signIn())).notebooks as { id: string; kind: string }[];
  return { a, shared: nbs.find((n) => n.kind === 'shared')!.id };
}

describe('the No card store (FileObject)', () => {
  it('keeps a file over several 1 MiB rows, serves ranges across them, replaces and deletes', async () => {
    const store = new ObjectBlobs({ FILESTORE: env.FILESTORE });
    const b = bytes(2.5 * 1024 * 1024);
    expect((await store.put('file/x/one', stream(b), b.length)).size).toBe(b.length);
    expect((await store.head('file/x/one'))?.size).toBe(b.length);
    expect(await hex(await read((await store.get('file/x/one'))!.body))).toBe(await hex(b));
    const across = await read((await store.get('file/x/one', { offset: 1024 * 1024 - 10, length: 20 }))!.body);
    expect([...across]).toEqual([...b.subarray(1024 * 1024 - 10, 1024 * 1024 + 10)]);
    await store.put('file/x/two', new Uint8Array([1, 2, 3]), 3);
    expect((await store.list('file/x/')).keys).toEqual(['file/x/one', 'file/x/two']);
    await expect(store.put('file/x/short', new Uint8Array([1, 2]), 5)).rejects.toThrow();
    expect(await store.head('file/x/short')).toBeNull();
    await store.delete(['file/x/one']);
    expect(await store.get('file/x/one')).toBeNull();
    expect((await store.list('file/x/')).keys).toEqual(['file/x/two']);
  });
});

describe('files through the server, on the No card store', () => {
  // About 20 MB through the runtime and a hash in JavaScript: slower than the 5 second default.
  it('a single upload and a resumable one, downloaded whole and in ranges', { timeout: 30_000 }, async () => {
    const { a, shared } = await admin();
    const one = bytes(3 * 1024 * 1024 + 5, 3);
    const oneId = await hex(one);
    expect((await a.putFile(shared, oneId, one)).status).toBe(201);
    const got = await a.getFile(shared, oneId);
    expect(await hex(new Uint8Array(await got.arrayBuffer()))).toBe(oneId);
    const r = await a.getFile(shared, oneId, 'bytes=1048570-1048589');
    expect(r.status).toBe(206);
    expect([...new Uint8Array(await r.arrayBuffer())]).toEqual([...one.subarray(1048570, 1048590)]);

    const PART = 8 * 1024 * 1024;
    const big = bytes(PART + 777, 5);
    const bigId = await hex(big);
    const u = (await body(await a.nb('POST', `/api/v1/n/${shared}/files/${bigId}/upload`, { size: big.length, mime: 'video/mp4' }))).upload;
    expect((await a.putPart(shared, bigId, u, 1, big.subarray(0, PART))).status).toBe(200);
    expect((await a.putPart(shared, bigId, u, 2, big.subarray(PART))).status).toBe(200);
    expect((await body(await a.nb('POST', `/api/v1/n/${shared}/files/${bigId}/upload/${u}/done`, {}))).stored).toBe(true);
    expect(await hex(new Uint8Array(await (await a.getFile(shared, bigId)).arrayBuffer()))).toBe(bigId);
  });
});

describe('R2, for a real school', () => {
  it('takes a stream of known length and serves ranges', async () => {
    const store = new R2Blobs(env.FILES);
    const b = bytes(100_000);
    const through = stream(b).pipeThrough(new TransformStream());
    expect((await store.put('file/r/one', through, b.length)).size).toBe(b.length);
    const part = await read((await store.get('file/r/one', { offset: 10, length: 5 }))!.body);
    expect([...part]).toEqual([...b.subarray(10, 15)]);
  });
});
