// Between node:http and the web Request and Response the core speaks (docs/server/18 §1). Bodies are
// streamed both ways, never read whole. The address in links is the configured one, never the Host
// header a client sent.
import type { IncomingMessage, ServerResponse } from 'node:http';
import { Readable } from 'node:stream';
import type { Duplex } from 'node:stream';

export interface PeerRule {
  /** Read the client address from X-Forwarded-For (its last entry, added by the proxy in front). */
  trustProxy: boolean;
  /** Behind this host's own router: the router's header, and nothing a client sent. */
  peerHeader?: string;
}

/** The client's address, as the host knows it, for rate limits. */
export function clientAddress(req: IncomingMessage, rule: PeerRule): string | undefined {
  if (rule.peerHeader) {
    const v = req.headers[rule.peerHeader];
    return typeof v === 'string' && v ? v : undefined;
  }
  if (rule.trustProxy) {
    const xff = req.headers['x-forwarded-for'];
    const list = (Array.isArray(xff) ? xff.join(',') : (xff ?? '')).split(',').map((s) => s.trim()).filter(Boolean);
    if (list.length) return list.at(-1);
  }
  return req.socket.remoteAddress ?? undefined;
}

/** A web Request for a node request, at the configured address. Null when the target is not a path. */
export function toRequest(req: IncomingMessage, origin: string, drop: string[] = []): Request | null {
  const target = req.url ?? '';
  if (!target.startsWith('/') || target.startsWith('//')) return null;
  const method = req.method ?? 'GET';
  // The web Request refuses some methods (TRACE, CONNECT) and some header bytes; none of that may escape as a crash.
  try {
    const headers = new Headers();
    for (let i = 0; i < req.rawHeaders.length; i += 2) {
      const k = req.rawHeaders[i]!;
      const lk = k.toLowerCase();
      if (lk === 'host' || drop.includes(lk)) continue;
      headers.append(k, req.rawHeaders[i + 1]!);
    }
    const hasBody = method !== 'GET' && method !== 'HEAD';
    return new Request(origin + target, {
      method,
      headers,
      ...(hasBody ? { body: Readable.toWeb(req) as unknown as ReadableStream<Uint8Array>, duplex: 'half' } : {}),
    } as RequestInit);
  } catch {
    return null;
  }
}

/** The methods the server answers; anything else gets 405. */
export const SERVED_METHODS = new Set(['GET', 'HEAD', 'POST', 'PUT', 'PATCH', 'DELETE', 'OPTIONS']);

/** Sends a web Response, streaming its body. */
export async function sendResponse(res: ServerResponse, r: Response, head: boolean): Promise<void> {
  const headers: Record<string, string | string[]> = {};
  r.headers.forEach((v, k) => {
    if (k !== 'set-cookie') headers[k] = v;
  });
  const cookies = r.headers.getSetCookie();
  if (cookies.length) headers['set-cookie'] = cookies;
  res.writeHead(r.status, headers);
  if (head || !r.body) {
    res.end();
    await r.body?.cancel().catch(() => undefined);
    return;
  }
  await new Promise<void>((resolve) => {
    const body = Readable.fromWeb(r.body as never);
    body.on('error', () => {
      res.destroy();
      resolve();
    });
    res.on('close', resolve);
    body.pipe(res);
  });
}

/** Answers an upgrade the core refused, on the raw socket, then closes it. */
export async function refuseUpgrade(socket: Duplex, r: Response): Promise<void> {
  const text = r.body ? await r.text() : '';
  const body = Buffer.from(text, 'utf8');
  const lines = [`HTTP/1.1 ${r.status} ${r.statusText || 'Refused'}`];
  r.headers.forEach((v, k) => {
    if (k !== 'content-length' && k !== 'connection') lines.push(`${k}: ${v}`);
  });
  lines.push(`content-length: ${body.length}`, 'connection: close', '', '');
  socket.end(Buffer.concat([Buffer.from(lines.join('\r\n'), 'utf8'), body]));
}

/** Turns a live connection down with a plain answer. */
export function plainRefusal(socket: Duplex, status: number, text: string): void {
  void refuseUpgrade(socket, new Response(text, { status }));
}
