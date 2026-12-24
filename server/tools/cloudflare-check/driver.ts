// Tries the server on Cloudflare itself (docs/server/05 §5a, §8): going back in time needs Cloudflare's own
// stored history, which its local runtime does not have. This runs beside the server, inside the same Worker,
// as a timer-driven object, so the test needs no public address. It makes its own server and notebooks, and
// what it finds goes to the KV store `OUT`. Only ever put on a Worker made for the test: see README.md here.
import { DurableObject } from 'cloudflare:workers';
import { TestDevice, type SavedKeys } from '../../packages/testkit/src/client.js';
// The built server, as another module of the same Worker.
// @ts-expect-error: a built file
import server from './server.js';
// @ts-expect-error: a built file
export * from './server.js';

interface Env {
  OUT: KVNamespace;
  DRIVER: DurableObjectNamespace<Driver>;
  /** An empty server in a Worker of its own, for the archive. */
  OTHER: Fetcher;
  SETUP_TOKEN: string;
}
interface State {
  step: number;
  tries: number;
  notes: string[];
  ids: string[];
  sam?: SavedKeys;
  kim?: SavedKeys;
  file?: string;
  to?: number;
  key?: string;
  epoch?: string;
  cursor?: unknown;
  pages: number;
  at?: number;
  /** Made less than a minute before the time gone back to: the history has it only later. */
  young?: string;
  /** Deleted after the time gone back to. */
  gone?: string;
}

const ORIGIN = 'https://check.example';
const RECOVERY = 'ABCD-EFGH-JKMN-PQRS-TUVW-XYZ2';
const BOOKS = 12;
const WAIT = 100_000;
/** A server cannot go back to its own first ten minutes (core util/history.ts). */
const SETTLE = 630_000;
const line = (n: number | string) => new TextEncoder().encode(`{"n":"${n}"}\n`);
const picture = () => new Uint8Array(700_000).map((_, i) => (i * 7 + (i >> 9)) & 255);
const hex = async (b: Uint8Array) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', b as Uint8Array<ArrayBuffer>))].map((x) => x.toString(16).padStart(2, '0')).join('');

function must(ok: boolean, what: string): void {
  if (!ok) throw new Error(what);
}
/** Not yet: look again on the next turn, without counting it as a failure. */
class Later extends Error {}

export class Driver extends DurableObject<Env> {
  override async fetch(): Promise<Response> {
    if (!(await this.ctx.storage.get('state'))) {
      await this.ctx.storage.put('state', { step: 0, tries: 0, notes: [], ids: [], pages: 0 } satisfies State);
      await this.ctx.storage.setAlarm(Date.now() + 100);
    }
    return new Response(null, { status: 204 });
  }

  private here = (p: string, i?: RequestInit): Promise<Response> => server.fetch(new Request(ORIGIN + p, i), this.env, this.ctx);
  private there = (p: string, i?: RequestInit): Promise<Response> => this.env.OTHER.fetch(new Request(ORIGIN + p, i));

  private async device(keys: SavedKeys, at = this.here): Promise<TestDevice> {
    const d = await TestDevice.fromKeys(at, ORIGIN, keys);
    const r = await d.signIn();
    if (r.status >= 500) throw new Later(`sign-in ${r.status}`);
    must(r.status === 200, `sign-in ${r.status}`);
    return d;
  }
  private async ok(r: Response | Promise<Response>, status: number, what: string): Promise<Record<string, any>> {
    const res = await r;
    const text = await res.text();
    must(res.status === status, `${what}: ${res.status} ${text.slice(0, 300)}`);
    return text ? JSON.parse(text) : {};
  }
  private async texts(d: TestDevice, nb: string): Promise<string> {
    return (await d.readAll(nb)).batches.map((b) => (JSON.parse(new TextDecoder().decode(b.body)) as { n: string }).n).join(',');
  }
  private async epoch(d: TestDevice, nb: string): Promise<string> {
    return String((await d.readAll(nb)).welcome.epoch);
  }

  /** One step a turn. Each returns what it found; the next begins on its own turn, as a new run. */
  private readonly steps: [string, (s: State) => Promise<string>][] = [
    ['set up', async (s) => {
      const made = await this.ok(this.here('/setup', { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify({ code: this.env.SETUP_TOKEN, kind: 'personal', name: 'Check', timeZone: 'UTC', updatesTime: '03:00', updatesAuto: false, adminName: 'Sam', recoveryCode: RECOVERY, saved: true }) }), 201, 'setup');
      const d = await TestDevice.make(this.here, ORIGIN);
      await d.join(made.code, 'Sam');
      must((await d.signIn()).status === 200, 'first sign-in');
      s.sam = await d.saveKeys();
      return 'done';
    }],
    ['fill', async (s) => {
      const d = await this.device(s.sam!);
      s.ids = Array.from({ length: BOOKS }, () => crypto.randomUUID()).sort();
      for (const id of s.ids) {
        await this.ok(d.req('POST', '/api/v1/notebooks', { id, title: `Book ${id.slice(0, 4)}`, kind: 'personal' }), 201, 'notebook');
        await this.ok(d.push(id, line(1), { firstSeq: 1 }), 200, 'edit');
      }
      s.gone = crypto.randomUUID();
      await this.ok(d.req('POST', '/api/v1/notebooks', { id: s.gone, title: 'Gone', kind: 'personal' }), 201, 'the one to delete');
      await this.ok(d.push(s.gone, line('gone'), { firstSeq: 1 }), 200, 'its edit');
      const b = picture();
      s.file = await hex(b);
      await this.ok(d.putFile(s.ids[0]!, s.file, b), 201, 'file');
      const code = await this.ok(d.req('POST', `/api/v1/notebooks/${s.ids[0]}/codes`, { level: 'write', mode: 'open' }), 201, 'code');
      const k = await TestDevice.make(this.here, ORIGIN);
      await k.join(code.code ?? code.short, 'Kim');
      must((await k.signIn()).status === 200, 'Kim signs in');
      s.kim = await k.saveKeys();
      s.epoch = await this.epoch(d, s.ids[0]!);
      s.at = Date.now();
      return `${BOOKS} notebooks`;
    }],
    ['a time to go back to', async (s) => {
      if (Date.now() - s.at! < SETTLE) throw new Later('waiting');
      if (!s.young) {
        const d = await this.device(s.sam!);
        const id = crypto.randomUUID();
        await this.ok(d.req('POST', '/api/v1/notebooks', { id, title: 'Young', kind: 'personal' }), 201, 'young notebook');
        await this.ok(d.push(id, line(1), { firstSeq: 1 }), 200, 'its first edit');
        s.young = id;
        throw new Later('waiting');
      }
      s.to = Date.now();
      return new Date(s.to).toISOString();
    }],
    ['work after it', async (s) => {
      if (Date.now() - s.to! < 3 * WAIT) throw new Later('waiting');
      const d = await this.device(s.sam!);
      for (const id of s.ids) await this.ok(d.push(id, line(2), { firstSeq: 2 }), 200, 'edit 2');
      const id = crypto.randomUUID();
      await this.ok(d.req('POST', '/api/v1/notebooks', { id, title: 'Later', kind: 'personal' }), 201, 'later notebook');
      await this.ok(d.push(id, line('late'), { firstSeq: 1 }), 200, 'later edit');
      s.ids.push(id);
      await this.ok(d.push(s.young!, line(2), { firstSeq: 2 }), 200, 'the young one, later');
      must((await d.req('DELETE', `/api/v1/notebooks/${s.gone}`, { confirm: 'Gone' })).ok, 'one deleted');
      return 'done';
    }],
    ['archive', async (s) => {
      const d = await this.device(s.sam!);
      s.key ??= 'K7QM-2XHP-RT9D-WNB4-C6VY-3JFA';
      const r = await this.ok(d.req('POST', '/api/v1/org/archive', { key: s.key, cursor: s.cursor ?? null }), 200, `page ${s.pages}`);
      const put = await this.ok(this.there('/api/v1/org/archive/import', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: this.env.SETUP_TOKEN, key: s.key, line: r.line }) }), 200, `page ${s.pages} in`);
      s.pages++;
      s.cursor = r.next;
      if (r.next) throw new Later('next page');
      must(put.last === true, 'the last page was the last');
      return `${s.pages} pages into another Worker`;
    }],
    ['the other server', async (s) => {
      const d = await this.device(s.sam!, this.there);
      const k = await this.device(s.kim!, this.there);
      for (const id of s.ids.slice(0, BOOKS)) must((await this.texts(d, id)) === '1,2', `notebook ${id} there`);
      const got = await k.getFile(s.ids[0]!, s.file!);
      must((await hex(new Uint8Array(await got.arrayBuffer()))) === s.file, 'the file there');
      await this.ok(k.push(s.ids[0]!, line('kim'), { firstSeq: 1 }), 200, 'Kim writes there');
      return 'whole';
    }],
    ['go back', async (s) => {
      const d = await this.device(s.sam!);
      const r = await this.ok(d.req('POST', '/api/v1/org/rollback', { at: s.to, confirm: 'Check' }), 202, 'rollback');
      s.at = Date.now();
      return JSON.stringify(r);
    }],
    ['gone back', async (s) => {
      const d = await this.device(s.sam!);
      const r = await this.ok(d.req('GET', '/api/v1/org/rollback'), 200, 'state');
      if (r.running) throw new Later('running');
      for (const id of s.ids.slice(0, BOOKS)) must((await this.texts(d, id)) === '1', `notebook ${id}: ${await this.texts(d, id)}`);
      must((await this.epoch(d, s.ids[0]!)) !== s.epoch, 'a new epoch');
      const list = JSON.stringify((await this.ok(d.signIn(), 200, 'list')).notebooks);
      must(!list.includes('Later'), 'the later notebook is not there');
      must(list.includes('Gone') && (await this.texts(d, s.gone!)) === 'gone', 'the deleted notebook is back');
      const young = list.includes('Young') ? await this.texts(d, s.young!) : 'not listed';
      must(young === '1' || young === 'not listed', `the young notebook: ${young}`);
      const got = await d.getFile(s.ids[0]!, s.file!);
      must((await hex(new Uint8Array(await got.arrayBuffer()))) === s.file, 'the file');
      await this.ok(d.push(s.ids[0]!, line('again'), { firstSeq: 2 }), 200, 'writes again');
      const log = JSON.stringify(await this.ok(d.req('GET', '/api/v1/org/audit'), 200, 'log'));
      must(log.includes('server.rollback'), 'the log says so');
      const k = await this.device(s.kim!);
      const { people } = await this.ok(d.req('GET', `/api/v1/notebooks/${s.ids[0]}/sharing`), 200, 'people');
      await this.ok(k.push(s.ids[0]!, line('kim'), { firstSeq: 1 }), 200, 'Kim writes');
      const who = people.find((p: { name: string }) => p.name === 'Kim').person;
      must((await d.req('DELETE', `/api/v1/notebooks/${s.ids[0]}/people/${who}`)).status === 200, 'Kim removed');
      must((await k.push(s.ids[0]!, line('no'), { firstSeq: 2 })).status !== 200, 'Kim is out');
      return `after ${Math.round((Date.now() - s.at!) / 1000)} s; the young notebook: ${young}`;
    }],
    ['undo', async (s) => {
      if (Date.now() - s.at! < WAIT) throw new Later('waiting');
      const r = await this.ok(this.here('/api/v1/org/rollback/undo', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ code: this.env.SETUP_TOKEN, recovery: RECOVERY }) }), 202, 'undo');
      s.at = Date.now();
      return JSON.stringify(r);
    }],
    ['undone', async (s) => {
      const d = await this.device(s.sam!);
      if ((await this.ok(d.req('GET', '/api/v1/org/rollback'), 200, 'state')).running) throw new Later('running');
      for (const id of s.ids.slice(0, BOOKS)) must((await this.texts(d, id)) === '1,2', `notebook ${id}: ${await this.texts(d, id)}`);
      must((await this.texts(d, s.ids[BOOKS]!)) === 'late', 'the later notebook is back');
      must((await this.texts(d, s.young!)) === '1,2', 'the young notebook is whole');
      must(!JSON.stringify((await this.ok(d.signIn(), 200, 'list')).notebooks).includes('Gone'), 'the deleted notebook is deleted again');
      await this.ok(d.push(s.ids[0]!, line(3), { firstSeq: 3 }), 200, 'writes on');
      return `after ${Math.round((Date.now() - s.at!) / 1000)} s`;
    }],
  ];

  override async alarm(): Promise<void> {
    const s = (await this.ctx.storage.get<State>('state'))!;
    const step = this.steps[s.step];
    if (!step) return;
    let wait = 500;
    try {
      const found = await step[1](s);
      s.notes.push(`ok ${step[0]}: ${found}`);
      s.step++;
      s.tries = 0;
    } catch (e) {
      const waiting = e instanceof Later && s.tries < 200;
      if (!waiting || s.tries % 20 === 0) s.notes.push(`${waiting ? '..' : 'FAILED'} ${step[0]}: ${e instanceof Error ? e.message : String(e)}`);
      s.tries++;
      if (!waiting) s.step = this.steps.length;
      wait = e instanceof Later && e.message !== 'next page' ? 5000 : 500;
    }
    const done = s.step >= this.steps.length;
    if (done) s.notes.push('END');
    await this.ctx.storage.put('state', s);
    // The free plan counts writes to the store: only when there is news.
    if (wait === 500) await this.env.OUT.put('notes', s.notes.join('\n'));
    if (!done) await this.ctx.storage.setAlarm(Date.now() + wait);
  }
}

export default {
  // Nothing is answered from outside.
  fetch: () => new Response(null, { status: 404 }),
  async scheduled(_c: unknown, env: Env): Promise<void> {
    await env.DRIVER.get(env.DRIVER.idFromName('driver')).fetch('https://driver/go');
  },
};
