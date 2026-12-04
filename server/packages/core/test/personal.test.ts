// "Just me" servers and sharing a notebook (docs/server/14). Step 8a: the organisation kind, its
// settings, and the migration that makes room for it without losing what a server already holds.
import { describe, expect, it } from 'vitest';
import { NodeSql, TestServer, TEST_SECRETS } from '@openote/testkit';
import { migrate } from '@openote/core';
import { ORG_MIGRATIONS } from '../src/org/schema.js';
import { SETTINGS } from '../src/org/settings.js';
import { j } from './fixtures.js';

describe('a "Just me" server (14 §3.1)', () => {
  it('is set up like any other, and its owner can keep and share their own notebooks', async () => {
    const s = new TestServer();
    const { admin } = await s.setUp('Eric', "Eric's notebooks", 'personal');
    const wk = await j(await s.fetch('/.well-known/openote'));
    expect(wk.body.kind).toBe('personal');
    const session = await j(await admin.signIn());
    expect(session.body.org.kind).toBe('personal');
    expect(session.body.devices.max).toBe(5);
    const nb = crypto.randomUUID();
    const made = await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' });
    expect(made.status).toBe(201);
  });

  it('has its own defaults: no classes, sharing on, no per-person limit', () => {
    expect(SETTINGS['spaces.whoCreates']!.personal).toBe('admins');
    expect(SETTINGS['personal.membersMayShare']!.personal).toBe(true);
    expect(SETTINGS['storage.limit.member']!.personal).toBe(null);
    // Every setting has a value for every kind.
    for (const [key, v] of Object.entries(SETTINGS)) expect(Object.keys(v).sort(), key).toEqual(['business', 'personal', 'school']);
  });

  it('an unknown kind from the form is a school, never something guessed', async () => {
    const s = new TestServer();
    const r = await s.fetch('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ code: TEST_SECRETS.SETUP_TOKEN, kind: 'club', name: 'R', timeZone: 'UTC', updatesTime: '00:00', adminName: 'A', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: 'true' }).toString(),
    });
    expect(r.status).toBe(201);
    expect((await j(await s.fetch('/.well-known/openote'))).body.kind).toBe('school');
  });
});

describe('migration 4 (14 §3.1, §3.2)', () => {
  it('keeps an existing organisation, its codes and its join requests, foreign keys and all', () => {
    const sql = new NodeSql();
    expect(migrate(sql, ORG_MIGRATIONS.slice(0, 3))).toBe(3);
    sql.run("INSERT INTO org (id, name, kind, time_zone, locale, created_at, updated_at) VALUES ('o', 'Riverside', 'school', 'UTC', 'en-AU', 1, 1)");
    sql.run("INSERT INTO code (id, scope, short, token_hash, state, created_by, created_at) VALUES ('c1', 'staff', 'ABCDEFGH', x'01', 'active', 'p', 1)");
    sql.run("INSERT INTO join_request (id, code_id, device_id, public_key, name, platform, app_version, state, created_at) VALUES ('j1', 'c1', 'd', x'02', 'Sam', 'windows', '1.0.4', 'pending', 1)");

    expect(migrate(sql, ORG_MIGRATIONS)).toBe(ORG_MIGRATIONS.length);
    expect(sql.one<{ kind: string; name: string }>('SELECT kind, name FROM org')).toEqual({ kind: 'school', name: 'Riverside' });
    expect(sql.one<{ short: string }>("SELECT short FROM code WHERE id = 'c1'")?.short).toBe('ABCDEFGH');
    expect(sql.one<{ name: string }>("SELECT name FROM join_request WHERE id = 'j1'")?.name).toBe('Sam');
    expect(sql.all('PRAGMA foreign_key_check')).toEqual([]);

    // The new shapes are allowed, and the old rules still hold.
    sql.run("UPDATE org SET kind = 'personal'");
    sql.run("INSERT INTO code (id, scope, notebook_id, level, mode, short, token_hash, state, created_by, created_at) VALUES ('c2', 'notebook', 'n', 'read', 'approve', 'JKMNPQRS', x'03', 'active', 'p', 1)");
    expect(() => sql.run("INSERT INTO code (id, scope, notebook_id, level, short, token_hash, state, created_by, created_at) VALUES ('c3', 'notebook', 'n', 'manage', 'TUVWXYZ2', x'04', 'active', 'p', 1)")).toThrow();
    expect(() => sql.run("INSERT INTO join_request (id, code_id, device_id, public_key, name, platform, app_version, state, created_at) VALUES ('j2', 'nope', 'd', x'02', 'Sam', 'w', '1', 'pending', 1)")).toThrow();
    expect(sql.all("SELECT name FROM sqlite_master WHERE name LIKE '%_v4%'")).toEqual([]);
  });
});
