import { describe, expect, it } from 'vitest';
import { TestServer } from '@openote/testkit';
import { handleFront, SERVER_VERSION } from '@openote/core';
import { validate } from '@openote/protocol';

describe('step 1: discovery and status', () => {
  it('answers /.well-known/openote in setup state, matching its schema', async () => {
    const s = new TestServer();
    const res = await s.fetch('/.well-known/openote');
    expect(res.status).toBe(200);
    const body = await res.json();
    expect(validate('http', 'wellKnown', body)).toEqual([]);
    expect(body.state).toBe('setup');
    expect(body.protocol).toEqual({ min: 1, max: 1 });
  });

  it('keeps the same organisation id across requests', async () => {
    const s = new TestServer();
    const a = await (await s.fetch('/.well-known/openote')).json();
    const b = await (await s.fetch('/.well-known/openote')).json();
    expect(a.org).toBe(b.org);
  });

  it('sends the required headers on every answer, and no CORS', async () => {
    const s = new TestServer();
    for (const path of ['/.well-known/openote', '/status', '/nope']) {
      const res = await s.fetch(path, { headers: { Origin: 'https://evil.example' } });
      expect(res.headers.get('Openote-Server')).toMatch(new RegExp('^' + SERVER_VERSION.replace(/\./g, '\\.') + '; protocol=1-1; min-app='));
      expect(res.headers.get('Strict-Transport-Security')).toBe('max-age=31536000');
      expect(res.headers.get('X-Content-Type-Options')).toBe('nosniff');
      expect(res.headers.get('Access-Control-Allow-Origin')).toBeNull();
    }
  });

  it('answers unknown paths with not_found in the error shape', async () => {
    const s = new TestServer();
    const res = await s.fetch('/api/v1/nothing-here');
    expect(res.status).toBe(404);
    const body = await res.json();
    expect(validate('common', 'error', body)).toEqual([]);
    expect(body.error).toBe('not_found');
  });

  it('serves security.txt and a status page', async () => {
    const s = new TestServer();
    expect(await (await s.fetch('/.well-known/security.txt')).text()).toContain('Contact:');
    const status = await s.fetch('/status');
    expect(await status.text()).toContain('Waiting to be set up');
  });

  it('sends the bare address to the status page', async () => {
    const s = new TestServer();
    const res = await s.fetch('/');
    expect(res.status).toBe(302);
    expect(res.headers.get('Location')).toBe('/status');
  });

  it('answers a setup page opened without its code, or after setup, with a page a person can read', async () => {
    const s = new TestServer();
    for (const path of ['/setup', '/setup?code=wrong']) {
      const res = await s.fetch(path);
      expect(res.status).toBe(403);
      expect(res.headers.get('Content-Type')).toContain('text/html');
      expect(await res.text()).toContain('missing or wrong');
    }
    await s.setUp();
    const done = await s.fetch('/setup?code=anything');
    expect(done.status).toBe(404);
    expect(await done.text()).toContain('already set up');
  });

  it('redirects plain HTTP to HTTPS', async () => {
    const s = new TestServer();
    const { handleFront } = await import('@openote/core');
    const res = await handleFront({ clock: s.clock, log: s.log, secrets: s.secrets, actors: s, blobs: s.blobs }, new Request('http://notes.test.example/status'));
    expect(res.status).toBe(308);
    expect(res.headers.get('Location')).toBe('https://notes.test.example/status');
  });

  it('strips internal headers a client sends', async () => {
    const { cleanRequest } = await import('../src/front.js');
    const r = cleanRequest(new Request('https://x/a', { headers: { 'Openote-Internal-Person': 'admin', Accept: 'x' } }));
    expect(r.headers.get('Openote-Internal-Person')).toBeNull();
    expect(r.headers.get('Accept')).toBe('x');
  });
});

describe('plain http (spec §2.3)', () => {
  const env = {
    clock: { now: () => 0 },
    log: { event: () => {} },
    secrets: { get: async () => undefined },
    blobs: null as never,
    actors: { call: async () => new Response('ok') },
  };
  const status = async (url: string, lanTest: boolean) => (await handleFront(env, new Request(url), { lanTest })).status;

  it('is redirected to https, except on this computer', async () => {
    expect(await status('http://notes.example.org/status', false)).toBe(308);
    expect(await status('http://localhost:8787/status', false)).toBe(200);
    expect(await status('http://192.168.1.20:8787/status', false)).toBe(308);
  });

  it('is allowed from private network addresses only in a LAN test', async () => {
    for (const host of ['192.168.1.20', '10.1.2.3', '172.16.0.9', 'laptop.local']) expect(await status(`http://${host}:8787/status`, true)).toBe(200);
    for (const host of ['notes.example.org', '172.32.0.1', '8.8.8.8']) expect(await status(`http://${host}:8787/status`, true)).toBe(308);
  });
});
