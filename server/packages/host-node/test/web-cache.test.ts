// A returning visitor should download almost nothing (docs/server/27): files carry a tag and are answered 304
// while unchanged, the big ones go out compressed, and the fonts (named by their content) are kept for good.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import http from 'node:http';
import zlib from 'node:zlib';
import { afterEach, describe, expect, it } from 'vitest';
import { startHost } from './support.js';

const dirs: string[] = [];
afterEach(() => { for (const d of dirs.splice(0)) fs.rmSync(d, { recursive: true, force: true }); });

async function withViewer(body: (h: Awaited<ReturnType<typeof startHost>>, dir: string) => Promise<void>) {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'openote-cache-'));
  dirs.push(dir);
  fs.mkdirSync(path.join(dir, 'fonts'));
  fs.writeFileSync(path.join(dir, 'index.html'), '<h1>viewer</h1>');
  fs.writeFileSync(path.join(dir, 'main.dart.js'), 'var a = 1;\n'.repeat(5000));
  fs.writeFileSync(path.join(dir, 'fonts', 'f.woff2'), 'font');
  const h = await startHost({ web: dir });
  dirs.push(h.data);
  try { await body(h, dir); } finally { await h.stop(); }
}
// Node's fetch decodes and hides the encoding; this reads the bytes as sent.
const raw = (h: { origin: string }, p: string, headers: Record<string, string> = {}) =>
  new Promise<{ status: number; headers: { get(n: string): string | null }; arrayBuffer(): Promise<ArrayBuffer> }>((resolve, reject) => {
    http.get(h.origin + p, { headers: { 'Accept-Encoding': 'identity', ...headers } }, (res) => {
      const parts: Buffer[] = [];
      res.on('data', (c) => parts.push(c));
      res.on('end', () => {
        const buf = Buffer.concat(parts);
        resolve({ status: res.statusCode ?? 0, headers: { get: (n) => { const v = res.headers[n.toLowerCase()]; return v === undefined ? null : String(v); } }, arrayBuffer: async () => buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.length) as ArrayBuffer });
      });
    }).on('error', reject);
  });

describe('web viewer caching', () => {
  it('tags every file and answers 304 to a matching tag, a few bytes instead of the file', async () => {
    await withViewer(async (h) => {
      const first = await raw(h, '/web/main.dart.js');
      const etag = first.headers.get('ETag')!;
      expect(etag).toMatch(/^"[A-Za-z0-9_-]{27}"$/);
      expect(first.headers.get('Cache-Control')).toBe('no-cache');
      const again = await raw(h, '/web/main.dart.js', { 'If-None-Match': etag });
      expect(again.status).toBe(304);
      expect((await again.arrayBuffer()).byteLength).toBe(0);
      expect(again.headers.get('ETag')).toBe(etag);
      expect((await raw(h, '/web/main.dart.js', { 'If-None-Match': '"other"' })).status).toBe(200);
    });
  });

  it('a changed file gets a new tag', async () => {
    await withViewer(async (h, dir) => {
      const before = (await raw(h, '/web/index.html')).headers.get('ETag');
      await new Promise((r) => setTimeout(r, 20)); // sleep-ok: file times differ
      fs.writeFileSync(path.join(dir, 'index.html'), '<h1>viewer 2</h1>');
      const after = await raw(h, '/web/index.html', { 'If-None-Match': before! });
      expect(after.status).toBe(200);
      expect(after.headers.get('ETag')).not.toBe(before);
    });
  });

  it('sends scripts compressed when the browser takes it, and plain otherwise', async () => {
    await withViewer(async (h) => {
      const plain = await raw(h, '/web/main.dart.js');
      const full = Buffer.from(await plain.arrayBuffer());
      expect(plain.headers.get('Content-Encoding')).toBeNull();
      const br = await raw(h, '/web/main.dart.js', { 'Accept-Encoding': 'br, gzip' });
      expect(br.headers.get('Content-Encoding')).toBe('br');
      expect(br.headers.get('Vary')).toBe('Accept-Encoding');
      const packed = Buffer.from(await br.arrayBuffer());
      expect(packed.length).toBeLessThan(full.length / 10);
      expect(zlib.brotliDecompressSync(packed).equals(full)).toBe(true);
      const gz = await raw(h, '/web/main.dart.js', { 'Accept-Encoding': 'gzip' });
      expect(gz.headers.get('Content-Encoding')).toBe('gzip');
      expect(zlib.gunzipSync(Buffer.from(await gz.arrayBuffer())).equals(full)).toBe(true);
      // a tiny file is not worth compressing
      expect((await raw(h, '/web/index.html', { 'Accept-Encoding': 'br' })).headers.get('Content-Encoding')).toBeNull();
    });
  });

  it('keeps fonts for a year', async () => {
    await withViewer(async (h) => {
      expect((await raw(h, '/web/fonts/f.woff2')).headers.get('Cache-Control')).toBe('public, max-age=31536000, immutable');
    });
  });
});
