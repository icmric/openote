// What people do all day must cost the same in a notebook's tenth year as in its first week: nothing on
// those paths may read a whole table that grows with use.
import { describe, expect, it } from 'vitest';
import type { LiveSocket, NotebookActor, OrgActor } from '@openote/core';
import { aClass, j, notebooks } from './fixtures.js';

/** The tables that only ever grow, or grow with the number of people. */
const BIG = ['batch', 'file', 'file_ref', 'audit', 'person', 'device', 'usage', 'access_grant', 'space_member', 'join_request', 'code'];

/** Runs `work` and returns the queries in it that went through every row of a big table. */
async function wholeReads(actor: OrgActor | NotebookActor, work: () => Promise<unknown>): Promise<string[]> {
  const sql = actor.env.sql;
  const seen = new Set<string>();
  const real = { all: sql.all.bind(sql), one: sql.one.bind(sql), run: sql.run.bind(sql) };
  Object.assign(sql, {
    all: (q: string, ...p: never[]) => (seen.add(q), real.all(q, ...p)),
    one: (q: string, ...p: never[]) => (seen.add(q), real.one(q, ...p)),
    run: (q: string, ...p: never[]) => (seen.add(q), real.run(q, ...p)),
  });
  try {
    await work();
  } finally {
    Object.assign(sql, real);
  }
  const bad: string[] = [];
  for (const q of seen) {
    const aliases = new Map([...q.matchAll(/\b(?:FROM|JOIN|UPDATE|INTO)\s+(\w+)(?:\s+(?!WHERE|JOIN|ORDER|SET|LIMIT|ON|LEFT|GROUP)(\w+))?/gi)].map((m) => [m[2] ?? m[1]!, m[1]!]));
    const plan = real.all<{ detail: string }>(`EXPLAIN QUERY PLAN ${q}`, ...(Array.from(q.matchAll(/\?/g), () => null) as never[]));
    for (const r of plan) {
      const m = /^SCAN (\w+)(?! USING (?:COVERING )?INDEX \w+ .*LIMIT)/.exec(r.detail);
      const table = m && (aliases.get(m[1]!) ?? m[1]!);
      if (table && BIG.includes(table) && !/ LIMIT 1\b/.test(q)) bad.push(`${r.detail}: ${q}`);
    }
  }
  return bad;
}

const line = (n: number) => new TextEncoder().encode(`{"n":${n}}\n`);

describe('everyday work never reads a whole growing table', () => {
  it('writing in a notebook, and the minute report of what it uses', async () => {
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    const shared = (await notebooks(sam)).find((n) => n.kind === 'shared')!.id;
    const nb = c.s.actorOf('notebook', shared) as NotebookActor;
    const org = c.s.actorOf('org', 'org') as OrgActor;
    expect(await wholeReads(nb, async () => {
      for (let i = 1; i <= 3; i++) expect((await j(await sam.push(shared, line(i), { firstSeq: i }))).body.t).toBe('ack');
    })).toEqual([]);
    c.s.clock.advance(61_000);
    expect(await wholeReads(org, () => c.s.runAlarms())).toEqual([]);
  });

  it('opening the app: signing in and connecting', async () => {
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    const org = c.s.actorOf('org', 'org') as OrgActor;
    expect(await wholeReads(org, () => sam.signIn())).toEqual([]);
  });

  it('what an open app asks every few minutes, and the overview page', async () => {
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    const org = c.s.actorOf('org', 'org') as OrgActor;
    const get = async (d: typeof sam, path: string) => expect((await d.req('GET', `/api/v1/org/${path}`)).status).toBeLessThan(404);
    expect(await wholeReads(org, () => get(sam, 'requests'))).toEqual([]);
    for (const p of ['requests', 'limits', 'updates', 'backups', 'audit']) expect(await wholeReads(org, () => get(c.teacher, p)), p).toEqual([]);
  });
});

describe('who may open a notebook', () => {
  it('is kept right while only what changed is written', async () => {
    const c = await aClass();
    const kids = [];
    for (let i = 0; i < 5; i++) kids.push(await c.student(`Student ${i}`));
    const shared = (await notebooks(c.teacher)).find((n) => n.kind === 'shared')!.id;
    const nb = c.s.actorOf('notebook', shared) as NotebookActor;
    const written: string[] = [];
    const sql = nb.env.sql;
    const run = sql.run.bind(sql);
    Object.assign(sql, { run: (q: string, ...p: never[]) => (/access/.test(q) && written.push(q.split(' ').slice(0, 3).join(' ')), run(q, ...p)) });
    await c.student('One more');
    expect(written.filter((q) => q.startsWith('INSERT'))).toHaveLength(2); // the person and their device
    expect(written.filter((q) => q.startsWith('DELETE'))).toHaveLength(0);
    written.length = 0;
    const gone = kids[0]!.person!.id;
    const space = (await j(await c.teacher.req('GET', '/api/v1/spaces'))).body.items[0].id as string;
    expect((await c.teacher.req('DELETE', `/api/v1/spaces/${space}/members/${gone}`)).status).toBe(200);
    expect(written).toEqual(['DELETE FROM access', 'DELETE FROM access_device']);
    expect((await kids[0]!.since(shared)).status).toBe(404);
    expect((await kids[1]!.since(shared)).status).toBe(200);
  });
});

describe('who sees whom present', () => {
  it('is the same rule asked either way round', async () => {
    const c = await aClass();
    const kids = [await c.student('Sam Lee'), await c.student('Kim Ng'), await c.student('Ana Ruiz')];
    const all = await notebooks(c.teacher);
    const shared = all.find((n) => n.kind === 'shared')!.id;
    const material = all.find((n) => n.kind === 'material')!.id;
    await kids[0]!.push(shared, line(1), { firstSeq: 1 }); // Sam has written in the shared one; Kim and Ana have not
    const people = [c.teacher, ...kids].map((d, i) => ({ person: d.person!.id, device: d.id, role: i === 0 ? ('lead' as const) : ('member' as const) }));
    for (const id of [shared, material]) {
      const nb = c.s.actorOf('notebook', id) as NotebookActor;
      for (const everyone of [0, 1]) {
        nb.env.sql.run('UPDATE meta SET see_each_other = ?', everyone);
        for (const viewer of people)
          for (const p of people)
            expect(nb.seenBy(p.person, p.device)(viewer.person, () => viewer.role)).toBe(nb.visibleTo(viewer)(p.person));
      }
      nb.env.sql.run('UPDATE meta SET see_each_other = 0');
    }
    const nb = c.s.actorOf('notebook', shared) as NotebookActor;
    const [, sam, kim, ana] = people as [never, (typeof people)[0], (typeof people)[0], (typeof people)[0]];
    expect(nb.seenBy(sam.person, sam.device)(kim.person, () => 'member')).toBe(true);
    expect(nb.seenBy(ana.person, ana.device)(kim.person, () => 'member')).toBe(false);
  });

  it('moving a caret does not read everyone again for each person connected', async () => {
    const c = await aClass();
    const shared = (await notebooks(c.teacher)).find((n) => n.kind === 'shared')!.id;
    const lives = [];
    for (let i = 0; i < 6; i++) {
      const d = await c.student(`Student ${i}`);
      if (i === 0) await d.push(shared, line(1), { firstSeq: 1 });
      const l = await d.live(shared);
      l.json({ t: 'hello', have: 1, epoch: null, live: true });
      await l.until('caughtUp');
      lives.push(l);
    }
    const nb = c.s.actorOf('notebook', shared) as NotebookActor;
    let reads = 0;
    const sql = nb.env.sql;
    const real = { all: sql.all.bind(sql), one: sql.one.bind(sql) };
    Object.assign(sql, { all: (q: string, ...p: never[]) => (reads++, real.all(q, ...p)), one: (q: string, ...p: never[]) => (reads++, real.one(q, ...p)) });
    lives[0]!.json({ t: 'here', page: crypto.randomUUID(), box: null, x: 0.5, y: 0.5, sharing: true });
    for (const l of lives.slice(1)) await l.until('here');
    expect(reads).toBeLessThan(10);
  });
});

describe('a whole school behind one address', () => {
  it('always signs in: nobody can use up the address, or another device, by asking in its name', async () => {
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    const ask = (device: string) => sam.fetchFn('/api/v1/session/challenge', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ device }) });
    for (let i = 0; i < 400; i++) await ask(i % 2 ? sam.id : crypto.randomUUID());
    expect((await sam.signIn()).status).toBe(200);
  });
});

describe('a device that has stopped reading', () => {
  it('is let go instead of filling the memory, and misses nothing when it comes back', async () => {
    const c = await aClass();
    const shared = (await notebooks(c.teacher)).find((n) => n.kind === 'shared')!.id;
    const nb = c.s.actorOf('notebook', shared) as NotebookActor;
    const join = async (have: number) => {
      const l = await sam.live(shared);
      l.json({ t: 'hello', have, epoch: null, live: true });
      await l.until('caughtUp');
      return l;
    };
    const sam = await c.student('Sam Lee');
    await join(0);
    const asleep = nb.env.live!.sockets()[0]!;
    asleep.buffered = () => 41 * 1024 * 1024;
    expect((await c.teacher.push(shared, line(1), { firstSeq: 1 })).status).toBe(200);
    expect(asleep.attachment<{ ready: boolean }>()!.ready).toBe(false);
    const back = await sam.since(shared, 0);
    expect(back.frames.filter((f) => f.header.t === 'batch')).toHaveLength(1);
    await join(0);
  });
});

describe('a database that takes no more writes (a used-up free day, a full disk)', () => {
  for (const [name, stops] of [['from the start', /INSERT|UPDATE/], ['part way through a save', /UPDATE log/]] as const)
    it(`never says an edit is saved that is not, and saves it once it can: ${name}`, async () => {
      const c = await aClass();
      const sam = await c.student('Sam Lee');
      const shared = (await notebooks(c.teacher)).find((n) => n.kind === 'shared')!.id;
      expect((await sam.push(shared, line(1), { firstSeq: 1 })).status).toBe(200);
      const sql = (c.s.actorOf('notebook', shared) as NotebookActor).env.sql;
      const real = { one: sql.one.bind(sql), run: sql.run.bind(sql) };
      const stop = (q: string) => {
        if (stops.test(q)) throw new Error('no more rows today');
      };
      Object.assign(sql, { one: (q: string, ...p: never[]) => (stop(q), real.one(q, ...p)), run: (q: string, ...p: never[]) => (stop(q), real.run(q, ...p)) });
      const refused = await sam.push(shared, line(2), { firstSeq: 2 }).then((r) => r.status, () => 500);
      expect(refused).toBeGreaterThanOrEqual(500);
      Object.assign(sql, real);
      expect((await sam.since(shared, 0)).frames.filter((f) => f.header.t === 'batch')).toHaveLength(1);
      expect((await j(await sam.push(shared, line(2), { firstSeq: 2 }))).body.t).toBe('ack');
      expect((await sam.since(shared, 0)).frames.filter((f) => f.header.t === 'batch')).toHaveLength(2);
    });

  it('tells the others about a saved edit even when what comes after it fails', async () => {
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    const shared = (await notebooks(c.teacher)).find((n) => n.kind === 'shared')!.id;
    const l = await sam.live(shared);
    l.json({ t: 'hello', have: 0, epoch: null, live: true });
    await l.until('caughtUp');
    const nb = c.s.actorOf('notebook', shared) as NotebookActor;
    nb.usageChanged = () => Promise.reject(new Error('no alarm today'));
    await c.teacher.push(shared, line(1), { firstSeq: 1 }).catch(() => null);
    expect((await l.until('batch')).at(-1)!.t).toBe('batch');
  });
});

/** Connects `d` to `nb`; `before` may change the server's end of the connection before it says hello. */
async function joinLive(c: Awaited<ReturnType<typeof aClass>>, d: Awaited<ReturnType<typeof aClass>>['teacher'], nb: string, before?: (s: LiveSocket) => void) {
  const l = await d.live(nb);
  before?.((c.s.actorOf('notebook', nb) as NotebookActor).env.live!.sockets().at(-1)!);
  l.json({ t: 'hello', have: 0, epoch: null, live: true });
  return l;
}

describe('how often a device saves', () => {
  it('less often while nobody else has the notebook open, and at once faster when someone comes', async () => {
    const c = await aClass();
    const [sam, kim] = [await c.student('Sam Lee'), await c.student('Kim Ng')];
    const nb = (await notebooks(c.teacher)).find((n) => n.kind === 'shared')!.id;
    const one = await joinLive(c, sam, nb);
    expect((await one.until('caughtUp'))[0]).toMatchObject({ t: 'welcome', sendEvery: 5000, alone: true });
    const two = await joinLive(c, kim, nb);
    expect((await two.until('caughtUp'))[0]).toMatchObject({ t: 'welcome', sendEvery: 500 });
    expect((await one.until('pace')).at(-1)).toMatchObject({ sendEvery: 500 });
    const three = await joinLive(c, c.teacher, nb);
    await three.until('caughtUp');
    three.close();
    two.close();
    expect((await one.until('pace')).at(-1)).toMatchObject({ sendEvery: 5000, alone: true });
    // The same device connecting again is not someone else.
    const again = await joinLive(c, sam, nb);
    expect((await again.until('caughtUp'))[0]).toMatchObject({ sendEvery: 5000, alone: true });
  });

  it('one person with the notebook open on two of their own devices sees typing at once', async () => {
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    const nb = (await notebooks(sam)).find((n) => n.kind === 'shared')!.id;
    const code = await j(await sam.req('POST', '/api/v1/me/devices', {}));
    const phone = await c.s.device();
    expect((await j(await phone.join(code.body.code, 'x'))).body.state).toBe('approved');
    await phone.signIn();
    const one = await joinLive(c, sam, nb);
    expect((await one.until('caughtUp'))[0]).toMatchObject({ sendEvery: 5000 });
    const two = await joinLive(c, phone, nb);
    expect((await two.until('caughtUp'))[0]).toMatchObject({ sendEvery: 500 });
    expect((await one.until('pace')).at(-1)).toMatchObject({ sendEvery: 500 });
  });
});

describe('a long catch-up, sent in parts as the connection takes them', () => {
  const big = (n: number) => new TextEncoder().encode(`{"n":${n},"x":"${'y'.repeat(60_000)}"}\n`);
  /** A connection that is slow until `go`: each part waits for it. */
  const slow = () => {
    let waiting = 0, sent = 0, wake: (() => void) | null = null;
    const most = { bytes: 0 };
    return {
      most,
      get waiting() { return wake !== null; },
      go: () => { const w = wake; wake = null; w?.(); },
      dress: (s: LiveSocket) => {
        const send = s.send.bind(s);
        s.send = (d) => { waiting += d.length; sent++; most.bytes = Math.max(most.bytes, waiting); send(d); };
        s.buffered = () => waiting;
        s.drained = () => new Promise((r) => (wake = () => { waiting = 0; r(true); }));
      },
    };
  };
  const setUp = async () => {
    const c = await aClass();
    const [sam, kim] = [await c.student('Sam Lee'), await c.student('Kim Ng')];
    const nb = (await notebooks(c.teacher)).find((n) => n.kind === 'shared')!.id;
    for (let i = 1; i <= 20; i++) {
      c.s.clock.advance(1000);
      expect((await c.teacher.push(nb, big(i), { firstSeq: i })).status).toBe(200);
    }
    return { c, sam, kim, nb };
  };
  const turn = () => new Promise((r) => setTimeout(r, 0)); // sleep-ok: lets waiting messages through

  it('holds little at a time, and edits made meanwhile come once, in order, before it is caught up', async () => {
    const { c, sam, nb } = await setUp();
    const pipe = slow();
    const l = await joinLive(c, sam, nb, pipe.dress);
    let pushed = 20;
    const got: number[] = [];
    const reading = l.until('caughtUp').then((ms) => got.push(...ms.filter((m) => m.t === 'batch').map((m) => Number(m.pos))));
    for (let i = 0; i < 200 && got.length === 0; i++) {
      await turn();
      if (!pipe.waiting) continue;
      if (pushed < 26) {
        c.s.clock.advance(1000);
        await c.teacher.push(nb, big(++pushed), { firstSeq: pushed });
      }
      pipe.go();
    }
    await reading;
    expect(pushed).toBeGreaterThan(21);
    expect(got).toHaveLength(pushed);
    expect(got).toEqual([...new Set(got)].sort((a, b) => a - b));
    expect(pipe.most.bytes).toBeLessThan(700_000);
    c.s.clock.advance(1000);
    await c.teacher.push(nb, line(1), { firstSeq: pushed + 1 });
    expect((await l.until('batch')).filter((m) => m.t === 'batch')).toHaveLength(1);
  });

  it('stops part way for someone who is no longer let in', async () => {
    const { c, kim, nb } = await setUp();
    const pipe = slow();
    const l = await joinLive(c, kim, nb, pipe.dress);
    for (let i = 0; i < 50 && !pipe.waiting; i++) await turn();
    expect(pipe.waiting).toBe(true);
    const space = (await j(await c.teacher.req('GET', '/api/v1/spaces'))).body.items[0].id as string;
    expect((await c.teacher.req('DELETE', `/api/v1/spaces/${space}/members/${kim.person!.id}`)).status).toBe(200);
    pipe.go();
    expect((await l.closedWith()).code).toBe(4403);
    const got = await l.until('access');
    expect(got.filter((m) => m.t === 'batch').length).toBeLessThan(10);
    expect(got.some((m) => m.t === 'caughtUp')).toBe(false);
  });
});
