// The web viewer's files, from a folder on this machine (docs/server/27). Only files under that folder, by
// real path: a link inside it that points elsewhere is not followed.
import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
import zlib from 'node:zlib';
import type { WebFiles } from '@openote/core';

const TYPES: Record<string, string> = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.mjs': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.wasm': 'application/wasm',
  '.css': 'text/css; charset=utf-8',
  '.png': 'image/png',
  '.jpg': 'image/jpeg',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff2': 'font/woff2',
  '.txt': 'text/plain; charset=utf-8',
  '.map': 'application/json; charset=utf-8',
};

/** Null when [dir] is not a folder with an index.html: the host then carries no viewer. */
export function webFolder(dir: string | undefined): WebFiles | undefined {
  if (!dir) return undefined;
  let root: string;
  try {
    root = fs.realpathSync(dir);
    if (!fs.statSync(path.join(root, 'index.html')).isFile()) return undefined;
  } catch {
    return undefined;
  }
  // A file's tag and its compressed forms are worked out once, and again only when the file changes.
  const known = new Map<string, { key: string; etag: string; packed: Map<string, Uint8Array> }>();
  const SQUEEZE = new Set(['.html', '.js', '.mjs', '.json', '.wasm', '.css', '.svg', '.txt', '.map']);
  const sameTag = (header: string | undefined, etag: string) => !!header && header.split(',').some((t) => t.trim().replace(/^W\//, '') === etag);
  return {
    async get(rel, opts) {
      try {
        const real = fs.realpathSync(path.join(root, rel));
        if (!real.startsWith(root + path.sep)) return null;
        const st = fs.statSync(real);
        if (!st.isFile()) return null;
        const key = `${st.mtimeMs}:${st.size}`;
        let k = known.get(real);
        let body: Uint8Array | undefined;
        if (!k || k.key !== key) {
          body = new Uint8Array(await fs.promises.readFile(real));
          k = { key, etag: `"${createHash('sha256').update(body).digest('base64url').slice(0, 27)}"`, packed: new Map() };
          known.set(real, k);
        }
        if (sameTag(opts?.ifNoneMatch, k.etag)) return { notModified: true as const, etag: k.etag };
        body ??= new Uint8Array(await fs.promises.readFile(real));
        const type = TYPES[path.extname(real).toLowerCase()] ?? 'application/octet-stream';
        const ext = path.extname(real).toLowerCase();
        const want = (opts?.accept ?? '').split(',').map((t) => t.trim().split(';')[0]);
        const encoding = SQUEEZE.has(ext) && body.length > 1024 ? (want.includes('br') ? 'br' : want.includes('gzip') ? 'gzip' : undefined) : undefined;
        if (!encoding) return { body, type, etag: k.etag };
        let packed = k.packed.get(encoding);
        if (!packed) {
          packed = new Uint8Array(encoding === 'br' ? zlib.brotliCompressSync(body, { params: { [zlib.constants.BROTLI_PARAM_QUALITY]: 9 } }) : zlib.gzipSync(body, { level: 9 }));
          k.packed.set(encoding, packed);
        }
        return { body: packed, type, etag: k.etag, encoding };
      } catch {
        return null;
      }
    },
  };
}
