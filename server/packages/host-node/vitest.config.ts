import { defineConfig } from 'vitest/config';

// The Node host over real HTTP and WebSockets on this machine, with temporary data folders.
export default defineConfig({
  test: { include: ['test/**/*.test.ts'], testTimeout: 20_000 },
});
