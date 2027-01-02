// What people do all day must cost the same in a notebook's tenth year as in its first week: nothing on
// those paths may read a whole table that grows with use.
import { describe, expect, it } from 'vitest';
import type { NotebookActor, OrgActor } from '@openote/core';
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
