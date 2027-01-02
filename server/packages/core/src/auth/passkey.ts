// Passkeys (WebAuthn level 2), with the hosts' built-in cryptography and nothing else. The browser hands over the
// pieces already taken apart (`getAuthenticatorData`, `getPublicKey`), so nothing here reads CBOR: no statement about the
// make of the authenticator is asked for, and the key is believed because of the session that saves it.
import { b64url, concat, fromB64url, fromUtf8, sameBytes, sha256, utf8 } from './bytes.js';

/** What the browser answers with when a passkey is used; every field is base64url. */
export interface Assertion {
  id: string;
  authData: string;
  clientData: string;
  signature: string;
}
/** What it answers with when one is made. `publicKey` is SPKI. */
export interface Created {
  authData: string;
  clientData: string;
  publicKey: string;
}

const PRESENT = 0x01;
const VERIFIED = 0x04;
const HAS_KEY = 0x40;

/** A passkey belongs to the server's host name. */
export const rpIdOf = (origin: string): string => new URL(origin).hostname;

/** The challenge the browser says it signed, to find what was asked; nothing is believed until it is verified. */
export function challengeIn(clientData: string): string | null {
  const c = clientOf(clientData)?.challenge;
  return typeof c === 'string' ? c : null;
}

function clientOf(clientData: string): Record<string, unknown> | null {
  try {
    const v = JSON.parse(fromUtf8(fromB64url(clientData)!)) as unknown;
    return typeof v === 'object' && v !== null && !Array.isArray(v) ? (v as Record<string, unknown>) : null;
  } catch {
    return null;
  }
}

/** The authenticator's own bytes, when they are for this server and the person was checked (fingerprint, face or PIN). */
async function authOf(origin: string, clientData: string, type: 'webauthn.get' | 'webauthn.create', challenge: string, authData: string): Promise<{ bytes: Uint8Array; flags: number; count: number } | null> {
  const c = clientOf(clientData);
  if (!c || c.type !== type || c.challenge !== challenge || c.origin !== origin || c.crossOrigin === true || c.topOrigin !== undefined) return null;
  const bytes = fromB64url(authData);
  if (!bytes || bytes.length < 37) return null;
  if (!sameBytes(bytes.subarray(0, 32), await sha256(utf8(rpIdOf(origin))))) return null;
  const flags = bytes[32]!;
  if ((flags & PRESENT) === 0 || (flags & VERIFIED) === 0) return null;
  return { bytes, flags, count: new DataView(bytes.buffer, bytes.byteOffset + 33, 4).getUint32(0) };
}

interface Key {
  key: CryptoKey;
  ec: boolean;
}
const EC = { name: 'ECDSA', namedCurve: 'P-256' };
const RSA = { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' };

/** ES256, which nearly everything makes, or RS256, which older Windows devices make. */
async function readKey(spki: Uint8Array): Promise<Key | null> {
  const raw = spki as Uint8Array<ArrayBuffer>;
  try {
    return { key: await crypto.subtle.importKey('spki', raw, EC, false, ['verify']), ec: true };
  } catch {
    /* not that kind */
  }
  try {
    const key = await crypto.subtle.importKey('spki', raw, RSA, false, ['verify']);
    return (key.algorithm as unknown as { modulusLength: number }).modulusLength >= 2048 ? { key, ec: false } : null;
  } catch {
    return null;
  }
}

/** An ECDSA signature as WebAuthn writes it (DER) in the form WebCrypto reads: r and s, 32 bytes each. */
export function rawSignature(der: Uint8Array): Uint8Array | null {
  if (der[0] !== 0x30 || der[1] !== der.length - 2) return null;
  let at = 2;
  const out = new Uint8Array(64);
  for (const end of [32, 64]) {
    const n = der[at + 1];
    if (der[at] !== 0x02 || n === undefined || n === 0 || at + 2 + n > der.length) return null;
    let v = der.subarray(at + 2, at + 2 + n);
    at += 2 + n;
    if (v[0] === 0 && v.length > 1) v = v.subarray(1);
    if (v.length > 32) return null;
    out.set(v, end - v.length);
  }
  return at === der.length ? out : null;
}

/** A new passkey to keep, or null when the answer is not for this server and this challenge. */
export async function readCreated(origin: string, challenge: string, b: Created): Promise<{ id: string; spki: Uint8Array; count: number } | null> {
  const a = await authOf(origin, b.clientData, 'webauthn.create', challenge, b.authData);
  const spki = fromB64url(b.publicKey);
  if (!a || !spki || (a.flags & HAS_KEY) === 0 || a.bytes.length < 55 || !(await readKey(spki))) return null;
  const size = (a.bytes[53]! << 8) | a.bytes[54]!;
  if (size === 0 || size > 1023 || a.bytes.length < 55 + size) return null;
  return { id: b64url(a.bytes.subarray(55, 55 + size)), spki, count: a.count };
}

/** The passkey's new count when `b` is its signature for this server and this challenge, else null. */
export async function verifyAssertion(origin: string, challenge: string, known: { spki: Uint8Array; count: number }, b: Assertion): Promise<number | null> {
  const a = await authOf(origin, b.clientData, 'webauthn.get', challenge, b.authData);
  const given = fromB64url(b.signature);
  const k = a && given ? await readKey(known.spki) : null;
  if (!a || !given || !k) return null;
  const signature = k.ec ? rawSignature(given) : given;
  if (!signature) return null;
  const signed = concat(a.bytes, await sha256(fromB64url(b.clientData)!));
  const ok = await crypto.subtle.verify(k.ec ? { name: 'ECDSA', hash: 'SHA-256' } : RSA, k.key, signature as Uint8Array<ArrayBuffer>, signed as Uint8Array<ArrayBuffer>);
  // A count that goes back means a copy of the passkey is in use. Ones kept in an account always say 0.
  if (!ok || ((a.count > 0 || known.count > 0) && a.count <= known.count)) return null;
  return a.count;
}
