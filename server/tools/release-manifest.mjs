// Writes the server's part of a release (docs/server/20-updates.md): update-server.json, which says
// which version the two build files are and how the Cloudflare one is uploaded, beside the files
// themselves. The release signs all three in SHA256SUMS with the same key as the app's downloads,
// and a server installs nothing that key did not sign.
//
//   node tools/release-manifest.mjs <out-dir>
//
// It takes the Cloudflare build from app/assets/server (checked against its own hash) and the Docker
// build from packages/host-node/dist (run `npm run bundle:node` first).
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { currentVersion, fingerprint, recorded } from './fingerprint.mjs';

const ROOT = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

/** The oldest server that can install this release itself: the first that could update at all
 * (0.2.0, built from v1.0.4 before launch). 0.1.0 servers are set up again from the app instead. */
export const MIN_SERVER = '0.2.0';

export const FILES = {
  manifest: 'update-server.json',
  cloudflare: 'update-server-cloudflare.js',
  docker: 'update-server-docker.mjs',
};

/** wrangler.jsonc without its comments. */
function wrangler() {
  const text = fs.readFileSync(path.join(ROOT, 'packages/host-cloudflare/wrangler.jsonc'), 'utf8');
  return JSON.parse(text.replace(/^\s*\/\/.*$/gm, '').replace(/,(\s*[}\]])/g, '$1'));
}

export function serverVersion() {
  const v = /SERVER_VERSION = '([0-9]+\.[0-9]+\.[0-9]+)'/.exec(fs.readFileSync(path.join(ROOT, 'packages/core/src/version.ts'), 'utf8'));
  if (!v) throw new Error('SERVER_VERSION not found in packages/core/src/version.ts');
  return v[1];
}

export function manifest() {
  const w = wrangler();
  return {
    server: serverVersion(),
    minServer: MIN_SERVER,
    // The day of this release (UTC), so admins can see how long ago an update came out.
    released: new Date().toISOString().slice(0, 10),
    cloudflare: {
      file: FILES.cloudflare,
      compatibilityDate: w.compatibility_date,
      migrations: w.migrations,
      bindings: w.durable_objects.bindings.map((b) => ({ type: 'durable_object_namespace', name: b.name, class_name: b.class_name })),
    },
    docker: { file: FILES.docker },
  };
}

export function write(out) {
  const m = manifest();
  // The same number must never mean different code: record this version (npm run fingerprint -- --record) when it goes out.
  const kept = recorded()[currentVersion()];
  if (kept === undefined) throw new Error(`Server ${m.server} is not recorded: run node tools/fingerprint.mjs --record and commit release-fingerprints.json`);
  if (kept !== fingerprint()) throw new Error(`The server code differs from what was released as ${m.server}: give it a new version in packages/core/src/version.ts`);
  const cf = fs.readFileSync(path.join(ROOT, '../app/assets/server/openote-server.js'));
  const about = JSON.parse(fs.readFileSync(path.join(ROOT, '../app/assets/server/openote-server.json'), 'utf8'));
  if (createHash('sha256').update(cf).digest('hex') !== about.sha256) throw new Error('app/assets/server/openote-server.js does not match its .json: run npm run bundle');
  if (about.version !== m.server) throw new Error(`app/assets/server is ${about.version}, the source is ${m.server}: run npm run bundle`);
  const docker = fs.readFileSync(path.join(ROOT, 'packages/host-node/dist/openote-server.mjs'));
  if (!docker.includes(`SERVER_VERSION = "${m.server}"`)) throw new Error('packages/host-node/dist is not this version: run npm run bundle:node');
  fs.mkdirSync(out, { recursive: true });
  fs.writeFileSync(path.join(out, FILES.cloudflare), cf);
  fs.writeFileSync(path.join(out, FILES.docker), docker);
  fs.writeFileSync(path.join(out, FILES.manifest), JSON.stringify(m, null, 2) + '\n');
  return m;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const out = process.argv[2];
  if (!out) {
    process.stderr.write('usage: node tools/release-manifest.mjs <out-dir>\n');
    process.exit(2);
  }
  const m = write(path.resolve(out));
  process.stdout.write(`Server ${m.server} for the release: ${Object.values(FILES).join(', ')}\n`);
}
