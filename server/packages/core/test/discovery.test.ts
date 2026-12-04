import { describe, expect, it } from 'vitest';
import { TestServer } from '@openote/testkit';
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
      expect(res.headers.get('Openote-Server')).toMatch(/^0\.1\.0; protocol=1-1; min-app=/);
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
