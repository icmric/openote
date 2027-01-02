// The Live port on the `ws` package (docs/server/18 §1). The HTTP layer parks each upgrade under its
// Sec-WebSocket-Key; the notebook actor's `accept` (called only after the core has routed and
// checked the request, as on Cloudflare) completes the handshake on that raw socket. A Node process
// does not hibernate, so a socket's attachment simply lives beside it.
import type { IncomingMessage } from 'node:http';
import type { Duplex } from 'node:stream';
import { WebSocketServer, type WebSocket } from 'ws';
import { LIVE_MESSAGE_LIMIT, type Live, type LiveSocket } from '@openote/core';

/** Handed to the HTTP layer: the request answered by an accepted socket needs no reply of its own. */
export const UPGRADED = 'x-openote-upgraded';

export interface Parked {
  req: IncomingMessage;
  socket: Duplex;
  head: Buffer;
  taken: boolean;
}

/** Upgrades waiting for the core to accept or refuse them, by their Sec-WebSocket-Key. */
export class Upgrades {
  readonly parked = new Map<string, Parked>();
  readonly wss = new WebSocketServer({
    noServer: true,
    perMessageDeflate: false, // batches are deflated by the app already (09 §2.3)
    maxPayload: LIVE_MESSAGE_LIMIT,
    handleProtocols: (offered) => (offered.has('openote.v1') ? 'openote.v1' : false),
  });

  park(key: string, p: Omit<Parked, 'taken'>): void {
    this.parked.set(key, { ...p, taken: false });
  }
  release(key: string): Parked | undefined {
    const p = this.parked.get(key);
    this.parked.delete(key);
    return p;
  }

  /** Completes the handshake now (ws does so synchronously with these options). */
  take(key: string): WebSocket {
    const p = this.parked.get(key);
    if (!p || p.taken) throw new Error('no upgrade waiting for this request');
    p.taken = true;
    let ws: WebSocket | null = null;
    this.wss.handleUpgrade(p.req, p.socket, p.head, (w) => {
      ws = w;
    });
    if (!ws) throw new Error('upgrade did not complete');
    return ws;
  }
}

interface Handler {
  liveMessage(s: LiveSocket, d: string | Uint8Array): Promise<void>;
  liveClose(s: LiveSocket): void;
}

/** How often a connection that is being caught up is looked at for room. */
const DRAIN_LOOK_MS = 10;

class NodeSocket implements LiveSocket {
  private value: unknown;
  constructor(
    readonly ws: WebSocket,
    value: unknown,
  ) {
    this.value = structuredClone(value);
  }
  send(data: string | Uint8Array): void {
    if (this.ws.readyState !== this.ws.OPEN) return; // closed; the client catches up with `have`
    this.ws.send(data);
  }
  close(code: number, reason: string): void {
    try {
      this.ws.close(code, reason);
    } catch {
      /* already closed */
    }
  }
  attachment<T>(): T | null {
    return structuredClone(this.value) as T | null;
  }
  attach(value: unknown): void {
    this.value = structuredClone(value);
  }
  buffered(): number {
    return this.ws.bufferedAmount;
  }
  async drained(bytes: number): Promise<boolean> {
    while (this.ws.readyState === this.ws.OPEN && this.ws.bufferedAmount > bytes) await new Promise((r) => setTimeout(r, DRAIN_LOOK_MS));
    return this.ws.readyState === this.ws.OPEN;
  }
}

/** Live connections over WebSockets. */
export class NodeLive implements Live {
  private readonly open = new Set<NodeSocket>();
  /** Called when the last socket closes, so an idle notebook can be closed later. */
  onIdle: (() => void) | null = null;

  constructor(
    private readonly upgrades: Upgrades,
    private readonly handler: () => Handler,
  ) {}

  get count(): number {
    return this.open.size;
  }

  accept(request: Request, attachment: unknown): { response: Response; socket: LiveSocket } {
    const key = request.headers.get('sec-websocket-key') ?? '';
    const ws = this.upgrades.take(key);
    const socket = new NodeSocket(ws, attachment);
    this.open.add(socket);
    // One message at a time per socket, like a Durable Object's socket events.
    let queue: Promise<void> = Promise.resolve();
    ws.on('message', (data, isBinary) => {
      const d: string | Uint8Array = isBinary ? new Uint8Array(data as Buffer) : (data as Buffer).toString('utf8');
      queue = queue.then(() => this.handler().liveMessage(socket, d)).catch(() => socket.close(1011, 'error'));
    });
    let gone = false;
    const done = () => {
      if (gone) return;
      gone = true;
      this.open.delete(socket);
      queue = queue.then(() => this.handler().liveClose(socket));
      if (this.open.size === 0) this.onIdle?.();
    };
    ws.on('close', done);
    ws.on('error', done);
    return { response: new Response(null, { status: 200, headers: { [UPGRADED]: '1' } }), socket };
  }

  sockets(): LiveSocket[] {
    return [...this.open];
  }

  /** Closes every socket (the server is stopping); devices reconnect and catch up. */
  closeAll(): void {
    for (const s of this.open) s.close(1001, 'restart');
  }
}
