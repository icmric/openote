// Builds the Node host into one file, `dist/openote-server.mjs`, with ws inside it: the Docker image
// needs Node and this file only. esbuild comes with wrangler.
import { build } from 'esbuild';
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
    legalComments: 'external',
    logLevel: 'warning',
  });
  return OUT;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) await bundle();
