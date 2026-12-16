// The conformance scenarios (09 §1.4) on the Node host: the same ones Cloudflare runs, each on a
// fresh server in its own temporary folder.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { afterEach, describe, expect, it } from 'vitest';
import { blobsContract, scenarios } from '../../testkit/src/conformance.js';
import { FolderBlobs } from '../src/blobs.js';
import { startHost, tempData, type NodeHost } from './support.js';

let host: NodeHost | null = null;
afterEach(async () => {
  await host?.stop();
  if (host) fs.rmSync(host.data, { recursive: true, force: true });
  host = null;
});

describe('Node host: conformance', () => {
  for (const s of scenarios) {
    it(s.name, { timeout: Math.max(s.timeout ?? 0, 20_000) }, async () => {
      host = await startHost();
      await s.run(host);
    });
  }

  it('keeps the Blobs contract in a folder', async () => {
    const data = tempData();
    try {
      await blobsContract(new FolderBlobs(data));
    } finally {
      fs.rmSync(data, { recursive: true, force: true });
    }
  });

  it('Cloudflare runs every scenario too (one small file each)', () => {
    const dir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '../../host-cloudflare/test');
    const files = fs.readdirSync(dir).filter((f) => /^conformance-\d+\.test\.ts$/.test(f));
    expect(files.length).toBe(scenarios.length);
  });
});
