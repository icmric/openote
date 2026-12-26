// The Blobs port as a folder (docs/server/18 §1). Each write goes to a new version file, flushed to
// disk; then a small sidecar naming that version (with the key, size and ETag, the SHA-256 of the
// bytes computed while they stream in) is swapped in by a rename, and the old version is removed.
// So a reader sees the old file or the new one and never half of either (the same promise as the
// No card store), and the size and ETag always belong to the bytes they name.
import { createHash, randomUUID } from 'node:crypto';
import fs from 'node:fs/promises';
import path from 'node:path';
import { Readable } from 'node:stream';
import type { BlobBody, BlobHead, Blobs } from '@openote/core';
import { blobFile, filesDir } from './paths.js';

interface Meta {
  key: string;
  size: number;
  etag: string;
  ver: string;
}

const LIST_LIMIT = 1000;
/** Temporary files older than this were left by a write that stopped; they are removed. */
const LEFTOVER_MS = 3600_000;

/** Files kept in a folder. */
export class FolderBlobs implements Blobs {
  constructor(private readonly data: string) {}

  private async meta(file: string): Promise<Meta | null> {
    try {
      return JSON.parse(await fs.readFile(`${file}.json`, 'utf8')) as Meta;
    } catch (e) {
      if ((e as NodeJS.ErrnoException).code === 'ENOENT') return null;
      throw e;
    }
  }

  async put(key: string, body: Uint8Array | ReadableStream<Uint8Array>, size: number): Promise<BlobHead> {
    if (!Number.isSafeInteger(size) || size < 0) throw new Error('file store: bad size');
    const file = blobFile(this.data, key);
    await fs.mkdir(path.dirname(file), { recursive: true });
    const tmp = `${file}.${randomUUID()}.tmp`;
    const hash = createHash('sha256');
    let total = 0;
    const out = await fs.open(tmp, 'wx', 0o600);
    try {
      const chunks: Iterable<Uint8Array> | AsyncIterable<Uint8Array> = body instanceof Uint8Array ? [body] : (Readable.fromWeb(body as never) as AsyncIterable<Uint8Array>);
      for await (const c of chunks) {
        total += c.byteLength;
        if (total > size) throw new Error('file store: more bytes than the size given');
        hash.update(c);
        await out.write(c);
      }
      if (total !== size) throw new Error('file store: size does not match');
      await out.sync();
    } catch (e) {
      await out.close();
      await fs.rm(tmp, { force: true });
      throw e;
    }
    await out.close();
    const ver = randomUUID();
    const old = await this.meta(file);
    await fs.rename(tmp, `${file}.${ver}`);
    const meta: Meta = { key, size, etag: hash.digest('hex'), ver };
    const metaTmp = `${tmp}.json`;
    await fs.writeFile(metaTmp, JSON.stringify(meta), { mode: 0o600, flush: true });
    await fs.rename(metaTmp, `${file}.json`); // the switch
    if (old) await fs.rm(`${file}.${old.ver}`, { force: true });
    return { size, etag: meta.etag };
  }

  async get(key: string, range?: { offset: number; length: number }): Promise<BlobBody | null> {
    const file = blobFile(this.data, key);
    let m: Meta | null = null;
    let handle: fs.FileHandle | null = null;
    // A write may switch versions between reading the sidecar and opening the bytes; then the
    // sidecar is read again.
    for (let i = 0; i < 3 && !handle; i++) {
      m = await this.meta(file);
      if (!m || m.key !== key) return null;
      try {
        handle = await fs.open(`${file}.${m.ver}`, 'r');
      } catch (e) {
        if ((e as NodeJS.ErrnoException).code !== 'ENOENT') throw e;
      }
    }
    if (!handle || !m) throw new Error('file store: file changed while being read');
    const start = range ? range.offset : 0;
    const length = range ? Math.max(0, Math.min(range.length, m.size - start)) : m.size;
    const body =
      length === 0
        ? new Response(new Uint8Array(0)).body!
        : (Readable.toWeb(handle.createReadStream({ start, end: start + length - 1, autoClose: true })) as unknown as ReadableStream<Uint8Array>);
    if (length === 0) await handle.close();
    return { size: m.size, etag: m.etag, body };
  }

  async head(key: string): Promise<BlobHead | null> {
    const m = await this.meta(blobFile(this.data, key));
    return m && m.key === key ? { size: m.size, etag: m.etag } : null;
  }

  async delete(keys: string[]): Promise<void> {
    for (const key of keys) {
      const file = blobFile(this.data, key);
      const m = await this.meta(file);
      if (!m || m.key !== key) continue;
      await fs.rm(`${file}.json`, { force: true });
      await fs.rm(`${file}.${m.ver}`, { force: true });
    }
  }

  /** Every key with this prefix, in order. Reads the sidecars; listing is rare (clean-ups only). */
  async list(prefix: string, cursor?: string): Promise<{ keys: string[]; cursor: string | null }> {
    const all: string[] = [];
    const root = filesDir(this.data);
    let dirs: string[] = [];
    try {
      dirs = await fs.readdir(root);
    } catch (e) {
      if ((e as NodeJS.ErrnoException).code === 'ENOENT') return { keys: [], cursor: null };
      throw e;
    }
    for (const d of dirs) {
      for (const name of await fs.readdir(path.join(root, d))) {
        if (!name.endsWith('.json') || name.includes('.tmp')) continue;
        const m = await this.meta(path.join(root, d, name.slice(0, -5)));
        if (m && m.key.startsWith(prefix) && (!cursor || m.key > cursor)) all.push(m.key);
      }
    }
    all.sort();
    const keys = all.slice(0, LIST_LIMIT);
    return { keys, cursor: all.length > LIST_LIMIT ? keys.at(-1)! : null };
  }

  /**
   * Removes what a write that stopped part-way left: temporary files, and versions no sidecar names.
   * Only those an hour old, so a write in progress is never touched (run at start and hourly).
   */
  async tidy(now = Date.now()): Promise<number> {
    let removed = 0;
    const root = filesDir(this.data);
    let dirs: string[] = [];
    try {
      dirs = await fs.readdir(root);
    } catch {
      return 0;
    }
    for (const d of dirs) {
      for (const name of await fs.readdir(path.join(root, d))) {
        const p = path.join(root, d, name);
        if (name.endsWith('.json') && !name.includes('.tmp')) continue;
        if (!name.includes('.tmp')) {
          // A version file: kept while its sidecar names it.
          const [h, ver] = name.split('.');
          const m = await this.meta(path.join(root, d, h!));
          if (m && m.ver === ver) continue;
        }
        const st = await fs.stat(p).catch(() => null);
        if (st && now - st.mtimeMs > LEFTOVER_MS) {
          await fs.rm(p, { force: true });
          removed++;
        }
      }
    }
    return removed;
  }
}
