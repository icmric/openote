// The conformance scenarios (09 §1.4): what every host must pass, written once and run by each host's
// own tests (Cloudflare in workerd, Node over real HTTP and WebSockets). A host is supported when it
// passes all of them.
import { expect } from 'vitest';
import type { Blobs } from '@openote/core';
import { TestDevice } from './client.js';
import type { WsLike } from './live.js';

export type Fetch = (path: string, init?: RequestInit) => Promise<Response>;

/** What a host gives a scenario: a fresh server waiting to be set up. */
export interface Host {
  origin: string;
  fetch: Fetch;
  /** The client end of a live socket, from the answer to an upgrade. */
  socketOf?: (res: Response) => WsLike | null;
  /** Runs an actor's alarm now, whatever time it was set for. */
  runAlarm(kind: 'org' | 'notebook', id: string): Promise<void>;
  /** Whether an actor has storage on the host. */
  started(kind: 'org' | 'notebook', id: string): Promise<boolean>;
  setupToken: string;
}

export interface Scenario {
  name: string;
  /** Milliseconds; the default 5 seconds is too short for the bigger files. */
  timeout?: number;
  run(h: Host): Promise<void>;
}

const body = async (r: Response) => (await r.json()) as Record<string, any>;
export const hex = async (b: Uint8Array) =>
  [...new Uint8Array(await crypto.subtle.digest('SHA-256', b as Uint8Array<ArrayBuffer>))].map((x) => x.toString(16).padStart(2, '0')).join('');
export const bytes = (n: number, seed = 1) => {
  const b = new Uint8Array(n);
  for (let i = 0; i < n; i++) b[i] = (i * 31 + seed + (i >> 10)) & 255;
  return b;
};
const stream = (b: Uint8Array) => new Response(b as Uint8Array<ArrayBuffer>).body!;
const read = async (s: ReadableStream<Uint8Array>) => new Uint8Array(await new Response(s).arrayBuffer());

const device = (h: Host) => TestDevice.make(h.fetch, h.origin, h.socketOf ? { socketOf: h.socketOf } : {});

async function setUp(h: Host) {
  const setup = await h.fetch('/setup', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: JSON.stringify({ code: h.setupToken, kind: 'school', name: 'Riverside', timeZone: 'Australia/Sydney', updatesTime: '00:00', adminName: 'Alex', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
  });
  expect(setup.status).toBe(201);
  return (await body(setup)).code as string;
}

/** Set up, the admin signed in, a class made; its Shared notebook. */
async function withClass(h: Host) {
  const code = await setUp(h);
  const a = await device(h);
  await a.join(code, 'Alex');
  await a.signIn();
  await a.req('POST', '/api/v1/spaces', { name: 'Physics', color: 'teal', layout: 'team' });
  const nbs = (await body(await a.signIn())).notebooks as { id: string; kind: string }[];
  return { a, shared: nbs.find((n) => n.kind === 'shared')!.id };
}

export const scenarios: Scenario[] = [
  {
    name: 'answers discovery from the Org actor, the same organisation each time',
    async run(h) {
      const res = await h.fetch('/.well-known/openote');
      expect(res.status).toBe(200);
      const about = (await res.json()) as { state: string; org: string };
      expect(about.state).toBe('setup');
      expect(about.org).toMatch(/^[0-9a-f-]{36}$/);
      expect(res.headers.get('Openote-Server')).toMatch(/protocol=1-1/);
      expect(((await (await h.fetch('/.well-known/openote')).json()) as { org: string }).org).toBe(about.org);
    },
  },
  {
    name: 'ignores a forged internal header',
    async run(h) {
      const res = await h.fetch('/.well-known/openote', { headers: { 'Openote-Internal-Actor-Id': 'other' } });
      expect(res.status).toBe(200);
    },
  },
  {
    name: 'sends not_found in the error shape',
    async run(h) {
      const res = await h.fetch('/api/v1/nothing');
      expect(res.status).toBe(404);
      expect(((await res.json()) as { error: string }).error).toBe('not_found');
    },
  },
  {
    name: 'setup, admin device, staff code, teacher asks, admin approves, teacher signs in',
    async run(h) {
      const code = await setUp(h);
      const admin = await device(h);
      expect(((await (await admin.join(code, 'Alex')).json()) as { state: string }).state).toBe('approved');
      expect((await admin.signIn()).status).toBe(200);
      const staff = (await (await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' })).json()) as { short: string };
      const teacher = await device(h);
      const asked = (await (await teacher.join(staff.short, 'Ms Patel')).json()) as { request: string; state: string };
      expect(asked.state).toBe('pending');
      const waiting = teacher.req('GET', `/api/v1/join/${asked.request}?wait=5`);
      expect((await admin.req('POST', `/api/v1/org/requests/${asked.request}/approve`, {})).status).toBe(200);
      expect(((await (await waiting).json()) as { state: string }).state).toBe('approved');
      const s = (await (await teacher.signIn()).json()) as { person: { role: string } };
      expect(s.person.role).toBe('lead');
    },
  },
  {
    name: 'a teacher makes a space, pushes to Shared, and catches up from another device',
    async run(h) {
      const { a: admin, shared } = await withClass(h);
      const waiting = admin.nb('GET', `/api/v1/n/${shared}/wait?pos=0&wait=5`);
      const ack = await body(await admin.push(shared, new TextEncoder().encode('{"op":"a"}\n'), { firstSeq: 1, ref: 3 }));
      expect(ack).toEqual({ t: 'ack', ref: 3, pos: 1 });
      expect(await body(await waiting)).toEqual({ pos: 1 });
      const got = await admin.since(shared);
      expect(got.frames.map((x) => x.header.t)).toEqual(['welcome', 'batch', 'caughtUp']);
      expect(new TextDecoder().decode(got.frames[1]!.body)).toBe('{"op":"a"}\n');
    },
  },
  {
    name: 'a notebook seals into the file store, and reads back the same',
    timeout: 30_000,
    async run(h) {
      const { a, shared } = await withClass(h);
      const sent: string[] = [];
      for (let i = 1; i <= 3; i++) {
        const b = new TextEncoder().encode(`{"n":${i},"x":"${'z'.repeat(500_000)}"}\n`);
        sent.push(await hex(b));
        expect((await body(await a.push(shared, b, { firstSeq: i }))).pos).toBe(i);
      }
      await h.runAlarm('notebook', shared);
      const first = await a.since(shared);
      expect(first.frames[1]!.header.t).toBe('segment');
      const all = await a.readAll(shared);
      expect(await Promise.all(all.batches.map((b) => hex(b.body)))).toEqual(sent);
    },
  },
  {
    name: 'files: a single upload and a resumable one, downloaded whole and in ranges',
    timeout: 30_000,
    async run(h) {
      const { a, shared } = await withClass(h);
      const one = bytes(3 * 1024 * 1024 + 5, 3);
      const oneId = await hex(one);
      expect((await a.putFile(shared, oneId, one)).status).toBe(201);
      const got = await a.getFile(shared, oneId);
      expect(await hex(new Uint8Array(await got.arrayBuffer()))).toBe(oneId);
      const r = await a.getFile(shared, oneId, 'bytes=1048570-1048589');
      expect(r.status).toBe(206);
      expect([...new Uint8Array(await r.arrayBuffer())]).toEqual([...one.subarray(1048570, 1048590)]);
      const PART = 8 * 1024 * 1024;
      const big = bytes(PART + 777, 5);
      const bigId = await hex(big);
      const u = (await body(await a.nb('POST', `/api/v1/n/${shared}/files/${bigId}/upload`, { size: big.length, mime: 'video/mp4' }))).upload;
      expect((await a.putPart(shared, bigId, u, 1, big.subarray(0, PART))).status).toBe(200);
      expect((await a.putPart(shared, bigId, u, 2, big.subarray(PART))).status).toBe(200);
      expect((await body(await a.nb('POST', `/api/v1/n/${shared}/files/${bigId}/upload/${u}/done`, {}))).stored).toBe(true);
      expect(await hex(new Uint8Array(await (await a.getFile(shared, bigId)).arrayBuffer()))).toBe(bigId);
    },
  },
  {
    name: 'live: two devices of one person, hello, a push relayed, ping answered',
    async run(h) {
      const { a: admin, shared } = await withClass(h);
      const add = await body(await admin.req('POST', '/api/v1/me/devices', {}));
      const second = await device(h);
      expect((await second.join(add.code, 'Alex')).status).toBe(200);
      expect((await second.signIn()).status).toBe(200);
      const a = await admin.live(shared);
      a.json({ t: 'hello', have: 0, epoch: null, live: false });
      expect((await a.until('caughtUp')).map((m) => m.t)).toEqual(['welcome', 'caughtUp']);
      const b = await second.live(shared);
      b.json({ t: 'hello', have: 0, epoch: null, live: false });
      await b.until('caughtUp');
      const lines = new TextEncoder().encode('{"op":"a"}\n');
      const digest = btoa(String.fromCharCode(...new Uint8Array(await crypto.subtle.digest('SHA-256', lines))))
        .replace(/\+/g, '-')
        .replace(/\//g, '_')
        .replace(/=+$/, '');
      a.frame({ t: 'push', ref: 1, log: admin.id, firstSeq: 1, lastSeq: 1, size: lines.length, codec: 'jsonl', digest, refs: [], keyId: null, nonce: null, import: false }, lines);
      expect(await a.next()).toEqual({ t: 'ack', ref: 1, pos: 1 });
      expect(await b.next()).toMatchObject({ t: 'batch', pos: 1, device: admin.id });
      b.json({ t: 'ping' });
      expect(await b.next()).toEqual({ t: 'pong' });
      a.close();
      b.close();
    },
  },
  {
    name: 'a made-up notebook id is not found, and makes nothing on the host',
    async run(h) {
      const { a, shared } = await withClass(h);
      const madeUp = crypto.randomUUID();
      for (const path of [`/api/v1/n/${madeUp}/since?have=0`, `/api/v1/n/${madeUp}/wait?pos=0&wait=1`, `/api/v1/n/${madeUp}/live`]) {
        const res = await a.nb('GET', path);
        expect(res.status).toBe(404);
        expect(((await res.json()) as { error: string }).error).toBe('not_found');
      }
      // With no token, the answer is the one a real notebook gives (see live.test.ts), not a tell.
      const stranger = await h.fetch(`/api/v1/n/${madeUp}/since`);
      expect(stranger.status).toBe(401);
      // A client cannot pass as the org: the front removes internal headers.
      const forged = await h.fetch(`/api/v1/n/${madeUp}/_access`, { method: 'PUT', headers: { 'Openote-Internal-Caller': 'org', 'Content-Type': 'application/json' }, body: '{}' });
      expect(forged.status).toBe(404);
      expect(await h.started('notebook', madeUp)).toBe(false);
      // A notebook the org made still answers.
      expect(await h.started('notebook', shared)).toBe(true);
      expect((await a.since(shared)).status).toBe(200);
    },
  },
  {
    name: 'an ordinary member is refused the management routes, limited in the codes it makes, and a bad path is not found',
    timeout: 20_000,
    async run(h) {
      const { a } = await withClass(h);
      const code = (await body(await a.req('GET', '/api/v1/spaces'))).items?.[0]?.code?.short as string | undefined;
      const mk = await body(await a.req('POST', '/api/v1/org/codes', { scope: 'staff' }));
      const sam = await device(h);
      // A member joins through a team's code; use the team's own.
      const team = (await body(await a.req('GET', '/api/v1/org/codes'))).items as { scope: string; short: string }[];
      const teamCode = team.find((c) => c.scope === 'space')?.short ?? code;
      void mk;
      const asked = await body(await sam.join(teamCode!, 'Sam Lee'));
      expect((await a.req('POST', `/api/v1/org/requests/${asked.request}/approve`, {})).status).toBe(200);
      expect((await sam.signIn()).status).toBe(200);
      for (const [m, p, b] of [
        ['GET', '/api/v1/org/people'],
        ['GET', '/api/v1/org/audit'],
        ['GET', '/api/v1/org/settings'],
        ['POST', '/api/v1/org/codes', { scope: 'staff' }],
        ['PATCH', '/api/v1/org/settings', { 'devices.max': 5 }],
        ['POST', '/api/v1/org/archive', { key: 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA' }],
      ] as const) expect([m + ' ' + p, (await sam.req(m, p, b)).status]).toEqual([m + ' ' + p, 403]);
      // Codes for a next device: twenty in an hour, then told to wait.
      const codes: number[] = [];
      for (let i = 0; i < 24; i++) codes.push((await sam.req('POST', '/api/v1/me/devices', {})).status);
      expect(codes.filter((c) => c === 201)).toHaveLength(20);
      expect(codes.slice(20).every((c) => c === 429)).toBe(true);
      // A broken %-escape and a made-up cursor are answered plainly.
      expect((await h.fetch('/j/%ff')).status).toBe(404);
      expect((await a.req('POST', '/api/v1/org/archive', { key: 'AAAA-AAAA-AAAA-AAAA-AAAA-AAAA', cursor: { id: 'x', n: 0, stage: 'o', o: { t: -1, r: 0 } } })).status).toBe(400);
    },
  },
  {
    name: 'holds the upload, push and device-document limits on real storage',
    timeout: 30_000,
    async run(h) {
      const { a, shared } = await withClass(h);
      const opens: number[] = [];
      for (let i = 0; i < 10; i++) opens.push((await a.nb('POST', `/api/v1/n/${shared}/files/m${i}.bin/upload`, { size: 10, mime: 'application/octet-stream' })).status);
      expect(opens.filter((c) => c === 201)).toHaveLength(8);
      expect(opens.slice(8)).toEqual([503, 503]);
      const line = (n: number) => new TextEncoder().encode(`${' '.repeat(3)}${n % 10}\n`);
      const pushes: number[] = [];
      for (let i = 1; i <= 34; i++) pushes.push((await a.push(shared, line(i), { firstSeq: i, ref: i })).status);
      expect(pushes.filter((c) => c === 200).length).toBeLessThanOrEqual(30);
      expect(pushes).toContain(429);
      const docs: number[] = [];
      for (let i = 0; i < 10; i++) docs.push((await a.nb('PUT', `/api/v1/n/${shared}/device`, { doc: { n: i } })).status);
      expect(docs).toContain(429);
    },
  },
];

/** The Blobs port's own contract, for each host's file store. */
export async function blobsContract(store: Blobs): Promise<void> {
  const b = bytes(2.5 * 1024 * 1024);
  expect((await store.put('file/x/one', stream(b), b.length)).size).toBe(b.length);
  expect((await store.head('file/x/one'))?.size).toBe(b.length);
  expect(await hex(await read((await store.get('file/x/one'))!.body))).toBe(await hex(b));
  const across = await read((await store.get('file/x/one', { offset: 1024 * 1024 - 10, length: 20 }))!.body);
  expect([...across]).toEqual([...b.subarray(1024 * 1024 - 10, 1024 * 1024 + 10)]);
  await store.put('file/x/two', new Uint8Array([1, 2, 3]), 3);
  expect((await store.list('file/x/')).keys).toEqual(['file/x/one', 'file/x/two']);
  await expect(store.put('file/x/short', new Uint8Array([1, 2]), 5)).rejects.toThrow();
  expect(await store.head('file/x/short')).toBeNull();
  // Replacing a file: the new bytes, size and ETag together.
  const before = (await store.head('file/x/two'))!.etag;
  await store.put('file/x/two', new Uint8Array([4, 5, 6, 7]), 4);
  const after = (await store.head('file/x/two'))!;
  expect(after.size).toBe(4);
  expect(after.etag).not.toBe(before);
  expect([...(await read((await store.get('file/x/two'))!.body))]).toEqual([4, 5, 6, 7]);
  await store.delete(['file/x/one']);
  expect(await store.get('file/x/one')).toBeNull();
  expect((await store.list('file/x/')).keys).toEqual(['file/x/two']);
}
