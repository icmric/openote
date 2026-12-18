// A Docker server's own update (docs/server/20-updates.md): which build the supervisor starts, the
// backup before a new build first opens the data, and what installing writes. The whole program,
// started as the image starts it with a newer build waiting, is in cluster.test.ts.
import { createHash } from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { afterEach, describe, expect, it } from 'vitest';
import { SERVER_VERSION, type ReleaseManifest } from '@openote/core';
import { backUp, choose } from '../src/supervisor.js';
import { markHealthy, NodeUpdater, readState, writeState, type Build } from '../src/update.js';
import { tempData } from './support.js';

const dirs: string[] = [];
afterEach(() => {
  for (const d of dirs.splice(0)) fs.rmSync(d, { recursive: true, force: true });
});
const data = () => {
  const d = tempData();
  dirs.push(d);
  return d;
};

function keep(d: string, version: string, text = `// build ${version}`): Build {
  fs.mkdirSync(path.join(d, 'server'), { recursive: true });
  fs.writeFileSync(path.join(d, 'server', `${version}.mjs`), text);
  return { version, file: `${version}.mjs`, sha256: createHash('sha256').update(text).digest('hex') };
}

const manifest = (server: string): ReleaseManifest => ({
  server,
  minServer: '0.0.1',
  cloudflare: { file: 'update-server-cloudflare.js', compatibilityDate: '2026-11-15', migrations: [], bindings: [] },
  docker: { file: 'update-server-docker.mjs' },
});

describe('which build the supervisor starts', () => {
  it("the image's own, until a newer build is kept", () => {
    const d = data();
    expect(choose(d, '/app/openote-server.mjs')).toEqual({ file: '/app/openote-server.mjs', version: SERVER_VERSION, trial: false });
    const b = keep(d, '9.0.0');
    writeState(d, { current: b, trial: null, tries: 0 });
    expect(choose(d, '/app/openote-server.mjs')).toMatchObject({ version: '9.0.0', trial: false });
  });

  it('never a kept build older than the image (the image was updated by hand since)', () => {
    const d = data();
    writeState(d, { current: keep(d, '0.0.9'), trial: null, tries: 0 });
    expect(choose(d, '/app/x.mjs').version).toBe(SERVER_VERSION);
  });

  it('a new build twice, then the build before it, and never one whose file changed', () => {
    const d = data();
    const before = keep(d, '8.0.0');
    writeState(d, { current: before, trial: keep(d, '9.0.0'), tries: 0 });
    expect(choose(d, '/app/x.mjs')).toMatchObject({ version: '9.0.0', trial: true });
    expect(choose(d, '/app/x.mjs')).toMatchObject({ version: '9.0.0', trial: true });
    expect(choose(d, '/app/x.mjs')).toMatchObject({ version: '8.0.0', trial: false });
    expect(readState(d).trial).toBeNull();

    writeState(d, { current: before, trial: keep(d, '9.0.1'), tries: 0 });
    fs.appendFileSync(path.join(d, 'server', '9.0.1.mjs'), '\n// changed');
    expect(choose(d, '/app/x.mjs')).toMatchObject({ version: '8.0.0', trial: false });
  });

  it('a new build that answered is the build from then on', () => {
    const d = data();
    writeState(d, { current: null, trial: keep(d, '9.0.0'), tries: 1 });
    markHealthy(d, '9.0.0');
    expect(readState(d)).toMatchObject({ current: { version: '9.0.0' }, trial: null, tries: 0 });
  });
});

describe('the backup before a new build first opens the data', () => {
  it('copies the databases and keeps the three newest backups', () => {
    const d = data();
    fs.mkdirSync(path.join(d, 'org'), { recursive: true });
    fs.writeFileSync(path.join(d, 'org', 'org.sqlite'), 'org data');
    fs.mkdirSync(path.join(d, 'notebooks', 'ab'), { recursive: true });
    fs.writeFileSync(path.join(d, 'notebooks', 'ab', 'n.sqlite'), 'notebook data');
    const made: string[] = [];
    for (const v of ['9.0.0', '9.0.1', '9.0.2', '9.0.3']) {
      made.push(backUp(d, { version: v, file: `${v}.mjs`, sha256: '0'.repeat(64) }, 1_000 + made.length));
    }
    const last = made.at(-1)!;
    expect(fs.readFileSync(path.join(last, 'org', 'org.sqlite'), 'utf8')).toBe('org data');
    expect(fs.readFileSync(path.join(last, 'notebooks', 'ab', 'n.sqlite'), 'utf8')).toBe('notebook data');
    expect(fs.readdirSync(path.join(d, 'backups')).length).toBe(3);
    expect(fs.existsSync(made[0]!)).toBe(false);
    // The data itself is untouched.
    expect(fs.readFileSync(path.join(d, 'org', 'org.sqlite'), 'utf8')).toBe('org data');
  });
});

describe('installing on Docker', () => {
  it('needs the supervisor', async () => {
    expect(await new NodeUpdater({ data: data(), supervised: false, restart() {} }).blocked()).toBe('not_supervised');
    expect(await new NodeUpdater({ data: data(), supervised: true, restart() {} }).blocked()).toBeNull();
  });

  it('keeps the checked file as the new build to try, then asks to start again', async () => {
    const d = data();
    let restarted = 0;
    const u = new NodeUpdater({ data: d, supervised: true, restart: () => restarted++ });
    await u.install(new TextEncoder().encode('// build 9.0.0'), manifest('9.0.0'));
    expect(readState(d).trial).toMatchObject({ version: '9.0.0', file: '9.0.0.mjs' });
    expect(fs.readFileSync(path.join(d, 'server', '9.0.0.mjs'), 'utf8')).toBe('// build 9.0.0');
    await new Promise((r) => setTimeout(r, 300)); // sleep-ok: the restart waits for the answer
    expect(restarted).toBe(1);

    // A new build that cannot open the data goes back.
    await u.rollback();
    expect(readState(d).trial).toBeNull();
  });
});
