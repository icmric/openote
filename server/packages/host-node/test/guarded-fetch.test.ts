import { describe, expect, it } from 'vitest';
import { guardedFetch, guardedLookup, isPrivateAddress } from '../src/guarded-fetch.js';

describe('private addresses are recognised however they are written', () => {
  it.each(['127.0.0.1', '10.1.2.3', '192.168.1.1', '172.16.0.1', '172.31.255.255', '169.254.169.254', '100.64.0.1', '0.0.0.0', '::1', '::', 'fd00::1', 'fe80::1', '::ffff:10.0.0.1', '::ffff:7f00:1', '[::1]', 'not-an-address'])('%s is private', (a) => {
    expect(isPrivateAddress(a)).toBe(true);
  });
  it.each(['8.8.8.8', '1.1.1.1', '172.32.0.1', '2606:4700:4700::1111'])('%s is public', (a) => {
    expect(isPrivateAddress(a)).toBe(false);
  });
});

describe('a name that points at a private place is refused when connecting', () => {
  const answering = (...ips: string[]) =>
    ((_h: string, _o: unknown, cb: (e: null, a: { address: string; family: number }[]) => void) => cb(null, ips.map((address) => ({ address, family: address.includes(':') ? 6 : 4 })))) as never;
  const lookup = (...ips: string[]) => new Promise<unknown>((res) => guardedLookup(answering(...ips))('backup.example.org', {}, ((e: Error | null, a: unknown) => res(e ?? a)) as never));
  it('refuses a private answer', async () => {
    expect(await lookup('192.168.1.1')).toMatchObject({ code: 'EPRIVATE' });
  });
  it('refuses when any answer is private', async () => {
    expect(await lookup('93.184.216.34', '10.0.0.1')).toMatchObject({ code: 'EPRIVATE' });
  });
  it('lets a public answer through', async () => {
    expect(await lookup('93.184.216.34')).toBe('93.184.216.34');
  });
  it('refuses a number and plain http before any lookup', async () => {
    const f = guardedFetch();
    await expect(f('https://169.254.169.254/latest/meta-data')).rejects.toThrow('private address');
    await expect(f('https://[::1]/')).rejects.toThrow('private address');
    await expect(f('http://example.org/')).rejects.toThrow('https only');
  });
});
