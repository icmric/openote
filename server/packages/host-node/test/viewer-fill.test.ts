// The Docker image's viewer folder is filled from the release's viewer zip (docs/server/27): a good zip
// ends up served under /web/, a wrong or empty one changes nothing.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
// @ts-expect-error plain script
import { fillViewer } from '../scripts/fill-viewer.mjs';
import { startHost } from './support.js';
import { webFolder } from '../src/web.js';

const dirs: string[] = [];
const tmp = () => { const d = fs.mkdtempSync(path.join(os.tmpdir(), 'openote-fill-')); dirs.push(d); return d; };
afterEach(() => { for (const d of dirs.splice(0)) fs.rmSync(d, { recursive: true, force: true }); });

function zipOf(files: Record<string, string>) {
  const src = tmp(), out = tmp();
  for (const [f, c] of Object.entries(files)) { fs.mkdirSync(path.dirname(path.join(src, f)), { recursive: true }); fs.writeFileSync(path.join(src, f), c); }
  const zip = path.join(out, 'openote-viewer-9.9.9.zip');
  execFileSync('zip', ['-qr', zip, '.'], { cwd: src });
  return zip;
}

describe('filling the Docker image viewer folder', () => {
  it('puts a good zip in place, keeps the folder notes, and the host then serves it', async () => {
    const into = tmp();
    fs.writeFileSync(path.join(into, 'README.md'), 'notes');
    fs.writeFileSync(path.join(into, 'old.js'), 'old');
    const zip = zipOf({ 'index.html': '<h1>viewer</h1>', 'main.dart.js': 'x' });
    const sums = path.join(tmp(), 'SHA256SUMS');
    fs.writeFileSync(sums, `${createHash('sha256').update(fs.readFileSync(zip)).digest('hex')}  openote-viewer-9.9.9.zip\n`);
    fillViewer({ zip, sums, into });
    expect(fs.existsSync(path.join(into, 'old.js'))).toBe(false);
    expect(fs.readFileSync(path.join(into, 'README.md'), 'utf8')).toBe('notes');
    expect(webFolder(into)).toBeDefined();
    const h = await startHost({ web: into });
    try {
      const r = await h.fetch('/web/');
      expect(r.status).toBe(200);
      expect(await r.text()).toContain('viewer');
    } finally { await h.stop(); fs.rmSync(h.data, { recursive: true, force: true }); }
  });

  it('refuses a zip that is not the listed one, or has no index.html, and changes nothing', () => {
    const into = tmp();
    fs.writeFileSync(path.join(into, 'keep.js'), 'keep');
    const good = zipOf({ 'index.html': 'x' });
    const sums = path.join(tmp(), 'SHA256SUMS');
    fs.writeFileSync(sums, `${'0'.repeat(64)}  openote-viewer-9.9.9.zip\n`);
    expect(() => fillViewer({ zip: good, sums, into })).toThrow(/signed list/);
    expect(() => fillViewer({ zip: zipOf({ 'other.txt': 'x' }), into })).toThrow(/index.html/);
    expect(fs.readFileSync(path.join(into, 'keep.js'), 'utf8')).toBe('keep');
  });
});
