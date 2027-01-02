// What anyone who is signed in can write to the log, and how much of it, is limited: the log is never trimmed.
import { describe, expect, it } from 'vitest';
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
