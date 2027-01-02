// Random runs of changes, goings back and undos, with the one rule checked after each going back and each undo:
//   what was ended or lowered after the chosen time stays ended or lowered, what was added after it is gone,
//   and the one who asked can still sign in. An undo puts back exactly what the going back had put aside.
// The expected state is worked out from two readings of the database (the state at the time chosen, and the state
// before), never from the code under test.
import { describe, expect, it } from 'vitest';
import { TestDevice, TestServer, TEST_SECRETS } from '@openote/testkit';
import { j } from './fixtures.js';

const DAY = 86_400_000;
const RECOVERY = 'ABCD-EFGH-JKMN-PQRS-TUVW-XYZ2';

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

/** What the rule is about, read from the organisation's database. */
interface State {
  status: Record<string, string>;
  role: Record<string, string>;
  revoked: Record<string, boolean>;
  grants: Record<string, string>;
  passkeys: string[];
  links: string[];
  place: string | null;
}
const RANK: Record<string, number> = { read: 0, write: 1, manage: 2, member: 0, lead: 1, admin: 2 };
const lower = (a: string, b: string): string => ((RANK[a] ?? 0) <= (RANK[b] ?? 0) ? a : b);

async function run(seed: number, steps: number) {
  const rand = rng(seed);
  const s = new TestServer();
  s.keepsHistory = true;
  const { admin } = await s.setUp('Alex', 'Notes', 'school');
  s.clock.advance(15 * 60_000);
  await admin.signIn();
  const sql = () => s.sqlOf('org', 'org');
  const ask = async (method: string, path: string, body?: unknown) => (s.clock.advance(1), j(await admin.req(method, path, body)));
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

  const nb = crypto.randomUUID();
  await ask('POST', '/api/v1/notebooks', { id: nb, title: 'Shared', kind: 'personal' });
  const people: { name: string; device: TestDevice }[] = [];
  const alexId = admin.person!.id;

  const snap = (): State => {
    const st: State = { status: {}, role: {}, revoked: {}, grants: {}, passkeys: [], links: [], place: null };
    for (const p of sql().all<{ id: string; status: string; role: string }>('SELECT id, status, role FROM person')) {
      st.status[p.id] = p.status;
      st.role[p.id] = p.role;
    }
    for (const d of sql().all<{ id: string; revoked_at: number | null }>('SELECT id, revoked_at FROM device')) st.revoked[d.id] = d.revoked_at !== null;
    for (const g of sql().all<{ notebook_id: string; subject: string; level: string }>('SELECT notebook_id, subject, level FROM access_grant')) st.grants[`${g.notebook_id}|${g.subject}`] = g.level;
    st.passkeys = sql().all<{ id: string }>('SELECT id FROM passkey').map((r) => r.id).sort();
    st.links = sql().all<{ provider: string; subject: string }>('SELECT provider, subject FROM identity').map((r) => `${r.provider}|${r.subject}`).sort();
    st.place = sql().all<{ tag: string }>('SELECT tag FROM copy_place')[0]?.tag ?? null;
    return st;
  };

  /** What the rule says the state is after going back to `restored` from `pre`, apart from the one who asked. */
  const expected = (restored: State, pre: State): State => {
    const out: State = { status: {}, role: {}, revoked: {}, grants: {}, passkeys: [], links: [], place: null };
    for (const [id, st] of Object.entries(restored.status)) {
      const was = pre.status[id];
      out.status[id] = id !== alexId && st === 'active' && was === 'suspended' ? 'suspended' : st;
      out.role[id] = id !== alexId && was !== undefined ? lower(restored.role[id]!, pre.role[id]!) : restored.role[id]!;
    }
    for (const [id, r] of Object.entries(restored.revoked)) out.revoked[id] = r || pre.revoked[id] === true;
    for (const [key, level] of Object.entries(restored.grants)) {
      if (key.endsWith(`|${alexId}`)) out.grants[key] = level;
      else if (key in pre.grants) out.grants[key] = lower(level, pre.grants[key]!);
    }
    out.passkeys = restored.passkeys.filter((k) => pre.passkeys.includes(k));
    out.links = restored.links.filter((k) => pre.links.includes(k));
    out.place = restored.place === pre.place ? restored.place : null;
    return out;
  };

  const snaps: { t: number; state: State }[] = [];
  const record = () => snaps.push({ t: s.clock.now(), state: snap() });
  record();
  /** Stretches of history that were put aside, as the server is expected to know them. */
  let spans: { from: number; at: number }[] = [];
  let undoable: { pre: State } | null = null;
  let refusedCount = 0;

  for (let i = 0; i < steps; i++) {
    s.clock.advance(DAY);
    await admin.signIn();
    const op = rand();
    const now = s.clock.now();
    const state = snap();
    const ids = Object.keys(state.status).filter((id) => id !== alexId);
    if (op < 0.14 || people.length < 2) {
      const c = await ask('POST', '/api/v1/org/codes', { scope: 'staff' });
      const d = await s.device();
      const r = await j(await d.join(c.body.short, `P${people.length}`));
      expect((await ask('POST', `/api/v1/org/requests/${r.body.request}/approve`, {})).status).toBe(200);
      await d.signIn();
      people.push({ name: `P${people.length}`, device: d });
    } else if (op < 0.22) {
      const id = pick(ids.filter((x) => state.status[x] === 'active'));
      if (id) await ask('POST', `/api/v1/org/people/${id}/suspend`, {});
    } else if (op < 0.27) {
      const id = pick(ids.filter((x) => state.status[x] === 'suspended'));
      if (id) await ask('POST', `/api/v1/org/people/${id}/resume`, {});
    } else if (op < 0.33) {
      const p = pick(people.filter((x) => state.revoked[x.device.id] === false));
      if (p) await ask('DELETE', `/api/v1/org/people/${p.device.person!.id}/devices/${p.device.id}`);
    } else if (op < 0.38) {
      const p = pick(people.filter((x) => state.status[x.device.person!.id] === 'active'));
      if (p) {
        const role = state.role[p.device.person!.id] === 'lead' ? 'member' : 'lead';
        await ask('PATCH', `/api/v1/org/people/${p.device.person!.id}`, { role, confirm: p.name });
      }
    } else if (op < 0.48) {
      const id = pick(ids);
      if (id) sql().run('INSERT INTO access_grant (notebook_id, subject, level, granted_by, granted_at) VALUES (?, ?, ?, ?, ?) ON CONFLICT (notebook_id, subject) DO UPDATE SET level = excluded.level, granted_at = excluded.granted_at', nb, id, pick(['read', 'write', 'manage'])!, alexId, now);
    } else if (op < 0.53) {
      const key = pick(Object.keys(state.grants).filter((k) => !k.endsWith(`|${alexId}`)));
      if (key) sql().run('DELETE FROM access_grant WHERE notebook_id = ? AND subject = ?', nb, key.split('|')[1]!);
    } else if (op < 0.58) {
      const key = pick(Object.keys(state.grants).filter((k) => !k.endsWith(`|${alexId}`)));
      if (key) sql().run("UPDATE access_grant SET level = 'read' WHERE notebook_id = ? AND subject = ?", nb, key.split('|')[1]!);
    } else if (op < 0.63) {
      const id = pick(ids);
      if (id) sql().run("INSERT INTO passkey (id, person_id, public_key, rp_id, count, label, created_at, used_at) VALUES (?, ?, x'00', 'localhost', 0, 'k', ?, ?)", `pk${i}`, id, now, now);
    } else if (op < 0.67) {
      const id = pick(state.passkeys);
      if (id) sql().run('DELETE FROM passkey WHERE id = ?', id);
    } else if (op < 0.71) {
      const id = pick(ids);
      if (id) sql().run("INSERT INTO identity (provider, subject, person_id, email, created_at) VALUES ('google', ?, ?, 'x@example.org', ?)", `g${i}`, id, now);
    } else if (op < 0.74) {
      const l = pick(state.links);
      if (l) sql().run('DELETE FROM identity WHERE provider = ? AND subject = ?', ...(l.split('|') as [string, string]));
    } else if (op < 0.78) {
      sql().run("INSERT INTO copy_place (id, kind, tag, url, secret, archive_key, updated_at) VALUES (1, 'webdav', ?, 'https://x.example', 's', 'k', ?) ON CONFLICT (id) DO UPDATE SET tag = excluded.tag, updated_at = excluded.updated_at", `place${i % 3}`, now);
    } else if (op < 0.8) {
      sql().run('DELETE FROM copy_place');
    } else if (op < 0.86 && undoable) {
      // Undo: exactly the state from before the going back; the stretch it had put aside stays put aside.
      s.clock.advance(1);
      const r = await s.fetch('/api/v1/org/rollback/undo', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, recovery: RECOVERY }) });
      if (r.status === 202) {
        const undoneAt = s.clock.now();
        await settle();
        s.clock.advance(1);
        expect(snap(), `seed ${seed} step ${i}: undo`).toEqual(undoable.pre);
        const last = spans.pop()!;
        spans.push({ from: last.at, at: undoneAt });
        undoable = null;
        expect((await admin.signIn()).status).toBe(200);
      }
    } else if (snaps.length > 1) {
      const to = pick(snaps.slice(1).map((x) => x.t))!;
      if (to < now - 1000) {
        s.clock.advance(1);
        await admin.signIn();
        const pre = snap();
        const at = s.clock.now();
        const r = await ask('POST', '/api/v1/org/rollback', { at: to, confirm: 'Notes' });
        const inSpan = spans.some((x) => to > x.from && to < x.at);
        if (inSpan) {
          expect(r.status, `seed ${seed} step ${i}: a time from a put-aside stretch`).toBe(400);
          refusedCount++;
        } else if (r.status === 202) {
          await settle();
          s.clock.advance(1);
          expect((await admin.signIn()).status, `seed ${seed} step ${i}: the one who asked`).toBe(200);
          const restored = [...snaps].reverse().find((x) => x.t <= to)!.state;
          expect(snap(), `seed ${seed} step ${i}: going back to ${to}`).toEqual(expected(restored, pre));
          spans.push({ from: to, at });
          undoable = { pre };
        }
      }
    }
    // A request after a change made straight in the database, so the history has it.
    await ask('PATCH', '/api/v1/me', { name: 'Alex' });
    record();
  }
  return refusedCount;
}

describe('random goings back and undos keep the one rule', () => {
  for (let seed = 1; seed <= 30; seed++) it(`seed ${seed}`, async () => void (await run(seed, 24)), 120_000);
});
