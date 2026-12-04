// Runs the Openote server on your own computer with Cloudflare's runtime, no account needed
// (build plan 12 §7). Its data stays in server/packages/host-cloudflare/.wrangler/.
import fs from 'node:fs';
import path from 'node:path';
import { HOST_DIR, newSessionKey, newSetupToken, say, wrangler } from './common.mjs';

const vars = path.join(HOST_DIR, '.dev.vars');
if (!fs.existsSync(vars)) {
  fs.writeFileSync(vars, `SESSION_KEY=${newSessionKey()}\nSETUP_TOKEN=${newSetupToken()}\n`, { mode: 0o600 });
}
const token = fs.readFileSync(vars, 'utf8').match(/^SETUP_TOKEN=(.*)$/m)?.[1];

say('Openote server on this computer: http://localhost:8787');
say(`Set it up (first time only): http://localhost:8787/setup?code=${token}`);
say('Press Ctrl+C to stop. To start again from nothing, delete the .wrangler folder next to this script.');
say('');
wrangler(['dev', '--port', '8787']);
