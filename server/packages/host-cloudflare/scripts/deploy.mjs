// Deploys the Openote server to your own Cloudflare account (build plan 12 §7).
//
// Run it on your own computer: `npm run deploy` in server/. It uses only what the Workers Free plan
// includes (a Worker and SQLite Durable Objects). It never turns on R2 or anything else that needs a
// payment card, and it never changes your plan.
import { newSessionKey, newSetupToken, say, wrangler } from './common.mjs';

const newSetup = process.argv.includes('--new-setup-code');

say('Openote server: deploy to your Cloudflare account');
say('');
say('This uses only free features: one Worker and SQLite Durable Objects. Files are kept in the');
say('Durable Objects themselves (the "No card" store), so R2 is not turned on.');
say('On the Workers Free plan, going over a daily limit makes requests fail until the next day.');
say('It never bills. If your account is on Workers Paid, usage over the included amounts is billed,');
say('so check your plan at https://dash.cloudflare.com under Workers & Pages before going on.');
say('');

const who = wrangler(['whoami'], { capture: true });
if (!who.ok || /not authenticated/i.test(who.out)) {
  say('You are not signed in to Cloudflare yet. Run this, then try again:');
  say('  npx wrangler login');
  process.exit(1);
}

say('Deploying...');
const dep = wrangler(['deploy'], { capture: true });
process.stdout.write(dep.out);
if (!dep.ok) {
  say('');
  say('The deploy did not finish. Nothing else was changed.');
  process.exit(1);
}
const url = dep.out.match(/https:\/\/[a-z0-9.-]+\.workers\.dev/i)?.[0];

let have = [];
const list = wrangler(['secret', 'list', '--format', 'json'], { capture: true });
try {
  have = JSON.parse(list.out.slice(list.out.indexOf('['))).map((s) => s.name);
} catch {
  /* none yet */
}

// The session key is made once. Making a new one would sign everyone out.
if (!have.includes('SESSION_KEY')) {
  say('Making the session key (once)...');
  if (!wrangler(['secret', 'put', 'SESSION_KEY'], { input: newSessionKey(), capture: true }).ok) process.exit(1);
}

let setupToken = null;
if (!have.includes('SETUP_TOKEN') || newSetup) {
  setupToken = newSetupToken();
  say('Making the setup code...');
  if (!wrangler(['secret', 'put', 'SETUP_TOKEN'], { input: setupToken, capture: true }).ok) process.exit(1);
}

say('');
say('Done.');
if (url) say(`Your server: ${url}`);
if (setupToken) {
  say('');
  say('Open this link to set it up (it works once, until setup is finished):');
  say(`  ${url ?? '<your server>'}/setup?code=${setupToken}`);
  say('Keep it to yourself: whoever opens it first becomes the admin.');
} else {
  say('Setup code unchanged. If you lost the setup link before finishing setup, run:');
  say('  npm run deploy -- --new-setup-code');
}
say('');
say('Then try it from the command line: see server/packages/host-cloudflare/README.md, "Try it".');
