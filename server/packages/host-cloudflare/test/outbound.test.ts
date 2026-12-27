// The server's own outgoing calls, made with Cloudflare's real `fetch` (the places they reach are in
// vitest.config.ts). Workers reject `redirect: 'error'` before sending anything on our compatibility date,
// which only shows here: every other host accepts it.
import { describe, expect, it } from 'vitest';
import { discover } from '../../core/src/auth/oidc.js';
import { pollDevice, startDevice } from '../../core/src/offsite/oauth.js';
import { makeTarget, type Config } from '../../core/src/offsite/target.js';

const net = (u: string, i?: RequestInit) => fetch(u, i);
const place = (kind: Config['kind'], host: string) =>
  makeTarget({ kind, url: `https://${host}`, bucket: 'b', region: 'us-east-1', path: 'p', user: 'u', secret: 's' }, net, () => 1_800_000_000_000, {}, { id: 'gid', secret: 'gsecret' });

describe('outgoing calls on Cloudflare', () => {
  it.each(['s3', 'webdav'] as const)('a copy reaches a %s place', async (kind) => {
    await place(kind, 'place.test').put('set', 'x', new Uint8Array([1]));
    await place(kind, 'place.test').drop('set', 10);
  });
  it.each(['google', 'microsoft'] as const)('signs in to %s and puts, finds and removes a copy', async (kind) => {
    const app = { id: 'gid', secret: 'gsecret' };
    const code = await startDevice(net, kind, app);
    const got = await pollDevice(net, kind, app, code.deviceCode);
    if (got.state !== 'done') throw new Error(got.state);
    const t = makeTarget({ kind, url: '', bucket: '', region: '', path: '', user: '', secret: got.tokens.refresh }, net, () => Date.now(), {}, app);
    await t.put('openote-x', '000001.jsonl', new Uint8Array([1, 2, 3]));
    await t.put('openote-x', 'DONE', new Uint8Array([1]));
    expect(await t.sets(/^openote-/)).toEqual(['openote-x']);
    expect(await t.has('openote-x', 'DONE')).toBe(true);
    expect(await t.drop('openote-x', 10)).toBe(true);
    expect(await t.sets(/^openote-/)).toEqual([]);
  });
  it.each(['s3', 'webdav'] as const)('a copy never follows a %s place that sends it elsewhere', async (kind) => {
    await expect(place(kind, 'moved.test').put('set', 'x', new Uint8Array([1]))).rejects.toThrow();
  });
  it('sign-in reads its provider, and never follows one that sends it elsewhere', async () => {
    expect((await discover(net, 'https://place.test')).issuer).toBe('https://place.test');
    await expect(discover(net, 'https://moved.test')).rejects.toThrow('the provider answered 302');
  });
});
