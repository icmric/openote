// Shared by the deploy and local scripts (build plan 12 §7).
import { spawnSync } from 'node:child_process';
import crypto from 'node:crypto';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

export const HOST_DIR = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

/** A new session key (spec 15 §4.3): `k1:` and 32 random bytes. */
export const newSessionKey = () => `k1:${crypto.randomBytes(32).toString('base64url')}`;

/** A new one-time setup code, long enough that guessing is hopeless. */
export const newSetupToken = () => crypto.randomBytes(24).toString('base64url');

/** Runs wrangler from this package, with its output shown or captured. */
export function wrangler(args, { input, capture = false } = {}) {
  const r = spawnSync(process.platform === 'win32' ? 'npx.cmd' : 'npx', ['wrangler', ...args], {
    cwd: HOST_DIR,
    input,
    encoding: 'utf8',
    stdio: [input === undefined ? 'inherit' : 'pipe', capture ? 'pipe' : 'inherit', capture ? 'pipe' : 'inherit'],
    shell: process.platform === 'win32',
  });
  return { ok: r.status === 0, out: `${r.stdout ?? ''}${r.stderr ?? ''}` };
}

export const say = (s = '') => console.log(s);
