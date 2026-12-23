// Step 4d: storage limits and use (spec 15 §7.2 rule 4, §9.3; build plan 12 §13).
import { describe, expect, it } from 'vitest';
import nodeCrypto from 'node:crypto';
import type { TestDevice, TestServer } from '@openote/testkit';
import { putSetting } from '../src/org/settings.js';
import { aClass, j, notebooks } from './fixtures.js';

const idOf = async (d: TestDevice, kind: string) => (await notebooks(d)).find((n) => n.kind === kind)!.id;
const sha = (b: Uint8Array) => nodeCrypto.createHash('sha256').update(b).digest('hex');
const bytes = (n: number, seed = 1) => new Uint8Array(n).map((_, i) => (i * 7 + seed) & 255);
/** A valid batch (one JSON number per line, padded) of exactly n bytes. */
const batch = (n: number, seed = 1) => new TextEncoder().encode(" ".repeat(n - 2) + String(seed % 10) + "\n");
const setting = (s: TestServer, key: string, value: number | null) => putSetting(s.sqlOf('org', 'org'), key, value, null, s.clock.now());
const usage = (s: TestServer, person: string) => s.sqlOf('org', 'org').all<{ notebook_id: string; log_bytes: number; file_bytes: number }>('SELECT notebook_id, log_bytes, file_bytes FROM usage WHERE person_id = ?', person);

async function setUp() {
  const c = await aClass();
  const sam = await c.student('Sam Lee');
  return { ...c, sam, part: await idOf(sam, 'part') };
}

describe('use is reported (02 §3.7)', () => {
  it('a minute after a change, per person and notebook: log bytes and files uploaded first', async () => {
    const { s, sam, part } = await setUp();
    await sam.push(part, batch(500), { firstSeq: 1 });
    const f = bytes(300, 2);
    await sam.putFile(part, sha(f), f);
    expect(usage(s, sam.person!.id)).toEqual([]);
    s.clock.advance(60_000);
    await s.runAlarms();
    expect(usage(s, sam.person!.id)).toEqual([{ notebook_id: part, log_bytes: 500, file_bytes: 300 }]);
  });

  it('a report that cannot be sent is tried again', async () => {
    const { s, sam, part } = await setUp();
    await sam.push(part, batch(10), { firstSeq: 1 });
    const call = s.call.bind(s);
    let refuse = true;
    s.call = (kind, id, req) => (refuse && kind === 'org' && new URL(req.url).pathname.endsWith('_usage') ? Promise.reject(new Error('down')) : call(kind, id, req));
    s.clock.advance(60_000);
    await s.runAlarms();
    expect(usage(s, sam.person!.id)).toEqual([]);
    refuse = false;
    s.clock.advance(60_000);
    await s.runAlarms();
    expect(usage(s, sam.person!.id)).toHaveLength(1);
  });
});

describe('limits (spec §9.3)', () => {
  it('a file over the largest allowed is file_too_large, with the limit', async () => {
    const { s, sam, part } = await setUp();
    setting(s, 'storage.maxFile', 100);
    const f = bytes(101);
    const r = await j(await sam.putFile(part, sha(f), f));
    expect(r.status).toBe(413);
    expect(r.body).toMatchObject({ error: 'file_too_large', limit: 100 });
    const start = await j(await sam.nb('POST', `/api/v1/n/${part}/files/${sha(f)}/upload`, { size: 101, mime: 'image/png' }));
    expect(start.body.error).toBe('file_too_large');
  });

  it('over the person’s limit: uploads and pushes are refused with limit and used', async () => {
    const { s, sam, part } = await setUp();
    setting(s, 'storage.limit.member', 1000);
    await sam.push(part, batch(900), { firstSeq: 1 });
    s.clock.advance(60_000);
    await s.runAlarms();
    const f = bytes(200);
    const up = await j(await sam.putFile(part, sha(f), f));
    expect(up.status).toBe(507);
    expect(up.body).toMatchObject({ error: 'over_limit', limit: 1000, used: 900 });
    const push = await j(await sam.push(part, batch(200, 3), { firstSeq: 2 }));
    expect(push.body).toMatchObject({ t: 'nack', error: 'over_limit', limit: 1000, used: 900 });
    // A resend of work already sent is still acknowledged.
    expect((await j(await sam.push(part, batch(900), { firstSeq: 1 }))).body).toMatchObject({ t: 'ack', pos: 1 });
  });

  it('a person’s own limit wins over their role’s', async () => {
    const { s, sam, part } = await setUp();
    s.sqlOf('org', 'org').run('UPDATE person SET storage_limit = 50 WHERE id = ?', sam.person!.id);
    const f = bytes(60);
    expect((await j(await sam.putFile(part, sha(f), f))).body.error).toBe('over_limit');
  });

  it('if limits cannot be asked, an upload waits (busy) but a push goes through', async () => {
    const { s, sam, part } = await setUp();
    const call = s.call.bind(s);
    s.call = (kind, id, req) => (kind === 'org' && new URL(req.url).pathname.endsWith('_quota') ? Promise.reject(new Error('down')) : call(kind, id, req));
    const f = bytes(10);
    const up = await j(await sam.putFile(part, sha(f), f));
    expect(up.status).toBe(503);
    expect(up.body.error).toBe('busy');
    expect((await j(await sam.push(part, batch(10), { firstSeq: 1 }))).body.t).toBe('ack');
  });
});
