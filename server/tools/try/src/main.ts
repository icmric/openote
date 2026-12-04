// openote-try: a small command-line client for trying a server before the app can join one
// (build plan 12 §7). It speaks spec 15 with the same client the tests use.
//
// It keeps its test key in a file under tools/try/.state/ (not the system's key store), because it
// is a test tool. Anyone who can read that file can act as this test device.
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { TestDevice, type SavedKeys } from '../../../packages/testkit/src/client.js';
import { LiveClient, type WsLike } from '../../../packages/testkit/src/live.js';

const HERE = path.dirname(fileURLToPath(import.meta.url));
const STATE_DIR = path.resolve(HERE, '..', '.state');

interface State {
  address: string;
  keys: SavedKeys;
  name: string;
  /** This device's last seq in each notebook. */
  seq: Record<string, number>;
}

const HELP = `openote-try: try an Openote server from the command line.

  join <address> <code> <name>   Join with a code (the setup page, a staff code or a class code)
  status                         Who you are, and the notebooks you can open
  requests                       Join requests waiting (admins and teachers)
  approve <request>              Let someone in
  decline <request>              Turn someone away
  code staff                     Make a code for staff to join (admins)
  space <name>                   Make a class with its notebooks, and print its join code
  write <notebook> <text>        Add a line of text to a notebook
  read <notebook>                Print everything in a notebook
  watch <notebook>               Stay connected and print new lines as they arrive

  --as <profile>                 Act as another test device on this computer (default: "default")

A notebook can be given by its number from "status" (1, 2, ...) or its id.
Use a test server: the lines this tool writes are not notes the app will understand.`;

function fail(msg: string): never {
  console.error(msg);
  process.exit(1);
}

function args(): { profile: string; rest: string[] } {
  const a = process.argv.slice(2);
  const i = a.indexOf('--as');
  let profile = 'default';
  if (i >= 0) {
    profile = a[i + 1] ?? fail('--as needs a name');
    a.splice(i, 2);
  }
  if (!/^[A-Za-z0-9_-]{1,40}$/.test(profile)) fail('A profile name is letters, digits, - and _.');
  return { profile, rest: a };
}

const stateFile = (profile: string) => path.join(STATE_DIR, `${profile}.json`);
function load(profile: string): State {
  try {
    return JSON.parse(fs.readFileSync(stateFile(profile), 'utf8')) as State;
  } catch {
    return fail(`No test device "${profile}" yet. Start with: join <address> <code> <name>`);
  }
}
function save(profile: string, s: State): void {
  fs.mkdirSync(STATE_DIR, { recursive: true });
  fs.writeFileSync(stateFile(profile), JSON.stringify(s, null, 2), { mode: 0o600 });
}

/** The address as an origin: https unless it is this computer. */
function origin(address: string): string {
  // This computer, or a private network address (a LAN test, `npm run local -- --lan`): plain http.
  const plain = /^(localhost|127\.0\.0\.1|10\.\d+\.\d+\.\d+|192\.168\.\d+\.\d+|172\.(1[6-9]|2\d|3[01])\.\d+\.\d+)(:|$)/.test(address);
  const withScheme = /^https?:\/\//.test(address) ? address : plain ? `http://${address}` : `https://${address}`;
  return new URL(withScheme).origin;
}

/** Node's WebSocket, opened and ready, as the client wants it. */
async function nodeSocket(url: string, protocols: string[]): Promise<WsLike> {
  const ws = new WebSocket(url, protocols);
  ws.binaryType = 'arraybuffer';
  await new Promise<void>((resolve, reject) => {
    ws.addEventListener('open', () => resolve());
    ws.addEventListener('error', () => reject(new Error('could not connect')));
  });
  return ws as unknown as WsLike;
}

async function device(s: State): Promise<TestDevice> {
  const o = origin(s.address);
  return TestDevice.fromKeys((p, init) => fetch(o + p, init), o, s.keys, { socketOf: () => null });
}

async function body(res: Response): Promise<Record<string, any>> {
  const text = await res.text();
  let b: Record<string, any> = {};
  try {
    b = JSON.parse(text);
  } catch {
    b = { error: `HTTP ${res.status}` };
  }
  if (!res.ok) fail(`The server said: ${b.error ?? res.status}${b.reason ? ` (${b.reason})` : ''}`);
  return b;
}

async function signedIn(s: State): Promise<{ d: TestDevice; notebooks: { id: string; title: string; kind: string; level: string; space: string | null }[] }> {
  const d = await device(s);
  const res = await d.signIn();
  const b = await body(res);
  return { d, notebooks: b.notebooks };
}

async function notebookId(s: State, given: string | undefined): Promise<{ d: TestDevice; id: string; title: string }> {
  if (!given) fail('Which notebook? Run "status" to see them.');
  const { d, notebooks } = await signedIn(s);
  const n = /^\d+$/.test(given!) ? notebooks[Number(given) - 1] : notebooks.find((x) => x.id === given);
  if (!n) fail('No such notebook. Run "status" to see them.');
  return { d, id: n!.id, title: n!.title };
}

async function lines(codec: string, bytes: Uint8Array): Promise<string[]> {
  let raw = bytes;
  if (codec === 'jsonl+deflate') {
    const stream = new Blob([bytes as Uint8Array<ArrayBuffer>]).stream().pipeThrough(new DecompressionStream('deflate-raw'));
    raw = new Uint8Array(await new Response(stream).arrayBuffer());
  } else if (codec !== 'jsonl') return [`(${codec}, not shown)`];
  return new TextDecoder()
    .decode(raw)
    .split('\n')
    .filter((l) => l.trim())
    .map((l) => {
      try {
        const op = JSON.parse(l) as { text?: unknown };
        return typeof op.text === 'string' ? op.text : l;
      } catch {
        return l;
      }
    });
}

async function main(): Promise<void> {
  const { profile, rest } = args();
  const [cmd, ...a] = rest;
  switch (cmd) {
    case 'join': {
      const [address, code, ...nameParts] = a;
      const name = nameParts.join(' ').trim();
      if (!address || !code || !name) fail('Usage: join <address> <code> <name>');
      if (fs.existsSync(stateFile(profile))) fail(`Test device "${profile}" has already joined. Use --as <another name> for a second one.`);
      const o = origin(address!);
      const d = await TestDevice.make((p, init) => fetch(o + p, init), o, { socketOf: () => null });
      const s: State = { address: o, keys: await d.saveKeys(), name, seq: {} };
      let r = await body(await d.join(code!, name));
      save(profile, s);
      while (r.state === 'pending') {
        console.log('Waiting for someone to let you in (they can run "requests" and "approve").');
        r = await body(await d.req('GET', `/api/v1/join/${r.request}?wait=25`));
      }
      if (r.state !== 'approved') {
        fs.rmSync(stateFile(profile));
        fail(`Not let in: ${r.state}`);
      }
      await body(await d.signIn());
      console.log(`Joined ${o} as ${d.person?.name ?? name}${d.person ? ` (${d.person.role})` : ''}.`);
      console.log(`Test key saved in ${stateFile(profile)}.`);
      return;
    }
    case 'status': {
      const s = load(profile);
      const { d, notebooks } = await signedIn(s);
      console.log(`${d.person!.name} (${d.person!.role}) on ${s.address}`);
      if (!notebooks.length) console.log('No notebooks yet.');
      notebooks.forEach((n, i) => console.log(`  ${i + 1}. ${n.title}  [${n.kind}, ${n.level}]  ${n.id}`));
      return;
    }
    case 'requests': {
      const s = load(profile);
      const { d } = await signedIn(s);
      const b = await body(await d.req('GET', '/api/v1/org/requests'));
      const items = (b.items ?? []) as { id: string; name: string; scope: string }[];
      if (!items.length) console.log('Nobody is waiting.');
      for (const r of items) console.log(`  ${r.id}  ${r.name}  (${r.scope === 'space' ? 'a class' : r.scope})`);
      return;
    }
    case 'approve':
    case 'decline': {
      const s = load(profile);
      if (!a[0]) fail(`Usage: ${cmd} <request>`);
      const { d } = await signedIn(s);
      await body(await d.req('POST', `/api/v1/org/requests/${a[0]}/${cmd}`, {}));
      console.log(cmd === 'approve' ? 'Let in.' : 'Turned away.');
      return;
    }
    case 'code': {
      const s = load(profile);
      if (a[0] !== 'staff') fail('Usage: code staff');
      const { d } = await signedIn(s);
      const b = await body(await d.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
      console.log(`Staff code: ${b.short}`);
      return;
    }
    case 'space': {
      const s = load(profile);
      const name = a.join(' ').trim();
      if (!name) fail('Usage: space <name>');
      const { d } = await signedIn(s);
      const b = await body(await d.req('POST', '/api/v1/spaces', { name, color: 'teal', layout: 'class' }));
      console.log(`Made "${b.name}". Class code: ${b.code?.short ?? '(none)'}`);
      return;
    }
    case 'write': {
      const s = load(profile);
      const text = a.slice(1).join(' ');
      if (!text) fail('Usage: write <notebook> <text>');
      const { d, id, title } = await notebookId(s, a[0]);
      for (let attempt = 0; attempt < 2; attempt++) {
        const seq = (s.seq[id] ?? 0) + 1;
        const line = new TextEncoder().encode(JSON.stringify({ dev: d.id, seq, op: 'try.text', text }) + '\n');
        const b = (await (await d.push(id, line, { firstSeq: seq })).json()) as Record<string, any>;
        if (b.t === 'ack') {
          s.seq[id] = seq;
          save(profile, s);
          console.log(`Written to ${title} (position ${b.pos}).`);
          return;
        }
        // This file lost track (for example, it was copied): carry on after what the server has.
        if (b.error === 'seq_conflict' && attempt === 0) {
          s.seq[id] = b.lastSeq;
          continue;
        }
        fail(`The server said: ${b.error}`);
      }
      return;
    }
    case 'read': {
      const s = load(profile);
      const { d, id, title } = await notebookId(s, a[0]);
      const r = await d.since(id);
      if (r.error) fail(`The server said: ${r.error}`);
      const names = new Map(((r.frames[0]!.header.people ?? []) as { device: string; name: string }[]).map((p) => [p.device, p.name]));
      console.log(`${title}:`);
      for (const f of r.frames.slice(1)) {
        if (f.header.t !== 'batch') continue;
        for (const l of await lines(String(f.header.codec), f.body)) console.log(`  ${names.get(String(f.header.device)) ?? 'someone'}: ${l}`);
      }
      return;
    }
    case 'watch': {
      const s = load(profile);
      const { d, id, title } = await notebookId(s, a[0]);
      let have = 0;
      let wait = 1;
      for (;;) {
        try {
          const o = new URL(s.address);
          const url = `${o.protocol === 'http:' ? 'ws' : 'wss'}://${o.host}/api/v1/n/${id}/live`;
          const c = new LiveClient(await nodeSocket(url, ['openote.v1', `bearer.${d.token}`]));
          c.json({ t: 'hello', have, epoch: null, live: false });
          const welcome = await c.next(15_000);
          if (welcome.t !== 'welcome') throw new Error(`unexpected ${welcome.t}`);
          const names = new Map(((welcome.people ?? []) as { device: string; name: string }[]).map((p) => [p.device, p.name]));
          console.log(`Watching ${title}. Press Ctrl+C to stop.`);
          wait = 1;
          for (;;) {
            let m;
            try {
              m = await c.next(30_000);
            } catch (e) {
              if (c.closed) throw e;
              c.json({ t: 'ping' });
              continue;
            }
            if (m.t === 'batch' && m.body) {
              for (const l of await lines(String(m.codec), m.body)) console.log(`${names.get(String(m.device)) ?? 'someone'}: ${l}`);
              have = Number(m.pos);
            } else if (m.t === 'caughtUp') {
              have = Math.max(have, Number(m.pos));
              console.log('(up to date)');
            } else if (m.t === 'bye' || m.t === 'access') console.log(`(${m.t} ${m.reason ?? m.level ?? ''})`);
          }
        } catch (e) {
          console.log(`(disconnected: ${(e as Error).message}; trying again in ${wait} s)`);
          await new Promise((r) => setTimeout(r, wait * 1000));
          wait = Math.min(60, wait * 2);
          await d.signIn();
        }
      }
    }
    default:
      console.log(HELP);
      if (cmd && cmd !== 'help') process.exit(1);
  }
}

main().catch((e) => fail(`Something went wrong: ${(e as Error).message}`));
