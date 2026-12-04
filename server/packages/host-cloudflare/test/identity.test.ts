// Step 2 on Cloudflare's own runtime: the whole join, with real Durable Objects.
import { describe, expect, it } from 'vitest';
import { SELF } from 'cloudflare:test';
import { TestDevice } from '../../testkit/src/client.js';

const ORIGIN = 'https://notes.test.example';
const f = (path: string, init?: RequestInit) => SELF.fetch(ORIGIN + path, init);

describe('Cloudflare host, step 2', () => {
  it('setup, admin device, staff code, teacher asks, admin approves, teacher signs in', async () => {
    const setup = await f('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ code: 'test-setup-token-not-secret', kind: 'school', name: 'Riverside', timeZone: 'Australia/Sydney', updatesTime: '00:00', adminName: 'Alex', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
    });
    expect(setup.status).toBe(201);
    const { code } = (await setup.json()) as { code: string };

    const admin = await TestDevice.make(f, ORIGIN);
    expect(((await (await admin.join(code, 'Alex')).json()) as { state: string }).state).toBe('approved');
    expect((await admin.signIn()).status).toBe(200);

    const staff = (await (await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' })).json()) as { short: string };
    const teacher = await TestDevice.make(f, ORIGIN);
    const asked = (await (await teacher.join(staff.short, 'Ms Patel')).json()) as { request: string; state: string };
    expect(asked.state).toBe('pending');
    const waiting = teacher.req('GET', `/api/v1/join/${asked.request}?wait=5`);
    expect((await admin.req('POST', `/api/v1/org/requests/${asked.request}/approve`, {})).status).toBe(200);
    expect(((await (await waiting).json()) as { state: string }).state).toBe('approved');
    const s = (await (await teacher.signIn()).json()) as { person: { role: string } };
    expect(s.person.role).toBe('lead');
  });
});
