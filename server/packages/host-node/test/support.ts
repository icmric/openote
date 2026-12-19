// A real Node host on this machine for a test: a temporary data folder, a free port, real HTTP and
// real WebSockets (Node's own client). Never a real data folder.
import fs from 'node:fs';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';
import type { Host } from '../../testkit/src/conformance.js';
import type { WsLike } from '../../testkit/src/live.js';
import { startNode, type NodeOptions, type RunningNode } from '../src/server.js';
import { actorFile } from '../src/paths.js';

export const TEST_ENV = { OPENOTE_SESSION_KEY: 'k1:' + 'A'.repeat(43), OPENOTE_SETUP_TOKEN: 'test-setup-token-not-secret' };

export async function freePort(): Promise<number> {
  return new Promise((resolve) => {
    const s = net.createServer();
    s.listen(0, '127.0.0.1', () => {
      const p = (s.address() as net.AddressInfo).port;
      s.close(() => resolve(p));
    });
  });
}

export const tempData = () => fs.mkdtempSync(path.join(os.tmpdir(), 'openote-node-'));
const quiet = { event() {} };

export interface NodeHost extends Host {
  node: RunningNode;
  data: string;
  stop(): Promise<void>;
}

const SOCKET = Symbol('socket');

/** Opens a real WebSocket when the request is an upgrade; otherwise a plain fetch. */
export function fetcher(origin: string) {
  return async (p: string, init?: RequestInit): Promise<Response> => {
    const h = new Headers(init?.headers);
    if (h.get('Upgrade')?.toLowerCase() !== 'websocket') return fetch(origin + p, init);
    const protocols = (h.get('Sec-WebSocket-Protocol') ?? '').split(',').map((s) => s.trim()).filter(Boolean);
    const ws = new WebSocket(origin.replace(/^http/, 'ws') + p, protocols);
    ws.binaryType = 'arraybuffer';
    const ok = await new Promise<boolean>((resolve) => {
      ws.addEventListener('open', () => resolve(true), { once: true });
      ws.addEventListener('error', () => resolve(false), { once: true });
    });
    if (!ok) return new Response('upgrade refused', { status: 400 });
    const res = new Response(null, { status: 200 });
    (res as unknown as Record<symbol, WsLike>)[SOCKET] = ws as unknown as WsLike;
    return res;
  };
}
export const socketOf = (res: Response) => (res as unknown as Record<symbol, WsLike>)[SOCKET] ?? null;

export async function startHost(extra: Partial<NodeOptions> = {}, data = tempData()): Promise<NodeHost> {
  const port = extra.listen && 'port' in extra.listen ? extra.listen.port : await freePort();
  const origin = `http://127.0.0.1:${port}`;
  const node = await startNode({ data, address: origin, listen: { port, host: '127.0.0.1' }, env: TEST_ENV, log: quiet, ...extra });
  return {
    node,
    data,
    origin,
    fetch: fetcher(origin),
    socketOf,
    setupToken: TEST_ENV.OPENOTE_SETUP_TOKEN,
    runAlarm: (kind, id) => node.actors.runAlarmNow(kind, id),
    started: async (kind, id) => fs.existsSync(actorFile(data, kind, id)),
    stop: () => node.stop(),
  };
}
