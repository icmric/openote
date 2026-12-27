// Held student work: imported work waits in a leads-only notebook until a lead confirms who it belongs to; the
// student's own device then copies it. Nobody but leads, and the matched student, ever sees it.
import { describe, expect, it } from 'vitest';
import { aClass, j, notebooks } from './fixtures.js';

const batch = (n: number) => new TextEncoder().encode(' '.repeat(n - 2) + '1\n');

async function setUp() {
  const c = await aClass();
  const sp = c.space.id as string;
  const made = await j(await c.teacher.req('POST', '/api/v1/notebooks', { id: crypto.randomUUID(), title: 'Held: Priya', kind: 'group', space: sp }));
  expect(made.status).toBe(201);
  const held = made.body.id as string;
  expect((await j(await c.teacher.req('POST', `/api/v1/notebooks/${held}/held`, { label: 'Priya' }))).status).toBe(201);
  const priya = await c.student('Priya');
  const sam = await c.student('Sam');
  const idOf = async (d: typeof priya) => (await notebooks(d)).find((n) => n.kind === 'part')!.id;
  const me = async (d: typeof priya, name: string) => ((await j(await c.teacher.req('GET', `/api/v1/spaces/${sp}/members`))).body.items as any[]).find((m) => m.name === name).person as string;
  return { ...c, sp, held, priya, sam, idOf, me };
}

describe('held student work', () => {
  it('only leads see it until a lead confirms a match, and a member sees only their own', async () => {
    const { s, teacher, sp, held, priya, sam, me } = await setUp();
    expect((await j(await teacher.req('GET', `/api/v1/spaces/${sp}/held`))).body.items).toEqual([{ notebook: held, label: 'Priya', state: 'waiting', person: null, name: null }]);
    expect((await j(await priya.req('GET', `/api/v1/spaces/${sp}/held`))).body.items).toEqual([]);
    expect((await notebooks(priya)).some((n) => n.id === held)).toBe(false);
    // Only a lead matches.
    const p = await me(teacher, 'Priya');
    expect((await priya.req('PUT', `/api/v1/notebooks/${held}/held/match`, { person: p })).status).toBe(403);
    expect((await teacher.req('PUT', `/api/v1/notebooks/${held}/held/match`, { person: p })).status).toBe(200);
    expect((await notebooks(priya)).find((n) => n.id === held)?.level).toBe('read');
    expect((await notebooks(sam)).some((n) => n.id === held)).toBe(false);
    expect((await j(await sam.req('GET', `/api/v1/spaces/${sp}/held`))).body.items).toEqual([]);
    s.clock.advance(1);
    const pr = await j(await priya.req('GET', `/api/v1/spaces/${sp}/held`));     expect(pr.body.items).toEqual([{ notebook: held, label: 'Priya' }]);
    // A wrong match is undone before anything is collected, and the person loses access.
    expect((await teacher.req('DELETE', `/api/v1/notebooks/${held}/held/match`)).status).toBe(200);
    expect((await notebooks(priya)).some((n) => n.id === held)).toBe(false);
  });

  it('one person gets one held notebook, and a student cannot be a lead\'s target by accident', async () => {
    const { teacher, sp, c, held, me } = await setUp() as any;
    const other = await j(await teacher.req('POST', '/api/v1/notebooks', { id: crypto.randomUUID(), title: 'Held: P2', kind: 'group', space: sp }));
    await teacher.req('POST', `/api/v1/notebooks/${other.body.id}/held`, { label: 'P2' });
    const p = await me(teacher, 'Priya');
    expect((await teacher.req('PUT', `/api/v1/notebooks/${held}/held/match`, { person: p })).status).toBe(200);
    expect((await teacher.req('PUT', `/api/v1/notebooks/${other.body.id}/held/match`, { person: p })).status).toBe(400);
    // The teacher is not a student.
    const t = await me(teacher, 'Ms Patel').catch(() => null);
    if (t) expect((await teacher.req('PUT', `/api/v1/notebooks/${other.body.id}/held/match`, { person: t })).status).toBe(400);
    void c;
  });

  it('collecting is refused until the copy is on the server, can be repeated, and only by the matched student', async () => {
    const { s, teacher, sp, held, priya, sam, idOf, me } = await setUp();
    const p = await me(teacher, 'Priya');
    await teacher.req('PUT', `/api/v1/notebooks/${held}/held/match`, { person: p });
    const part = await idOf(priya);
    // Nothing pushed yet: refused.
    expect((await priya.req('PUT', `/api/v1/notebooks/${held}/held/collected`, { part })).status).toBe(400);
    // The wrong person and the wrong notebook are refused.
    expect((await sam.req('PUT', `/api/v1/notebooks/${held}/held/collected`, { part: await idOf(sam) })).status).toBe(403);
    expect((await priya.req('PUT', `/api/v1/notebooks/${held}/held/collected`, { part: await idOf(sam) })).status).toBe(400);
    // Pushed: accepted, and again.
    expect((await j(await priya.push(part, batch(300), { firstSeq: 1 }))).body.t).toBe('ack');
    s.clock.advance(61_000);
    await s.runAlarms();
    expect((await priya.req('PUT', `/api/v1/notebooks/${held}/held/collected`, { part })).status).toBe(200);
    s.clock.advance(1);
    expect((await priya.req('PUT', `/api/v1/notebooks/${held}/held/collected`, { part })).status).toBe(200);
    s.clock.advance(1);
    expect((await j(await teacher.req('GET', `/api/v1/spaces/${sp}/held`))).body.items[0].state).toBe('collected');
    // Once collected, a match cannot be changed.
    expect((await teacher.req('DELETE', `/api/v1/notebooks/${held}/held/match`)).status).toBe(400);
    // The held notebook is still there for the leads.
    expect((await notebooks(teacher)).some((n) => n.id === held)).toBe(true);
  });

  it('a notebook someone else can read is not held work', async () => {
    const { teacher, sp } = await setUp();
    const shared = (await notebooks(teacher)).find((n) => n.kind === 'shared')!.id;
    expect((await teacher.req('POST', `/api/v1/notebooks/${shared}/held`, { label: 'x' })).status).toBe(400);
    void sp;
  });
});
