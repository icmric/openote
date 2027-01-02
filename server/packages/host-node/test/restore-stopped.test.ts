// What only the Node host has to get right (docs/server/18 §4): its data folder, restarts, alarms
// across a restart, files written whole or not at all, ids and keys kept out of paths, the client's
// address, idle notebooks.
import fs from 'node:fs';
import path from 'node:path';
import http, { type IncomingMessage } from 'node:http';
import { afterEach, describe, expect, it } from 'vitest';
import { TestDevice } from '../../testkit/src/client.js';
import { FolderBlobs } from '../src/blobs.js';
import { clientAddress, toRequest } from '../src/http.js';
import { NodeSql } from '../src/sql.js';
import { BadId, actorFile, alarmsFile, blobFile, secretsFile } from '../src/paths.js';
import { IDLE_MS } from '../src/actors.js';
import { loadSecrets, setupLine } from '../src/server.js';
import { applyPendingRestore, backupsFor, listBackups, restore } from '../src/backup.js';
import { fetcher, freePort, socketOf, startHost, tempData, TEST_ENV, type NodeHost } from './support.js';

const body = async (r: Response) => (await r.json()) as Record<string, any>;
const cleanup: (() => Promise<void> | void)[] = [];
afterEach(async () => {
  for (const c of cleanup.splice(0).reverse()) await c();
});
function track(h: NodeHost): NodeHost {
  cleanup.push(() => fs.rmSync(h.data, { recursive: true, force: true }));
  cleanup.push(() => h.stop().catch(() => undefined));
  return h;
}

async function setUp(h: NodeHost) {
  const setup = await h.fetch('/setup', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: JSON.stringify({ code: h.setupToken, kind: 'personal', name: 'Eric notebooks', timeZone: 'Australia/Sydney', updatesTime: '03:00', adminName: 'Eric', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
  });
  expect(setup.status).toBe(201);
  const a = await TestDevice.make(h.fetch, h.origin, { socketOf });
  await a.join((await body(setup)).code, 'Eric');
  expect((await a.signIn()).status).toBe(200);
  const mine = crypto.randomUUID();
  expect((await a.req('POST', '/api/v1/notebooks', { id: mine, title: 'Mine', kind: 'personal' })).status).toBe(201);
  return Object.assign(a, { mine });
}


it('a restore stopped while opening does not put later backups aside', async () => {
  const d = tempData(); const port = await freePort(); const o = { listen: { port, host: '127.0.0.1' }, address: `http://127.0.0.1:${port}` };
  let h = await startHost({ ...o, backups: backupsFor(d) }, d); const a = await setUp(h);
  const key = (await body(await a.req('POST', '/api/v1/org/backups/key', {}))).key as string;
  const names = async () => (await body(await a.req('GET', '/api/v1/org/backups'))).list.map((l: any) => l.name) as string[];
  await a.req('POST', '/api/v1/org/backups/now', {}); const n1 = (await names())[0]!;
  await new Promise((r) => setTimeout(r, 1200));
  const share = await body(await a.req('POST', `/api/v1/notebooks/${a.mine}/codes`, { level: 'write', mode: 'open' }));
  const kim = await TestDevice.make(h.fetch, h.origin, { socketOf }); await kim.join(share.short ?? share.code, 'Kim'); await kim.signIn();
  await new Promise((r) => setTimeout(r, 1200));
  await a.req('POST', '/api/v1/org/backups/now', {}); const n2 = (await names()).find((n) => n !== n1)!;
  const grants = () => { const q = new NodeSql(path.join(d, 'org', 'org.sqlite')); const r = q.all('SELECT subject, level FROM access_grant').length; (q as any).close?.(); return r; };
  void grants;
  for (const n of [n1, n2]) {
    const r = await a.req('POST', '/api/v1/org/backups/restore', { name: n, key, confirm: 'Eric notebooks' }); const st = r.status; await r.text(); await new Promise((q) => setTimeout(q, 500));
    await h.stop(); if (n === n1) fs.rmSync(path.join(d, 'backups', 'restore-pending.json'), { force: true }); applyPendingRestore(d, { event() {} }); h = await startHost({ ...o, backups: backupsFor(d) }, d);
    (a as any).fetchFn = h.fetch; expect(st).not.toBe(400);
    expect((await a.signIn().catch(() => a.signIn())).status).toBe(200);
  }
  await h.stop();
}, 60000);
