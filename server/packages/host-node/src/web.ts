// The web viewer's files, from a folder on this machine (docs/server/27). Only files under that folder, by
// real path: a link inside it that points elsewhere is not followed.
import fs from 'node:fs';
import path from 'node:path';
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
  return {
    async get(rel) {
      try {
        const real = fs.realpathSync(path.join(root, rel));
        if (!real.startsWith(root + path.sep)) return null;
        const st = fs.statSync(real);
        if (!st.isFile()) return null;
        const body = new Uint8Array(await fs.promises.readFile(real));
        return { body, type: TYPES[path.extname(real).toLowerCase()] ?? 'application/octet-stream' };
      } catch {
        return null;
      }
    },
  };
}
