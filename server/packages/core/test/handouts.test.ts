// Hand-outs: a lead hands a page of the team's material out; each member's own device reports on its copy.
import { describe, expect, it } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';

const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });

async function school() {
  const s = new TestServer();
  const { admin } = await s.setUp();
  const as = async (d: TestDevice, method: string, path: string, body?: unknown) => {
    s.clock.advance(1);
    return j(await d.req(method, path, body));
  };
  const sp = (await as(admin, 'POST', '/api/v1/spaces', { name: 'Physics', color: 'sky', layout: 'class', joinMode: 'open' })).body;
  const code = (await as(admin, 'POST', '/api/v1/org/codes', { scope: 'space', space: sp.id })).body.short as string;
  const person = async (name: string) => {
    const d = await s.device();
    expect((await j(await d.join(code, name))).body.state).toBe('approved');
    expect((await d.signIn()).status).toBe(200);
    return d;
  };
  const material = ((await j(await admin.signIn())).body.notebooks as { id: string; kind: string; space: string }[]).find((n) => n.kind === 'material' && n.space === sp.id)!.id;
  return { admin, as, person, space: sp.id as string, material };
}

describe('hand-outs', () => {
  it('a lead hands a page out; people report on their own copies; waiting is not "not started"', async () => {
    const { admin, as, person, space, material } = await school();
    const kim = await person('Kim');
    const sam = await person('Sam');
    const h = (await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p1', title: 'Lab 1' })).body;
    expect(h).toMatchObject({ title: 'Lab 1', version: 1, handIn: true, lock: false, audience: null });
    // Nobody has reported: both are waiting.
    const lead = (await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0];
    expect(lead.people.map((p: any) => p.state)).toEqual(['waiting', 'waiting']);
    // A member's device collects, works, hands in; it cannot go back once handed in.
    expect((await as(kim, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].mine).toBeNull();
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'collected', version: 1, page: 'k1' })).status).toBe(200);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'working', version: 1 })).status).toBe(200);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1, snapshot: { b1: 'aa', b2: 'bb' } })).body.locked).toBe(false);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1, snapshot: [1] })).status).toBe(400);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'working', version: 1 })).status).toBe(400);
    // Edits after hand-in show as changed; handing in again clears it.
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'changed', version: 1 })).status).toBe(200);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1 })).status).toBe(200);
    expect((await as(sam, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'changed', version: 1 })).status).toBe(400);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'returned', version: 1 })).status).toBe(400);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'working', version: 9 })).status).toBe(400);
    const states = Object.fromEntries((await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].people.map((p: any) => [p.name, p.state]));
    expect(states).toEqual({ Kim: 'handed_in', Sam: 'waiting' });
    expect((await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].people.find((p: any) => p.name === 'Kim').snapshot).toEqual({ b1: 'aa', b2: 'bb' });
    // The lead returns it; a member cannot return, make or update anything.
    const kimPerson = (await as(admin, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].people.find((p: any) => p.name === 'Kim').person;
    expect((await as(sam, 'PUT', `/api/v1/handouts/${h.id}/people/${kimPerson}`, { })).status).toBe(403);
    expect((await as(admin, 'PUT', `/api/v1/handouts/${h.id}/people/${kimPerson}`, {})).body.state).toBe('returned');
    expect((await as(admin, 'PUT', `/api/v1/handouts/${h.id}/people/${kimPerson}`, {})).status).toBe(400);
    expect((await as(sam, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p2', title: 'x' })).status).toBe(403);
    expect((await as(sam, 'POST', `/api/v1/handouts/${h.id}/update`)).status).toBe(403);
    expect((await as(sam, 'DELETE', `/api/v1/handouts/${h.id}`)).status).toBe(403);
  });

  it('can be aimed at chosen people, updated, locked on hand-in, and withdrawn', async () => {
    const { admin, as, person, space, material } = await school();
    const kim = await person('Kim');
    const sam = await person('Sam');
    const people = (await as(admin, 'GET', `/api/v1/spaces/${space}/members`)).body.items as { person: string; name: string }[];
    const kimId = people.find((p) => p.name === 'Kim')!.person;
    const h = (await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p1', title: 'Quiz', audience: [kimId], lock: true })).body;
    expect(h.lock).toBe(true);
    expect((await as(sam, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items).toEqual([]);
    expect((await as(sam, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'collected', version: 1 })).status).toBe(403);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'handed_in', version: 1 })).body.locked).toBe(true);
    expect((await as(admin, 'POST', `/api/v1/handouts/${h.id}/update`)).body.version).toBe(2);
    expect((await as(kim, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items[0].version).toBe(2);
    // bad input: not material, locking without hand-in, naming a stranger
    expect((await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: 'nope', page: 'p', title: 't' })).status).toBe(400);
    expect((await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p', title: 't', handIn: false, lock: true })).status).toBe(400);
    expect((await as(admin, 'POST', `/api/v1/spaces/${space}/handouts`, { notebook: material, page: 'p', title: 't', audience: ['stranger'] })).status).toBe(400);
    expect((await as(admin, 'DELETE', `/api/v1/handouts/${h.id}`)).status).toBe(200);
    expect((await as(kim, 'GET', `/api/v1/spaces/${space}/handouts`)).body.items).toEqual([]);
    expect((await as(kim, 'PUT', `/api/v1/handouts/${h.id}/copy`, { state: 'working', version: 1 })).status).toBe(404);
  });
});
