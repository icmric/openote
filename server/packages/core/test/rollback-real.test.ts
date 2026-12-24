// Going back on a stand-in that really goes back (testkit `keepsHistory`): what devices, access and the
// organisation look like afterwards, and what is left when something fails or stops part-way.
import { describe, expect, it } from 'vitest';
import { TestDevice, TestServer, TEST_SECRETS } from '@openote/testkit';
import { verify } from '../src/org/audit.js';
import type { OrgActor } from '../src/org/actor.js';
import { j } from './fixtures.js';

const DAY = 86_400_000;
const line = (s: string) => new TextEncoder().encode(`${JSON.stringify({ s })}\n`);
const word = (b: Uint8Array) => (JSON.parse(new TextDecoder().decode(b)) as { s: string }).s;

async function server(notebooks = 1) {
  const s = new TestServer();
  s.keepsHistory = true;
  const { admin, recoveryCode } = await s.setUp('Eric', 'Notes', 'personal');
  s.clock.advance(15 * 60_000); // past its own beginning, which cannot be gone back to
  await admin.signIn();
  const ids: string[] = [];
  for (let i = 0; i < notebooks; i++) {
    const id = crypto.randomUUID();
    s.clock.advance(1);
    ids.push(id);
    expect((await admin.req('POST', '/api/v1/notebooks', { id, title: `Notebook ${i}`, kind: 'personal' })).status).toBe(201);
  }
  return { s, admin, recoveryCode, ids };
}
type S = Awaited<ReturnType<typeof server>>;
const write = async (d: TestDevice, nb: string, seq: number, text: string) => expect((await d.push(nb, line(text), { firstSeq: seq })).status).toBe(200);
const texts = async (d: TestDevice, nb: string) => (await d.readAll(nb)).batches.map((b) => word(b.body));
const epoch = (s: TestServer, nb: string) => s.sqlOf('notebook', nb).one<{ epoch: string }>('SELECT epoch FROM meta')?.epoch;
const actions = (s: TestServer) => s.sqlOf('org', 'org').all<{ action: string }>('SELECT action FROM audit ORDER BY id').map((r) => r.action);
const pending = (s: TestServer) => s.blobs.items.has('org/rollback/pending');
const back = async ({ s, admin }: Pick<S, 's' | 'admin'>, to: number) => {
  s.clock.advance(1);
  await admin.signIn();
  s.clock.advance(1);
  return j(await admin.req('POST', '/api/v1/org/rollback', { at: to, confirm: 'Notes' }));
};
/** Lets the server finish what it does by alarm. */
const settle = async (s: TestServer, turns = 80) => {
  for (let i = 0; i < turns; i++) {
    await s.fetch('/.well-known/openote');
    if (!pending(s)) return;
    s.clock.advance(1000);
    await s.runAlarms();
  }
  throw new Error('the rollback never finished');
};
const undo = (s: TestServer, recovery: string) => s.fetch('/api/v1/org/rollback/undo', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, recovery }) });

describe('going back, for real', () => {
  it('puts notebooks back, gives each a new epoch, and takes new edits; undo brings the later state back', async () => {
    const x = await server(2);
    const { s, admin, ids, recoveryCode } = x;
    const [a, b] = ids as [string, string];
    await write(admin, a, 1, 'one');
    await write(admin, b, 1, 'b-one');
    const first = epoch(s, a);
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    await write(admin, a, 2, 'two');
    const later = crypto.randomUUID();
    await admin.req('POST', '/api/v1/notebooks', { id: later, title: 'Later', kind: 'personal' });
    await write(admin, later, 1, 'late');

    const r = await back(x, to);
    expect(r).toMatchObject({ status: 202, body: { notebooks: 2 } });
    await settle(s);
    expect((await admin.signIn()).status).toBe(200);
    expect(await texts(admin, a)).toEqual(['one']);
    expect(await texts(admin, b)).toEqual(['b-one']);
    expect(epoch(s, a)).not.toBe(first);
    // The device sends again what the earlier state lacks.
    await write(admin, a, 2, 'two again');
    expect(await texts(admin, a)).toEqual(['one', 'two again']);
    expect(actions(s)).toContain('server.rollback');
    expect(verify(s.actorOf('org', 'org') as OrgActor)).toEqual({ ok: true, badAt: null });
    expect((await j(await admin.req('GET', '/api/v1/org/rollback'))).body).toMatchObject({ running: false, last: { to, kept: true } });

    s.clock.advance(1000);
    const second = epoch(s, a);
    expect((await undo(s, recoveryCode)).status).toBe(202);
    await settle(s);
    s.clock.advance(1);
    expect((await admin.signIn()).status).toBe(200);
    expect(await texts(admin, a)).toEqual(['one', 'two']);
    expect(await texts(admin, later)).toEqual(['late']);
    expect([first, second]).not.toContain(epoch(s, a));
    expect(verify(s.actorOf('org', 'org') as OrgActor)).toEqual({ ok: true, badAt: null });
    expect(actions(s).filter((n) => n === 'server.rollback')).toHaveLength(2);
  });

  it('access taken away afterwards is really taken away', async () => {
    const x = await server();
    const { s, admin, ids } = x;
    const nb = ids[0]!;
    const c = await j(await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'write', mode: 'open' }));
    const kim = await s.device();
    await kim.join(c.body.code ?? c.body.short, 'Kim');
    await kim.signIn();
    await write(kim, nb, 1, 'from Kim');
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await back(x, to);
    await settle(s);
    await admin.signIn();
    await kim.signIn();
    expect(await texts(kim, nb)).toEqual(['from Kim']);
    const people = (await j(await admin.req('GET', `/api/v1/notebooks/${nb}/sharing`))).body.people as { person: string; name: string }[];
    expect((await admin.req('DELETE', `/api/v1/notebooks/${nb}/people/${people.find((p) => p.name === 'Kim')!.person}`)).status).toBe(200);
    expect(Object.keys(s.accessCopy(nb).people)).toHaveLength(1);
    expect((await kim.push(nb, line('no'), { firstSeq: 2 })).status).not.toBe(200);
  });

  it('a notebook that cannot go back stops it, and everything is as it was', async () => {
    const x = await server(9);
    const { s, admin, ids } = x;
    for (const nb of ids) await write(admin, nb, 1, 'one');
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    for (const nb of ids) await write(admin, nb, 2, 'two');
    s.restoreFails = (k) => k === `notebook:${ids[8]}`;
    expect((await back(x, to)).status).toBeGreaterThanOrEqual(500);
    s.restoreFails = null;
    await settle(s);
    await admin.signIn();
    for (const nb of ids) expect(await texts(admin, nb)).toEqual(['one', 'two']);
    expect(actions(s)).toContain('server.rollback-failed');
    expect(actions(s)).not.toContain('server.rollback');
    // And it can be tried again.
    s.clock.advance(1);
    expect((await back(x, to)).status).toBe(202);
    await settle(s);
    await admin.signIn();
    for (const nb of ids) expect(await texts(admin, nb)).toEqual(['one']);
  });

  it('a stop while notebooks are moving, then one that cannot: those that had gone come back', async () => {
    const x = await server(40);
    const { s, admin, ids } = x;
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    for (const nb of ids) await write(admin, nb, 1, 'kept');
    s.restoreFails = (k) => k === `notebook:${ids[30]}`;
    expect((await back(x, to)).status).toBeGreaterThanOrEqual(500);
    await settle(s);
    s.restoreFails = null;
    s.clock.advance(1);
    await admin.signIn();
    for (const nb of ids) expect(await texts(admin, nb)).toEqual(['kept']);
  });

  it('the organisation cannot go back: the notebooks come back too', async () => {
    const x = await server(2);
    const { s, admin, ids } = x;
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    await write(admin, ids[0]!, 1, 'kept');
    s.restoreFails = (k) => k === 'org:org';
    expect((await back(x, to)).status).toBeGreaterThanOrEqual(500);
    s.restoreFails = null;
    await settle(s);
    await admin.signIn();
    expect(await texts(admin, ids[0]!)).toEqual(['kept']);
  });

  it('a large server goes in several runs, and the state says it is under way', async () => {
    const x = await server(320);
    const { s, admin, ids } = x;
    await write(admin, ids[0]!, 1, 'one');
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    await write(admin, ids[0]!, 2, 'two');
    await write(admin, ids[319]!, 1, 'late');
    expect((await back(x, to)).status).toBe(202);
    s.clock.advance(1);
    expect((await j(await admin.req('GET', '/api/v1/org/rollback'))).body.running).toBe(true);
    s.clock.advance(1);
    expect((await admin.req('POST', '/api/v1/org/rollback', { at: to, confirm: 'Notes' })).status).toBe(503);
    await settle(s);
    await admin.signIn();
    expect(await texts(admin, ids[0]!)).toEqual(['one']);
    expect(await texts(admin, ids[319]!)).toEqual([]);
  }, 60_000);

  it('actors that take a moment to end still get their new epoch', async () => {
    const x = await server();
    const { s, admin, ids } = x;
    await write(admin, ids[0]!, 1, 'one');
    const first = epoch(s, ids[0]!);
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    s.restartAfter = 3;
    expect((await back(x, to)).status).toBe(202);
    await settle(s);
    expect(epoch(s, ids[0]!)).not.toBe(first);
  });

  it.each([1, 2, 3, 4, 5, 6, 7, 8, 9, 10])('a stop at write %i of the record: it carries on, and undo still brings the later state back', async (n) => {
    const x = await server(30);
    const { s, admin, ids, recoveryCode } = x;
    for (const nb of ids) await write(admin, nb, 1, 'one');
    s.clock.advance(DAY);
    const to = s.clock.now();
    s.clock.advance(DAY);
    await admin.signIn();
    for (const nb of ids) await write(admin, nb, 2, 'two');
    // The host dies while the record is written for the nth time: that run never gets any further.
    const put = s.blobs.put.bind(s.blobs);
    let writes = 0;
    let died = false;
    s.blobs.put = async (key, body, size) => {
      if (key.startsWith('org/rollback/') && ++writes === n) {
        died = true;
        await new Promise(() => undefined);
      }
      return put(key, body, size);
    };
    void back(x, to).catch(() => undefined);
    for (let i = 0; i < 200 && !died; i++) {
      await new Promise((r) => setTimeout(r, 1));
      if (i > 20 && !died) void s.fetch('/.well-known/openote').catch(() => undefined);
      if (i > 40 && !died) { s.clock.advance(1000); void s.runAlarms().catch(() => undefined); }
    }
    s.blobs.put = put;
    s.crash('org', 'org');
    await settle(s);
    s.clock.advance(1);
    await admin.signIn();
    const now = await texts(admin, ids[0]!);
    for (const nb of ids) expect(await texts(admin, nb)).toEqual(now); // all or none
    if (n > 1) {
      expect(now).toEqual(['one']);
      s.clock.advance(1000);
      expect((await undo(s, recoveryCode)).status).toBe(202);
      await settle(s);
      s.clock.advance(1);
      await admin.signIn();
      for (const nb of ids) expect(await texts(admin, nb)).toEqual(['one', 'two']);
    }
  });

  // As on Cloudflare itself (tried there 24 Dec 2026): what is written is in the history about two minutes later.
  describe('a history that is written down late', () => {
    const MIN = 60_000;
    async function late() {
      const s = new TestServer();
      s.keepsHistory = true;
      s.historyLag = 2 * MIN;
      const { admin, recoveryCode } = await s.setUp('Eric', 'Notes', 'personal');
      const make = async () => {
        const id = crypto.randomUUID();
        expect((await admin.req('POST', '/api/v1/notebooks', { id, title: 'N', kind: 'personal' })).status).toBe(201);
        return id;
      };
      const wait = async (min: number) => {
        s.clock.advance(min * MIN);
        await admin.signIn();
      };
      return { s, admin, recoveryCode, make, wait };
    }

    it('a notebook made just before the time does not stop it, and keeps its first moments', async () => {
      const { s, admin, make, wait } = await late();
      await wait(15);
      const old = await make();
      await write(admin, old, 1, 'one');
      await wait(5);
      const young = await make();
      await write(admin, young, 1, 'first');
      await wait(1);
      const to = s.clock.now();
      await wait(9);
      await write(admin, old, 2, 'two');
      await write(admin, young, 2, 'second');
      await wait(5);
      expect(await back({ s, admin }, to)).toMatchObject({ status: 202, body: { notebooks: 2 } });
      await settle(s);
      await admin.signIn();
      expect(await texts(admin, old)).toEqual(['one']);
      expect(await texts(admin, young)).toEqual(['first']);
    });

    it('a notebook only minutes old is left as it is', async () => {
      const { s, admin, make, wait } = await late();
      await wait(15);
      const old = await make();
      await write(admin, old, 1, 'one');
      await wait(5);
      const young = await make();
      await write(admin, young, 1, 'first');
      s.clock.advance(20_000);
      const to = s.clock.now();
      s.clock.advance(20_000);
      expect(await back({ s, admin }, to)).toMatchObject({ status: 202, body: { notebooks: 1 } });
      await settle(s);
      expect(s.sqlOf('notebook', young).one<{ n: number }>('SELECT COUNT(*) AS n FROM batch')!.n).toBe(1);
    });

    it('a notebook whose history is really missing still stops it', async () => {
      const { s, admin, make, wait } = await late();
      await wait(15);
      const id = await make();
      await wait(5);
      const to = s.clock.now();
      await wait(60);
      s.forget('notebook', id);
      expect((await back({ s, admin }, to)).status).toBe(503);
      expect(pending(s)).toBe(false);
    });

    it('cannot be chosen near its own beginning', async () => {
      const { s, admin, wait } = await late();
      await wait(9);
      expect((await j(await admin.req('GET', '/api/v1/org/rollback'))).body.available).toBe(false);
      const early = s.clock.now();
      await wait(30);
      const g = (await j(await admin.req('GET', '/api/v1/org/rollback'))).body;
      expect(g.available).toBe(true);
      expect(g.earliest).toBeGreaterThan(early);
      expect((await back({ s, admin }, early)).status).toBe(400);
    });

    it('an organisation found empty afterwards goes forward again, with everything', async () => {
      const { s, admin, make, wait } = await late();
      await wait(15);
      const id = await make();
      await write(admin, id, 1, 'one');
      await wait(20);
      const to = s.clock.now() - 60_000;
      await write(admin, id, 2, 'two');
      s.historyLag = 1000;
      s.empties = 'org:org'; // the bookmark is from before it was set up, whatever the times say
      await wait(1);
      await back({ s, admin }, to);
      await settle(s);
      await admin.signIn();
      expect(await texts(admin, id)).toEqual(['one', 'two']);
      expect(actions(s)).toContain('server.rollback-failed');
      expect(actions(s)).not.toContain('server.rollback');
    });

    it('a notebook found empty afterwards is put back where it was', async () => {
      const { s, admin, make, wait } = await late();
      await wait(15);
      const id = await make();
      await write(admin, id, 1, 'one');
      await wait(20);
      const to = s.clock.now();
      await wait(10);
      s.empties = `notebook:${id}`;
      expect((await back({ s, admin }, to)).status).toBe(202);
      await settle(s);
      await admin.signIn();
      expect(await texts(admin, id)).toEqual(['one']);
      expect(actions(s)).toContain('server.rollback');
    });
  });

  it('a new admin asks first', async () => {
    const { s, admin } = await server();
    const orgSql = s.sqlOf('org', 'org');
    const me = orgSql.one<{ id: string }>("SELECT id FROM person WHERE name = 'Eric'")!.id;
    orgSql.run("INSERT INTO person (id, name, status, role, created_at, updated_at) SELECT 'p2', 'Old', 'active', 'admin', created_at, updated_at FROM person WHERE id = ?", me);
    orgSql.run('UPDATE person SET admin_since = ?, trusted = 0 WHERE id = ?', s.clock.now(), me);
    s.clock.advance(DAY);
    await admin.signIn();
    const r = await j(await admin.req('POST', '/api/v1/org/rollback', { at: s.clock.now() - 1000, confirm: 'Notes' }));
    expect(r).toMatchObject({ status: 202, body: { state: 'open' } });
  });
});
