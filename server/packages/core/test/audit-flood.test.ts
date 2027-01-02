// What anyone who is signed in can write to the log, and how much of it, is limited: the log is never trimmed.
import { describe, expect, it } from 'vitest';
import { TestServer } from '@openote/testkit';
import { j } from './fixtures.js';
import { server } from './panel-kit.js';

describe('the log cannot be filled by one person', () => {
  it('makes at most 20 codes for the next device in an hour, and again after it', async () => {
    const { s, ask, member } = await server();
    const d = await member('Sam', 'member');
    const codes: number[] = [];
    for (let i = 0; i < 25; i++) codes.push((await ask(d, 'POST', '/api/v1/me/devices', {})).status);
    expect(codes.filter((c) => c === 201).length).toBe(20);
    expect(codes.slice(20).every((c) => c === 429)).toBe(true);
    s.clock.advance(3_600_001);
    await d.signIn();
    expect((await ask(d, 'POST', '/api/v1/me/devices', {})).status).toBe(201);
  });

  it('lets an admin make sign-in codes for a whole class in an hour', async () => {
    const { ask, member } = await server();
    const sam = await member('Sam', 'member');
    const admin = await member('Kim', 'admin');
    for (let i = 0; i < 40; i++) expect((await ask(admin, 'POST', `/api/v1/org/people/${sam.person!.id}/sign-in-code`, {})).status).toBe(201);
  });

  it('renames at most 30 times in an hour, and a repeat of the same name costs nothing', async () => {
    const { ask, member } = await server();
    const d = await member('Sam', 'member');
    for (let i = 0; i < 30; i++) expect((await ask(d, 'PATCH', '/api/v1/me', { name: `Sam ${i}` })).status).toBe(200);
    expect((await ask(d, 'PATCH', '/api/v1/me', { name: 'Someone else' })).status).toBe(429);
    expect((await ask(d, 'PATCH', '/api/v1/me', { name: 'Sam 29' })).status).toBe(200);
    void j;
  });
});

describe('what one person or one address can pile up', () => {
  it('a person makes at most 1000 notebooks and 300 teams in all, admins aside', async () => {
    const { s, admin, ask, member } = await server();
    const lead = await member('Ms Patel');
    const sql = s.sqlOf('org', 'org');
    const made = (table: string, by: string, n: number) => {
      for (let i = 0; i < n; i++) sql.run(table === 'notebook' ? "INSERT INTO notebook (id, title, kind, state, created_by, created_at, updated_at) VALUES (?, 't', 'personal', 'active', ?, 1, 1)" : "INSERT INTO space (id, name, color, layout, join_mode, state, created_by, created_at, updated_at) VALUES (?, 't', 'teal', 'team', 'approve', 'active', ?, 1, 1)", crypto.randomUUID(), by);
    };
    made('notebook', lead.person!.id, 999);
    expect((await ask(lead, 'POST', '/api/v1/notebooks', { id: crypto.randomUUID(), title: 'One more', kind: 'personal' })).status).toBe(201);
    expect((await ask(lead, 'POST', '/api/v1/notebooks', { id: crypto.randomUUID(), title: 'Too many', kind: 'personal' })).status).toBe(403);
    made('space', lead.person!.id, 300);
    expect((await ask(lead, 'POST', '/api/v1/spaces', { name: 'Too many', color: 'teal', layout: 'team' })).status).toBe(403);
    made('notebook', admin.person!.id, 1001);
    expect((await ask(admin, 'POST', '/api/v1/notebooks', { id: crypto.randomUUID(), title: 'Admin', kind: 'personal' })).status).toBe(201);
  });

  it('an everyday member sends at most 300 changes an hour, a lead more, and reading is not counted', async () => {
    const { ask, member } = await server();
    const sam = await member('Sam', 'member');
    const kim = await member('Kim', 'lead');
    const put = (d: Awaited<ReturnType<typeof member>>) => ask(d, 'PATCH', '/api/v1/me', { name: 'Sam' });
    const codes: number[] = [];
    for (let i = 0; i < 305; i++) codes.push((await put(sam)).status);
    expect(codes.filter((c) => c === 429).length).toBeGreaterThan(0);
    expect((await ask(sam, 'GET', '/api/v1/me/devices')).status).toBe(200);
    for (let i = 0; i < 305; i++) expect((await put(kim)).status).toBe(200);
  });

  it('a school of 2000 joining from one address in an hour all get in', async () => {
    const { s, ask, member } = await server();
    const lead = await member('Ms Patel');
    const sp = await ask(lead, 'POST', '/api/v1/spaces', { name: 'Open', color: 'teal', layout: 'team' });
    const out: number[] = [];
    for (let i = 0; i < 2000; i++) out.push((await (await s.device()).join(sp.body.code.short, 'Kid')).status);
    expect(out.every((c) => c === 200)).toBe(true);
  }, 30_000); // thousands of real signatures: past the usual 5 seconds on a busy machine
});

describe('a class opening one view link together', () => {
  it('400 browsers from one address get in and 250 of them add the app', async () => {
    const s = new TestServer();
    s.viewer = true;
    const { admin } = await s.setUp('Eric', "Eric's notebooks", 'personal');
    const nb = crypto.randomUUID();
    await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' });
    const c = (await j(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'read', mode: 'open' }))).body;
    let added = 0;
    for (let i = 0; i < 400; i++) {
      const d = await s.device();
      s.clock.advance(1);
      expect((await d.join(c.short, 'Maya', { platform: 'web' })).status).toBe(200);
      if (i < 250) {
        await d.signIn();
        if ((await d.req('POST', '/api/v1/me/devices', {})).status === 201) added++;
      }
    }
    expect(added).toBe(250);
  }, 30_000);
});
