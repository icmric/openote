// Who is told that a discoverable notebook exists. The server decides: a person outside the audience is
// never sent its title or its owner, and cannot join it by guessing its id.
import { describe, expect, it } from 'vitest';
import { TestServer, type TestDevice } from '@openote/testkit';

const j = async (r: Response) => ({ status: r.status, body: (await r.json()) as Record<string, any> });

async function school() {
  const s = new TestServer();
  const { admin } = await s.setUp();
  const as = async (d: TestDevice, method: string, path: string, body?: unknown) => {
    s.clock.advance(1); // the same signed request in the same millisecond would be a replay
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
  const notebook = async (title: string, body: Record<string, unknown>) => {
    const id = crypto.randomUUID();
    expect((await as(admin, 'POST', '/api/v1/notebooks', { id, title, kind: 'personal' })).status).toBe(201);
    expect((await as(admin, 'PUT', `/api/v1/notebooks/${id}/discover`, { discoverable: true, level: 'read', mode: 'open', ...body })).status).toBe(200);
    return id;
  };
  return { s, admin, as, team, person, notebook };
}

describe('discoverable notebooks and who is told about them', () => {
  it('a notebook for one team goes to that team only, and cannot be joined from outside it', async () => {
    const { admin, as, team, person, notebook } = await school();
    const a = await team('Year 10');
    const b = await team('Year 11');
    const kim = await person(a.code, 'Kim');
    const lee = await person(b.code, 'Lee');
    const id = await notebook('Physics notes', { audience: a.id });

    const mine = (await as(kim, 'GET', '/api/v1/discover')).body.items;
    expect(mine.map((x: { title: string }) => x.title)).toEqual(['Physics notes']);
    expect(mine[0].owner).toBe(null); // members are kept apart on a school server
    expect((await as(lee, 'GET', '/api/v1/discover')).body.items).toEqual([]);
    expect((await as(lee, 'POST', `/api/v1/notebooks/${id}/join`, {})).status).toBe(404);
    expect((await as(kim, 'POST', `/api/v1/notebooks/${id}/join`, {})).status).toBe(201);
    // The admin who owns it sees it, with its audience.
    expect((await as(admin, 'GET', `/api/v1/notebooks/${id}/sharing`)).body.discover.audience).toBe(a.id);
  });

  it('a notebook for everyone is not shown to members who are kept apart', async () => {
    const { as, team, person, notebook } = await school();
    const a = await team('Year 10');
    const kim = await person(a.code, 'Kim');
    const id = await notebook('Everyone', {});
    expect((await as(kim, 'GET', '/api/v1/discover')).body.items).toEqual([]);
    expect((await as(kim, 'POST', `/api/v1/notebooks/${id}/join`, {})).status).toBe(404);
  });

  it('only an admin, or a lead of that team, may aim a notebook at a team; the team must exist', async () => {
    const { as, team, person, notebook, admin } = await school();
    const a = await team('Year 10');
    const b = await team('Year 11');
    const kim = await person(a.code, 'Kim');
    expect((await as(kim, 'PUT', `/api/v1/notebooks/${await notebook('X', {})}/discover`, { discoverable: true, audience: b.id })).status).toBe(404);
    const id = await notebook('Y', {});
    expect((await as(admin, 'PUT', `/api/v1/notebooks/${id}/discover`, { discoverable: true, audience: 'nope' })).status).toBe(403);
    expect((await as(admin, 'PUT', `/api/v1/notebooks/${id}/discover`, { discoverable: true, audience: 5 })).status).toBe(400);
  });
});
