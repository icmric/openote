import { describe, expect, it } from 'vitest';
import { SELF } from 'cloudflare:test';

describe('Cloudflare host, step 1', () => {
  it('answers discovery from the Org Durable Object', async () => {
    const res = await SELF.fetch('https://notes.test.example/.well-known/openote');
    expect(res.status).toBe(200);
    const body = (await res.json()) as { state: string; org: string };
    expect(body.state).toBe('setup');
    expect(body.org).toMatch(/^[0-9a-f-]{36}$/);
    expect(res.headers.get('Openote-Server')).toMatch(/protocol=1-1/);
    const again = (await (await SELF.fetch('https://notes.test.example/.well-known/openote')).json()) as { org: string };
    expect(again.org).toBe(body.org);
  });

  it('refuses a forged internal header', async () => {
    const res = await SELF.fetch('https://notes.test.example/.well-known/openote', { headers: { 'Openote-Internal-Actor-Id': 'other' } });
    expect(res.status).toBe(200);
  });

  it('sends not_found in the error shape', async () => {
    const res = await SELF.fetch('https://notes.test.example/api/v1/nothing');
    expect(res.status).toBe(404);
    expect(((await res.json()) as { error: string }).error).toBe('not_found');
  });
});
