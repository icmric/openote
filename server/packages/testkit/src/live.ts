// Live sockets for the test host, and a client for live connections on any host (build plan 12 §12).
import type { Live, LiveSocket } from '@openote/core';
import { decodeFrames, encodeFrame } from '@openote/core';

/** The little of a WebSocket the client needs; Cloudflare's WebSocket and the test pair both have it. */
export interface WsLike {
  send(data: string | Uint8Array): void;
  close(code?: number, reason?: string): void;
  addEventListener(type: 'message', fn: (e: { data: unknown }) => void): void;
  addEventListener(type: 'close', fn: (e: { code: number; reason: string }) => void): void;
}

type Listener = (e: never) => void;

/** One end of an in-memory socket pair. Messages arrive in order, after the current turn. */
class End implements WsLike {
  peer!: End;
  open = true;
  private readonly listeners: Record<string, Listener[]> = { message: [], close: [] };
  /** For the server end: where its messages are handled. */
  onMessage: ((data: string | Uint8Array) => Promise<void>) | null = null;
  onClose: (() => void) | null = null;
  private queue: Promise<void> = Promise.resolve();

  /** Messages and a close that came before anyone listened, handed over when someone does. */
  private early: unknown[] = [];
  private closeEvent: { code: number; reason: string } | null = null;

  addEventListener(type: 'message' | 'close', fn: Listener): void {
    this.listeners[type]!.push(fn);
    if (type === 'message') {
      for (const data of this.early.splice(0)) (fn as (e: { data: unknown }) => void)({ data });
    } else if (this.closeEvent) (fn as (e: { code: number; reason: string }) => void)(this.closeEvent);
  }
  send(data: string | Uint8Array): void {
    if (!this.open) throw new Error('socket closed');
    const copy = typeof data === 'string' ? data : data.slice();
    const peer = this.peer;
    // Handled one after another, like a Durable Object's socket events.
    peer.queue = peer.queue.then(async () => {
      if (!peer.open) return;
      if (peer.onMessage) await peer.onMessage(copy);
      else if (peer.listeners.message!.length === 0) peer.early.push(copy);
      for (const fn of peer.listeners.message!) (fn as (e: { data: unknown }) => void)({ data: copy });
    });
  }
  close(code = 1000, reason = ''): void {
    if (!this.open) return;
    // Messages already sent are delivered first, as on a real socket.
    this.open = false;
    const event = { code, reason };
    const peer = this.peer;
    peer.queue = peer.queue.then(() => {
      peer.open = false;
      for (const end of [this, peer]) {
        end.closeEvent = event;
        end.onClose?.();
        for (const fn of end.listeners.close!) (fn as (e: { code: number; reason: string }) => void)(event);
      }
    });
  }
}

/** A socket as the core sees it, over the server end. */
class TestLiveSocket implements LiveSocket {
  private value: unknown;
  constructor(
    readonly end: End,
    value: unknown,
  ) {
    this.value = structuredClone(value);
  }
  send(data: string | Uint8Array): void {
    this.end.send(data);
  }
  close(code: number, reason: string): void {
    this.end.close(code, reason);
  }
  attachment<T>(): T | null {
    return structuredClone(this.value) as T | null;
  }
  attach(value: unknown): void {
    this.value = structuredClone(value);
  }
  buffered(): number {
    return 0;
  }
  drained(_bytes: number): Promise<boolean> {
    return Promise.resolve(this.end.open);
  }
}

/**
 * Live for one test actor. Sockets outlive the actor's memory, as on Cloudflare; `handler` finds the
 * actor at the time of each message, so a test can rebuild the actor between messages.
 */
export class MemoryLive implements Live {
  private readonly open = new Set<TestLiveSocket>();
  constructor(
    private readonly handler: () => { liveMessage(s: LiveSocket, d: string | Uint8Array): Promise<void>; liveClose(s: LiveSocket): void },
    private readonly hand: (client: WsLike) => string,
  ) {}

  accept(_request: Request, attachment: unknown): { response: Response; socket: LiveSocket } {
    const server = new End();
    const client = new End();
    server.peer = client;
    client.peer = server;
    const socket = new TestLiveSocket(server, attachment);
    this.open.add(socket);
    server.onMessage = (d) => this.handler().liveMessage(socket, d);
    let gone = false;
    server.onClose = () => {
      if (gone) return;
      gone = true;
      this.open.delete(socket);
      this.handler().liveClose(socket);
    };
    // Node cannot make a 101 answer; the test host hands the client end over by a ticket instead.
    return { response: new Response(null, { status: 200, headers: { 'openote-test-socket': this.hand(client) } }), socket };
  }

  sockets(): LiveSocket[] {
    return [...this.open];
  }
}

export interface LiveMessage {
  t: string;
  body?: Uint8Array;
  [k: string]: unknown;
}

/** A live connection from a test device: messages in order, and helpers to send. */
export class LiveClient {
  readonly got: LiveMessage[] = [];
  closed: { code: number; reason: string } | null = null;
  private read = 0;
  private wake: (() => void) | null = null;

  constructor(readonly ws: WsLike) {
    ws.addEventListener('message', (e) => {
      const d = e.data;
      if (typeof d === 'string') this.got.push(JSON.parse(d) as LiveMessage);
      else {
        const bytes = d instanceof Uint8Array ? d : new Uint8Array(d as ArrayBuffer);
        const f = decodeFrames(bytes, 1)[0]!;
        this.got.push({ ...(f.header as LiveMessage), body: f.body });
      }
      this.wake?.();
    });
    ws.addEventListener('close', (e) => {
      this.closed = { code: e.code, reason: e.reason };
      this.wake?.();
    });
  }

  json(m: Record<string, unknown>): void {
    this.ws.send(JSON.stringify(m));
  }

  frame(header: Record<string, unknown>, body: Uint8Array): void {
    this.ws.send(encodeFrame(header, body));
  }

  /** The next message not yet read; waits up to `ms`. */
  async next(ms = 2000): Promise<LiveMessage> {
    const end = Date.now() + ms;
    while (this.read >= this.got.length) {
      if (this.closed) throw new Error(`closed ${this.closed.code} ${this.closed.reason}`);
      if (Date.now() > end) throw new Error('no message');
      await new Promise<void>((r) => {
        this.wake = r;
        setTimeout(r, 20);
      });
    }
    return this.got[this.read++]!;
  }

  /** Reads until a message of type `t`, returning everything read on the way, that one last. */
  async until(t: string, ms = 2000): Promise<LiveMessage[]> {
    const out: LiveMessage[] = [];
    for (;;) {
      const m = await this.next(ms);
      out.push(m);
      if (m.t === t) return out;
    }
  }

  /** Waits for the socket to close. */
  async closedWith(ms = 2000): Promise<{ code: number; reason: string }> {
    const end = Date.now() + ms;
    while (!this.closed) {
      if (Date.now() > end) throw new Error('still open');
      await new Promise((r) => setTimeout(r, 10));
    }
    return this.closed;
  }

  /** True if nothing new arrives within `ms`. */
  async quiet(ms = 100): Promise<boolean> {
    const before = this.got.length;
    await new Promise((r) => setTimeout(r, ms));
    return this.got.length === before;
  }

  close(): void {
    this.ws.close(1000, 'done');
  }
}
