// Collections: named groups of notebooks and teams, two levels deep, arranged by admins. They only organise.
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
  const team = async (name: string) => {
    const sp = (await as(admin, 'POST', '/api/v1/spaces', { name, color: 'teal', layout: 'class', joinMode: 'open' })).body;
    const code = (await as(admin, 'POST', '/api/v1/org/codes', { scope: 'space', space: sp.id })).body.short as string;
    return { id: sp.id as string, code };
  };
  const person = async (code: string, name: string) => {
    const d = await s.device();
    expect((await j(await d.join(code, name))).body.state).toBe('approved');
    expect((await d.signIn()).status).toBe(200);
    return d;
  };
  return { s, admin, as, team, person };
}

describe('collections', () => {
  it('an admin makes, renames, nests and deletes them; only two levels deep; only admins', async () => {
    const { admin, as, team, person } = await school();
    const year = (await as(admin, 'POST', '/api/v1/collections', { name: 'Year 10' })).body;
    expect(year).toMatchObject({ name: 'Year 10', parent: null });
    const sci = (await as(admin, 'POST', '/api/v1/collections', { name: 'Science', parent: year.id })).body;
    expect(sci.parent).toBe(year.id);
    // a third level, a collection inside itself, and an empty name are refused
    expect((await as(admin, 'POST', '/api/v1/collections', { name: 'Deep', parent: sci.id })).status).toBe(400);
    expect((await as(admin, 'PATCH', `/api/v1/collections/${year.id}`, { parent: year.id })).status).toBe(400);
    expect((await as(admin, 'PATCH', `/api/v1/collections/${year.id}`, { parent: sci.id })).status).toBe(400);
    expect((await as(admin, 'POST', '/api/v1/collections', { name: '  ' })).status).toBe(400);
    expect((await as(admin, 'PATCH', `/api/v1/collections/${sci.id}`, { name: 'Sciences' })).body.name).toBe('Sciences');
    // not an admin: refused
    const t = await team('Physics');
    const kim = await person(t.code, 'Kim');
    expect((await as(kim, 'POST', '/api/v1/collections', { name: 'Mine' })).status).toBe(403);
    expect((await as(kim, 'PATCH', `/api/v1/collections/${year.id}`, { name: 'x' })).status).toBe(403);
    expect((await as(kim, 'DELETE', `/api/v1/collections/${year.id}`)).status).toBe(403);
  });

  it('a team goes in one, its notebooks come with it, and deleting it moves what is inside up', async () => {
    const { admin, as, team, person } = await school();
    const year = (await as(admin, 'POST', '/api/v1/collections', { name: 'Year 10' })).body;
    const sci = (await as(admin, 'POST', '/api/v1/collections', { name: 'Science', parent: year.id })).body;
    const t = await team('Physics');
    expect((await as(admin, 'PUT', `/api/v1/spaces/${t.id}/collection`, { collection: sci.id })).body.collection).toBe(sci.id);
    expect((await as(admin, 'GET', `/api/v1/spaces/${t.id}`)).body.collection).toBe(sci.id);
    // a loose notebook, in the year; a team notebook may not be moved on its own
    const nb = crypto.randomUUID();
    await as(admin, 'POST', '/api/v1/notebooks', { id: nb, title: 'Reading', kind: 'personal' });
    expect((await as(admin, 'PUT', `/api/v1/notebooks/${nb}/collection`, { collection: year.id })).status).toBe(200);
    const mine = (await j(await admin.signIn())).body.notebooks as { id: string; collection: string | null; space: string | null }[];
    expect(mine.find((n) => n.id === nb)!.collection).toBe(year.id);
    const teamBook = mine.find((n) => n.space === t.id)!;
    expect((await as(admin, 'PUT', `/api/v1/notebooks/${teamBook.id}/collection`, { collection: year.id })).status).toBe(400);
    expect((await as(admin, 'PUT', `/api/v1/notebooks/${nb}/collection`, { collection: 'nope' })).status).toBe(404);
    // A member sees only the collections that lead to what they have.
    const kim = await person(t.code, 'Kim');
    const seen = (await as(kim, 'GET', '/api/v1/collections')).body.items.map((c: { name: string }) => c.name).sort();
    expect(seen).toEqual(['Science', 'Year 10']);
    expect((await as(admin, 'POST', '/api/v1/collections', { name: 'Empty' })).status).toBe(201);
    expect((await as(kim, 'GET', '/api/v1/collections')).body.items).toHaveLength(2);
    // Deleting Science puts the team in Year 10, and nothing is lost.
    expect((await as(admin, 'DELETE', `/api/v1/collections/${sci.id}`)).status).toBe(200);
    expect((await as(admin, 'GET', `/api/v1/spaces/${t.id}`)).body.collection).toBe(year.id);
    expect((await as(admin, 'GET', '/api/v1/collections')).body.items.map((c: { name: string }) => c.name).sort()).toEqual(['Empty', 'Year 10']);
  });
});
