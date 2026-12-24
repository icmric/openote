// The server's own outgoing calls, made with Cloudflare's real `fetch` (the places they reach are in
// vitest.config.ts). Workers reject `redirect: 'error'` before sending anything on our compatibility date,
// which only shows here: every other host accepts it.
import { describe, expect, it } from 'vitest';
import { discover } from '../../core/src/auth/oidc.js';
import { makeTarget, type Config } from '../../core/src/offsite/target.js';

const net = (u: string, i?: RequestInit) => fetch(u, i);
const place = (kind: Config['kind'], host: string) =>
  makeTarget({ kind, url: `https://${host}`, bucket: 'b', region: 'us-east-1', path: 'p', user: 'u', secret: 's' }, net, () => 1_800_000_000_000);

describe('outgoing calls on Cloudflare', () => {
  it.each(['s3', 'webdav'] as const)('a copy reaches a %s place', async (kind) => {
    await place(kind, 'place.test').put('x', new Uint8Array([1]));
    await place(kind, 'place.test').remove(['x']);
  });
  it.each(['s3', 'webdav'] as const)('a copy never follows a %s place that sends it elsewhere', async (kind) => {
    await expect(place(kind, 'moved.test').put('x', new Uint8Array([1]))).rejects.toThrow();
  });
  it('sign-in reads its provider, and never follows one that sends it elsewhere', async () => {
    expect((await discover(net, 'https://place.test')).issuer).toBe('https://place.test');
    await expect(discover(net, 'https://moved.test')).rejects.toThrow('the provider answered 302');
  });
});
