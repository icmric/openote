// Step 5 on Cloudflare's own runtime: live sockets on hibernating Durable Objects.
import { describe, expect, it } from 'vitest';
import { SELF } from 'cloudflare:test';
import { TestDevice } from '../../testkit/src/client.js';

const ORIGIN = 'https://notes.test.example';
const f = (path: string, init?: RequestInit) => SELF.fetch(ORIGIN + path, init);
const body = async (r: Response) => (await r.json()) as Record<string, any>;

describe('Cloudflare host, step 5', () => {
  it('live: two devices of one person, hello, a push relayed, ping answered', async () => {
    const setup = await f('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ code: 'test-setup-token-not-secret', kind: 'school', name: 'Riverside', timeZone: 'Australia/Sydney', updatesTime: '00:00', adminName: 'Alex', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
    });
    const { code } = await body(setup);
    const admin = await TestDevice.make(f, ORIGIN);
    await admin.join(code, 'Alex');
    await admin.signIn();
    await admin.req('POST', '/api/v1/spaces', { name: 'Physics', color: 'teal', layout: 'class' });
    const nbs = (await body(await admin.signIn())).notebooks as { id: string; kind: string }[];
    const shared = nbs.find((n) => n.kind === 'shared')!.id;

    const add = await body(await admin.req('POST', '/api/v1/me/devices', {}));
    const second = await TestDevice.make(f, ORIGIN);
    expect((await second.join(add.code, 'Alex')).status).toBe(200);
    expect((await second.signIn()).status).toBe(200);

    const a = await admin.live(shared);
    a.json({ t: 'hello', have: 0, epoch: null, live: false });
    expect((await a.until('caughtUp')).map((m) => m.t)).toEqual(['welcome', 'caughtUp']);
    const b = await second.live(shared);
    b.json({ t: 'hello', have: 0, epoch: null, live: false });
    await b.until('caughtUp');

    const lines = new TextEncoder().encode('{"op":"a"}\n');
    const digest = btoa(String.fromCharCode(...new Uint8Array(await crypto.subtle.digest('SHA-256', lines)))).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
    a.frame({ t: 'push', ref: 1, log: admin.id, firstSeq: 1, lastSeq: 1, size: lines.length, codec: 'jsonl', digest, refs: [], keyId: null, nonce: null, import: false }, lines);
    expect(await a.next()).toEqual({ t: 'ack', ref: 1, pos: 1 });
    expect(await b.next()).toMatchObject({ t: 'batch', pos: 1, device: admin.id });
    b.json({ t: 'ping' });
    expect(await b.next()).toEqual({ t: 'pong' });
    a.close();
    b.close();
  });
});
