// Session tokens (spec 15 §4.3): v1.<base64url JSON payload>.<base64url HMAC-SHA-256 over "v1.<payload>">.
import { b64url, fromB64url, fromUtf8, sameBytes, utf8 } from './bytes.js';

export const TOKEN_LIFETIME_MS = 3_600_000;

export interface TokenPayload {
  k: string; // key id
  d: string; // device
  p: string; // person
  r: 'admin' | 'lead' | 'member';
  iat: number;
  exp: number;
  g: number; // organisation generation
}

export interface SessionKeys {
  current: { id: string; key: Uint8Array };
  all: Map<string, Uint8Array>;
}

/** `SESSION_KEY` is `k1:<base64url 32 bytes>[,k0:<…>]`: the first signs, all verify (key rotation, 10 §3.2). */
export function parseSessionKeys(secret: string | undefined): SessionKeys | null {
  if (!secret) return null;
  const all = new Map<string, Uint8Array>();
  let current: SessionKeys['current'] | null = null;
  for (const item of secret.split(',')) {
    const [id, value] = item.trim().split(':');
    if (!id || !value || !/^[A-Za-z0-9_-]{1,32}$/.test(id)) return null;
    const key = fromB64url(value);
    if (!key || key.length < 32) return null;
    all.set(id, key);
    current ??= { id, key };
  }
  return current ? { current, all } : null;
}

async function hmac(key: Uint8Array, data: string): Promise<Uint8Array> {
  const k = await crypto.subtle.importKey('raw', key as Uint8Array<ArrayBuffer>, { name: 'HMAC', hash: 'SHA-256' }, false, ['sign']);
  return new Uint8Array(await crypto.subtle.sign('HMAC', k, utf8(data) as Uint8Array<ArrayBuffer>));
}

/** A session token, signed with the newest key. */
export async function makeToken(keys: SessionKeys, payload: Omit<TokenPayload, 'k'>): Promise<string> {
  const p = b64url(utf8(JSON.stringify({ k: keys.current.id, ...payload })));
  return `v1.${p}.${b64url(await hmac(keys.current.key, `v1.${p}`))}`;
}

/**
 * Checks the MAC, the shape, the lifetime and expiry. The generation, device and person checks need
 * state and are the caller's. Returns the payload, or null for any failure (all are `unauthorised`).
 */
export async function readToken(keys: SessionKeys, token: string, now: number): Promise<TokenPayload | null> {
  if (token.length > 2048) return null;
  const parts = token.split('.');
  if (parts.length !== 3 || parts[0] !== 'v1') return null;
  const raw = fromB64url(parts[1]!);
  const mac = fromB64url(parts[2]!);
  if (!raw || !mac) return null;
  let payload: TokenPayload;
  try {
    payload = JSON.parse(fromUtf8(raw)) as TokenPayload;
  } catch {
    return null;
  }
  if (typeof payload !== 'object' || payload === null) return null;
  const key = typeof payload.k === 'string' ? keys.all.get(payload.k) : undefined;
  if (!key) return null;
  if (!sameBytes(await hmac(key, `v1.${parts[1]}`), mac)) return null;
  const { iat, exp, g } = payload;
  if (![iat, exp, g].every(Number.isSafeInteger)) return null;
  if (exp - iat > TOKEN_LIFETIME_MS || exp <= iat) return null;
  if (now >= exp || now < iat - 60_000) return null;
  if (typeof payload.d !== 'string' || typeof payload.p !== 'string' || !['admin', 'lead', 'member'].includes(payload.r)) return null;
  return payload;
}
