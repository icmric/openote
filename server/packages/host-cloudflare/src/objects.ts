// The "No card" file store (build plan 12 §7, §13 4c): files kept in Durable Objects' own SQLite, so
// a server runs on the Workers Free plan with no R2 and no payment card.
//
// Sixteen FileObject instances ("files-0" to "files-f", by the first hex digit of the key's SHA-256)
// each keep their files as 1 MiB rows (a row may hold 2 MB). A file is written under a new version
// and switched to only when complete, so a reader never sees half a file.
import { DurableObject } from 'cloudflare:workers';
import type { BlobBody, BlobHead, Blobs } from '@openote/core';

export const CHUNK = 1024 * 1024;
const LIST_LIMIT = 1000;

interface Store {
  FILESTORE: DurableObjectNamespace<FileObject>;
}

async function shardOf(key: string): Promise<string> {
  const d = new Uint8Array(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(key)));
  return (d[0]! >> 4).toString(16);
}

/** The Blobs port over the sixteen file objects. */
export class ObjectBlobs implements Blobs {
  constructor(private readonly env: Store) {}

  private stub(shard: string) {
    return this.env.FILESTORE.get(this.env.FILESTORE.idFromName(`files-${shard}`));
  }
  private async call(key: string, path: string, init: RequestInit = {}): Promise<Response> {
    return this.stub(await shardOf(key)).fetch(`https://files/${path}?key=${encodeURIComponent(key)}`, init);
  }

  async put(key: string, body: Uint8Array | ReadableStream<Uint8Array>, size: number): Promise<BlobHead> {
    const res = await this.call(key, 'o', { method: 'PUT', body, headers: { 'x-size': String(size) } });
    if (!res.ok) throw new Error(`file store: ${res.status} ${await res.text()}`);
    return (await res.json()) as BlobHead;
  }

  async get(key: string, range?: { offset: number; length: number }): Promise<BlobBody | null> {
    const q = range ? `&offset=${range.offset}&length=${range.length}` : '';
    const res = await this.stub(await shardOf(key)).fetch(`https://files/o?key=${encodeURIComponent(key)}${q}`);
    if (res.status === 404) return null;
    if (!res.ok || !res.body) throw new Error(`file store: ${res.status}`);
    return { size: Number(res.headers.get('x-size')), etag: res.headers.get('x-etag') ?? '', body: res.body as ReadableStream<Uint8Array> };
  }

  async head(key: string): Promise<BlobHead | null> {
    const res = await this.call(key, 'o', { method: 'HEAD' });
    if (res.status === 404) return null;
    if (!res.ok) throw new Error(`file store: ${res.status}`);
    return { size: Number(res.headers.get('x-size')), etag: res.headers.get('x-etag') ?? '' };
  }

  async delete(keys: string[]): Promise<void> {
    const byShard = new Map<string, string[]>();
    for (const k of keys) {
      const s = await shardOf(k);
      byShard.set(s, [...(byShard.get(s) ?? []), k]);
    }
    for (const [s, ks] of byShard) {
      const res = await this.stub(s).fetch('https://files/delete', { method: 'POST', body: JSON.stringify(ks) });
      if (!res.ok) throw new Error(`file store: ${res.status}`);
    }
  }

  async list(prefix: string, cursor?: string): Promise<{ keys: string[]; cursor: string | null }> {
    const all: string[] = [];
    for (let i = 0; i < 16; i++) {
      const res = await this.stub(i.toString(16)).fetch(`https://files/list?prefix=${encodeURIComponent(prefix)}&after=${encodeURIComponent(cursor ?? '')}`);
      if (!res.ok) throw new Error(`file store: ${res.status}`);
      all.push(...((await res.json()) as string[]));
    }
    all.sort();
    const keys = all.slice(0, LIST_LIMIT);
    return { keys, cursor: all.length > LIST_LIMIT ? keys.at(-1)! : null };
  }
}

interface ObjectRow {
  [k: string]: SqlStorageValue;
  key: string;
  ver: string;
  size: number;
}

/** One of the sixteen file objects. Reached only through the binding, never from the internet. */
export class FileObject extends DurableObject<object> {
  private readonly sql: SqlStorage;
  /** Versions being written now; anything else without an object row is left over and removed. */
  private readonly writing = new Set<string>();

  constructor(ctx: DurableObjectState, env: object) {
    super(ctx, env);
    this.sql = ctx.storage.sql;
    this.sql.exec(`CREATE TABLE IF NOT EXISTS object (key TEXT PRIMARY KEY, ver TEXT NOT NULL, size INTEGER NOT NULL, created_at INTEGER NOT NULL);
CREATE TABLE IF NOT EXISTS chunk (ver TEXT NOT NULL, n INTEGER NOT NULL, data BLOB NOT NULL, PRIMARY KEY (ver, n));`);
  }

  private object(key: string): ObjectRow | undefined {
    return this.sql.exec<ObjectRow>('SELECT key, ver, size FROM object WHERE key = ?', key).toArray()[0];
  }

  override async fetch(req: Request): Promise<Response> {
    const url = new URL(req.url);
    const key = url.searchParams.get('key') ?? '';
    if (url.pathname === '/o' && req.method === 'PUT') return this.put(key, req);
    if (url.pathname === '/o' && (req.method === 'GET' || req.method === 'HEAD')) {
      const o = this.object(key);
      if (!o) return new Response(null, { status: 404 });
      const headers = { 'x-size': String(o.size), 'x-etag': o.ver };
      if (req.method === 'HEAD') return new Response(null, { headers });
      const offset = Number(url.searchParams.get('offset') ?? '0');
      const length = Number(url.searchParams.get('length') ?? String(o.size - offset));
      return new Response(this.read(o, offset, Math.min(length, o.size - offset)), { headers });
    }
    if (url.pathname === '/delete' && req.method === 'POST') {
      const keys = (await req.json()) as string[];
      this.ctx.storage.transactionSync(() => {
        for (const k of keys) {
          const o = this.object(k);
          if (!o) continue;
          this.sql.exec('DELETE FROM chunk WHERE ver = ?', o.ver);
          this.sql.exec('DELETE FROM object WHERE key = ?', k);
        }
      });
      return new Response(null, { status: 204 });
    }
    if (url.pathname === '/list') {
      const prefix = url.searchParams.get('prefix') ?? '';
      const after = url.searchParams.get('after') ?? '';
      const rows = this.sql
        .exec<{ key: string }>('SELECT key FROM object WHERE key >= ? AND key > ? ORDER BY key LIMIT ?', prefix, after, LIST_LIMIT + 1)
        .toArray()
        .filter((r) => r.key.startsWith(prefix));
      return Response.json(rows.map((r) => r.key));
    }
    return new Response(null, { status: 404 });
  }

  private async put(key: string, req: Request): Promise<Response> {
    const size = Number(req.headers.get('x-size'));
    if (!key || !Number.isSafeInteger(size) || size < 0) return new Response('bad request', { status: 400 });
    const ver = crypto.randomUUID();
    this.writing.add(ver);
    try {
      const buf = new Uint8Array(CHUNK);
      let fill = 0;
      let n = 0;
      let total = 0;
      const flush = () => {
        this.sql.exec('INSERT INTO chunk (ver, n, data) VALUES (?, ?, ?)', ver, n++, buf.slice(0, fill).buffer);
        fill = 0;
      };
      const reader = (req.body ?? new Response(new Uint8Array(0)).body!).getReader();
      for (;;) {
        const { done, value } = await reader.read();
        if (done) break;
        total += value.length;
        if (total > size) {
          await reader.cancel();
          break;
        }
        let at = 0;
        while (at < value.length) {
          const take = Math.min(CHUNK - fill, value.length - at);
          buf.set(value.subarray(at, at + take), fill);
          fill += take;
          at += take;
          if (fill === CHUNK) flush();
        }
      }
      if (fill > 0) flush();
      if (total !== size) {
        this.sql.exec('DELETE FROM chunk WHERE ver = ?', ver);
        return new Response('size does not match', { status: 400 });
      }
      // Switch to the complete new version in one step, then drop the old one.
      this.ctx.storage.transactionSync(() => {
        const old = this.object(key);
        this.sql.exec('INSERT INTO object (key, ver, size, created_at) VALUES (?, ?, ?, ?) ON CONFLICT (key) DO UPDATE SET ver = excluded.ver, size = excluded.size, created_at = excluded.created_at', key, ver, size, Date.now());
        if (old) this.sql.exec('DELETE FROM chunk WHERE ver = ?', old.ver);
      });
      await this.tidyLater();
      return Response.json({ size, etag: ver } satisfies BlobHead);
    } finally {
      this.writing.delete(ver);
    }
  }

  /** Streams a range, one row at a time, so a large file is never held in memory. */
  private read(o: ObjectRow, offset: number, length: number): ReadableStream<Uint8Array> {
    let n = Math.floor(offset / CHUNK);
    let skip = offset - n * CHUNK;
    let left = length;
    const sql = this.sql;
    return new ReadableStream<Uint8Array>({
      pull(ctl) {
        if (left <= 0) return ctl.close();
        const row = sql.exec<{ data: ArrayBuffer }>('SELECT data FROM chunk WHERE ver = ? AND n = ?', o.ver, n).toArray()[0];
        if (!row) return ctl.error(new Error('file changed while being read'));
        const part = new Uint8Array(row.data).subarray(skip, skip + left);
        n++;
        skip = 0;
        left -= part.length;
        ctl.enqueue(part);
      },
    });
  }

  /** Rows left by a write that stopped part-way are removed an hour later. */
  private async tidyLater(): Promise<void> {
    if ((await this.ctx.storage.getAlarm()) === null) await this.ctx.storage.setAlarm(Date.now() + 3600_000);
  }

  override async alarm(): Promise<void> {
    const left = this.sql.exec<{ ver: string }>('SELECT DISTINCT ver FROM chunk WHERE ver NOT IN (SELECT ver FROM object)').toArray();
    for (const { ver } of left) if (!this.writing.has(ver)) this.sql.exec('DELETE FROM chunk WHERE ver = ?', ver);
  }
}
