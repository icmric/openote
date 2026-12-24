// A device that keeps trying wrong codes (10 §3.4) is blocked for a day by itself, and shown to the admins.
import { describe, expect, it } from 'vitest';
import { FakeMail, TestServer, type TestDevice } from '@openote/testkit';
import { j } from './fixtures.js';

const DAY = 86_400_000;
const IP = '198.51.100.9';

async function server() {
  const s = new TestServer();
  const { admin } = await s.setUp();
  const good = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.short as string;
  const look = async (d: TestDevice, code = '0000000', extra: object = {}) => {
    s.clock.advance(1); // the same signed request in the same millisecond would be a replay
    return j(await d.req('POST', '/api/v1/join/lookup', { code, publicKey: d.publicKey, label: 'Lab PC 4', platform: 'windows', ...extra }, { session: false }));
  };
  const plain = (code = '0000000', ip = IP) => s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code }), ip });
  const blocks = async () => {
    s.clock.advance(1);
    return (await j(await admin.req('GET', '/api/v1/org/limits'))).body.blocks;
  };
  return { s, admin, good, look, plain, blocks };
}

describe('a device that keeps guessing', () => {
  it('is blocked for a day after 10 wrong codes, and nobody else is', async () => {
    const { s, admin, good, look, blocks } = await server();
    const bad = await s.device();
    const friend = await s.device();
    for (let i = 0; i < 10; i++) expect((await look(bad)).status).toBe(404);
    const no = await look(bad, good);
    expect(no.body).toMatchObject({ error: 'rate_limited', reason: 'device' });
    expect(no.body.retryAfter).toBeGreaterThan(86_000);
    s.clock.advance(1);
    expect((await j(await bad.join(good, 'X'))).body).toMatchObject({ error: 'rate_limited', reason: 'device' });
    expect((await look(friend, good)).status).toBe(200);
    expect(await blocks()).toMatchObject([{ what: 'device', label: 'Lab PC 4', platform: 'windows', person: null, tries: 10, active: true }]);
    s.clock.advance(DAY - 60_000);
    expect((await look(bad, good)).status).toBe(429);
    s.clock.advance(60_000);
    expect((await look(bad, good)).status).toBe(200);
    await admin.signIn();
    expect(await blocks()).toMatchObject([{ active: false }]);
  });
  it('stays blocked through the daily clean-up', async () => {
    const { s, good, look } = await server();
    const bad = await s.device();
    for (let i = 0; i < 10; i++) await look(bad);
    for (let i = 0; i < 23; i++) {
      s.clock.advance(3_600_000);
      await s.runAlarms();
    }
    expect((await look(bad, good)).status).toBe(429);
  });
  it('does not use up its network: once blocked its tries count for nothing', async () => {
    const { s, look, plain, good } = await server();
    const bad = await s.device();
    for (let i = 0; i < 100; i++) await look(bad);
    expect((await plain(good)).status).toBe(200);
  });
  it('is not blocked for typing mistakes, or for a link', async () => {
    const { s, admin, look } = await server();
    const d = await s.device();
    for (let i = 0; i < 30; i++) expect((await look(d, '0000001')).body.reason).toBe('mistyped');
    for (let i = 0; i < 10; i++) await look(d);
    const link = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.link as string;
    s.clock.advance(1);
    expect((await d.req('POST', '/api/v1/join/lookup', { token: link.split('/j/')[1], publicKey: d.publicKey }, { session: false })).status).toBe(200);
  });
  it('cannot be faked to get another device blocked', async () => {
    const { s, good, look } = await server();
    const victim = await s.device();
    const bad = await s.device(victim.id); // the same id with a key of its own
    for (let i = 0; i < 12; i++) await look(bad);
    expect((await look(bad)).status).toBe(429);
    expect((await look(victim, good)).status).toBe(200);
  });
  it('is named by its person when signed in, whatever it says, and goes on syncing', async () => {
    const { s, admin, good, look, blocks } = await server();
    const d = await s.device();
    const asked = await j(await d.join(good, 'Sam', { label: 'Sam laptop' }));
    await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
    await d.signIn();
    for (let i = 0; i < 10; i++) await look(d, '0000000', { label: 'Someone else' });
    const seen = await blocks();
    expect(seen).toMatchObject([{ what: 'device', person: 'Sam', label: 'Sam laptop', platform: 'linux' }]);
    expect(seen[0].device).toBeUndefined();
    expect((await d.signIn()).status).toBe(200);
  });
  it('is not counted against its network when signed in here, nor stopped by its network', async () => {
    const { s, admin, good, look, plain } = await server();
    const ds: TestDevice[] = [];
    for (let i = 0; i < 5; i++) {
      const d = await s.device();
      const asked = await j(await d.join(good, `P${i}`));
      await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
      ds.push(d);
    }
    for (const d of ds) for (let i = 0; i < 9; i++) expect((await look(d)).status).toBe(404);
    // 45 wrong codes from the network these devices share, and a newcomer on it can still join.
    expect((await look(await s.device(), good)).status).toBe(200);
    for (let i = 0; i < 40; i++) await plain('0000000', '203.0.113.7');
    expect((await look(await s.device(), good)).status).toBe(429);
    expect((await look(ds[0]!, good)).status).toBe(200);
    // Signed out, it is a stranger again.
    await ds[1]!.signIn();
    expect((await ds[1]!.req('DELETE', `/api/v1/me/devices/${ds[1]!.id}`)).status).toBeLessThan(300);
    expect((await look(ds[1]!, good)).status).toBe(429);
  });
  it('can be let off by an admin alone, without lifting anything else', async () => {
    const { s, admin, good, look, plain, blocks } = await server();
    const bad = await s.device();
    for (let i = 0; i < 10; i++) await look(bad);
    for (let i = 0; i < 40; i++) await plain();
    expect((await admin.req('POST', '/api/v1/org/limits/clear', { device: 'x' })).status).toBe(400);
    const key = (await blocks()).find((b: { what: string }) => b.what === 'device').key;
    expect((await admin.req('POST', '/api/v1/org/limits/clear', { device: key })).status).toBe(200);
    expect((await look(bad, good)).status).toBe(200);
    expect((await plain(good)).status).toBe(429);
  });
  it('is described in the email', async () => {
    const s = new TestServer();
    const mail = new FakeMail();
    s.mailDial = mail.dial;
    const { admin } = await s.setUp();
    await admin.req('PUT', '/api/v1/org/mail', { address: 'me@mail.example', host: 'smtp.mail.example', port: 465, user: 'me@mail.example', secret: 'app password', to: ['me@mail.example'], lang: 'en' });
    const d = await s.device();
    for (let i = 0; i < 10; i++) {
      s.clock.advance(1);
      await d.req('POST', '/api/v1/join/lookup', { code: '0000000', publicKey: d.publicKey, label: 'visit evil.example', platform: 'windows' }, { session: false });
    }
    s.clock.advance(1000);
    await s.runAlarms();
    expect(mail.sent[1]!.body).toContain('10 wrong join codes came from one device: “visit evil example”, Windows, not signed in here, from 203.0.113.7. Blocked until ');
  });
});
