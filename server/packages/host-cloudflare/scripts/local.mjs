// Runs the Openote server on your own computer with Cloudflare's runtime, no account needed
// (build plan 12 §7). Its data stays in server/packages/host-cloudflare/.wrangler/.
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { HOST_DIR, newSessionKey, newSetupToken, say, wrangler } from './common.mjs';

const vars = path.join(HOST_DIR, '.dev.vars');
if (!fs.existsSync(vars)) {
  fs.writeFileSync(vars, `SESSION_KEY=${newSessionKey()}\nSETUP_TOKEN=${newSetupToken()}\n`, { mode: 0o600 });
}
const token = fs.readFileSync(vars, 'utf8').match(/^SETUP_TOKEN=(.*)$/m)?.[1];

// --lan: other computers on this network can join, over plain http (a test only; a real server uses https).
const lan = process.argv.includes('--lan');
const lanAddresses = Object.values(os.networkInterfaces())
  .flat()
  .filter((n) => n && n.family === 'IPv4' && !n.internal && /^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)/.test(n.address))
  .map((n) => n.address);
const base = lan && lanAddresses[0] ? `http://${lanAddresses[0]}:8787` : 'http://localhost:8787';

say(`Openote server on this computer: ${base}`);
if (lan) {
  if (!lanAddresses.length) say('No home or school network address found; only this computer can reach it.');
  else if (lanAddresses.length > 1) say(`Other addresses this computer has: ${lanAddresses.slice(1).join(', ')}`);
  say('Other computers on this network use that address. Your firewall may ask to let Node through.');
  say('Plain http is allowed here because this is a test on your own network. Never use --lan for real notes.');
}
say(`Set it up (first time only): ${base}/setup?code=${token}`);
say('Open the setup link with this address, so the codes it gives carry it.');
say('Press Ctrl+C to stop. To start again from nothing, delete the .wrangler folder next to this script.');
say('');
wrangler(['dev', '--port', '8787', ...(lan ? ['--ip', '0.0.0.0', '--var', 'LAN_TEST:1'] : [])]);
