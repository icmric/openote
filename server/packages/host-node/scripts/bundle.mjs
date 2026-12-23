// Builds the Node host into one file, `dist/openote-server.mjs`, with ws inside it: the Docker image
// needs Node and this file only. esbuild comes with wrangler.
import { build } from 'esbuild';
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
export const OUT = path.resolve(here, '../dist/openote-server.mjs');

export async function bundle() {
  await build({
    entryPoints: [path.resolve(here, '../src/bin.ts')],
    outfile: OUT,
    bundle: true,
    platform: 'node',
    format: 'esm',
    target: 'node22',
    // ws asks for these optional speed-ups; it works without them.
    external: ['bufferutil', 'utf-8-validate'],
    // ws is CommonJS: give it the require it expects.
    banner: { js: "import { createRequire as __openoteRequire } from 'node:module'; const require = __openoteRequire(import.meta.url);" },
    logLevel: 'warning',
  });
  return OUT;
}

// With --app the program is also copied into the app (app/assets/server), where Set up a server runs it in a
// stock Node container: no image has to be published for that. CI fails when the copy is not what this builds.
async function intoApp() {
  const file = await bundle();
  const js = fs.readFileSync(file);
  const app = path.resolve(here, '../../../../app/assets/server');
  const version = /SERVER_VERSION = '([^']+)'/.exec(fs.readFileSync(path.resolve(here, '../../core/src/version.ts'), 'utf8'))?.[1];
  if (!version) throw new Error('no SERVER_VERSION in core/src/version.ts');
  fs.mkdirSync(app, { recursive: true });
  fs.writeFileSync(path.join(app, 'openote-server-node.mjs'), js);
  fs.writeFileSync(
    path.join(app, 'openote-server-node.json'),
    JSON.stringify({ version, sha256: crypto.createHash('sha256').update(js).digest('hex'), size: js.length }, null, 2) + '\n',
  );
  console.log(`Built the Docker server into the app: ${(js.length / 1024).toFixed(0)} KB`);
}

if (process.argv[1] === fileURLToPath(import.meta.url)) await (process.argv.includes('--app') ? intoApp() : bundle());
