// Builds the Cloudflare Worker into the app (docs/server/16 §4), so Set up a server ▸ Cloudflare
// can upload it with no command line. Run `npm run bundle` in server/ after changing the server;
// CI fails when the copy in the app is not what this builds.
import crypto from 'node:crypto';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { HOST_DIR, say, wrangler } from './common.mjs';

const out = path.resolve(HOST_DIR, '../../../app/assets/server');
const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'openote-bundle-'));
const r = wrangler(['deploy', '--dry-run', '--minify', '--outdir', tmp], { capture: true });
if (!r.ok) {
  process.stdout.write(r.out);
  process.exit(1);
}
const js = fs.readFileSync(path.join(tmp, 'index.js'));
fs.rmSync(tmp, { recursive: true, force: true });
// The server's own version, as it says it at /status.
const version = /SERVER_VERSION = '([^']+)'/.exec(fs.readFileSync(path.resolve(HOST_DIR, '../core/src/version.ts'), 'utf8'))?.[1];
if (!version) throw new Error('no SERVER_VERSION in core/src/version.ts');
fs.mkdirSync(out, { recursive: true });
fs.writeFileSync(path.join(out, 'openote-server.js'), js);
fs.writeFileSync(
  path.join(out, 'openote-server.json'),
  JSON.stringify({ version, sha256: crypto.createHash('sha256').update(js).digest('hex'), size: js.length }, null, 2) + '\n',
);
say(`Built the server into the app: ${(js.length / 1024).toFixed(0)} KB`);

