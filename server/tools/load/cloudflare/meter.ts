// The Cloudflare server with a meter on it: what each thing people do uses of what Cloudflare counts. For the local
// runtime only (wrangler dev). `GET /__meter` says the use since it was last asked.
import worker, { FileObject, NotebookObject, OrgObject } from '../../../packages/host-cloudflare/src/index.js';

const zero = () => ({ worker: 0, requests: 0, messages: 0, alarms: 0, rowsRead: 0, rowsWritten: 0, setAlarm: 0, busyMs: 0 });
let use = zero();
const by = new Map<string, { n: number; read: number; written: number }>();
let patched = false;

type Any = Record<string, (...a: unknown[]) => unknown>;
function meter(ctx: DurableObjectState) {
  if (patched) return;
  patched = true;
  const sql = Object.getPrototypeOf(ctx.storage.sql) as Any;
  const exec = sql.exec!;
  sql.exec = function (...a: unknown[]) {
    const c = exec.apply(this, a) as SqlStorageCursor<Record<string, SqlStorageValue>>;
    queueMicrotask(() => {
      use.rowsRead += c.rowsRead;
      use.rowsWritten += c.rowsWritten;
      const q = String(a[0]).slice(0, 90);
      const s = by.get(q) ?? { n: 0, read: 0, written: 0 };
      by.set(q, { n: s.n + 1, read: s.read + c.rowsRead, written: s.written + c.rowsWritten });
    });
    return c;
  };
  const st = Object.getPrototypeOf(ctx.storage) as Any;
  const set = st.setAlarm!;
  st.setAlarm = function (...a: unknown[]) {
    use.setAlarm++;
    return set.apply(this, a);
  };
}
function metered<T extends new (ctx: never, env: never) => object>(C: T): T {
  const M = class extends (C as unknown as new (ctx: unknown, env: unknown) => object) {
    constructor(ctx: unknown, env: unknown) {
      meter(ctx as DurableObjectState);
      super(ctx, env);
    }
  };
  for (const [name, count] of [['fetch', 'requests'], ['webSocketMessage', 'messages'], ['alarm', 'alarms']] as const) {
    const f = (C.prototype as Any)[name];
    if (!f) continue;
    (M.prototype as Any)[name] = async function (this: unknown, ...a: unknown[]) {
      use[count]++;
      const t = Date.now();
      try {
        return await f.apply(this, a);
      } finally {
        use.busyMs += Date.now() - t;
      }
    };
  }
  return M as unknown as T;
}
const Org = metered(OrgObject as never), Notebook = metered(NotebookObject as never), Files = metered(FileObject as never);
export { Org as OrgObject, Notebook as NotebookObject, Files as FileObject };

export default {
  ...worker,
  async fetch(req: Request, env: never, ctx: ExecutionContext): Promise<Response> {
    const url = new URL(req.url);
    if (url.pathname === '/__meter') {
      const out = { ...use, most: [...by].sort((a, b) => b[1].read + b[1].written * 50 - a[1].read - a[1].written * 50).slice(0, 8) };
      use = zero();
      by.clear();
      return Response.json(out);
    }
    if (url.pathname === '/__ids') {
      const e = env as { ORG: DurableObjectNamespace; NOTEBOOK: DurableObjectNamespace };
      const ids = (await req.json()) as string[];
      return Response.json({ org: e.ORG.idFromName('org').toString(), notebooks: ids.map((i) => e.NOTEBOOK.idFromName(i).toString()) });
    }
    use.worker++;
    return (worker as unknown as { fetch(r: Request, e: never, c: ExecutionContext): Promise<Response> }).fetch(req, env, ctx);
  },
};
