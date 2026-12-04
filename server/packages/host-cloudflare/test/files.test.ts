// Step 4c on Cloudflare's own runtime: the No card store's contract, and R2 through its binding.
// Files through the server are a conformance scenario (conformance.test.ts).
import { describe, expect, it } from 'vitest';
import { env } from 'cloudflare:test';
import { blobsContract, bytes } from '../../testkit/src/conformance.js';
import { R2Blobs } from '../src/r2.js';
import { ObjectBlobs } from '../src/objects.js';

const stream = (b: Uint8Array) => new Response(b as Uint8Array<ArrayBuffer>).body!;
const read = async (s: ReadableStream<Uint8Array>) => new Uint8Array(await new Response(s).arrayBuffer());

describe('the No card store (FileObject)', () => {
  it('keeps the Blobs contract, over several 1 MiB rows', () => blobsContract(new ObjectBlobs({ FILESTORE: env.FILESTORE })));
});

describe('R2, for a real school', () => {
  it('takes a stream of known length and serves ranges', async () => {
    const store = new R2Blobs(env.FILES);
    const b = bytes(100_000);
    const through = stream(b).pipeThrough(new TransformStream());
    expect((await store.put('file/r/one', through, b.length)).size).toBe(b.length);
    const part = await read((await store.get('file/r/one', { offset: 10, length: 5 }))!.body);
    expect([...part]).toEqual([...b.subarray(10, 15)]);
  });
});
