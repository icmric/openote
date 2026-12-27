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
});
