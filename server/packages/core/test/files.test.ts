// Step 4c: files (spec 15 §9; build plan 12 §13).
import { describe, expect, it } from 'vitest';
import nodeCrypto from 'node:crypto';
import { validate } from '@openote/protocol';
import type { TestDevice } from '@openote/testkit';
import { Sha256 } from '../src/util/sha256.js';
import { aClass, j, notebooks } from './fixtures.js';

const idOf = async (d: TestDevice, kind: string) => (await notebooks(d)).find((n) => n.kind === kind)!.id;
const sha = (b: Uint8Array) => nodeCrypto.createHash('sha256').update(b).digest('hex');
const bytes = (n: number, seed = 1) => {
  const b = new Uint8Array(n);
  for (let i = 0; i < n; i++) b[i] = (i * 31 + seed) & 255;
  return b;
};

async function setUp() {
  const c = await aClass();
  const sam = await c.student('Sam Lee');
  return { ...c, sam, part: await idOf(sam, 'part'), material: await idOf(sam, 'material') };
}

describe('streamed SHA-256', () => {
  it('matches the standard at every block boundary and in odd pieces', () => {
    for (const n of [0, 1, 55, 56, 63, 64, 65, 119, 120, 1000, 70_000]) {
      const b = bytes(n, n);
      const h = new Sha256();
      for (let i = 0; i < n; ) {
        const k = Math.min(n - i, 1 + (i % 97));
        h.update(b.subarray(i, i + k));
        i += k;
      }
      expect(Buffer.from(h.digest()).toString('hex')).toBe(sha(b));
    }
  });
});

describe('single uploads (spec §9.1)', () => {
  it('stores a blob under its hash, answers missing, and downloads it safely', async () => {
    const { sam, part, teacher } = await setUp();
    const b = bytes(5000);
    const id = sha(b);
    const before = await j(await sam.nb('POST', `/api/v1/n/${part}/files/missing`, { ids: [id] }));
    expect(before.body).toEqual({ missing: [id] });
    expect(validate('http', 'filesMissing', before.body)).toEqual([]);
    expect((await sam.putFile(part, id, b)).status).toBe(201);
    expect((await j(await sam.nb('POST', `/api/v1/n/${part}/files/missing`, { ids: [id] }))).body).toEqual({ missing: [] });
    // Again: not an error, changes nothing.
    expect((await j(await sam.putFile(part, id, b))).body).toEqual({ id, stored: false });
    const got = await teacher.getFile(part, id);
    expect(got.status).toBe(200);
    expect(got.headers.get('Content-Disposition')).toBe('attachment');
    expect(got.headers.get('Content-Security-Policy')).toBe("sandbox; default-src 'none'");
    expect(got.headers.get('X-Content-Type-Options')).toBe('nosniff');
    expect(sha(new Uint8Array(await got.arrayBuffer()))).toBe(id);
  });

  // Issue #117: a teacher hands out a Word worksheet the way it is, never a copy turned into something else.
  it.each([
    ['Word', 'application/vnd.openxmlformats-officedocument.wordprocessingml.document'],
    ['PowerPoint', 'application/vnd.openxmlformats-officedocument.presentationml.presentation'],
    ['PDF', 'application/pdf'],
    ['a type nobody has heard of', 'application/x-something.new+zip'],
  ])('hands out %s byte for byte, with its type, to a student who may only read', async (_name, mime) => {
    const { sam, teacher, material } = await setUp();
    const b = new Uint8Array([0x50, 0x4b, 3, 4, ...bytes(40_000, 9)]);
    const id = sha(b);
    expect((await teacher.putFile(material, id, b, { mime })).status).toBe(201);
    const got = await sam.getFile(material, id);
    expect(got.status).toBe(200);
    expect(got.headers.get('Content-Type')).toBe(mime);
    expect(got.headers.get('Content-Disposition')).toBe('attachment');
    expect(Buffer.from(await got.arrayBuffer()).equals(Buffer.from(b))).toBe(true);
    // A student cannot swap the worksheet for another file.
    const other = bytes(100, 4);
    expect((await sam.putFile(material, sha(other), other, { mime })).status).toBe(403);
  });

  it('refuses a blob whose bytes do not match its id, and keeps nothing', async () => {
    const { sam, part, s } = await setUp();
    const id = sha(bytes(100));
    expect((await j(await sam.putFile(part, id, bytes(100, 2)))).body.error).toBe('digest_mismatch');
    expect([...s.blobs.items.keys()].filter((k) => k.startsWith('file/'))).toEqual([]);
    expect((await sam.getFile(part, id)).status).toBe(404);
  });

  it('checks the bytes of a hash-shaped id even when the hash header is left off', async () => {
    const { sam, part, s } = await setUp();
    const id = sha(bytes(100));
    expect((await j(await sam.putFile(part, id, bytes(100, 2), { blob: false }))).body.error).toBe('digest_mismatch');
    expect([...s.blobs.items.keys()].filter((k) => k.startsWith('file/'))).toEqual([]);
    expect((await sam.putFile(part, id, bytes(100), { blob: false })).status).toBe(201);
  });

  it('a media file is kept under its name; size must match Content-Length', async () => {
    const { sam, part } = await setUp();
    expect((await sam.putFile(part, 'clip-1.mp4', bytes(300), { blob: false, mime: 'video/mp4' })).status).toBe(201);
    const got = await sam.getFile(part, 'clip-1.mp4');
    expect(got.headers.get('Content-Type')).toBe('video/mp4');
    expect((await j(await sam.putFile(part, 'short.bin', bytes(10), { blob: false, length: 20 }))).body.error).toBe('bad_request');
    // A path that climbs out never reaches a file route.
    expect((await sam.putFile(part, '..', bytes(10), { blob: false })).status).toBe(404);
    expect((await sam.putFile(part, 'a b', bytes(10), { blob: false })).status).toBe(400);
  });

  it('needs write: a student cannot upload to Class material; reading is fine', async () => {
    const { sam, teacher, material } = await setUp();
    const b = bytes(64);
    expect((await j(await sam.putFile(material, sha(b), b))).body.error).toBe('forbidden');
    expect((await teacher.putFile(material, sha(b), b)).status).toBe(201);
    expect((await sam.getFile(material, sha(b))).status).toBe(200);
  });

  it('over 50 MiB is too large for a single upload', async () => {
    const { sam, part } = await setUp();
    const r = await j(await sam.putFile(part, 'big.bin', bytes(10), { blob: false, length: 50 * 1024 * 1024 + 1 }));
    expect(r.body).toMatchObject({ error: 'too_large', limit: 50 * 1024 * 1024 });
  });
});

describe('ranges (spec §9.1)', () => {
  it('serves one range, a suffix, and 416 outside the file', async () => {
    const { sam, part } = await setUp();
    const b = bytes(1000);
    const id = sha(b);
    await sam.putFile(part, id, b);
    const r = await sam.getFile(part, id, 'bytes=100-199');
    expect(r.status).toBe(206);
    expect(r.headers.get('Content-Range')).toBe('bytes 100-199/1000');
    expect([...new Uint8Array(await r.arrayBuffer())]).toEqual([...b.subarray(100, 200)]);
    const tail = await sam.getFile(part, id, 'bytes=-10');
    expect(tail.headers.get('Content-Range')).toBe('bytes 990-999/1000');
    expect((await sam.getFile(part, id, 'bytes=990-')).headers.get('Content-Length')).toBe('10');
    const bad = await sam.getFile(part, id, 'bytes=1000-');
    expect(bad.status).toBe(416);
    expect(bad.headers.get('Content-Range')).toBe('bytes */1000');
  });
});

describe('resumable uploads (spec §9.1)', () => {
  it('parts in any order, resumed after a drop, joined and checked', async () => {
    const { sam, part, s } = await setUp();
    const PART = 8 * 1024 * 1024;
    const b = bytes(PART * 2 + 1234, 9);
    const id = sha(b);
    const start = await j(await sam.nb('POST', `/api/v1/n/${part}/files/${id}/upload`, { size: b.length, mime: 'image/png' }));
    expect(start.status).toBe(201);
    expect(validate('http', 'upload', start.body)).toEqual([]);
    const u = start.body.upload;
    expect((await sam.putPart(part, id, u, 3, b.subarray(PART * 2))).status).toBe(200);
    expect((await sam.putPart(part, id, u, 1, b.subarray(0, PART))).status).toBe(200);
    // A part of the wrong size is refused.
    expect((await j(await sam.putPart(part, id, u, 2, b.subarray(PART, PART + 10)))).body.error).toBe('bad_request');
    const have = await j(await sam.nb('GET', `/api/v1/n/${part}/files/${id}/upload/${u}`));
    expect(have.body).toEqual({ parts: [1, 3] });
    expect((await j(await sam.nb('POST', `/api/v1/n/${part}/files/${id}/upload/${u}/done`, {}))).body.error).toBe('bad_request');
    expect((await sam.putPart(part, id, u, 2, b.subarray(PART, PART * 2))).status).toBe(200);
    expect((await j(await sam.nb('POST', `/api/v1/n/${part}/files/${id}/upload/${u}/done`, {}))).body).toEqual({ id, stored: true });
    expect(sha(new Uint8Array(await (await sam.getFile(part, id)).arrayBuffer()))).toBe(id);
    expect([...s.blobs.items.keys()].filter((k) => k.startsWith('upload/'))).toEqual([]);
  });

  it('a joined file that does not match its id is refused and removed', async () => {
    const { sam, part, s } = await setUp();
    const b = bytes(1000);
    const id = sha(bytes(1000, 5));
    const u = (await j(await sam.nb('POST', `/api/v1/n/${part}/files/${id}/upload`, { size: b.length, mime: 'image/png' }))).body.upload;
    await sam.putPart(part, id, u, 1, b);
    expect((await j(await sam.nb('POST', `/api/v1/n/${part}/files/${id}/upload/${u}/done`, {}))).body.error).toBe('digest_mismatch');
    expect(s.blobs.items.has(`file/${part}/${id}`)).toBe(false);
  });

  it("someone else's upload is not found", async () => {
    const { sam, part, teacher } = await setUp();
    const b = bytes(10);
    const id = sha(b);
    const u = (await j(await sam.nb('POST', `/api/v1/n/${part}/files/${id}/upload`, { size: 10, mime: 'image/png' }))).body.upload;
    // A lead only reads a member's notebook now, so the refusal comes before the upload is even looked for.
    expect((await teacher.putPart(part, id, u, 1, b)).status).toBe(403);
  });
});
