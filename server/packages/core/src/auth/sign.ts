// Signed requests (spec 15 §3.2) and the session challenge (§4.3). Ed25519 via Web Crypto.
import { fromB64url, hex, sha256, utf8 } from './bytes.js';

export const SIGNATURE_WINDOW_MS = 60_000;
export const REPLAY_MEMORY_MS = 120_000;

/** The text a device signs to prove a request is its own. */
export function requestText(origin: string, method: string, pathAndQuery: string, time: number, bodySha256Hex: string): string {
  return `openote-req-v1\n${origin}\n${method}\n${pathAndQuery}\n${time}\n${bodySha256Hex}`;
}
export const sessionText = (origin: string, nonce: string): string => `openote-session-v1\n${origin}\n${nonce}`;

/** Whether this key signed this message. */
export async function verifyEd25519(publicKey: Uint8Array, message: Uint8Array, signature: Uint8Array): Promise<boolean> {
  if (publicKey.length !== 32 || signature.length !== 64) return false;
  try {
    const key = await crypto.subtle.importKey('raw', publicKey as Uint8Array<ArrayBuffer>, { name: 'Ed25519' }, false, ['verify']);
    return await crypto.subtle.verify({ name: 'Ed25519' }, key, signature as Uint8Array<ArrayBuffer>, message as Uint8Array<ArrayBuffer>);
  } catch {
    return false;
  }
}

export interface SignatureHeader {
  time: number;
  device: string;
  signature: string;
}

/** Parses `t=<time>,d=<device>,s=<signature>`; null when malformed. */
export function parseSignatureHeader(value: string | null): SignatureHeader | null {
  if (!value || value.length > 512) return null;
  const parts = new Map<string, string>();
  for (const kv of value.split(',')) {
    const i = kv.indexOf('=');
    if (i <= 0) return null;
    parts.set(kv.slice(0, i).trim(), kv.slice(i + 1).trim());
  }
  const t = parts.get('t'), d = parts.get('d'), s = parts.get('s');
  if (!t || !d || !s || !/^[0-9]{1,16}$/.test(t) || !/^[0-9a-f-]{36}$/.test(d) || !/^[A-Za-z0-9_-]{86}$/.test(s)) return null;
  const time = Number(t);
  if (!Number.isSafeInteger(time)) return null;
  return { time, device: d, signature: s };
}

/**
 * The error for a signed request whose time is outside the window: still `bad_signature` (old apps
 * know it), with `reason: 'clock'` and the server's own time, so a device whose clock is off can
 * sign again with the difference added and carry on (spec 15 §3.2).
 */
export const clockExtra = (now: number): Record<string, unknown> => ({ reason: 'clock', serverTime: now });

/**
 * Checks a signed request: the time window and the signature. Replay memory is the caller's (it
 * needs the database). Returns the reason it failed, or null when good.
 */
export async function checkSignedRequest(args: {
  origin: string;
  method: string;
  pathAndQuery: string;
  body: Uint8Array;
  header: SignatureHeader;
  publicKey: Uint8Array;
  now: number;
}): Promise<'bad_signature' | 'clock' | null> {
  // Times are milliseconds since 1970 in UTC on both sides, so time zones never matter; only a
  // device clock that is minutes out does. That is told apart so the device can correct for it.
  if (Math.abs(args.now - args.header.time) > SIGNATURE_WINDOW_MS) return 'clock';
  const sig = fromB64url(args.header.signature);
  if (!sig) return 'bad_signature';
  const text = requestText(args.origin, args.method, args.pathAndQuery, args.header.time, hex(await sha256(args.body)));
  return (await verifyEd25519(args.publicKey, utf8(text), sig)) ? null : 'bad_signature';
}
