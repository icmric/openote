// Builds the driver to run beside the built server (npm run bundle first). Prints where both are.
import { build } from 'esbuild';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const dist = path.join(here, 'dist');
fs.mkdirSync(dist, { recursive: true });
fs.copyFileSync(path.resolve(here, '../../../app/assets/server/openote-server.js'), path.join(dist, 'server.js'));
// Only what the test client uses of the core, not all of it.
const small = { name: 'small', setup: (b) => b.onResolve({ filter: /^@openote\/core$/ }, () => ({ path: path.resolve(here, 'core.ts') })) };
await build({ plugins: [small], entryPoints: [path.join(here, 'driver.ts')], outfile: path.join(dist, 'driver.js'), bundle: true, format: 'esm', target: 'es2022', minify: true, external: ['./server.js', 'cloudflare:workers'], logLevel: 'warning' });
console.log(`${dist}: driver.js ${fs.statSync(path.join(dist, 'driver.js')).size} bytes, server.js ${fs.statSync(path.join(dist, 'server.js')).size} bytes`);
