// How a Docker server installs its own update (docs/server/20-updates.md). The image's own file is
// never changed (it is read-only); a newer build is kept in the data folder, beside the data, and a
// small supervisor (supervisor.ts) starts whichever build is chosen:
//
//   /data/server/state.json      { current, trial, tries }
//   /data/server/<version>.mjs   each build downloaded, checked by its hash every time it starts
//   /data/backups/before-<v>/    the databases, copied while nothing runs, before a build first starts
//
// Installing writes the file and names it the trial, then asks the supervisor to start again. The
// trial becomes current only once it has opened the organisation's database and answered; a trial
// that fails to start twice, or that cannot open the database, is dropped and the build before runs.
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import type { ReleaseManifest, Updater } from '@openote/core';

/** The exit code that asks the supervisor to start the chosen build again. */
export const RESTART = 75;

export interface Build {
  version: string;
  file: string;
  sha256: string;
}

export interface UpdateState {
  current: Build | null;
  trial: Build | null;
  tries: number;
}

const VERSION = /^[0-9]+\.[0-9]+\.[0-9]+$/;

export const serverDir = (data: string) => path.join(data, 'server');
export const backupsDir = (data: string) => path.join(data, 'backups');
const stateFile = (data: string) => path.join(serverDir(data), 'state.json');

/** How far an update has got; kept in a file, as the server restarts in the middle. */
export function readState(data: string): UpdateState {
  try {
    const s = JSON.parse(fs.readFileSync(stateFile(data), 'utf8')) as UpdateState;
    const ok = (b: Build | null) => b === null || (typeof b === 'object' && VERSION.test(b.version) && b.file === `${b.version}.mjs` && /^[0-9a-f]{64}$/.test(b.sha256));
    if (ok(s.current) && ok(s.trial) && Number.isInteger(s.tries)) return s;
  } catch {
    /* none yet, or unreadable: the image's own build */
  }
  return { current: null, trial: null, tries: 0 };
}

/** Stores it. */
export function writeState(data: string, s: UpdateState): void {
  fs.mkdirSync(serverDir(data), { recursive: true, mode: 0o700 });
  const tmp = stateFile(data) + '.tmp';
  fs.writeFileSync(tmp, JSON.stringify(s, null, 2), { mode: 0o600 });
  fs.renameSync(tmp, stateFile(data));
}

const sha256 = (b: Uint8Array) => createHash('sha256').update(b).digest('hex');

/** The path of a kept build, or null when its file is gone or no longer matches its hash. */
export function checkedBuild(data: string, b: Build): string | null {
  const file = path.join(serverDir(data), b.file);
  try {
    return sha256(fs.readFileSync(file)) === b.sha256 ? file : null;
  } catch {
    return null;
  }
}

export interface NodeUpdaterOptions {
  data: string;
  /** Set by the supervisor: without it there is nobody to start the new build. */
  supervised: boolean;
  /** Stops this server so the supervisor starts the chosen build. */
  restart: () => void;
  fetch?: (url: string) => Promise<Response>;
}

/** Updates a server on a person's own machine: fetch, check, back up, restart. */
export class NodeUpdater implements Updater {
  readonly build = 'docker' as const;
  constructor(private readonly o: NodeUpdaterOptions) {}

  fetch(url: string): Promise<Response> {
    return (this.o.fetch ?? ((u) => fetch(u, { redirect: 'follow' })))(url);
  }

  async blocked(): Promise<string | null> {
    if (!this.o.supervised) return 'not_supervised';
    try {
      fs.mkdirSync(serverDir(this.o.data), { recursive: true, mode: 0o700 });
      fs.accessSync(serverDir(this.o.data), fs.constants.W_OK);
    } catch {
      return 'read_only';
    }
    return null;
  }

  async current(): Promise<string | null> {
    return readState(this.o.data).current?.version ?? 'image';
  }

  /** The supervisor copies the databases while nothing runs, before the new build first starts. */
  async backup(): Promise<string | null> {
    return 'before-start';
  }

  async install(file: Uint8Array, m: ReleaseManifest): Promise<void> {
    if (!VERSION.test(m.server)) throw new Error('bad version');
    const name = `${m.server}.mjs`;
    const dir = serverDir(this.o.data);
    fs.mkdirSync(dir, { recursive: true, mode: 0o700 });
    const tmp = path.join(dir, name + '.tmp');
    fs.writeFileSync(tmp, file, { mode: 0o600 });
    fs.renameSync(tmp, path.join(dir, name));
    const s = readState(this.o.data);
    writeState(this.o.data, { current: s.current, trial: { version: m.server, file: name, sha256: sha256(file) }, tries: 0 });
    // After the answer to the alarm is saved: the supervisor starts the new build.
    setTimeout(() => this.o.restart(), 200).unref();
  }

  /** The new build could not open the database: drop it, and the build before runs again. */
  async rollback(): Promise<void> {
    const s = readState(this.o.data);
    writeState(this.o.data, { current: s.current, trial: null, tries: 0 });
    setTimeout(() => this.o.restart(), 200).unref();
  }
}

/** Called once a trial build has opened the organisation's database and answered: it is the build now. */
export function markHealthy(data: string, version: string): void {
  const s = readState(data);
  if (s.trial && s.trial.version === version) writeState(data, { current: s.trial, trial: null, tries: 0 });
}
