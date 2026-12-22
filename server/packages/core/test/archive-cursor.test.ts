// The archive's cursor and pages come from outside, so each is checked before use.
import { describe, expect, it } from 'vitest';
import { TestServer, TEST_SECRETS } from '@openote/testkit';
import { newRecoveryCode, showRecoveryCode } from '../src/index.js';
import { lockPage } from '../src/archive/lock.js';
import { aClass, j, notebooks } from './fixtures.js';

const KEY = showRecoveryCode(newRecoveryCode());

describe('archive input checks', () => {
  it('answers a cursor that makes no sense with a plain refusal, never a crash', async () => {
    const c = await aClass();
    const sam = await c.student('Sam Lee');
    const nb = (await notebooks(sam))[0]!.id;
    const bad: unknown[] = [
      { id: 'x', n: 0, stage: 'o', o: { t: 1.5, r: 0 } },
      { id: 'x', n: 0, stage: 'o', o: { t: -1, r: 0 } },
      { id: 'x', n: 0, stage: 'o', o: { t: 'a', r: 'b' } },
      { id: 'x', n: -1, stage: 'o' },
      { id: 'x', n: 0, stage: 'n', nb: '00000000-0000-0000-0000-000000000000', c: null },
      { id: 'x', n: 0, stage: 'n', nb, c: { s: 'b', p: 0, more: false, lc: null, keys: ['import-tmp/x'], key: null, off: 0, total: 0 } },
      { id: 'x', n: 0, stage: 'n', nb, c: { s: 'b', p: 0, more: false, lc: null, keys: [], key: `file/${nb}/a`, off: -5, total: 10 } },
      { id: 'x', n: 0, stage: 'n', nb, c: { s: 'b', p: 9, more: true, lc: null, keys: [], key: null, off: 0, total: 0 } },
      { id: 'x', n: 0, stage: 'n', nb, c: { s: 't', t: 'zz', r: 0 } },
      { id: 'x', n: 0, stage: 'n', nb, c: { s: 'z' } },
    ];
    for (const cursor of bad) {
      const r = await j(await c.admin.req('POST', '/api/v1/org/archive', { key: KEY, cursor }));
      expect(r.status, JSON.stringify(cursor)).toBe(400);
    }
  });

  it('refuses a page whose records are not records', async () => {
    const s = new TestServer();
    const head = { t: 'head', format: 1, name: 'X', kind: 'school', at: 1, server: 'x', orgSchema: 1 };
    const send = async (records: unknown[]) =>
      j(await s.fetch('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: TEST_SECRETS.SETUP_TOKEN, key: KEY, line: await lockPage(KEY, 'a-b', 0, false, { records }) }) }));
    expect((await send([head, null])).status).toBe(400);
    expect((await send([head, 5])).status).toBe(400);
    expect((await send([head])).status).toBe(200);
  });
});
