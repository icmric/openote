// Sign-in settings that would let in people from outside the organisation (security plan 10).
import { describe, expect, it } from 'vitest';
import { StandInProvider, TestServer } from '@openote/testkit';
import { verifyIdToken, OidcError } from '../src/auth/oidc.js';

describe('Microsoft sign-in is for one directory', () => {
  it('refuses the shared sign-in addresses, in any case', async () => {
    const s = new TestServer();
    const idp = await StandInProvider.create(() => s.clock.now());
    s.oidc = idp.oidc();
    const { admin } = await s.setUp('Alex Admin', 'Riverside High School', 'school');
    for (const tenant of ['common', 'Organizations', 'CONSUMERS']) {
      const r = await admin.req('PUT', '/api/v1/org/sign-in', { provider: 'microsoft', tenant, clientId: idp.client.id, clientSecret: idp.client.secret, domains: ['school.test'], required: false });
      expect(r.status, tenant).toBe(400);
    }
    const own = await admin.req('PUT', '/api/v1/org/sign-in', { provider: 'microsoft', tenant: 'school.onmicrosoft.com', clientId: idp.client.id, clientSecret: idp.client.secret, domains: ['school.test'], required: false });
    expect(own.status).toBe(200);
  });

  it('an id_token is refused when the provider names no one directory as its issuer', async () => {
    const d = { issuer: 'https://login.microsoftonline.com/{tenantid}/v2.0', authorization_endpoint: 'https://x.example/a', token_endpoint: 'https://x.example/t', jwks_uri: 'https://x.example/k' };
    const never = async (): Promise<Response> => {
      throw new Error('no network call should be made');
    };
    await expect(verifyIdToken(never, d, 'a.b.c', { provider: 'microsoft', tenant: 'common', clientId: 'c', nonce: 'n', now: 0 })).rejects.toBeInstanceOf(OidcError);
  });
});
