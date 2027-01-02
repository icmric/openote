// Letting go of replaced file versions (spec 15 §9.4): they stop counting at once, an edit that uses
// one takes it back, and only 30 days later are the bytes removed, for good.
import { describe, expect, it } from 'vitest';
import nodeCrypto from 'node:crypto';
import { validate } from '@openote/protocol';
import { TestDevice, TestServer, TEST_SECRETS } from '@openote/testkit';
import { newRecoveryCode, showRecoveryCode } from '../src/index.js';
import { putSetting } from '../src/org/settings.js';
import { aClass, j, notebooks } from './fixtures.js';

const DAY = 86_400_000;
const sha = (b: Uint8Array) => nodeCrypto.createHash('sha256').update(b).digest('hex');
const bytes = (n: number, seed = 1) => new Uint8Array(n).map((_, i) => (i * 7 + seed) & 255);
/** A valid batch (one JSON number per line, padded) of exactly n bytes. */
const batch = (n: number, seed = 1) => new TextEncoder().encode(" ".repeat(n - 2) + String(seed % 10) + "\n");
const DOCX = 'application/vnd.openxmlformats-officedocument.wordprocessingml.document';

async function setUp() {
  const c = await aClass();
  const { s } = c;
  const sam = await c.student('Sam Lee');
  const kim = await c.student('Kim Tran');
  const all = await notebooks(sam);
  const id = (kind: string) => all.find((n) => n.kind === kind)!.id;
  /** Time passes; the devices sign in again. */
  const later = async (days: number) => {
    s.clock.advance(days * DAY);
    await s.runAlarms();
    for (const d of [sam, kim, c.teacher, c.admin]) await d.signIn();
  };
  const meta = (nb: string) => s.sqlOf('notebook', nb).one<{ epoch: string; last_pos: number }>('SELECT epoch, last_pos FROM meta')!;
  const letGo = async (d: TestDevice, nb: string, ids: string[], at: { epoch?: string; pos?: number } = {}) => {
    const m = meta(nb);
    const body = { ids, epoch: m.epoch, pos: m.last_pos, ...at };
    expect(validate('http', 'filesLetGoRequest', body)).toEqual([]);
    return j(await d.nb('POST', `/api/v1/n/${nb}/files/let-go`, body));
  };
  const missing = async (d: TestDevice, nb: string, ids: string[]) => (await j(await d.nb('POST', `/api/v1/n/${nb}/files/missing`, { ids }))).body.missing;
  const stored = () => [...s.blobs.items.keys()].filter((k) => k.startsWith('file/')).length;
  const used = async (person: string) => {
    s.clock.advance(60_000);
    await s.runAlarms();
    return s.sqlOf('org', 'org').one<{ n: number }>('SELECT COALESCE(SUM(file_bytes), 0) AS n FROM usage WHERE person_id = ?', person)!.n;
  };
  return { ...c, sam, kim, part: id('part'), material: id('material'), later, meta, letGo, missing, stored, used };
}

async function put(d: TestDevice, nb: string, b: Uint8Array) {
  expect((await d.putFile(nb, sha(b), b, { mime: DOCX })).status).toBe(201);
  return sha(b);
}

describe('letting go of a file', () => {
  it('stops counting it at once, still serves it for 30 days, then removes only it', async () => {
    const { sam, part, later, letGo, stored, used } = await setUp();
    const old = await put(sam, part, bytes(5000, 1));
    await later(31);
    const now = await put(sam, part, bytes(6000, 2));
    expect(await used(sam.person!.id)).toBe(11_000);

    const r = await letGo(sam, part, [old, old, sha(bytes(9))]);
    expect(r.body).toEqual({ letGo: [old] });
    expect(validate('http', 'filesLetGo', r.body)).toEqual([]);
    expect(await used(sam.person!.id)).toBe(6000);
    const got = await sam.getFile(part, old);
    expect(got.status).toBe(200);
    expect(got.headers.get('Content-Type')).toBe(DOCX);
    expect(sha(new Uint8Array(await got.arrayBuffer()))).toBe(old);

    await later(29);
    expect(stored()).toBe(2);
    await later(2);
    expect(stored()).toBe(1);
    expect((await sam.getFile(part, old)).status).toBe(404);
    expect((await sam.getFile(part, now)).status).toBe(200);
  });

  it('an edit that uses it again takes it back, even with no room left', async () => {
    const { s, sam, part, later, letGo, missing, stored, used } = await setUp();
    const f = await put(sam, part, bytes(5000));
    await later(31);
    await letGo(sam, part, [f]);
    await later(20);
    // The app asks first; the bytes are here, so nothing is sent.
    expect(await missing(sam, part, [f])).toEqual([]);
    putSetting(s.sqlOf('org', 'org'), 'storage.limit.member', 5000, null, s.clock.now());
    expect((await sam.push(part, batch(10), { firstSeq: 1, refs: [f] })).status).toBe(200);
    expect(await used(sam.person!.id)).toBe(5000);
    await later(40);
    expect(stored()).toBe(1);
    expect((await sam.getFile(part, f)).status).toBe(200);
  });

  it('on its last day, and after it is gone, it is asked for again and stays', async () => {
    const { sam, part, later, letGo, missing, stored } = await setUp();
    const a = await put(sam, part, bytes(5000, 1));
    const b = await put(sam, part, bytes(5000, 2));
    await later(31);
    await letGo(sam, part, [a, b]);
    await later(29.5);
    expect(await missing(sam, part, [a, b])).toEqual([a, b]);
    await put(sam, part, bytes(5000, 1));
    await later(1);
    expect(stored()).toBe(1);
    expect(await missing(sam, part, [a, b])).toEqual([b]);
    await put(sam, part, bytes(5000, 2));
    await later(40);
    expect((await sam.getFile(part, a)).status).toBe(200);
    expect((await sam.getFile(part, b)).status).toBe(200);
  });

  it('leaves alone a file an edit the device has not seen uses, or when it read another history', async () => {
    const { sam, part, later, meta, letGo } = await setUp();
    const f = await put(sam, part, bytes(5000));
    await later(31);
    const seen = meta(part).last_pos;
    await sam.push(part, batch(10), { firstSeq: 1, refs: [f] });
    expect((await letGo(sam, part, [f], { pos: seen })).body.letGo).toEqual([]);
    expect((await letGo(sam, part, [f], { epoch: 'another' })).body.letGo).toEqual([]);
    expect((await letGo(sam, part, [f], { pos: seen + 100 })).body.letGo).toEqual([]);
    expect((await letGo(sam, part, [f])).body.letGo).toEqual([f]);
  });

  it('only a person’s own files, or any for who manages it, never a recent one, never by a reader', async () => {
    const { sam, kim, teacher, part, material, later, letGo } = await setUp();
    const f = await put(sam, part, bytes(5000));
    expect((await letGo(sam, part, [f])).body.letGo).toEqual([]);
    await later(31);
    expect((await letGo(kim, part, [f])).status).toBeGreaterThanOrEqual(400);
    // The same person's rule, without the level: as if someone else had put it there.
    const g = await put(teacher, material, bytes(100));
    await later(31);
    expect((await letGo(sam, material, [g])).status).toBe(403);
    expect((await letGo(teacher, material, [g])).body.letGo).toEqual([g]);
    expect((await sam.nb('POST', `/api/v1/n/${part}/files/let-go`, { ids: [f] })).status).toBe(400);
  });

  it('someone who may write but not manage cannot let go of another person’s file', async () => {
    const { s, sam, teacher, part, later, letGo } = await setUp();
    const f = await put(sam, part, bytes(5000));
    await later(31);
    s.sqlOf('notebook', part).run('UPDATE file SET uploaded_by = ?', teacher.person!.id);
    expect((await letGo(sam, part, [f])).body.letGo).toEqual([]);
    expect((await sam.getFile(part, f)).status).toBe(200);
  });

  it('a file store that cannot be reached is tried again', async () => {
    const { s, sam, part, later, letGo, stored } = await setUp();
    const f = await put(sam, part, bytes(5000));
    await later(31);
    await letGo(sam, part, [f]);
    const real = s.blobs.delete.bind(s.blobs);
    s.blobs.delete = () => Promise.reject(new Error('down'));
    await later(31);
    expect(stored()).toBe(1);
    s.blobs.delete = real;
    await later(1);
    expect(stored()).toBe(0);
  });

  it('a copy sent again while old ones are being removed is not removed with them', async () => {
    const { s, sam, part, later, letGo, stored } = await setUp();
    const f = await put(sam, part, bytes(5000));
    await later(31);
    await letGo(sam, part, [f]);
    let go!: () => void;
    const wait = new Promise<void>((r) => (go = r));
    const real = s.blobs.put.bind(s.blobs);
    s.blobs.put = async (...a) => {
      const done = await real(...a);
      await wait;
      return done;
    };
    s.clock.advance(31 * DAY);
    await sam.signIn();
    const sending = sam.putFile(part, f, bytes(5000), { mime: DOCX });
    await new Promise((r) => setTimeout(r, 20));
    await s.runAlarms();
    go();
    expect((await sending).status).toBe(201);
    s.blobs.put = real;
    await later(1);
    expect(stored()).toBe(1);
    expect((await sam.getFile(part, f)).status).toBe(200);
  });

  it('moves with an organisation archive, still let go', async () => {
    const { admin, sam, part, later, letGo } = await setUp();
    const f = await put(sam, part, bytes(5000));
    await later(31);
    await letGo(sam, part, [f]);
    const key = showRecoveryCode(newRecoveryCode());
    const fresh = new TestServer();
    for (let cursor: unknown = null; ; ) {
      const r = await j(await admin.req('POST', '/api/v1/org/archive', { key, cursor }));
      expect(r.status).toBe(200);
      const p = await fresh.fetch('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, key, line: r.body.line }) });
      expect(p.status).toBe(200);
      if (!r.body.next) break;
      cursor = r.body.next;
    }
    const sql = fresh.sqlOf('notebook', part);
    expect(sql.one<{ n: number }>('SELECT COUNT(*) AS n FROM file')!.n).toBe(0);
    expect(sql.one<{ id: string }>('SELECT id FROM file_let_go')!.id).toBe(f);
    expect([...fresh.blobs.items.keys()]).toContain(`file/${part}/${f}`);
  });
});

describe('letting go at once (the person deleted it on purpose)', () => {
  it('skips only the age check: a fresh file goes, and its bytes are still held 30 days', async () => {
    const { sam, part, later, letGo, stored, used } = await setUp();
    const f = await put(sam, part, bytes(5000));
    expect((await letGo(sam, part, [f])).body.letGo).toEqual([]);
    const r = await letGo(sam, part, [f], { now: true } as never);
    expect(r.body).toEqual({ letGo: [f] });
    expect(await used(sam.person!.id)).toBe(0);
    expect((await sam.getFile(part, f)).status).toBe(200);
    await later(29);
    expect(stored()).toBe(1);
    await later(2);
    expect(stored()).toBe(0);
  });

  it('still needs the uploader or someone who manages it', async () => {
    const { sam, kim, teacher, part, material, letGo } = await setUp();
    const f = await put(sam, part, bytes(5000));
    expect((await letGo(kim, part, [f], { now: true } as never)).status).toBeGreaterThanOrEqual(400);
    const g = await put(teacher, material, bytes(100));
    expect((await letGo(sam, material, [g], { now: true } as never)).status).toBe(403);
    expect((await letGo(teacher, material, [g], { now: true } as never)).body.letGo).toEqual([g]);
  });

  it('still leaves alone a file a later edit refers to', async () => {
    const { sam, part, meta, letGo } = await setUp();
    const f = await put(sam, part, bytes(5000));
    const seen = meta(part).last_pos;
    await sam.push(part, batch(10), { firstSeq: 1, refs: [f] });
    expect((await letGo(sam, part, [f], { pos: seen, now: true } as never)).body.letGo).toEqual([]);
    expect((await letGo(sam, part, [f], { now: true } as never)).body.letGo).toEqual([f]);
  });

  it('sending it again counts it again', async () => {
    const { sam, part, letGo, used } = await setUp();
    const f = await put(sam, part, bytes(5000));
    await letGo(sam, part, [f], { now: true } as never);
    expect(await used(sam.person!.id)).toBe(0);
    await put(sam, part, bytes(5000));
    expect(await used(sam.person!.id)).toBe(5000);
    expect((await sam.getFile(part, f)).status).toBe(200);
  });
});
