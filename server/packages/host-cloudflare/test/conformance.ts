// The conformance scenarios (09 §1.4) on Cloudflare's own runtime: real Durable Objects, the No card
// store, hibernating WebSockets. The same scenarios run on the Node host. Storage is fresh for each
// test file, and each scenario sets up its own server, so each runs from its own small file.
import { describe, expect, it } from 'vitest';
import { SELF, env, runDurableObjectAlarm } from 'cloudflare:test';
import { scenarios, type Host } from '../../testkit/src/conformance.js';

const ORIGIN = 'https://notes.test.example';
const host: Host = {
  origin: ORIGIN,
  fetch: (path, init) => SELF.fetch(ORIGIN + path, init),
  setupToken: 'test-setup-token-not-secret',
  async runAlarm(kind, id) {
    const ns = kind === 'org' ? env.ORG : env.NOTEBOOK;
    const stub = ns.get(ns.idFromName(kind === 'org' ? 'org' : id));
    expect(await runDurableObjectAlarm(stub)).toBe(true);
  },
};

export function conformance(n: number): void {
  const s = scenarios[n]!;
  describe('Cloudflare host: conformance', () => {
    it(s.name, { timeout: s.timeout ?? 5_000 }, () => s.run(host));
  });
}
