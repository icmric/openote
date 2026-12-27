// Puts the web viewer's files into packages/host-node/web-viewer/ before `docker build` (docs/server/27).
//   node scripts/fill-viewer.mjs <openote-viewer-X.zip> [--sums SHA256SUMS] [--into <folder>]
// With --sums the zip must match the digest listed there for its file name; the release pipeline passes the
// signed list. A zip without an index.html is refused, and nothing already in the folder is touched then.
import { createHash } from 'node:crypto';
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const KEEP = new Set(['.gitignore', '.gitkeep', 'README.md']);

export function fillViewer({ zip, sums, into }) {
  const bytes = fs.readFileSync(zip);
  if (sums) {
    const want = fs.readFileSync(sums, 'utf8').split('\n').map((l) => l.trim().split(/\s+/)).find((p) => p[1]?.replace(/^\*/, '') === path.basename(zip));
    const got = createHash('sha256').update(bytes).digest('hex');
    if (!want || want[0].toLowerCase() !== got) throw new Error(`${path.basename(zip)} does not match the signed list`);
  }
  const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'openote-viewer-'));
  try {
    execFileSync('unzip', ['-q', zip, '-d', tmp]);
    if (!fs.existsSync(path.join(tmp, 'index.html'))) throw new Error('the viewer zip has no index.html');
    fs.mkdirSync(into, { recursive: true });
    for (const f of fs.readdirSync(into)) if (!KEEP.has(f)) fs.rmSync(path.join(into, f), { recursive: true, force: true });
    for (const f of fs.readdirSync(tmp)) fs.cpSync(path.join(tmp, f), path.join(into, f), { recursive: true });
  } finally {
    fs.rmSync(tmp, { recursive: true, force: true });
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const a = process.argv.slice(2);
  const opt = (n) => (a.includes(n) ? a[a.indexOf(n) + 1] : undefined);
  const zip = a.find((x, i) => !x.startsWith('--') && !a[i - 1]?.startsWith('--'));
  if (!zip) throw new Error('usage: fill-viewer.mjs <zip> [--sums SHA256SUMS] [--into folder]');
  fillViewer({ zip, sums: opt('--sums'), into: opt('--into') ?? path.join(path.dirname(fileURLToPath(import.meta.url)), '..', 'web-viewer') });
  console.log('viewer files are in place');
}
