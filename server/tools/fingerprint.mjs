// A fingerprint of what the server is made of, kept for each version that was released
// (release-fingerprints.json), so a server whose code changed but whose version did not cannot go out:
// an update check says "nothing newer" and the change never reaches anyone (it happened once, with 1.0.0).
//
//   node tools/fingerprint.mjs            prints this source's fingerprint
//   node tools/fingerprint.mjs --record   records it for the current SERVER_VERSION (do this when releasing)
//   node tools/fingerprint.mjs <root>     the fingerprint of another checkout's server/ folder
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const HERE = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const PARTS = ['packages/core/src', 'packages/protocol/schemas', 'packages/host-node/src', 'packages/host-cloudflare/src', 'packages/host-cloudflare/wrangler.jsonc'];
const SKIP = /(^|\/)(node_modules|dist|\.[^/]*)(\/|$)|validators\.generated\./;

function files(root, rel) {
  const full = path.join(root, rel);
  if (!fs.existsSync(full)) return [];
  if (fs.statSync(full).isFile()) return [rel];
  return fs.readdirSync(full).flatMap((n) => (SKIP.test(`${rel}/${n}`) ? [] : files(root, `${rel}/${n}`)));
}

/** Path and content of every file the server is built from, line endings ignored. */
export function fingerprint(root = HERE) {
  const h = createHash('sha256');
  for (const rel of PARTS.flatMap((p) => files(root, p)).sort()) {
    h.update(`${rel}\n`);
    h.update(fs.readFileSync(path.join(root, rel), 'utf8').replace(/\r\n/g, '\n'));
  }
  return h.digest('hex');
}

export const RECORD = path.join(HERE, 'release-fingerprints.json');
export const recorded = () => JSON.parse(fs.readFileSync(RECORD, 'utf8'));
export const currentVersion = () => /SERVER_VERSION = '([0-9]+\.[0-9]+\.[0-9]+)'/.exec(fs.readFileSync(path.join(HERE, 'packages/core/src/version.ts'), 'utf8'))[1];

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const arg = process.argv[2];
  if (arg === '--record') {
    const r = recorded();
    const v = currentVersion();
    r[v] = fingerprint();
    fs.writeFileSync(RECORD, JSON.stringify(r, null, 2) + '\n');
    process.stdout.write(`Recorded ${v}\n`);
  } else {
    process.stdout.write(fingerprint(arg ? path.resolve(arg) : HERE) + '\n');
  }
}
