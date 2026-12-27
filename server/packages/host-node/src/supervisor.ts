// The supervisor (docs/server/20-updates.md): the first process in the container. It starts the
// newest build there is, the image's own or one the server downloaded and checked, and starts it
// again when it asks to (after an update) or stops. It holds no data and answers no requests, so
// a fault in a downloaded build can never stop the build before it from running.
//
// What it reads (/data/server/state.json and the exit code 75) is kept the same in every version,
// because an older supervisor starts newer builds.
import { fork, type ChildProcess } from 'node:child_process';
import fs from 'node:fs';
import path from 'node:path';
import { compareVersions, SERVER_VERSION } from '@openote/core';
import { alarmsFile, secretsFile } from './paths.js';
import { stdoutLog } from './server.js';
import { backupsDir, checkedBuild, readState, RESTART, writeState, type Build } from './update.js';

/** Tries a new build gets before the one before it runs again. */
const TRIES = 2;
/** Backups kept; the oldest go first. */
const KEEP_BACKUPS = 3;

export interface Choice {
  file: string;
  version: string;
  trial: boolean;
}

/** Which build to start: a trial still being tried, else the newer of the kept build and the image's. */
export function choose(data: string, image: string): Choice {
  const s = readState(data);
  if (s.trial) {
    const file = checkedBuild(data, s.trial);
    if (file && s.tries < TRIES && compareVersions(s.trial.version, SERVER_VERSION) > 0) {
      writeState(data, { ...s, tries: s.tries + 1 });
      return { file, version: s.trial.version, trial: true };
    }
    stdoutLog.event('update.dropped', { version: s.trial.version, tries: s.tries, file: file ? 'ok' : 'missing or changed' });
    writeState(data, { current: s.current, trial: null, tries: 0 });
  }
  const kept = s.current ? checkedBuild(data, s.current) : null;
  if (s.current && kept && compareVersions(s.current.version, SERVER_VERSION) > 0) return { file: kept, version: s.current.version, trial: false };
  return { file: image, version: SERVER_VERSION, trial: false };
}

/** Copies the databases, while nothing runs, before a new build first opens them. */
export function backUp(data: string, build: Build, now = Date.now()): string {
  const to = path.join(backupsDir(data), `before-${build.version}-${now}`);
  fs.mkdirSync(to, { recursive: true, mode: 0o700 });
  for (const dir of ['org', 'notebooks']) {
    const from = path.join(data, dir);
    if (fs.existsSync(from)) fs.cpSync(from, path.join(to, dir), { recursive: true });
  }
  for (const f of [alarmsFile(data), secretsFile(data)]) if (fs.existsSync(f)) fs.copyFileSync(f, path.join(to, path.basename(f)));
  // Named before-<version>-<time>: newest first by the time at the end.
  const all = fs
    .readdirSync(backupsDir(data))
    .map((n) => ({ n, at: Number(/^before-[0-9.]+-([0-9]+)$/.exec(n)?.[1] ?? NaN) }))
    .filter((b) => Number.isFinite(b.at))
    .sort((a, b) => b.at - a.at);
  for (const old of all.slice(KEEP_BACKUPS)) fs.rmSync(path.join(backupsDir(data), old.n), { recursive: true, force: true });
  return to;
}

/** Runs the server and starts it again when it stops, on the older version if a new one will not start. */
export async function supervise(data: string, image: string): Promise<void> {
  let child: ChildProcess | null = null;
  let stopping = false;
  const stop = () => {
    if (stopping) return;
    stopping = true;
    if (!child || child.exitCode !== null || child.signalCode !== null) process.exit(0);
    child.once('exit', () => process.exit(0));
    child.kill('SIGTERM');
  };
  process.on('SIGTERM', stop);
  process.on('SIGINT', stop);

  const start = () => {
    if (stopping) return;
    let c: Choice;
    try {
      c = choose(data, image);
      const s = readState(data);
      if (c.trial && s.tries === 1 && s.trial) {
        try {
          stdoutLog.event('update.backup', { to: backUp(data, s.trial) });
        } catch (e) {
          // No copy, no update: the new build must never open the databases without one to go back to.
          stdoutLog.event('update.backup-failed', { error: String(e) });
          writeState(data, { current: s.current, trial: null, tries: 0 });
          throw e;
        }
      }
    } catch (e) {
      // Nothing about a kept build may stop the image's own from running.
      stdoutLog.event('update.supervisor-error', { error: String(e) });
      c = { file: image, version: SERVER_VERSION, trial: false };
    }
    stdoutLog.event('host.build', { version: c.version, trial: c.trial });
    child = fork(c.file, process.argv.slice(2), {
      env: { ...process.env, OPENOTE_SUPERVISED: '1' },
      execArgv: process.execArgv,
      stdio: 'inherit',
    });
    const started = Date.now();
    child.on('exit', (code, signal) => {
      if (stopping) return process.exit(0);
      if (code === RESTART) return start();
      // A setting given wrong: starting again would only say the same thing.
      if (code === 2) process.exit(2);
      stdoutLog.event('host.restart', { version: c.version, code, signal });
      setTimeout(start, Date.now() - started < 10_000 ? 2000 : 500);
    });
  };
  start();
}
