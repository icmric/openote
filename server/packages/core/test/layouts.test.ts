// Ready-made layouts: an admin makes them for everybody, a team lead for themselves, a member for no one.
import { describe, expect, it } from 'vitest';
import { aClass, j } from './fixtures.js';

describe('layouts', () => {
  it('an admin shares one, a lead keeps their own, nobody sees another person\'s', async () => {
    const { s, admin, teacher, student } = await aClass();
    const sam = await student('Sam');
    const step = () => s.clock.advance(1);
    step();
    const shared = await j(await admin.req('POST', '/api/v1/layouts', { name: 'Lab', kind: 'notebook', sections: ['Method', 'Results'], shared: true }));
    expect(shared.status).toBe(201);
    expect(shared.body.shared).toBe(true);
    step();
    const own = await j(await teacher.req('POST', '/api/v1/layouts', { name: 'Mine', kind: 'team', sections: ['A'] }));
    expect(own.status).toBe(201);
    expect(own.body.shared).toBe(false);
    step();
    // A lead cannot make one for everybody, and a member cannot make any.
    expect((await teacher.req('POST', '/api/v1/layouts', { name: 'X', kind: 'notebook', sections: [], shared: true })).status).toBe(403);
    step();
    expect((await sam.req('POST', '/api/v1/layouts', { name: 'X', kind: 'notebook', sections: [] })).status).toBe(403);
    step();
    expect((await j(await teacher.req('GET', '/api/v1/layouts'))).body.items.map((l: any) => l.name)).toEqual(['Lab', 'Mine']);
    step();
    expect((await j(await sam.req('GET', '/api/v1/layouts'))).body.items.map((l: any) => l.name)).toEqual(['Lab']);
    step();
    expect((await j(await admin.req('GET', '/api/v1/layouts'))).body.items.map((l: any) => l.name)).toEqual(['Lab']);
  });

  it('only the owner deletes their own, and only an admin deletes one for everybody', async () => {
    const { s, admin, teacher } = await aClass();
    const step = () => s.clock.advance(1);
    const shared = (await j(await admin.req('POST', '/api/v1/layouts', { name: 'Lab', kind: 'notebook', sections: ['A'], shared: true }))).body.id;
    step();
    const own = (await j(await teacher.req('POST', '/api/v1/layouts', { name: 'Mine', kind: 'notebook', sections: ['A'] }))).body.id;
    step();
    expect((await teacher.req('DELETE', `/api/v1/layouts/${shared}`)).status).toBe(403);
    step();
    expect((await teacher.req('DELETE', `/api/v1/layouts/${own}`)).status).toBe(200);
    step();
    expect((await admin.req('DELETE', `/api/v1/layouts/${shared}`)).status).toBe(200);
  });

  it('refuses bad names and section lists', async () => {
    const { s, admin } = await aClass();
    const step = () => s.clock.advance(1);
    expect((await admin.req('POST', '/api/v1/layouts', { name: '', kind: 'notebook', sections: [] })).status).toBe(400);
    step();
    expect((await admin.req('POST', '/api/v1/layouts', { name: 'a', kind: 'zzz', sections: [] })).status).toBe(400);
    step();
    expect((await admin.req('POST', '/api/v1/layouts', { name: 'a', kind: 'team', sections: [''] })).status).toBe(400);
    step();
    expect((await admin.req('POST', '/api/v1/layouts', { name: 'a', kind: 'team', sections: Array(31).fill('x') })).status).toBe(400);
  });
});
