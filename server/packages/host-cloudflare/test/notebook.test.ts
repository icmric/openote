// Step 4a on Cloudflare's own runtime: push, catch-up and wait through real Durable Objects.
import { describe, expect, it } from 'vitest';
import { SELF } from 'cloudflare:test';
import { TestDevice } from '../../testkit/src/client.js';

const ORIGIN = 'https://notes.test.example';
const f = (path: string, init?: RequestInit) => SELF.fetch(ORIGIN + path, init);
const body = async (r: Response) => (await r.json()) as Record<string, any>;

describe('Cloudflare host, step 4a', () => {
  it('a teacher makes a space, pushes to Shared, and catches up from another device', async () => {
    const setup = await f('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ code: 'test-setup-token-not-secret', kind: 'school', name: 'Riverside', timeZone: 'Australia/Sydney', updatesTime: '00:00', adminName: 'Alex', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
    });
    const { code } = await body(setup);
    const admin = await TestDevice.make(f, ORIGIN);
    await admin.join(code, 'Alex');
    await admin.signIn();
    const space = await body(await admin.req('POST', '/api/v1/spaces', { name: 'Physics', color: 'teal', layout: 'class' }));
    const nbs = (await body(await admin.signIn())).notebooks as { id: string; kind: string }[];
    const shared = nbs.find((n) => n.kind === 'shared')!.id;
    expect(space.id).toBeTruthy();

    const waiting = admin.nb('GET', `/api/v1/n/${shared}/wait?pos=0&wait=5`);
    const ack = await body(await admin.push(shared, new TextEncoder().encode('{"op":"a"}\n'), { firstSeq: 1, ref: 3 }));
    expect(ack).toEqual({ t: 'ack', ref: 3, pos: 1 });
    expect(await body(await waiting)).toEqual({ pos: 1 });

    const got = await admin.since(shared);
    expect(got.frames.map((x) => x.header.t)).toEqual(['welcome', 'batch', 'caughtUp']);
    expect(new TextDecoder().decode(got.frames[1]!.body)).toBe('{"op":"a"}\n');
  });
});
