// What a few everyday things use on Cloudflare, as meter.ts counts it. A new, empty local server only:
//   wrangler dev --config packages/host-cloudflare/wrangler.jsonc tools/load/cloudflare/meter.ts --persist-to <new folder>
//   node measure.mjs http://127.0.0.1:<port> <setup code>
import { TestDevice } from '../../../packages/testkit/src/client.js';
import { fetcher, socketOf } from '../../../packages/host-node/test/support.js';

const [origin, token] = process.argv.slice(2) as [string, string];
if (!/^http:\/\/(127\.0\.0\.1|localhost):\d+$/.test(origin)) throw new Error('a server on this machine only');
const raw = fetcher(origin);
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
const use = async () => (await (await fetch(`${origin}/__meter`)).json()) as Record<string, number> & { most: unknown };
const j = async (r: Promise<Response>) => {
  const x = await r;
  const b = (await x.json()) as Record<string, never>;
  if (!x.ok) throw new Error(`${x.status} ${JSON.stringify(b)}`);
  return b as Record<string, any>;
};
async function measure(what: string, times: number, f: (i: number) => Promise<unknown>) {
  await sleep(500);
  await use();
  for (let i = 0; i < times; i++) await f(i);
  await sleep(500);
  const u = await use();
  const each = (n: number) => (n / times).toFixed(1).padStart(7);
  console.log(`${what.padEnd(34)} written ${each(u.rowsWritten!)}  read ${each(u.rowsRead!)}  requests ${each(u.requests!)}  messages ${each(u.messages!)}`);
}

const set = await j(fetch(`${origin}/setup`, { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify({ code: token, kind: 'organisation', name: 'Load test', timeZone: 'Australia/Sydney', updatesTime: '03:00', adminName: 'First', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }) }));
const admin = await TestDevice.make(raw, origin, { socketOf });
await j(admin.join(set.code as string, 'First'));
await j(admin.signIn());
const nb = crypto.randomUUID();
await j(admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Typing', kind: 'personal' }));

let seq = 0;
/** Edits as the app sends them: `lines` of them together, every `every` ms, for a minute. */
async function typing(every: number, lines: number) {
  for (const end = Date.now() + 60_000; Date.now() < end; await sleep(every)) {
    const body = Array.from({ length: lines }, (_, i) => `{"n":${seq + i + 1},"text":"${'typed words '.repeat(6)}"}\n`).join('');
    await j(admin.push(nb, new TextEncoder().encode(body), { firstSeq: seq + 1, lastSeq: seq + lines }));
    seq += lines;
  }
}
await measure('a minute of typing, someone watching', 1, () => typing(500, 1));
await measure('a minute of typing, alone', 1, () => typing(5000, 10));
await measure('sign in', 20, () => admin.signIn());
await measure('a challenge never used', 20, () => admin.req('POST', '/api/v1/session/challenge', { device: admin.id }, { sign: false, session: false }));
await measure('look at what waits', 20, () => j(admin.req('GET', '/api/v1/org/waiting', undefined, { sign: false })));
await measure('the two lists it replaces', 20, async () => {
  await j(admin.req('GET', '/api/v1/org/limits'));
  await j(admin.req('GET', '/api/v1/org/requests'));
});
process.exit(0);
