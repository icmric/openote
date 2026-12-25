// SHA-256 over a stream (FIPS 180-4). WebCrypto can only hash bytes it holds all at once; files can be
// 200 MB and an actor's memory is small, so uploads are hashed as they pass (build plan 12 §13, 4c).
const K = new Uint32Array([
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe,
  0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da, 0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7,
  0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
  0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070, 0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
]);

/** SHA-256 a piece at a time, for files too big to hold whole. */
export class Sha256 {
  private readonly h = new Uint32Array([0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]);
  private readonly block = new Uint8Array(64);
  private readonly w = new Uint32Array(64);
  private fill = 0;
  private length = 0;

  update(data: Uint8Array): this {
    this.length += data.length;
    let i = 0;
    if (this.fill > 0) {
      const take = Math.min(64 - this.fill, data.length);
      this.block.set(data.subarray(0, take), this.fill);
      this.fill += take;
      i = take;
      if (this.fill < 64) return this;
      this.compress(this.block, 0);
      this.fill = 0;
    }
    for (; i + 64 <= data.length; i += 64) this.compress(data, i);
    if (i < data.length) {
      this.block.set(data.subarray(i), 0);
      this.fill = data.length - i;
    }
    return this;
  }

  digest(): Uint8Array {
    const bits = this.length * 8;
    const pad = new Uint8Array((this.fill < 56 ? 56 : 120) - this.fill + 8);
    pad[0] = 0x80;
    const view = new DataView(pad.buffer);
    view.setUint32(pad.length - 8, Math.floor(bits / 0x100000000));
    view.setUint32(pad.length - 4, bits >>> 0);
    this.update(pad);
    const out = new Uint8Array(32);
    const ov = new DataView(out.buffer);
    for (let i = 0; i < 8; i++) ov.setUint32(i * 4, this.h[i]!);
    return out;
  }

  private compress(b: Uint8Array, at: number): void {
    const w = this.w;
    for (let i = 0; i < 16; i++) w[i] = (b[at + i * 4]! << 24) | (b[at + i * 4 + 1]! << 16) | (b[at + i * 4 + 2]! << 8) | b[at + i * 4 + 3]!;
    for (let i = 16; i < 64; i++) {
      const x = w[i - 15]!;
      const y = w[i - 2]!;
      const s0 = ((x >>> 7) | (x << 25)) ^ ((x >>> 18) | (x << 14)) ^ (x >>> 3);
      const s1 = ((y >>> 17) | (y << 15)) ^ ((y >>> 19) | (y << 13)) ^ (y >>> 10);
      w[i] = (w[i - 16]! + s0 + w[i - 7]! + s1) | 0;
    }
    let [a, bb, c, d, e, f, g, h] = this.h as unknown as number[];
    for (let i = 0; i < 64; i++) {
      const S1 = ((e! >>> 6) | (e! << 26)) ^ ((e! >>> 11) | (e! << 21)) ^ ((e! >>> 25) | (e! << 7));
      const ch = (e! & f!) ^ (~e! & g!);
      const t1 = (h! + S1 + ch + K[i]! + w[i]!) | 0;
      const S0 = ((a! >>> 2) | (a! << 30)) ^ ((a! >>> 13) | (a! << 19)) ^ ((a! >>> 22) | (a! << 10));
      const maj = (a! & bb!) ^ (a! & c!) ^ (bb! & c!);
      const t2 = (S0 + maj) | 0;
      h = g;
      g = f;
      f = e;
      e = (d! + t1) | 0;
      d = c;
      c = bb;
      bb = a;
      a = (t1 + t2) | 0;
    }
    const H = this.h;
    H[0] = (H[0]! + a!) | 0;
    H[1] = (H[1]! + bb!) | 0;
    H[2] = (H[2]! + c!) | 0;
    H[3] = (H[3]! + d!) | 0;
    H[4] = (H[4]! + e!) | 0;
    H[5] = (H[5]! + f!) | 0;
    H[6] = (H[6]! + g!) | 0;
    H[7] = (H[7]! + h!) | 0;
  }
}

/** A stream that passes bytes through, hashing and counting them; read `result()` once it ends. */
export function hashingStream(): { stream: TransformStream<Uint8Array, Uint8Array>; result: () => { digest: Uint8Array; size: number } } {
  const hash = new Sha256();
  let size = 0;
  let done: Uint8Array | null = null;
  const stream = new TransformStream<Uint8Array, Uint8Array>({
    transform(chunk, ctl) {
      hash.update(chunk);
      size += chunk.length;
      ctl.enqueue(chunk);
    },
    flush() {
      done = hash.digest();
    },
  });
  return {
    stream,
    result: () => {
      if (!done) throw new Error('stream not finished');
      return { digest: done, size };
    },
  };
}

/** Cloudflare's native hashing stream, where there is one (not a web standard, so feature-tested). */
type DigestStreamClass = new (algorithm: string) => WritableStream<Uint8Array> & { digest: Promise<ArrayBuffer> };
const NativeDigest = (crypto as unknown as { DigestStream?: DigestStreamClass }).DigestStream;

/**
 * Passes `body` through, counting its bytes and (if `hash`) hashing them. On Cloudflare the hash is
 * native: the Workers Free plan allows about 10 ms of CPU a request, which a hash in JavaScript would
 * use up on a 1 MB file. Read `result()` after the stream has been read to the end.
 */
export function passThrough(body: ReadableStream<Uint8Array>, hash: boolean): { stream: ReadableStream<Uint8Array>; result: () => Promise<{ digest: Uint8Array | null; size: number }> } {
  let size = 0;
  const counted = body.pipeThrough(
    new TransformStream<Uint8Array, Uint8Array>({
      transform(chunk, ctl) {
        size += chunk.length;
        ctl.enqueue(chunk);
      },
    }),
  );
  if (!hash) return { stream: counted, result: async () => ({ digest: null, size }) };
  if (NativeDigest) {
    const [forStore, forHash] = counted.tee();
    const ds = new NativeDigest('SHA-256');
    const done = forHash.pipeTo(ds).then(() => ds.digest);
    return { stream: forStore, result: async () => ({ digest: new Uint8Array(await done), size }) };
  }
  const h = hashingStream();
  return { stream: counted.pipeThrough(h.stream), result: async () => ({ digest: h.result().digest, size }) };
}
