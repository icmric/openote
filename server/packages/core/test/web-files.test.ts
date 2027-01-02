// The viewer's files are served under /web/ and nowhere else, and nothing outside them can be asked for
// (docs/server/27).
import { describe, expect, it } from 'vitest';
import { handleFront } from '../src/front.js';
import type { FrontEnv } from '../src/ports.js';

const files: Record<string, string> = { 'index.html': '<h1>viewer</h1>', 'assets/a.js': 'x', 'secret.txt': 'no' };
const env = (withWeb: boolean): FrontEnv =>
  ({
    clock: { now: () => 0 },
    log: { event() {} },
    secrets: { get: async () => undefined },
    blobs: {},
    actors: { call: async () => new Response('actor', { status: 418 }) },
    ...(withWeb
      ? {
          web: {
            async get(p: string) {
              return p in files && p !== 'secret.txt' ? { body: new TextEncoder().encode(files[p]), type: p.endsWith('.js') ? 'text/javascript' : 'text/html; charset=utf-8' } : null;
            },
          },
        }
      : {}),
  }) as unknown as FrontEnv;
const get = (e: FrontEnv, path: string, method = 'GET') => handleFront(e, new Request(`http://127.0.0.1${path}`, { method }));

describe('the web viewer files', () => {
  it('serve the index at /web/, with a strict policy, and never cache without asking', async () => {
    const r = await get(env(true), '/web/');
    expect(r.status).toBe(200);
    expect(await r.text()).toBe('<h1>viewer</h1>');
    const csp = r.headers.get('Content-Security-Policy')!;
    expect(csp).toContain("default-src 'none'");
    expect(csp).toContain("frame-ancestors 'none'");
    expect(csp).toContain("connect-src 'self'");
    expect(csp).not.toContain("script-src 'self' 'unsafe-inline'");
    expect(r.headers.get('X-Content-Type-Options')).toBe('nosniff');
    expect(r.headers.get('Referrer-Policy')).toBe('no-referrer');
    expect(r.headers.get('Cache-Control')).toBe('no-cache');
  });

  it('send /web to /web/, and a file by its type', async () => {
    expect((await get(env(true), '/web')).status).toBe(308);
    expect((await get(env(true), '/web')).headers.get('Location')).toBe('/web/');
    const js = await get(env(true), '/web/assets/a.js');
    expect(js.headers.get('Content-Type')).toBe('text/javascript');
  });

  it('serve the same page at /manage, which no other page can reach into', async () => {
    const r = await get(env(true), '/manage');
    expect(await r.text()).toBe('<h1>viewer</h1>');
    expect(r.headers.get('Cross-Origin-Opener-Policy')).toBe('same-origin');
    expect(r.headers.get('Content-Security-Policy')).toBe((await get(env(true), '/web/')).headers.get('Content-Security-Policy'));
    expect((await get(env(true), '/manage', 'POST')).status).toBe(405);
    expect((await get(env(true), '/manage/x')).status).toBe(418);
  });

  it('only read: other methods are refused', async () => {
    expect((await get(env(true), '/web/', 'POST')).status).toBe(405);
    expect((await get(env(true), '/web/', 'HEAD')).status).toBe(200);
  });

  it('refuse any way up and out of the folder', async () => {
    for (const p of ['/web/../secret.txt', '/web/%2e%2e/secret.txt', '/web/assets/../../x', '/web/a%5Cb', '/web//index.html', '/web/%00', '/web/%zz', '/web/secret.txt', '/web/nothing']) {
      // A URL parser may already have removed the dots, and then it is no longer a /web/ path at all.
      const st = (await get(env(true), p)).status;
      expect(st === 404 || st === 418, `${p} -> ${st}`).toBe(true);
    }
  });

  it('are not there on a server without them: /web goes where it always went', async () => {
    expect((await get(env(false), '/web/')).status).toBe(418);
  });
});
