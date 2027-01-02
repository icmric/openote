// Random runs of changes and goings back, with the one rule checked after each going back: what was ended or lowered
// stays ended, what was added after the time chosen is gone, and the one who asked can still sign in.
import { describe, expect, it } from 'vitest';
import { TestDevice, TestServer } from '@openote/testkit';
import { j } from './fixtures.js';

const DAY = 86_400_000;

/** A small seeded generator, so a failing run can be run again. */
function rng(seed: number): () => number {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = Math.imul(a ^ (a >>> 15), 1 | a);
    t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

interface Person {
  name: string;
  device: TestDevice;
  created: number;
  /** Every suspension and resumption there has ever been, whatever was gone back over since. */
  ops: { at: number; kind: 'suspend' | 'resume' }[];
  revokedAt: number | null;
}

async function run(seed: number, steps: number) {
  const rand = rng(seed);
  const s = new TestServer();
  s.keepsHistory = true;
  const { admin } = await s.setUp('Alex', 'Notes', 'school');
  s.clock.advance(15 * 60_000);
  await admin.signIn();
  const ask = async (method: string, path: string, body?: unknown) => (s.clock.advance(1), j(await admin.req(method, path, body)));
  const sql = () => s.sqlOf('org', 'org');
  let done = 0;
  const refused: number[] = [];
  /** Each going back: when it was done and the time it went back to. What is in the state at a time depends on the going backs before it. */
  const backs: { at: number; to: number }[] = [];
  const exists = (p: Person, t: number): boolean => {
    const last = [...backs].reverse().find((b) => b.at <= t);
    if (!last) return p.created <= t;
    return p.created > last.at ? p.created <= t : exists(p, last.to);
  };
  const people: Person[] = [];
  const times: number[] = [];
  const pick = <T>(l: T[]): T | undefined => l[Math.floor(rand() * l.length)];

  const settle = async () => {
    for (let i = 0; i < 80; i++) {
      await s.fetch('/.well-known/openote');
      if (!s.blobs.items.has('org/rollback/pending')) return;
      s.clock.advance(1000);
      await s.runAlarms();
    }
    throw new Error('the rollback never finished');
  };
  const statusOf = (p: Person) => sql().one<{ status: string }>('SELECT status FROM person WHERE name = ?', p.name)?.status;

  for (let i = 0; i < steps; i++) {
    s.clock.advance(DAY);
    await admin.signIn();
    const op = rand();
    if (op < 0.3 || people.length < 2) {
      const c = await ask('POST', '/api/v1/org/codes', { scope: 'staff' });
      const d = await s.device();
      const r = await j(await d.join(c.body.short, `P${people.length}`));
      expect((await ask('POST', `/api/v1/org/requests/${r.body.request}/approve`, {})).status).toBe(200);
      await d.signIn();
      people.push({ name: `P${people.length}`, device: d, created: s.clock.now(), ops: [], revokedAt: null });
    } else if (op < 0.5) {
      const p = pick(people.filter((x) => statusOf(x) === 'active'));
      if (p) {
        expect((await ask('POST', `/api/v1/org/people/${p.device.person!.id}/suspend`, {})).status).toBe(200);
        p.ops.push({ at: s.clock.now(), kind: 'suspend' });
      }
    } else if (op < 0.6) {
      const p = pick(people.filter((x) => statusOf(x) === 'suspended'));
      if (p) {
        expect((await ask('POST', `/api/v1/org/people/${p.device.person!.id}/resume`, {})).status).toBe(200);
        p.ops.push({ at: s.clock.now(), kind: 'resume' });
      }
    } else if (op < 0.7) {
      const p = pick(people.filter((x) => statusOf(x) && x.revokedAt === null && sql().one('SELECT 1 FROM device WHERE id = ? AND revoked_at IS NULL', x.device.id)));
      if (p) {
        expect((await ask('DELETE', `/api/v1/org/people/${p.device.person!.id}/devices/${p.device.id}`)).status).toBe(200);
        p.revokedAt = s.clock.now();
      }
    } else if (times.length > 1) {
      // Going back to a time that was recorded, later than the first ones.
      const to = pick(times.slice(1))!;
      if (to < s.clock.now() - 1000) {
        s.clock.advance(1);
        await admin.signIn();
        const r = await ask('POST', '/api/v1/org/rollback', { at: to, confirm: 'Notes' });
        if (r.status !== 202) {
          refused.push(r.status);
          continue;
        }
        done++;
        const pre = s.clock.now();
        await settle();
        s.clock.advance(1);
        // The one who asked is in.
        expect((await admin.signIn()).status, `seed ${seed} step ${i}: the one who asked`).toBe(200);
        backs.push({ at: pre, to });
        for (const p of people) {
          const there = exists(p, to);
          const row = sql().one<{ status: string }>('SELECT status FROM person WHERE name = ?', p.name);
          if (!there) {
            expect(row, `seed ${seed} step ${i}: ${p.name} was added after the time`).toBeFalsy();
            continue;
          }
          const last = p.ops.length ? p.ops[p.ops.length - 1]! : null;
          if (last?.kind === 'suspend') expect(row?.status, `seed ${seed} step ${i}: ${p.name} was suspended`).toBe('suspended');
          if (p.revokedAt !== null) {
            const dev = sql().one<{ revoked_at: number | null }>('SELECT revoked_at FROM device WHERE id = ?', p.device.id);
            expect(dev?.revoked_at, `seed ${seed} step ${i}: ${p.name}'s device was signed out`).toBeTruthy();
          }
        }
      }
    }
    times.push(s.clock.now());
  }
  return { done, refused };
}

describe('random goings back keep the one rule', () => {
  for (let seed = 1; seed <= 40; seed++)
    it(`seed ${seed}`, async () => {
      const r = await run(seed, 22);
    }, 60_000);
});
