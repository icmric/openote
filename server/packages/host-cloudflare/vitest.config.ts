import { defineConfig } from 'vitest/config';
import { cloudflareTest } from '@cloudflare/vitest-plugin';
import { Place } from '../core/test/places.js';

const google = new Place('google');
const microsoft = new Place('microsoft');
google.approved = microsoft.approved = true;

// Runs the tests inside Cloudflare's own runtime (workerd) with local Durable Objects and R2.
// No Cloudflare account, no network (build plan 12 §5). The No card store is the default, as in
// the test kit; R2 is tested directly through its binding.
export default defineConfig({
  plugins: [
    cloudflareTest({
      wrangler: { configPath: './wrangler.jsonc' },
      miniflare: {
        bindings: { SESSION_KEY: 'k1:' + 'A'.repeat(43), SETUP_TOKEN: 'test-setup-token-not-secret', FILE_STORE: 'objects' },
        r2Buckets: ['FILES'],
        // What the tests' outgoing calls reach (outbound.test.ts): made-up places, never the network.
        outboundService: (request) => {
          const u = new URL(request.url);
          if (u.hostname === 'moved.test') return new Response(null, { status: 302, headers: { Location: 'https://place.test/followed' } });
          // Google and Microsoft, as the core's own tests stand in for them.
          const drive = /google/.test(u.hostname) ? google : /microsoft/.test(u.hostname) ? microsoft : null;
          if (drive) return request.arrayBuffer().then((b) => drive.fetch(request.url, { method: request.method, headers: Object.fromEntries(request.headers), redirect: 'manual', ...(b.byteLength ? { body: new Uint8Array(b) } : {}) }));
          if (u.hostname !== 'place.test') return new Response('no such place', { status: 530 });
          if (u.pathname.endsWith('/openid-configuration')) {
            return Response.json({ issuer: 'https://place.test', authorization_endpoint: 'https://place.test/a', token_endpoint: 'https://place.test/t', jwks_uri: 'https://place.test/k' });
          }
          return new Response(null, { status: request.method === 'DELETE' ? 204 : 200 });
        },
      },
    }),
  ],
  test: { include: ['test/**/*.test.ts'] },
});
