// Putting an archive into a new server when things go wrong or are large (docs/server/05 §8): answers
// lost on the way, an import given up, many notebooks, and access changed straight afterwards.
import nodeCrypto from 'node:crypto';
import { describe, expect, it } from 'vitest';
import { TestDevice, TestServer, TEST_SECRETS } from '@openote/testkit';
import { newRecoveryCode, showRecoveryCode } from '../src/index.js';
import { j } from './fixtures.js';

const line = (n: number) => new TextEncoder().encode(`{"n":${n}}\n`);

async function home(count: number) {
  const s = new TestServer();
  const { admin } = await s.setUp('Sam', 'Home', 'personal');
  const ids: string[] = [];
  for (let i = 0; i < count; i++) {
    const id = crypto.randomUUID();
    s.clock.advance(1);
    expect((await admin.req('POST', '/api/v1/notebooks', { id, title: `Book ${i}`, kind: 'personal' })).status).toBe(201);
    expect((await admin.push(id, line(1), { firstSeq: 1 })).status).toBe(200);
    ids.push(id);
  }
  return { s, admin, ids: ids.sort() };
}

async function take(s: TestServer, admin: TestDevice, key: string): Promise<unknown[]> {
  const lines: unknown[] = [];
  for (let cursor: unknown = null; ; ) {
    s.clock.advance(1);
    const r = await j(await admin.req('POST', '/api/v1/org/archive', { key, cursor }));
    expect(r.status).toBe(200);
    lines.push(r.body.line);
    if (!r.body.next) return lines;
    cursor = r.body.next;
  }
}
const put = (s: TestServer, key: string, l: unknown) =>
  s.fetch('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, key, line: l }) }).then(j);
const moved = async (d: TestDevice, to: TestServer) => TestDevice.fromKeys((p, i) => to.fetch(p, i), to.origin, await d.saveKeys(), { now: () => to.clock.now() });

describe('an archive put into a new server', () => {
  it('takes every page twice, as when each answer was lost, with a file in many pieces', async () => {
    const { s, admin, ids } = await home(3);
    const file = new Uint8Array(1_500_000).map((_, i) => (i * 7) & 255);
    const id = nodeCrypto.createHash('sha256').update(file).digest('hex');
    expect((await admin.putFile(ids[1]!, id, file, { mime: 'image/png' })).status).toBe(201);
    const key = showRecoveryCode(newRecoveryCode());
    const lines = await take(s, admin, key);
    const fresh = new TestServer();
    for (const [i, l] of lines.entries()) {
      expect((await put(fresh, key, l)).status).toBe(200);
      const again = await put(fresh, key, l);
      // The last one: it is done, and the server says it is already set up.
      expect(again.status, `page ${i}`).toBe(i === lines.length - 1 ? 404 : 200);
    }
    const a = await moved(admin, fresh);
    expect((await a.signIn()).status).toBe(200);
    const got = new Uint8Array(await (await a.getFile(ids[1]!, id)).arrayBuffer());
    expect(nodeCrypto.createHash('sha256').update(got).digest('hex')).toBe(id);
    for (const nb of ids) {
      expect((await a.readAll(nb)).batches).toHaveLength(1);
      expect((await a.push(nb, line(2), { firstSeq: 2 })).status).toBe(200);
    }
  });

  it('given up part-way and set up as a new server: nobody and nothing from the archive is on it', async () => {
    const { s, admin } = await home(3);
    const key = showRecoveryCode(newRecoveryCode());
    const lines = await take(s, admin, key);
    const old = (await j(await s.fetch('/.well-known/openote'))).body;
    const fresh = new TestServer();
    for (const l of lines.slice(0, 2)) expect((await put(fresh, key, l)).status).toBe(200);
    const { admin: kim } = await fresh.setUp('Kim', 'Other', 'personal');
    const ghost = await moved(admin, fresh);
    expect((await ghost.signIn()).status).not.toBe(200);
    const session = (await j(await kim.signIn())).body;
    expect(session.notebooks).toEqual([]);
    const about = (await j(await fresh.fetch('/.well-known/openote'))).body;
    expect(about.key).not.toBe(old.key);
    expect(session.org.id).not.toBe((await j(await admin.signIn())).body.org.id);
    fresh.clock.advance(1);
    expect(JSON.stringify((await j(await kim.req('GET', '/api/v1/org/audit'))).body)).not.toContain('Sam');
  });

  it('many notebooks: each is finished as it comes, and all are told who may use them', async () => {
    const { s, admin, ids } = await home(130);
    const key = showRecoveryCode(newRecoveryCode());
    const lines = await take(s, admin, key);
    const fresh = new TestServer();
    for (const l of lines.slice(0, -1)) expect((await put(fresh, key, l)).status).toBe(200);
    const left = () => fresh.actorOf('org', 'org').env.sql.one<{ n: number }>("SELECT COUNT(*) AS n FROM notebook WHERE access_pushed != -1")!.n;
    expect(left()).toBeLessThanOrEqual(2);
    expect((await put(fresh, key, lines.at(-1))).status).toBe(200);
    for (let i = 0; i < 5; i++) {
      fresh.clock.advance(2000);
      await fresh.runAlarms();
    }
    const { n } = fresh.actorOf('org', 'org').env.sql.one<{ n: number }>('SELECT COUNT(*) AS n FROM notebook WHERE access_pushed < access_version')!;
    expect(n).toBe(0);
    const a = await moved(admin, fresh);
    await a.signIn();
    expect((await a.push(ids[129]!, line(2), { firstSeq: 2 })).status).toBe(200);
  }, 60_000);

  it('someone removed straight after the move is really out, even when the archive was taken while access changed', async () => {
    const { s, admin, ids } = await home(1);
    const nb = ids[0]!;
    const code = (await j(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' }))).body;
    const kim = await s.device();
    await kim.join(code.code ?? code.short, 'Kim');
    expect((await kim.signIn()).status).toBe(200);
    // What it looks like when the notebook's page is read after several changes the organisation's page missed.
    s.actorOf('notebook', nb).env.sql.run('UPDATE meta SET acl_version = acl_version + 5');
    const key = showRecoveryCode(newRecoveryCode());
    const lines = await take(s, admin, key);
    const fresh = new TestServer();
    for (const l of lines) expect((await put(fresh, key, l)).status).toBe(200);
    const [a, k] = [await moved(admin, fresh), await moved(kim, fresh)];
    await a.signIn();
    await k.signIn();
    expect((await k.push(nb, line(1), { firstSeq: 1 })).status).toBe(200);
    const { people } = (await j(await a.req('GET', `/api/v1/notebooks/${nb}/sharing`))).body;
    expect((await a.req('DELETE', `/api/v1/notebooks/${nb}/people/${people.find((p: { name: string }) => p.name === 'Kim').person}`)).status).toBe(200);
    expect((await k.push(nb, line(2), { firstSeq: 2 })).status).not.toBe(200);
  });
});

describe('what belongs to the host', () => {
  it('stays out of an archive, and is not emptied by one', async () => {
    const { s, admin, ids } = await home(1);
    const host = (t: TestServer, kind: 'org' | 'notebook', id: string, v: string) => {
      const { sql } = t.actorOf(kind, id).env;
      sql.run('CREATE TABLE IF NOT EXISTS _host (k TEXT PRIMARY KEY, v TEXT NOT NULL)');
      sql.run("INSERT INTO _host (k, v) VALUES ('id', ?)", v);
    };
    host(s, 'org', 'org', 'old');
    host(s, 'notebook', ids[0]!, 'old');
    const key = showRecoveryCode(newRecoveryCode());
    const lines = await take(s, admin, key);
    const fresh = new TestServer();
    await fresh.fetch('/.well-known/openote');
    host(fresh, 'org', 'org', 'new');
    for (const l of lines) expect((await put(fresh, key, l)).status).toBe(200);
    expect(fresh.actorOf('org', 'org').env.sql.one<{ v: string }>("SELECT v FROM _host WHERE k = 'id'")).toEqual({ v: 'new' });
  });
});
