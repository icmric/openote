// The processes of one server talk over local sockets. Such a socket turns a caller away at once when its queue is
// full, where the network would wait. Everyone coming back in the same second must still get through.
import fs from 'node:fs';
import http from 'node:http';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';
import { PassThrough } from 'node:stream';
import { afterEach, describe, expect, it } from 'vitest';
import { callActor, passUpgrade } from '../src/cluster.js';

let server: http.Server | undefined;
let dir = '';
/** A process with room for hardly anyone in its queue. */
async function small(): Promise<string> {
  dir = fs.mkdtempSync(path.join(os.tmpdir(), 'openote-queue-'));
  const at = path.join(dir, 'p.sock');
  server = http.createServer((_q, r) => r.end('here'));
  server.on('upgrade', (_q, s: net.Socket) => s.end('HTTP/1.1 101 Switching Protocols\r\n\r\n'));
  await new Promise<void>((ok) => server!.listen({ path: at, backlog: 1 }, ok));
  return at;
}
afterEach(() => {
  server?.closeAllConnections();
  server?.close();
  fs.rmSync(dir, { recursive: true, force: true });
});

describe.skipIf(process.platform === 'win32')('more callers in one moment than the queue holds', () => {
  it('every call is answered', async () => {
    const at = await small();
    const all = await Promise.all(Array.from({ length: 200 }, async () => (await callActor(at, 'notebook', 'n', new Request('http://x/'))).text()));
    expect(new Set(all)).toEqual(new Set(['here']));
  });

  it('every live connection is passed on', async () => {
    const at = await small();
    const first = await Promise.all(
      Array.from({ length: 200 }, () => new Promise<string>((ok) => {
        const sent = new PassThrough();
        const client = Object.assign(new PassThrough(), { write: (d: Buffer) => sent.write(d), end: (d?: Buffer) => sent.end(d) });
        sent.once('data', (d: Buffer) => ok(String(d).split('\r\n')[0]!));
        passUpgrade(at, { method: 'GET', url: '/', rawHeaders: ['Connection', 'Upgrade', 'Upgrade', 'websocket'] } as never, client as never, Buffer.alloc(0), undefined);
      })),
    );
    expect(new Set(first)).toEqual(new Set(['HTTP/1.1 101 Switching Protocols']));
  });

  it('a process that is not there is an error at once', async () => {
    await expect(callActor('/nowhere/p.sock', 'notebook', 'n', new Request('http://x/'))).rejects.toThrow();
  });
});
