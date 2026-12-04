import { defineConfig } from 'vitest/config';
import { cloudflareTest } from '@cloudflare/vitest-plugin';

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
      },
    }),
  ],
  test: { include: ['test/**/*.test.ts'] },
});
