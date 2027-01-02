// Several processes, one server (docs/server/18 §2): every conformance scenario through the router to
// notebooks in two other processes; then the real program, started as the image starts it, with a
// notebook process stopped under it.
import { spawn, type ChildProcess } from 'node:child_process';
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { scenarios, type Host } from '../../testkit/src/conformance.js';
import { TestDevice } from '../../testkit/src/client.js';
import { ownerOf, roleOf } from '../src/cluster.js';
import { settingsFrom, SettingError } from '../src/main.js';
import { startNode, type RunningNode } from '../src/server.js';
import { bundle } from '../scripts/bundle.mjs';
import { fetcher, freePort, socketOf, tempData, TEST_ENV } from './support.js';
import { actorFile } from '../src/paths.js';

const quiet = { event() {} };
const PROCESSES = 3;

async function startGroup(data = tempData()) {
  const port = await freePort();
  const origin = `http://127.0.0.1:${port}`;
  const nodes: RunningNode[] = [];
  for (let i = PROCESSES - 1; i >= 0; i--) {
    nodes[i] = await startNode({ data, address: origin, listen: { port, host: '127.0.0.1' }, env: TEST_ENV, log: quiet, role: roleOf(data, i, PROCESSES) });
  }
  const host: Host = {
    origin,
    fetch: fetcher(origin),
    socketOf,
    setupToken: TEST_ENV.OPENOTE_SETUP_TOKEN,
    runAlarm: (kind, id) => nodes[ownerOf(kind, id, PROCESSES)]!.actors.runAlarmNow(kind, id),
    started: async (kind, id) => fs.existsSync(actorFile(data, kind, id)),
  };
  const stop = async () => {
    for (const n of nodes) await n.stop();
    fs.rmSync(data, { recursive: true, force: true });
  };
  return { host, nodes, stop };
}

describe('three processes, one server: the conformance scenarios', () => {
  let stop: (() => Promise<void>) | null = null;
  afterEach(async () => {
    await stop?.();
    stop = null;
  });
  for (const s of scenarios) {
    it(
      s.name,
      async () => {
        const g = await startGroup();
        stop = g.stop;
        await s.run(g.host);
      },
      s.timeout,
    );
  }

  it('keeps each notebook in one notebook process, and the organisation in the router', async () => {
    const g = await startGroup();
    stop = g.stop;
    const ids = Array.from({ length: 40 }, () => crypto.randomUUID());
    const owners = ids.map((id) => ownerOf('notebook', id, PROCESSES));
    expect(new Set(owners)).toEqual(new Set([1, 2]));
    expect(ids.map((id) => ownerOf('notebook', id, PROCESSES))).toEqual(owners);
    expect(ownerOf('org', 'org', PROCESSES)).toBe(0);
    // A notebook made through the router is open in its owner only.
    const setup = await g.host.fetch('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ code: g.host.setupToken, kind: 'personal', name: 'Mine', timeZone: 'Australia/Sydney', updatesTime: '03:00', adminName: 'Eric', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
    });
    const a = await TestDevice.make(g.host.fetch, g.host.origin, { socketOf });
    await a.join(((await setup.json()) as { code: string }).code, 'Eric');
    await a.signIn();
    const nb = ids[0]!;
    expect((await a.req('POST', '/api/v1/notebooks', { id: nb, title: 'Mine', kind: 'personal' })).status).toBe(201);
    await a.push(nb, new TextEncoder().encode('{"op":"a"}\n'), { firstSeq: 1 });
    const owner = ownerOf('notebook', nb, PROCESSES);
    expect(g.nodes.map((n) => n.actors.openNotebooks)).toEqual([0, 1, 2].map((i) => (i === owner ? 1 : 0)));
  });

  it('answers busy, not an error, while a notebook process is away', async () => {
    const g = await startGroup();
    stop = g.stop;
    const nb = crypto.randomUUID();
    await g.nodes[ownerOf('notebook', nb, PROCESSES)]!.stop();
    const res = await g.host.fetch(`/api/v1/n/${nb}/wait?pos=0`);
    expect(res.status).toBe(503);
    expect(res.headers.get('Retry-After')).toBe('5');
  });
});

describe('settings', () => {
  it('needs the address, and says what is wrong rather than guessing', () => {
    expect(() => settingsFrom({})).toThrow(SettingError);
    expect(() => settingsFrom({ OPENOTE_ADDRESS: 'notes.example.org' })).toThrow(SettingError);
    expect(() => settingsFrom({ OPENOTE_ADDRESS: 'https://notes.example.org/openote' })).toThrow(SettingError);
    expect(() => settingsFrom({ OPENOTE_ADDRESS: 'https://a.org', OPENOTE_PROCESSES: 'lots' })).toThrow(SettingError);
    expect(() => settingsFrom({ OPENOTE_ADDRESS: 'https://a.org', OPENOTE_TIME_ZONE: 'Sydney' })).toThrow(SettingError);
    const s = settingsFrom({ OPENOTE_ADDRESS: 'https://notes.example.org', OPENOTE_PROCESSES: '5', OPENOTE_MAX_OPEN_NOTEBOOKS: '400', TZ: 'Australia/Sydney' });
    expect(s.processes).toBe(5);
    expect(s.base).toMatchObject({ address: 'https://notes.example.org', data: '/data', listen: { port: 8080 }, trustProxy: false, timeZone: 'Australia/Sydney', maxOpenNotebooks: 100 });
    expect(settingsFrom({ OPENOTE_ADDRESS: 'https://a.org', OPENOTE_TRUST_PROXY: 'true' }).base.trustProxy).toBe(true);
  });
});

describe('the program as the image runs it', () => {
  let file = '';
  beforeAll(async () => {
    file = await bundle();
  }, 60_000);

  let child: ChildProcess | null = null;
  let data = '';
  afterAll(() => {
    child?.kill('SIGKILL');
    if (data) fs.rmSync(data, { recursive: true, force: true });
  });

  it('starts the supervisor and three processes, says how to set up, brings back a process that stops, and stops cleanly', async () => {
    data = tempData();
    const port = await freePort();
    child = spawn(process.execPath, ['--disable-warning=ExperimentalWarning', file], {
      env: { PATH: process.env.PATH, OPENOTE_ADDRESS: 'http://127.0.0.1:' + port, OPENOTE_PORT: String(port), OPENOTE_DATA: data, OPENOTE_PROCESSES: '3', ...TEST_ENV },
      stdio: ['ignore', 'pipe', 'pipe'],
    });
    let out = '';
    child.stdout!.on('data', (b: Buffer) => (out += b.toString()));
    child.stderr!.on('data', (b: Buffer) => (out += b.toString()));
    const waitFor = async (re: RegExp) => {
      for (let i = 0; i < 200 && !re.test(out); i++) await new Promise((r) => setTimeout(r, 25)); // sleep-ok: the child's output
      expect(out).toMatch(re);
    };
    await waitFor(/to finish setting up\./);
    // The code was chosen by whoever started it, so it is not in the logs.
    expect(out).toContain('/setup and give the setup code you chose');
    expect(out).not.toContain(TEST_ENV.OPENOTE_SETUP_TOKEN);
    const host = fetcher(`http://127.0.0.1:${port}`);
    expect((await host('/.well-known/openote')).status).toBe(200);

    // A notebook process that stops is started again.
    const socket = `${data}/run/p1.sock`;
    for (let i = 0; i < 200 && !fs.existsSync(socket); i++) await new Promise((r) => setTimeout(r, 25)); // sleep-ok: the worker starting
    // The supervisor runs one build, the router, which runs the other two.
    const routers = await workerPids(child.pid!);
    expect(routers.length).toBe(1);
    const router = routers[0]!;
    const pids = await workerPids(router);
    expect(pids.length).toBe(2);
    process.kill(pids[0]!, 'SIGKILL');
    await waitFor(/"event":"host.restart"/);
    for (let i = 0; i < 200 && (await workerPids(router)).length < 2; i++) await new Promise((r) => setTimeout(r, 25)); // sleep-ok: the restart
    expect((await workerPids(router)).length).toBe(2);

    const exited = new Promise<number | null>((resolve) => child!.once('exit', (code) => resolve(code)));
    child.kill('SIGTERM');
    expect(await exited).toBe(0);
    expect(await workerPids(child.pid!)).toEqual([]);
    expect(await workerPids(router)).toEqual([]);
    child = null;
  }, 30_000);
});

describe('one server to a data folder', () => {
  const started: ChildProcess[] = [];
  let data = '';
  afterAll(() => {
    for (const c of started) c.kill('SIGKILL');
    if (data) fs.rmSync(data, { recursive: true, force: true });
  });

  it('a second one waits and harms nothing, a restore is refused, and the second takes over when the first is gone', async () => {
    const file = await bundle();
    data = tempData();
    const run = async (...args: string[]) => {
      const port = await freePort();
      const c = spawn(process.execPath, ['--disable-warning=ExperimentalWarning', file, ...args], {
        env: { PATH: process.env.PATH, OPENOTE_ADDRESS: 'http://127.0.0.1:' + port, OPENOTE_PORT: String(port), OPENOTE_DATA: data, OPENOTE_PROCESSES: '2', OPENOTE_SELF_UPDATE: 'off', ...TEST_ENV },
        stdio: ['ignore', 'pipe', 'pipe'],
      });
      started.push(c);
      const s = { c, out: '', host: fetcher(`http://127.0.0.1:${port}`) };
      c.stdout!.on('data', (b: Buffer) => (s.out += b.toString()));
      c.stderr!.on('data', (b: Buffer) => (s.out += b.toString()));
      return s;
    };
    const until = async (s: { out: string }, re: RegExp) => {
      for (let i = 0; i < 600 && !re.test(s.out); i++) await new Promise((r) => setTimeout(r, 25)); // sleep-ok: the child's output
      expect(s.out).toMatch(re);
    };
    const ask = async (s: { host: ReturnType<typeof fetcher> }) => (await s.host(`/api/v1/n/${crypto.randomUUID()}/wait?pos=0`)).status;
    const first = await run();
    await until(first, /to finish setting up\./);
    expect(await ask(first)).not.toBe(503);

    const second = await run();
    await until(second, /data-in-use/);
    const restoring = await run('restore', 'anything');
    await until(restoring, /still running\. Stop it first/);
    expect(await ask(first)).not.toBe(503); // its notebooks still answer

    first.c.kill('SIGKILL');
    await until(second, /to finish setting up\./);
    expect(await ask(second)).not.toBe(503);
  }, 40_000);
});

describe('backups in the program as the image runs it', () => {
  let child: ChildProcess | null = null;
  let data = '';
  afterAll(() => {
    child?.kill('SIGKILL');
    if (data) fs.rmSync(data, { recursive: true, force: true });
  });

  // A run on GitHub once had the first edit refused: the port was open before the notebook processes were up.
  it('lets nobody in until its notebook processes are up, however slow they are', async () => {
    const file = await bundle();
    data = tempData();
    const port = await freePort();
    const slow = `data:text/javascript,${encodeURIComponent('if (Number(process.env.OPENOTE_PROCESS) > 0) await new Promise((r) => setTimeout(r, 1500))')}`; // sleep-ok: a slow machine
    child = spawn(process.execPath, ['--disable-warning=ExperimentalWarning', '--import', slow, file], {
      env: { PATH: process.env.PATH, OPENOTE_ADDRESS: 'http://127.0.0.1:' + port, OPENOTE_PORT: String(port), OPENOTE_DATA: data, OPENOTE_PROCESSES: '3', ...TEST_ENV },
      stdio: ['ignore', 'pipe', 'pipe'],
    });
    const host = fetcher(`http://127.0.0.1:${port}`);
    // The first answer of any kind, then straight to the notebooks of both processes.
    let first: Response | null = null;
    for (let i = 0; i < 800 && !first; i++) {
      first = await host('/.well-known/openote').catch(() => null);
      if (!first) await new Promise((r) => setTimeout(r, 10)); // sleep-ok: the server starting
    }
    expect(first?.status).toBe(200);
    const ids = [1, 2].map((p) => {
      for (;;) {
        const id = crypto.randomUUID();
        if (ownerOf('notebook', id, 3) === p) return id;
      }
    });
    for (const id of ids) expect((await host(`/api/v1/n/${id}/wait?pos=0`)).status).not.toBe(503);
    const exited = new Promise<number | null>((resolve) => child!.once('exit', (code) => resolve(code)));
    child.kill('SIGTERM');
    expect(await exited).toBe(0);
    child = null;
    fs.rmSync(data, { recursive: true, force: true });
  }, 30_000);

  it('backs up and restores in a process of its own, while people go on writing, and starts again by itself', async () => {
    const file = await bundle();
    data = tempData();
    const port = await freePort();
    child = spawn(process.execPath, ['--disable-warning=ExperimentalWarning', file], {
      env: { PATH: process.env.PATH, OPENOTE_ADDRESS: 'http://127.0.0.1:' + port, OPENOTE_PORT: String(port), OPENOTE_DATA: data, OPENOTE_PROCESSES: '3', ...TEST_ENV },
      stdio: ['ignore', 'pipe', 'pipe'],
    });
    let out = '';
    child.stdout!.on('data', (b: Buffer) => (out += b.toString()));
    child.stderr!.on('data', (b: Buffer) => (out += b.toString()));
    const until = async (what: string, ok: () => boolean | Promise<boolean>) => {
      for (let i = 0; i < 400; i++) {
        if (await ok()) return;
        await new Promise((r) => setTimeout(r, 25)); // sleep-ok: another process at work
      }
      expect.fail(`${what} never happened\n${out}`);
    };
    await until('setting up', () => /to finish setting up\./.test(out));
    const origin = `http://127.0.0.1:${port}`;
    const host = fetcher(origin);
    const setup = await host('/setup', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
      body: JSON.stringify({ code: TEST_ENV.OPENOTE_SETUP_TOKEN, kind: 'personal', name: 'Home', timeZone: 'Australia/Sydney', updatesTime: '03:00', adminName: 'Sam', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
    });
    const a = await TestDevice.make(host, origin, { socketOf });
    await a.join(((await setup.json()) as { code: string }).code, 'Sam');
    await a.signIn();
    const ids = [crypto.randomUUID(), crypto.randomUUID(), crypto.randomUUID()];
    const line = (n: number) => new TextEncoder().encode(`{"n":${n}}\n`);
    for (const id of ids) {
      expect((await a.req('POST', '/api/v1/notebooks', { id, title: 'Recipes', kind: 'personal' })).status).toBe(201);
      expect((await a.push(id, line(1), { firstSeq: 1 })).status).toBe(200);
    }
    const { key } = (await (await a.req('POST', '/api/v1/org/backups/key', {})).json()) as { key: string };

    // Edits keep arriving while it is copied.
    let writing = true;
    let seq = 1;
    const writer = (async () => {
      while (writing) {
        seq++;
        for (const id of ids) expect((await a.push(id, line(seq), { firstSeq: seq })).status).toBe(200);
      }
    })();
    const kept = (await (await a.req('POST', '/api/v1/org/backups/now', {})).json()) as { last: { ok: boolean; name: string; check: { ok: boolean } }; running: string | null };
    writing = false;
    await writer;
    expect(kept.last).toMatchObject({ ok: true, check: { ok: true } });
    expect(kept.running).toBeNull();
    const most = seq + 1;
    expect((await a.push(ids[0]!, line(most), { firstSeq: most })).status).toBe(200);

    // A wrong key: nothing happens, and the server says so.
    const wrong = await a.req('POST', '/api/v1/org/backups/restore', { name: kept.last.name, key: 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA', confirm: 'Home' });
    expect(wrong.status).toBe(400);
    const asked = await a.req('POST', '/api/v1/org/backups/restore', { name: kept.last.name, key, confirm: 'Home' });
    expect([asked.status, await asked.json()]).toEqual([202, { ok: true, restarting: true }]);
    await until('the restore', () => /"event":"backup.restored"/.test(out));
    await until('the start', async () => (await a.signIn().catch(() => null))?.status === 200);
    for (const id of ids) {
      await until('the notebook', async () => (await a.since(id)).status === 200);
      const got = (await a.readAll(id)).batches.map((b) => new TextDecoder().decode(b.body));
      // Every edit up to some moment during the backup, none missing before it and none from after it.
      expect(got).toEqual(got.map((_, i) => `{"n":${i + 1}}\n`));
      expect(got.length).toBeLessThan(most);
      expect((await a.push(id, line(got.length + 1), { firstSeq: got.length + 1 })).status).toBe(200);
    }
    const now = (await (await a.req('GET', '/api/v1/org/backups')).json()) as { running: unknown; restoreFailed: boolean; key: { set: boolean } };
    expect(now).toMatchObject({ running: null, restoreFailed: false, key: { set: true } });
    const exited = new Promise<number | null>((resolve) => child!.once('exit', (code) => resolve(code)));
    child.kill('SIGTERM');
    expect(await exited).toBe(0);
    child = null;
  }, 60_000);
});

describe('the image with a newer build waiting (docs/server/20-updates.md)', () => {
  let child: ChildProcess | null = null;
  let data = '';
  afterAll(() => {
    child?.kill('SIGKILL');
    if (data) fs.rmSync(data, { recursive: true, force: true });
  });

  it('backs up the data, starts the newer build, and keeps it once it has answered', async () => {
    const file = await bundle();
    data = tempData();
    // The same program, calling itself 9.0.0, as an update would have left it.
    const text = fs.readFileSync(file, 'utf8').replace(/var SERVER_VERSION = "[0-9.]+";/, 'var SERVER_VERSION = "9.0.0";');
    expect(text).toContain('"9.0.0"');
    fs.mkdirSync(`${data}/server`, { recursive: true });
    fs.writeFileSync(`${data}/server/9.0.0.mjs`, text);
    const sha256 = createHash('sha256').update(text).digest('hex');
    fs.writeFileSync(`${data}/server/state.json`, JSON.stringify({ current: null, trial: { version: '9.0.0', file: '9.0.0.mjs', sha256 }, tries: 0 }));
    const port = await freePort();
    child = spawn(process.execPath, ['--disable-warning=ExperimentalWarning', file], {
      env: { PATH: process.env.PATH, OPENOTE_ADDRESS: 'http://127.0.0.1:' + port, OPENOTE_PORT: String(port), OPENOTE_DATA: data, OPENOTE_PROCESSES: '1', ...TEST_ENV },
      stdio: ['ignore', 'pipe', 'pipe'],
    });
    let out = '';
    child.stdout!.on('data', (b: Buffer) => (out += b.toString()));
    child.stderr!.on('data', (b: Buffer) => (out += b.toString()));
    for (let i = 0; i < 200 && !/to finish setting up\./.test(out); i++) await new Promise((r) => setTimeout(r, 25)); // sleep-ok: the child's output
    expect(out).toMatch(/"event":"host.build","version":"9.0.0","trial":true/);
    expect(out).toMatch(/"event":"update.backup"/);
    const res = await fetcher(`http://127.0.0.1:${port}`)('/.well-known/openote');
    expect(res.headers.get('Openote-Server')).toMatch(/^9\.0\.0;/);
    for (let i = 0; i < 200 && JSON.parse(fs.readFileSync(`${data}/server/state.json`, 'utf8')).trial; i++) await new Promise((r) => setTimeout(r, 25)); // sleep-ok: marked once it answered
    expect(JSON.parse(fs.readFileSync(`${data}/server/state.json`, 'utf8'))).toMatchObject({ current: { version: '9.0.0' }, trial: null });
    const exited = new Promise<number | null>((resolve) => child!.once('exit', (code) => resolve(code)));
    child.kill('SIGTERM');
    expect(await exited).toBe(0);
    child = null;
  }, 30_000);
});

/** The router's child processes, from /proc. */
async function workerPids(parent: number): Promise<number[]> {
  const out: number[] = [];
  for (const d of fs.readdirSync('/proc')) {
    if (!/^\d+$/.test(d)) continue;
    try {
      const stat = fs.readFileSync(`/proc/${d}/stat`, 'utf8');
      const ppid = Number(stat.slice(stat.lastIndexOf(')') + 2).split(' ')[1]);
      if (ppid === parent) out.push(Number(d));
    } catch {
      /* gone */
    }
  }
  return out;
}
