// Step 4b on Cloudflare's own runtime: a notebook seals into the No card store.
import { describe, expect, it } from 'vitest';
import { SELF, env, runDurableObjectAlarm } from 'cloudflare:test';
import { TestDevice } from '../../testkit/src/client.js';

const ORIGIN = 'https://notes.test.example';
const f = (path: string, init?: RequestInit) => SELF.fetch(ORIGIN + path, init);
const body = async (r: Response) => (await r.json()) as Record<string, any>;
const hex = async (b: Uint8Array) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', b as Uint8Array<ArrayBuffer>))].map((x) => x.toString(16).padStart(2, '0')).join('');

async function admin() {
  const setup = await f('/setup', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: JSON.stringify({ code: 'test-setup-token-not-secret', kind: 'school', name: 'Riverside', timeZone: 'Australia/Sydney', updatesTime: '00:00', adminName: 'Alex', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
  });
  const { code } = await body(setup);
  const a = await TestDevice.make(f, ORIGIN);
  await a.join(code, 'Alex');
  await a.signIn();
  await a.req('POST', '/api/v1/spaces', { name: 'Physics', color: 'teal', layout: 'class' });
  const nbs = (await body(await a.signIn())).notebooks as { id: string; kind: string }[];
  return { a, shared: nbs.find((n) => n.kind === 'shared')!.id };
}

describe('sealing on Cloudflare', () => {
  it('a notebook seals into it, and reads back the same', async () => {
    const { a, shared } = await admin();
    const sent: string[] = [];
    for (let i = 1; i <= 3; i++) {
      const b = new TextEncoder().encode(`{"n":${i},"x":"${'z'.repeat(500_000)}"}\n`);
      sent.push(await hex(b));
      expect((await body(await a.push(shared, b, { firstSeq: i }))).pos).toBe(i);
    }
    const stub = env.NOTEBOOK.get(env.NOTEBOOK.idFromName(shared));
    expect(await runDurableObjectAlarm(stub)).toBe(true);
    const first = await a.since(shared);
    expect(first.frames[1]!.header.t).toBe('segment');
    const all = await a.readAll(shared);
    expect(await Promise.all(all.batches.map((b) => hex(b.body)))).toEqual(sent);
  });
});
