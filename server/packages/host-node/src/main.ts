// The Openote Server on Node: what the Docker image runs (docs/server/18). Settings come from the
// environment; anything not given has a safe default, and anything given wrong stops it with a clear
// line rather than a guess.
//
//   OPENOTE_ADDRESS             the address people use, e.g. https://notes.example.org (required)
//   OPENOTE_PORT                where to listen, default 8080
//   OPENOTE_DATA                the data folder, default /data
//   OPENOTE_PROCESSES           how many processes, default one per core
//   OPENOTE_MAX_OPEN_NOTEBOOKS  notebooks held open at once, default from memory
//   OPENOTE_DURABILITY          "full" (default) waits for the disk on every commit; "normal" is faster on a slow disk
//   OPENOTE_TRUST_PROXY         read the client address from X-Forwarded-For, default false
//   OPENOTE_TIME_ZONE (or TZ)   the server's time zone, offered at setup
//   OPENOTE_GOOGLE_DRIVE_APP    your own Google registration for copies to Google Drive, "id secret"; usually not needed
//   OPENOTE_ONEDRIVE_APP        your own Microsoft registration for copies to OneDrive, the id; usually not needed
//   OPENOTE_WEB                 the folder of the web viewer's files; leave unset to carry no viewer
//   OPENOTE_CLASS_FEATURES      "1" turns on hand-outs, marking, feedback and class teams; off by default (parked for launch)
//   OPENOTE_SELF_UPDATE         "off" runs without the supervisor, so the server never updates itself
//
// The first process is the supervisor (supervisor.ts): it starts the newest checked build, which
// is the router (process 0), which starts the others.
import { fork, type ChildProcess } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import { SERVER_VERSION } from '@openote/core';
import { roleOf } from './cluster.js';
import { holdData, waitForData } from './lock.js';
import { defaultMaxOpen, loadSecrets, setupLine, startNode, stdoutLog, type NodeOptions, type RunningNode } from './server.js';
import { applyPendingRestore, backUpNow, backupSettings, backupsFor, inline, listBackups, restore, scheduleBackups, type BackupResult, type Opened, type Work } from './backup.js';
import { supervise } from './supervisor.js';
import { markHealthy, NodeUpdater, RESTART } from './update.js';

/** A setting that cannot be used, in words for the person who set it. */
export class SettingError extends Error {}

function whole(name: string, v: string | undefined, fallback: number, min: number, max: number): number {
  if (v === undefined || v === '') return fallback;
  if (!/^\d+$/.test(v) || Number(v) < min || Number(v) > max) throw new SettingError(`${name} must be a whole number from ${min} to ${max}, not "${v}".`);
  return Number(v);
}

/** Memory this container may use: its limit when it has one, else the machine's. */
function memoryLimit(): number {
  try {
    const v = fs.readFileSync('/sys/fs/cgroup/memory.max', 'utf8').trim();
    if (/^\d+$/.test(v)) return Math.min(Number(v), os.totalmem());
  } catch {
    /* not in a cgroup v2 container */
  }
  return os.totalmem();
}

export interface Settings {
  base: Omit<NodeOptions, 'role'>;
  processes: number;
}

/** The settings, from environment variables. */
export function settingsFrom(env: Record<string, string | undefined>): Settings {
  const raw = env.OPENOTE_ADDRESS;
  if (!raw) throw new SettingError('Set OPENOTE_ADDRESS to the address people will use, e.g. https://notes.example.org.');
  let address: URL;
  try {
    address = new URL(raw);
  } catch {
    throw new SettingError(`OPENOTE_ADDRESS "${raw}" is not an address.`);
  }
  if (address.protocol !== 'https:' && address.protocol !== 'http:') throw new SettingError('OPENOTE_ADDRESS must start with https://.');
  if (address.pathname !== '/' || address.search || address.hash) throw new SettingError('OPENOTE_ADDRESS must be only the address, with nothing after the name.');
  if (env.OPENOTE_DURABILITY && !['full', 'normal'].includes(env.OPENOTE_DURABILITY.toLowerCase())) throw new SettingError('OPENOTE_DURABILITY must be full or normal.');
  const trust = (env.OPENOTE_TRUST_PROXY ?? 'false').toLowerCase();
  if (!['true', 'false', '1', '0', 'yes', 'no'].includes(trust)) throw new SettingError('OPENOTE_TRUST_PROXY must be true or false.');
  const timeZone = env.OPENOTE_TIME_ZONE || env.TZ || undefined;
  if (timeZone) {
    try {
      new Intl.DateTimeFormat('en', { timeZone });
    } catch {
      throw new SettingError(`OPENOTE_TIME_ZONE "${timeZone}" is not a time zone, e.g. Australia/Sydney.`);
    }
  }
  const processes = whole('OPENOTE_PROCESSES', env.OPENOTE_PROCESSES, os.availableParallelism(), 1, 256);
  const open = whole('OPENOTE_MAX_OPEN_NOTEBOOKS', env.OPENOTE_MAX_OPEN_NOTEBOOKS, defaultMaxOpen(memoryLimit()), 1, 1_000_000);
  return {
    processes,
    base: {
      data: env.OPENOTE_DATA || '/data',
      address: address.origin,
      listen: { port: whole('OPENOTE_PORT', env.OPENOTE_PORT, 8080, 1, 65535) },
      trustProxy: ['true', '1', 'yes'].includes(trust),
      ...(timeZone ? { timeZone } : {}),
      ...(env.OPENOTE_WEB ? { web: env.OPENOTE_WEB } : {}),
      ...(['1', 'true', 'on'].includes((env.OPENOTE_CLASS_FEATURES ?? '').toLowerCase()) ? { classes: true } : {}),
      // Shared between the notebook processes; the router holds only the organisation.
      maxOpenNotebooks: Math.max(1, Math.floor(open / Math.max(1, processes - 1))),
      env,
    },
  };
}

/** What a notebook process tells the router once it answers. */
const UP = 'up';
/** The longest people are kept out for one; then the server opens, and its notebooks answer busy until it is up. */
const UP_MS = 15_000;

async function runWorker(s: Settings, i: number): Promise<void> {
  const node = await startNode({ ...s.base, role: roleOf(s.base.data, i, s.processes) });
  const stop = () => void node.stop().finally(() => process.exit(0));
  process.on('SIGTERM', stop);
  process.on('SIGINT', stop);
  // The router went away: so does this process.
  process.on('disconnect', stop);
  process.send?.(UP);
}

async function runRouter(s: Settings): Promise<void> {
  await waitForData(s.base.data, stdoutLog);
  // A restore asked for in the Organisation window is swapped in first, before anything opens the data.
  applyPendingRestore(s.base.data, stdoutLog);
  loadSecrets(s.base.data, s.base.env); // made once, before the other processes read it
  let stopping = false;
  const workers = new Map<number, ChildProcess>();
  // Opening the port before the notebook processes are up would refuse the first edits after every start.
  const starting = new Set(Array.from({ length: s.processes - 1 }, (_, i) => i + 1));
  let allUp = () => {};
  const up = new Promise<void>((resolve) => (allUp = resolve));
  if (!starting.size) allUp();
  const spawn = (i: number) => {
    const child = fork(process.argv[1]!, process.argv.slice(2), {
      env: { ...process.env, OPENOTE_PROCESS: String(i) },
      execArgv: process.execArgv,
      stdio: 'inherit',
    });
    workers.set(i, child);
    child.on('message', (m) => {
      if (m === UP && starting.delete(i) && !starting.size) allUp();
    });
    child.on('exit', (code, signal) => {
      if (stopping) return;
      stdoutLog.event('host.restart', { process: i, code, signal });
      setTimeout(() => {
        if (!stopping) spawn(i);
      }, 1000).unref();
    });
  };
  for (let i = 1; i < s.processes; i++) spawn(i);
  const supervised = s.base.env?.OPENOTE_SUPERVISED === '1';
  // Stops every process and asks the supervisor to start the build it now chooses.
  let stopWith = (_code: number) => {};
  const updater = new NodeUpdater({ data: s.base.data, supervised, restart: () => stopWith(RESTART) });
  let node: RunningNode;
  const late = new Promise<void>((resolve) => {
    const timer = setTimeout(() => {
      stdoutLog.event('host.start-late', { processes: [...starting] });
      resolve();
    }, UP_MS);
    void up.then(() => clearTimeout(timer));
  });
  try {
    node = await startNode({ ...s.base, ready: Promise.race([up, late]), role: roleOf(s.base.data, 0, s.processes), updater, ...(s.base.env?.OPENOTE_BACKUP_TIME === 'off' ? {} : { backups: backupsFor(s.base.data, s.base.env ?? {}, () => {
      // The swap happens as the server starts again; only a supervised server does that by itself.
      if (!supervised) return false;
      setTimeout(() => stopWith(RESTART), 1000).unref();
      return true;
    }, workFor(s)) }) });
  } catch (e) {
    stopping = true;
    for (const w of workers.values()) w.kill('SIGTERM');
    throw e;
  }
  stdoutLog.event('host.start', { address: s.base.address, port: node.port, processes: s.processes });
  const line = await setupLine(node, s.base.address, !!s.base.env?.OPENOTE_SETUP_TOKEN).catch(() => null);
  if (line) process.stdout.write(line + '\n');
  // A new build is the build once it has opened the organisation's database and answered, and so have its
  // notebook processes. (They may be late: not waited for here.)
  if (supervised) {
    const res = await node.front(new Request(new URL('/.well-known/openote', s.base.address))).catch(() => null);
    if (res?.status === 200) void up.then(() => stopping || markHealthy(s.base.data, SERVER_VERSION));
  }
  stopWith = (code: number) => {
    if (stopping) return;
    stopping = true;
    const gone = [...workers.values()].map(
      (w) =>
        new Promise<void>((resolve) => {
          if (w.exitCode !== null || w.signalCode !== null) return resolve();
          w.once('exit', () => resolve());
          w.kill('SIGTERM');
        }),
    );
    void Promise.all([node.stop(), ...gone]).finally(() => process.exit(code));
  };
  // Nightly backups (05 §5); `OPENOTE_BACKUP_TIME=off` turns them off.
  if (s.base.env?.OPENOTE_BACKUP_TIME !== 'off') {
    scheduleBackups(s.base.data, s.base.env ?? {}, stdoutLog, workFor(s));
  }
  const stop = () => stopWith(0);
  process.on('SIGTERM', stop);
  process.on('SIGINT', stop);
}

/** Nothing about a backup may take longer; then the process doing it is ended. */
const JOB_MS = 6 * 3_600_000;

/** One long backup job in a process of its own, so the server goes on answering meanwhile. */
function jobProcess<T>(s: Settings, ask: Job): Promise<T> {
  return new Promise<T>((resolve, reject) => {
    const child = fork(process.argv[1]!, ['backup-job'], { env: { ...process.env, OPENOTE_PROCESS: '' }, execArgv: process.execArgv, stdio: ['ignore', 'inherit', 'inherit', 'ipc'] });
    const timer = setTimeout(() => child.kill('SIGKILL'), JOB_MS);
    timer.unref();
    let answer: { value: T } | null = null;
    child.on('message', (m) => (answer = { value: m as T }));
    child.on('error', (e) => (clearTimeout(timer), reject(e)));
    child.on('exit', (code, signal) => {
      clearTimeout(timer);
      if (answer) resolve(answer.value);
      else reject(new Error(`the backup process ended (${signal ?? code})`));
    });
    // The backup key goes this way, not on the command line, where other programs could read it.
    child.send({ ...ask, data: s.base.data });
  });
}
type Job = { job: 'backup' } | { job: 'open'; name: string; key?: string };

const workFor = (s: Settings): Work => ({
  backup: () => jobProcess<BackupResult>(s, { job: 'backup' }).catch((e: unknown) => ({ ok: false, at: Date.now(), error: String(e) })),
  open: (name, key) => jobProcess<Opened>(s, { job: 'open', name, ...(key ? { key } : {}) }).catch((e: unknown): Opened => ({ ok: false, problem: 'backup', message: String(e) })),
});

/** The other end of `jobProcess`. */
function runJob(env: Record<string, string | undefined>): void {
  process.once('message', (m) => {
    const ask = m as Job & { data: string };
    const work = inline(ask.data, env);
    void (ask.job === 'open' ? work.open(ask.name, ask.key) : work.backup()).then((r) => process.send!(r, undefined, undefined, () => process.exit(0)));
  });
  // The server went away before it asked. A job under way runs to its end.
  process.on('disconnect', () => undefined);
}

/** `restore [name]` and `backup`: run with the server stopped (restore) or beside it (backup). */
function backupCommand(args: string[], env: Record<string, string | undefined>): boolean {
  const data = env.OPENOTE_DATA || '/data';
  const say = (t: string) => process.stdout.write(t + '\n');
  if (args[0] === 'backup') {
    const r = backUpNow(data, Date.now(), backupSettings(data, env).keep);
    say(r.ok ? `Backed up to ${r.name}.` : `The backup failed: ${r.error}`);
    process.exit(r.ok ? 0 : 1);
  }
  if (args[0] === 'restore') {
    const name = args[1];
    if (!name) {
      const all = listBackups(data);
      say(all.length ? 'Backups, newest first:\n  ' + all.join('\n  ') + '\nStop the server, then run: restore <name> [backup key] [--allow-unlocked, for a backup made before backups were locked]. For a backup copied from another machine, give the path of its folder.' : 'There are no backups yet.');
      process.exit(0);
    }
    if (!holdData(data)) {
      process.stderr.write('The server is still running. Stop it first, then restore.\n');
      process.exit(1);
    }
    try {
      // --allow-unlocked: a backup made before this server locked its backups, asked for by name.
      const allow = args.includes('--allow-unlocked');
      const r = restore(data, name, args.slice(2).find((a) => a !== '--allow-unlocked') ?? env.OPENOTE_BACKUP_KEY, Date.now(), allow);
      say(`Restored ${name}. What was here before is in ${r.replaced}. Start the server again. People and devices you removed after this backup may have access again: check People.`);
      process.exit(0);
    } catch (e) {
      process.stderr.write((e instanceof Error ? e.message : String(e)) + '\n');
      process.exit(1);
    }
  }
  return false;
}

/** What the container runs. */
export async function main(env = process.env): Promise<void> {
  if (process.argv[2] === 'backup-job' && process.send) return runJob(env);
  if (!env.OPENOTE_PROCESS && ['backup', 'restore'].includes(process.argv[2] ?? '')) backupCommand(process.argv.slice(2), env);
  let s: Settings;
  try {
    s = settingsFrom(env);
  } catch (e) {
    if (!(e instanceof SettingError)) throw e;
    process.stderr.write(e.message + '\n');
    process.exit(2);
  }
  const i = env.OPENOTE_PROCESS ? Number(env.OPENOTE_PROCESS) : 0;
  if (i > 0) await runWorker(s, i);
  else if (env.OPENOTE_SUPERVISED !== '1' && env.OPENOTE_SELF_UPDATE !== 'off') await supervise(s.base.data, process.argv[1]!);
  else await runRouter(s);
}
