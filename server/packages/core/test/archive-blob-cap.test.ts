import { describe, expect, it } from 'vitest';
import { importNotebook } from '../src/archive/pages.js';
import type { ActorEnv } from '../src/ports.js';

const ID = '0198f3c2-0000-7000-8000-0000000000b1';
const env = { id: ID } as unknown as ActorEnv;
const blob = (total: number) => ({ t: 'blob', nb: ID, key: `file/${ID}/a.bin`, off: 0, total, b: '' });

describe('archive import: the largest file an archive may hold', () => {
  it('refuses a file piece that declares more than the cap, before touching any storage', async () => {
    await expect(importNotebook(env, [blob(65 * 1024 ** 3)])).rejects.toMatchObject({ code: 'bad_request' });
    await expect(importNotebook(env, [blob(640 * 1024 ** 3)])).rejects.toMatchObject({ code: 'bad_request' });
  });
});
