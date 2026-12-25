// Answers and the headers every answer carries (spec 15 §2.3, security plan 10 §5).
import { PROTOCOL_MAX, PROTOCOL_MIN, MIN_APP, SERVER_VERSION } from '../version.js';
import { ApiError } from './errors.js';

export const SERVER_HEADER = `${SERVER_VERSION}; protocol=${PROTOCOL_MIN}-${PROTOCOL_MAX}; min-app=${MIN_APP}`;

/** Adds the headers every answer must have. Never allows other origins (no CORS headers at all). */
export function finish(res: Response): Response {
  // A WebSocket upgrade answer is passed through untouched (its headers may be immutable).
  if (res.status === 101) return res;
  const out = new Response(res.body, res);
  const h = out.headers;
  h.set('Openote-Server', SERVER_HEADER);
  h.set('Strict-Transport-Security', 'max-age=31536000');
  h.set('X-Content-Type-Options', 'nosniff');
  h.set('Referrer-Policy', 'no-referrer');
  if (!h.has('Cache-Control')) h.set('Cache-Control', 'no-store');
  if (!h.has('Content-Security-Policy')) h.set('Content-Security-Policy', "default-src 'none'; frame-ancestors 'none'");
  return out;
}

/** A JSON response. */
export function json(body: unknown, status = 200, headers: Record<string, string> = {}): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', ...headers },
  });
}

/** An error as the app expects it: its code, and any facts with it. */
export function errorResponse(e: ApiError): Response {
  const headers: Record<string, string> = {};
  if (typeof e.extra.retryAfter === 'number') headers['Retry-After'] = String(e.extra.retryAfter);
  if (typeof e.extra.to === 'string') headers['Location'] = e.extra.to;
  return json(e.body(), e.status, headers);
}

/** Reads a request body, refusing more than `limit` bytes before reading them all. */
export async function readBytes(req: Request, limit: number): Promise<Uint8Array> {
  const declared = req.headers.get('Content-Length');
  if (declared !== null && Number(declared) > limit) throw new ApiError('too_large', 'body', { limit });
  if (!req.body) return new Uint8Array(0);
  const reader = req.body.getReader();
  const parts: Uint8Array[] = [];
  let size = 0;
  for (;;) {
    const { done, value } = await reader.read();
    if (done) break;
    size += value.byteLength;
    if (size > limit) {
      await reader.cancel();
      throw new ApiError('too_large', 'body', { limit });
    }
    parts.push(value);
  }
  const out = new Uint8Array(size);
  let at = 0;
  for (const p of parts) {
    out.set(p, at);
    at += p.byteLength;
  }
  return out;
}

export const JSON_LIMIT = 256 * 1024;

/** The request's JSON, refused when it is longer than `limit`. */
export async function readJson(req: Request, limit = JSON_LIMIT): Promise<unknown> {
  const bytes = await readBytes(req, limit);
  try {
    return JSON.parse(new TextDecoder('utf-8', { fatal: true, ignoreBOM: false }).decode(bytes));
  } catch {
    throw new ApiError('bad_request', 'not JSON');
  }
}
