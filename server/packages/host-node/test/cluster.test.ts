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
    expect(s.base).toMatchObject({ address: 'https://notes.example.org', data: '/data', listen: { port: 8080 }, trustProxy: true, timeZone: 'Australia/Sydney', maxOpenNotebooks: 100 });
    expect(settingsFrom({ OPENOTE_ADDRESS: 'https://a.org', OPENOTE_TRUST_PROXY: 'false' }).base.trustProxy).toBe(false);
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
    expect(out).toContain(`/setup?code=${TEST_ENV.OPENOTE_SETUP_TOKEN}`);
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
