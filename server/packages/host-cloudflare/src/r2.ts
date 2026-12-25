// The Blobs port on R2 (the "R2" file store, build plan 12 §7).
import type { BlobBody, BlobHead, Blobs } from '@openote/core';

/** Files kept in R2. */
export class R2Blobs implements Blobs {
  constructor(private readonly bucket: R2Bucket) {}
  async put(key: string, body: Uint8Array | ReadableStream<Uint8Array>, size: number): Promise<BlobHead> {
    // R2 needs to know a stream's length up front.
    const o = await this.bucket.put(key, body instanceof Uint8Array ? body : body.pipeThrough(new FixedLengthStream(size)));
    if (!o) throw new Error('R2 put refused');
    return { size: o.size, etag: o.etag };
  }
  async get(key: string, range?: { offset: number; length: number }): Promise<BlobBody | null> {
    const o = await this.bucket.get(key, range ? { range } : undefined);
    return o ? { size: o.size, etag: o.etag, body: o.body as ReadableStream<Uint8Array> } : null;
  }
  async head(key: string): Promise<BlobHead | null> {
    const o = await this.bucket.head(key);
    return o ? { size: o.size, etag: o.etag } : null;
  }
  async delete(keys: string[]): Promise<void> {
    if (keys.length) await this.bucket.delete(keys);
  }
  async list(prefix: string, cursor?: string): Promise<{ keys: string[]; cursor: string | null }> {
    const r = await this.bucket.list({ prefix, ...(cursor ? { cursor } : {}) });
    return { keys: r.objects.map((o) => o.key), cursor: r.truncated ? r.cursor : null };
  }
}

/** When no file store is bound: refuses, so nothing silently goes nowhere. */
export class NoBlobs implements Blobs {
  private no(): never {
    throw new Error('file storage is not set up yet');
  }
  put(): Promise<BlobHead> {
    return this.no();
  }
  get(): Promise<BlobBody | null> {
    return this.no();
  }
  head(): Promise<BlobHead | null> {
    return this.no();
  }
  delete(): Promise<void> {
    return this.no();
  }
  list(): Promise<{ keys: string[]; cursor: string | null }> {
    return this.no();
  }
}
