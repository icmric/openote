// Drives a server as its people would, and says how long everything took. Local servers only.
//   node drive.mjs <origin> <seed.json> <scenario> [numbers…]
import fs from 'node:fs';
import { execFileSync } from 'node:child_process';
import { randomBytes } from 'node:crypto';
import { TestDevice, type SavedKeys } from '../../packages/testkit/src/client.js';
import { encodeFrame } from '../../packages/core/src/util/frames.js';
import { fetcher, socketOf } from '../../packages/host-node/test/support.js';

const [origin, seedFile, scenario, ...args] = process.argv.slice(2) as [string, string, string, ...string[]];
if (!/^http:\/\/(127\.0\.0\.1|localhost):\d+$/.test(origin)) throw new Error('a server on this machine only');
const n = (i: number, d: number) => (args[i] === undefined ? d : Number(args[i]));
interface Seed {
  people: { id: string; role: string; keys: SavedKeys }[];
  notebooks: { id: string; kind: string; people: number[]; what: string; count: number }[];
  big: string; mid: string; everyone: string;
}
const seed = JSON.parse(fs.readFileSync(seedFile, 'utf8')) as Seed;
const raw = fetcher(origin);
const sleep = (ms: number) => new Promise((r) => setTimeout(r, ms));
const device = (i: number) => TestDevice.fromKeys(raw, origin, seed.people[i]!.keys, { socketOf });

const PAGE = '0d2c4f0e-6a1b-4c1d-8e2f-3a4b5c6d7e8f';
/** Times, by name. */
const times = new Map<string, number[]>();
const bad = new Map<string, number>();
async function timed<T>(name: string, f: () => Promise<T>): Promise<T> {
  const t = performance.now();
  try {
    const r = await f();
    if (r instanceof Response && !r.ok) bad.set(`${name} ${r.status}`, (bad.get(`${name} ${r.status}`) ?? 0) + 1);
    return r;
  } catch (e) {
    const k = `${name} ${String((e as Error).message).slice(0, 80)}`;
    bad.set(k, (bad.get(k) ?? 0) + 1);
    throw e;
  } finally {
    (times.get(name) ?? times.set(name, []).get(name)!).push(performance.now() - t);
  }
}
const pc = (a: number[], p: number) => a[Math.min(a.length - 1, Math.floor(a.length * p))]!;
function report(extra: Record<string, unknown> = {}) {
  for (const [name, a] of times) {
    a.sort((x, y) => x - y);
    console.log(`${name.padEnd(26)} n=${String(a.length).padEnd(6)} half ${pc(a, 0.5).toFixed(1)}  95% ${pc(a, 0.95).toFixed(1)}  99% ${pc(a, 0.99).toFixed(1)}  worst ${a.at(-1)!.toFixed(1)} ms`);
  }
  for (const [k, v] of bad) console.log(`FAILED ${v}× ${k}`);
  for (const [k, v] of Object.entries(extra)) console.log(`${k}: ${typeof v === 'object' ? JSON.stringify(v) : v}`);
}
/** Memory of every process of the server, in MB (`OPENOTE_LOAD_PID`, and its children). */
function memory(): string {
  const root = process.env.OPENOTE_LOAD_PID;
  if (!root) return '';
  const rows = execFileSync('ps', ['-eo', 'pid,ppid,rss,cputimes']).toString().trim().split('\n').slice(1).map((l) => l.trim().split(/\s+/).map(Number));
  const mine = new Set([Number(root)]);
  for (let more = true; more; ) {
    more = false;
    for (const [pid, ppid] of rows) if (mine.has(ppid!) && !mine.has(pid!)) { mine.add(pid!); more = true; }
  }
  const r = rows.filter((x) => mine.has(x[0]!));
  return `${Math.round(r.reduce((s, x) => s + x[2]!, 0) / 1024)} MB in ${r.length} processes [${r.map((x) => Math.round(x[2]! / 1024)).join(', ')}], cpu ${r.reduce((s, x) => s + x[3]!, 0)} s`;
}
const ok = async (r: Promise<Response>) => { const x = await r; await x.arrayBuffer(); return x; };
/** Where this device's own log stands, from a welcome. */
const seqOf = (w: Record<string, unknown>, id: string) => (w.logs as { log: string; lastSeq: number }[]).find((l) => l.log === id)?.lastSeq ?? 0;

/** A live connection that keeps nothing it does not need. */
class Conn {
  welcome: Record<string, unknown> = {};
  private acks = new Map<number, (m: { t: string; error?: string; pos?: number }) => void>();
  private ref = 0;
  got = 0;
  onBatch: ((h: { log: string; firstSeq: number; pos: number }) => void) | null = null;
  constructor(readonly ws: WebSocket) {}
  /** What the app does to open a notebook: connect, say hello, take what is new. */
  static async open(d: TestDevice, nb: string, have: number): Promise<Conn> {
    const ws = new WebSocket(`${origin.replace('http', 'ws')}/api/v1/n/${nb}/live`, ['openote.v1', `bearer.${d.token}`]);
    ws.binaryType = 'arraybuffer';
    const c = new Conn(ws);
    await new Promise<void>((done, failed) => {
      ws.onopen = () => ws.send(JSON.stringify({ t: 'hello', have, epoch: null, live: true }));
      ws.onerror = () => failed(new Error('refused'));
      ws.onclose = (e) => failed(new Error(`closed ${e.code} ${e.reason}`));
      ws.onmessage = (e) => {
        c.got++;
        if (typeof e.data === 'string') {
          const m = JSON.parse(e.data) as Record<string, unknown> & { t: string; ref?: number };
          if (m.t === 'welcome') c.welcome = m;
          else if (m.t === 'caughtUp') done();
          else if (m.t === 'ack' || m.t === 'nack') c.acks.get(m.ref!)?.(m as never), c.acks.delete(m.ref!);
        } else if (c.onBatch) {
          const b = new Uint8Array(e.data as ArrayBuffer);
          const len = new DataView(b.buffer, b.byteOffset).getUint32(0);
          c.onBatch(JSON.parse(new TextDecoder().decode(b.subarray(4, 4 + len))) as never);
        }
      };
    });
    return c;
  }
  send(m: Record<string, unknown>) { this.ws.send(JSON.stringify(m)); }
  async push(log: string, body: Uint8Array, seq: number): Promise<{ t: string; error?: string; pos?: number }> {
    const digest = Buffer.from(await crypto.subtle.digest('SHA-256', body as Uint8Array<ArrayBuffer>)).toString('base64url');
    const ref = ++this.ref;
    return new Promise((r) => {
      this.acks.set(ref, r);
      this.ws.send(encodeFrame({ t: 'push', ref, log, firstSeq: seq, lastSeq: seq, size: body.length, codec: 'jsonl+deflate', digest, refs: [], keyId: null, nonce: null, import: false }, body) as Uint8Array<ArrayBuffer>);
    });
  }
  close() { this.ws.onclose = null; this.ws.close(); }
}
const have = (nb: string) => seed.notebooks.find((x) => x.id === nb)?.count ?? 0;

const scenarios: Record<string, () => Promise<void>> = {
  /** One person at a time, nothing else going on. */
  async quiet() {
    for (let i = 0; i < n(0, 40); i++) {
      const d = await device(200 + i);
      await timed('sign in', () => d.signIn());
      const nb = seed.notebooks.find((x) => x.what === 'team' && x.kind === 'shared' && x.people.includes(200 + i))!;
      const since = await timed('open: what is new', () => d.since(nb.id, nb.count));
      if (since.status !== 200) throw new Error(`since ${since.status}`);
      await timed('open everything (1000)', () => d.readAll(nb.id));
      let s = seqOf(since.frames[0]!.header, d.id);
      for (let k = 0; k < 5; k++) await timed('save one edit', () => d.push(nb.id, randomBytes(400), { firstSeq: ++s, codec: 'jsonl+deflate' }));
    }
    report();
  },
  /** `people` open the app over `seconds`: sign in, then connect to their notebooks. */
  async rush() {
    const people = n(0, 1000), seconds = n(1, 60);
    const lives: Conn[] = [];
    await Promise.all(Array.from({ length: people }, async (_, i) => {
      await sleep((i / people) * seconds * 1000);
      const d = await device(i);
      try {
        const t = performance.now();
        const r = await timed('sign in', () => d.signIn());
        if (!r.ok) return;
        const mine = ((await r.json()) as { notebooks: { id: string }[] }).notebooks;
        await Promise.all(mine.slice(0, 4).map(async (nb) => lives.push(await timed('connect to a notebook', () => Conn.open(d, nb.id, have(nb.id))))));
        (times.get('whole start') ?? times.set('whole start', []).get('whole start')!).push(performance.now() - t);
      } catch { /* counted */ }
    }));
    report({ connections: lives.length, memory: memory() });
    for (const l of lives) l.close();
  },
  /** Everyone in `which` notebook writes at once, twice a second, and moves the caret. */
  async class() {
    const nb = args[0] === 'mid' ? seed.mid : args[0] === 'everyone' ? seed.everyone : args[0] === 'small' ? seed.notebooks.filter((x) => x.what === 'team' && x.kind === 'shared')[5]!.id : seed.big;
    const count = n(1, 30), seconds = n(2, 20), carets = n(3, 2);
    const who = seed.notebooks.find((x) => x.id === nb)!.people.slice(0, count);
    const sent = new Map<string, number>();
    const all = await Promise.all(who.map(async (p) => {
      const d = await device(p);
      await d.signIn();
      const c = await timed('connect', () => Conn.open(d, nb, have(nb)));
      c.onBatch = (h) => {
        const t = sent.get(`${h.log}:${h.firstSeq}`);
        if (t) (times.get('seen by others') ?? times.set('seen by others', []).get('seen by others')!).push(performance.now() - t);
      };
      return { d, c, seq: seqOf(c.welcome, d.id) };
    }));
    const end = Date.now() + seconds * 1000;
    await Promise.all(all.map(async (x, i) => {
      await sleep((i * 500) / count);
      let at = 0;
      const mover = carets ? setInterval(() => x.c.send({ t: 'here', page: PAGE, box: PAGE, x: 0.5, y: 0.5, bx: ++at, by: 10, h: 20, sharing: true }), 1000 / carets) : null;
      while (Date.now() < end) {
        const t = performance.now();
        const first = ++x.seq;
        sent.set(`${x.d.id}:${first}`, t);
        const a = await timed('save one edit', () => x.c.push(x.d.id, randomBytes(400), first));
        if (a.t !== 'ack') { bad.set(`save ${a.error}`, (bad.get(`save ${a.error}`) ?? 0) + 1); x.seq--; }
        await sleep(Math.max(0, 500 - (performance.now() - t)));
      }
      if (mover) clearInterval(mover);
    }));
    report({ memory: memory() });
    for (const x of all) x.c.close();
  },
  /** What an open app asks every two minutes while nobody touches it, once for each of `people`. */
  async idle() {
    const all = await Promise.all(Array.from({ length: n(0, 30) }, async (_, i) => { const d = await device(400 + i); await d.signIn(); return d; }));
    await fetch(`${origin}/__meter`).catch(() => null);
    for (let k = 0; k < n(1, 4); k++) for (const d of all) await timed('who is waiting', () => d.req('GET', '/api/v1/org/requests'));
    report();
  },
  /** `people` sign in at the same moment, all from one address, as a school's first bell does. */
  async bell() {
    const all = await Promise.all(Array.from({ length: n(0, 1700) }, (_, i) => device(i)));
    await Promise.all(all.map(async (d) => {
      const r = await timed('sign in', () => d.signIn());
      if (!r.ok) bad.set(`sign in ${r.status} ${(await r.text()).slice(0, 80)}`, (bad.get(`sign in ${r.status}`) ?? 0) + 1);
    }));
    report();
  },
  /** Many classes of 30 at once, each in its own notebook. Only some listen for how soon others see an edit. */
  async classes() {
    const many = n(0, 10), seconds = n(1, 20), carets = n(2, 2), skip = n(3, 0);
    const teams = seed.notebooks.filter((x) => x.what === 'team' && x.kind === 'shared').slice(10 + skip, 10 + skip + many);
    const all = (await Promise.all(teams.map((t) => Promise.all(t.people.slice(1).map(async (p) => {
      const d = await device(p);
      if (!(await d.signIn()).ok) throw new Error('not signed in');
      const c = await timed('connect', () => Conn.open(d, t.id, have(t.id)));
      return { d, c, seq: seqOf(c.welcome, d.id) };
    }))))).flat();
    const end = Date.now() + seconds * 1000;
    await Promise.all(all.map(async (x, i) => {
      await sleep((i * 500) / all.length);
      let at = 0;
      const mover = carets ? setInterval(() => x.c.send({ t: 'here', page: PAGE, box: PAGE, x: 0.5, y: 0.5, bx: ++at, by: 10, h: 20, sharing: true }), 1000 / carets) : null;
      while (Date.now() < end) {
        const t = performance.now();
        const a = await timed('save one edit', () => x.c.push(x.d.id, randomBytes(400), ++x.seq));
        if (a.t !== 'ack') { bad.set(`save ${a.error}`, (bad.get(`save ${a.error}`) ?? 0) + 1); x.seq--; }
        await sleep(Math.max(0, 500 - (performance.now() - t)));
      }
      if (mover) clearInterval(mover);
    }));
    report({ writing: all.length, memory: memory() });
  },
  /** What an admin's app asks for. */
  async admin() {
    const d = await device(1);
    await d.signIn();
    const lead = await device(3);
    await lead.signIn();
    for (let k = 0; k < 3; k++) {
      await timed('people, first page', () => ok(d.req('GET', '/api/v1/org/people')));
      await timed('people, all of them', async () => {
        let after: string | null = null, c = 0;
        do {
          const r = (await (await d.req('GET', `/api/v1/org/people${after ? `?after=${after}` : ''}`)).json()) as { items: unknown[]; next: string | null };
          after = r.next; c += r.items.length;
        } while (after);
        if (k === 0) console.log(`people listed: ${c}`);
      });
      await timed('activity, first page', () => ok(d.req('GET', '/api/v1/org/audit')));
      if (k === 0) await timed('activity log, checked whole', async () => {
        for (let after = 0; ; ) {
          const r = (await (await d.req('GET', `/api/v1/org/audit/chain?after=${after}&limit=500`)).json()) as { items: { id: number }[]; more: boolean };
          if (!r.more) break;
          after = r.items.at(-1)!.id;
        }
      });
      for (const p of ['spaces', 'org/roles', 'org/settings', 'org/codes', 'org/requests', 'collections', 'discover', 'org/limits', 'org/backups', 'org/updates']) await timed(p, () => ok(d.req('GET', `/api/v1/${p}`)));
      await timed('one person', () => ok(d.req('GET', `/api/v1/org/people/${seed.people[50 + k]!.id}`)));
      await timed('share dialog, everyone', () => ok(lead.req('GET', `/api/v1/notebooks/${seed.everyone}/sharing`)));
      await timed('find people', () => ok(lead.req('GET', `/api/v1/notebooks/${seed.everyone}/people/find?q=Person%2001`)));
    }
    report({ memory: memory() });
  },
  /** People joining one after the other: each joins a team, or adds a device. */
  async join() {
    const admin = await device(0);
    await admin.signIn();
    const made = (await (await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' })).json()) as { short: string };
    const all = ((await (await admin.req('GET', '/api/v1/spaces')).json()) as { items: { id: string; name: string }[] }).items.find((s) => s.name === 'Everyone')!;
    for (let k = 0; k < n(0, 10); k++) {
      const d = await TestDevice.make(raw, origin, { socketOf });
      const r = (await (await timed('ask to join the server', () => d.join(made.short, `New ${k}`))).json()) as { request: string };
      const p = (await (await timed('let them in', () => admin.req('POST', `/api/v1/org/requests/${r.request}/approve`, {}))).json()) as { person: string };
      await d.signIn();
      await timed('add to the team of all', () => ok(admin.req('POST', `/api/v1/spaces/${all.id}/members`, { person: p.person, spaceRole: 'member' })));
      await timed('sign in, new person', () => d.signIn());
    }
    report({ memory: memory() });
  },
  /** A working day, over and over: people come, write a while, look around and go. Memory is said every minute. */
  async soak() {
    const count = n(0, 100), end = Date.now() + n(1, 30) * 60_000;
    const teams = seed.notebooks.filter((x) => x.what === 'team' && x.kind === 'shared');
    const start = Date.now();
    let saves = 0, visits = 0;
    const say = setInterval(() => {
      const a = times.get('save one edit') ?? [];
      const recent = a.splice(0).sort((x, y) => x - y);
      console.log(`${Math.round((Date.now() - start) / 60_000)} min: ${visits} visits, ${saves} saves, 99% ${recent.length ? pc(recent, 0.99).toFixed(1) : '-'} ms, ${memory()}`);
    }, 60_000);
    await Promise.all(Array.from({ length: count }, async (_, i) => {
      await sleep(i * 50);
      const d = await device(300 + i);
      while (Date.now() < end) {
        try {
          await d.signIn();
          const mine = teams.filter((t) => t.people.includes(300 + i));
          const nb = mine[visits++ % mine.length]!.id;
          const c = await Conn.open(d, nb, have(nb));
          seed.notebooks.find((x) => x.id === nb)!.count = Number(c.welcome.lastPos); // next time, only what is new
          let seq = seqOf(c.welcome, d.id);
          for (let k = 0; k < 20 + (i % 20); k++) {
            const a = await timed('save one edit', () => c.push(d.id, randomBytes(300), ++seq));
            if (a.t !== 'ack') throw new Error(String(a.error));
            saves++;
            c.send({ t: 'here', page: PAGE, box: PAGE, x: 0.5, y: 0.5, bx: k, by: 10, h: 20, sharing: true });
            await sleep(1000);
          }
          c.close();
          await ok(d.req('GET', '/api/v1/spaces'));
        } catch (e) {
          const k = String((e as Error).message).slice(0, 60);
          bad.set(k, (bad.get(k) ?? 0) + 1);
          await sleep(1000);
        }
      }
    }));
    clearInterval(say);
    report({ saves, visits, memory: memory() });
  },
  /** Everyone writes as fast as they are answered until the server is gone; what it said was safe goes to a file. */
  async write() {
    const teams = seed.notebooks.filter((x) => x.what === 'team' && x.kind === 'shared').slice(0, 20);
    const safe: { nb: string; log: string; seq: number; pos: number; digest: string }[] = [];
    await Promise.all(teams.flatMap((t) => t.people.slice(1, 4).map(async (p) => {
      const d = await device(p);
      await d.signIn();
      const c = await Conn.open(d, t.id, t.count);
      let seq = seqOf(c.welcome, d.id);
      let gone = false;
      c.ws.onclose = () => (gone = true);
      while (!gone) {
        const body = randomBytes(300 + (seq % 500));
        const a = await Promise.race([c.push(d.id, body, seq + 1), sleep(3000).then(() => null)]);
        if (!a) break;
        if (a.t === 'ack') safe.push({ nb: t.id, log: d.id, seq: ++seq, pos: a.pos!, digest: Buffer.from(await crypto.subtle.digest('SHA-256', body)).toString('base64url') });
        else if (a.error === 'rate_limited') await sleep(100);
        else throw new Error(String(a.error));
      }
    })));
    fs.writeFileSync(args[0]!, JSON.stringify(safe));
    console.log(`${safe.length} edits confirmed as saved`);
  },
  /** Reads everything back and looks for each edit `write` was told is safe, at its place and byte for byte. */
  async check() {
    const safe = JSON.parse(fs.readFileSync(args[0]!, 'utf8')) as { nb: string; log: string; seq: number; pos: number; digest: string }[];
    let lost = 0;
    for (const nb of new Set(safe.map((x) => x.nb))) {
      const d = await device(seed.notebooks.find((x) => x.id === nb)!.people[1]!);
      await d.signIn();
      const got = new Map((await d.readAll(nb)).batches.map((b) => [b.pos, b]));
      for (const x of safe.filter((y) => y.nb === nb)) {
        const b = got.get(x.pos);
        const same = b && b.log === x.log && b.firstSeq === x.seq && Buffer.from(await crypto.subtle.digest('SHA-256', b.body as Uint8Array<ArrayBuffer>)).toString('base64url') === x.digest;
        if (!same) lost++;
      }
    }
    console.log(`${safe.length} checked, ${lost} lost`);
  },
};
const f = scenarios[scenario];
if (!f) throw new Error(`one of ${Object.keys(scenarios).join(', ')}`);
await f();
process.exit(0);
