// Backups that take longer than an app waits for an answer (docs/server/05 §5).
import { afterEach, describe, expect, it, vi } from 'vitest';
import type { Backups } from '../src/ports.js';
import { TestServer } from '@openote/testkit';
import { j } from './fixtures.js';

afterEach(() => vi.useRealTimers());

type Restored = Awaited<ReturnType<Backups['restore']>>;
/** A host whose backups finish when the test says so. */
function slow() {
  let made: (() => void) | null = null;
  let opened: ((r: Restored) => void) | null = null;
  let kept = '';
  const b = {
    last: async () => null,
    list: async () => [{ name: 'nightly-20261222-020000', at: 1, encrypted: true }],
    key: async () => ({ set: true, createdAt: 1 }),
    makeKey: async () => 'KEY',
    keepAudit: async (t: string) => void (kept = t),
    takeAudit: () => null,
    now: () => new Promise((resolve) => (made = () => resolve({ ok: true, at: 2 }))),
    restore: () => new Promise<Restored>((resolve) => (opened = resolve)),
  } as unknown as Backups;
  return { b, finishBackup: () => made!(), finishRestore: (r: Restored) => opened!(r), kept: () => kept };
}
const RESTORE = { name: 'nightly-20261222-020000', key: 'K', confirm: 'Home' };

describe('long backups', () => {
  it('answers that it is under way, refuses a second one, and says when it is over', async () => {
    const s = new TestServer();
    const host = slow();
    s.backups = host.b;
    const { admin } = await s.setUp('Sam', 'Home', 'personal');
    s.clock.advance(1);
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
    const asked = admin.req('POST', '/api/v1/org/backups/now', {});
    await vi.waitFor(() => expect(vi.getTimerCount()).toBeGreaterThan(0), { interval: 1 });
    await vi.advanceTimersByTimeAsync(20_000);
    expect((await j(await asked)).body).toMatchObject({ running: 'backup' });
    vi.useRealTimers();
    s.clock.advance(1);
    expect((await admin.req('POST', '/api/v1/org/backups/now', {})).status).toBe(503);
    expect((await admin.req('POST', '/api/v1/org/backups/restore', RESTORE)).status).toBe(503);
    host.finishBackup();
    await vi.waitFor(async () => {
      s.clock.advance(1);
      expect((await j(await admin.req('GET', '/api/v1/org/backups'))).body.running).toBeNull();
    });
  });

  it('a restore that turns out bad after its answer is told on the next look, and the log says so', async () => {
    const s = new TestServer();
    const host = slow();
    s.backups = host.b;
    const { admin } = await s.setUp('Sam', 'Home', 'personal');
    s.clock.advance(1);
    vi.useFakeTimers({ toFake: ['setTimeout', 'clearTimeout'] });
    const asked = admin.req('POST', '/api/v1/org/backups/restore', RESTORE);
    await vi.waitFor(() => expect(vi.getTimerCount()).toBeGreaterThan(0), { interval: 1 });
    await vi.advanceTimersByTimeAsync(20_000);
    const r = await j(await asked);
    expect([r.status, r.body]).toEqual([202, { ok: true, restarting: true, opening: true }]);
    vi.useRealTimers();
    s.clock.advance(1);
    expect((await j(await admin.req('GET', '/api/v1/org/backups'))).body).toMatchObject({ running: 'restore', restoreFailed: false });
    host.finishRestore({ ok: false, problem: 'backup', message: 'damaged' });
    await vi.waitFor(async () => {
      s.clock.advance(1);
      expect((await j(await admin.req('GET', '/api/v1/org/backups'))).body).toMatchObject({ running: null, restoreFailed: true });
    });
    expect(host.kept()).toBe('');
    s.clock.advance(1);
    const log = (await j(await admin.req('GET', '/api/v1/org/audit'))).body;
    expect(JSON.stringify(log)).toContain('server.restore-failed');
  });

  it('says when the first backup is due until there is one, in the owner\'s time zone', async () => {
    const s = new TestServer();
    const host = slow();
    s.backups = host.b;
    const { admin } = await s.setUp('Sam', 'Home', 'personal');
    const got = (await j(await admin.req('GET', '/api/v1/org/backups'))).body as { time: string; firstDue: number | null; timeZone: string; zoneOffset: number };
    // Due at the set time of day, after the server was set up and within a day of it.
    expect(got.time).toBe('02:00');
    expect(got.firstDue).toBeGreaterThan(s.clock.now());
    expect(got.firstDue! - s.clock.now()).toBeLessThanOrEqual(24 * 3600 * 1000);
    const zone = (s.sqlOf('org', 'org').one('SELECT time_zone AS z FROM org') as { z: string }).z;
    const clock = new Intl.DateTimeFormat('en-GB', { timeZone: zone, hourCycle: 'h23', hour: '2-digit', minute: '2-digit' }).format(got.firstDue!);
    expect(clock).toBe('02:00');
    // It names the zone and how far ahead of UTC it is now, for "2am Sydney time".
    expect(got.timeZone).toBe(zone);
    const wall = new Intl.DateTimeFormat('en-GB', { timeZone: zone, hourCycle: 'h23', hour: 'numeric', minute: 'numeric' }).formatToParts(s.clock.now());
    const local = Number(wall.find((x) => x.type === 'hour')!.value) * 60 + Number(wall.find((x) => x.type === 'minute')!.value);
    const utc = new Date(s.clock.now()).getUTCHours() * 60 + new Date(s.clock.now()).getUTCMinutes();
    expect((((local - utc - got.zoneOffset) % 1440) + 1440) % 1440).toBe(0);
  });
});
