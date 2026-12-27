// The two servers as they are really run, for tests: the Node bundle as its own process, and the Cloudflare
// bundle in Cloudflare's own local runtime (wrangler dev). Each on a temporary folder it keeps between runs.
import { spawn, type ChildProcess } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { TEST_ENV } from './support.js';

const WRANGLER = path.resolve(import.meta.dirname, '../../../node_modules/.bin/wrangler');

export interface Program {
  origin: string;
  stop(): Promise<void>;
}

export async function startProgram(host: 'node' | 'cloudflare', bundle: string, data: string, port: number): Promise<Program> {
  const origin = `http://127.0.0.1:${port}`;
  const p =
    host === 'cloudflare'
      ? cloudflare(bundle, data, port)
      : spawn(process.execPath, [bundle], {
          env: { ...process.env, ...TEST_ENV, OPENOTE_ADDRESS: origin, OPENOTE_PORT: String(port), OPENOTE_DATA: data, OPENOTE_PROCESSES: '1', OPENOTE_TRUST_PROXY: 'false' },
          stdio: 'ignore',
        });
  const stop = async () => {
    if (p.exitCode !== null || p.signalCode !== null) return;
    const gone = new Promise((r) => p.once('exit', r));
    // wrangler starts the runtime as a program of its own: the whole group is stopped.
    if (host === 'cloudflare' && p.pid) process.kill(-p.pid, 'SIGTERM');
    else p.kill('SIGTERM');
    await gone;
  };
  for (let i = 0; i < 300; i++) {
    try {
      if ((await fetch(`${origin}/.well-known/openote`)).ok) return { origin, stop };
    } catch {
      /* not up yet */
    }
    await new Promise((r) => setTimeout(r, 100));
  }
  await stop();
  throw new Error('server did not start');
}

/** The Cloudflare build as a worker on this machine; `data` holds the config and the stored state. */
function cloudflare(bundle: string, data: string, port: number): ChildProcess {
  const cfg = path.join(data, 'wrangler.jsonc');
  fs.copyFileSync(bundle, path.join(data, 'worker.js'));
  fs.writeFileSync(
    cfg,
    JSON.stringify({
      name: 'openote-server',
      main: 'worker.js',
      compatibility_date: '2026-11-15',
      workers_dev: true,
      durable_objects: { bindings: [{ name: 'ORG', class_name: 'OrgObject' }, { name: 'NOTEBOOK', class_name: 'NotebookObject' }, { name: 'FILESTORE', class_name: 'FileObject' }] },
      migrations: [{ tag: 'v1', new_sqlite_classes: ['OrgObject', 'NotebookObject'] }, { tag: 'v2', new_sqlite_classes: ['FileObject'] }],
      vars: { FILE_STORE: 'objects' },
    }),
  );
  return spawn(WRANGLER, ['dev', '--config', cfg, '--port', String(port), '--persist-to', path.join(data, 'state'), '--var', `SESSION_KEY:${TEST_ENV.OPENOTE_SESSION_KEY}`, '--var', `SETUP_TOKEN:${TEST_ENV.OPENOTE_SETUP_TOKEN}`], {
    cwd: data,
    env: { ...process.env, WRANGLER_SEND_METRICS: 'false' },
    stdio: process.env.SHOW_SERVER ? 'inherit' : 'ignore',
    detached: true,
  });
}
