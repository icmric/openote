// OpenID Connect for "Sign in with Google / Microsoft" (docs/server/21-setup-joining-admin-plan.md,
// story S-S1 to S-S3). The server is the relying party: the person's browser goes to the provider and
// comes back to the server's own address, so the app needs no redirect address of its own and the
// same flow works on every platform.
//
// Only what is needed, checked strictly: the authorisation code flow with PKCE and a nonce, an RS256
// id_token whose signature comes from the provider's published keys, and its issuer, audience, expiry
// and nonce. Nothing is trusted until all of them hold, and anything unexpected is a refusal.
import { b64url, fromB64url, randomBytes, utf8 } from './bytes.js';

/** Who can sign people in: Google and Microsoft by name, and `oidc` for an organisation's own. */
export const PROVIDERS = ['google', 'microsoft', 'oidc'] as const;
export type Provider = (typeof PROVIDERS)[number];

/** Where each provider's sign-in lives. A host can point these elsewhere in tests only. */
export interface Issuers {
  google: string;
  microsoft(tenant: string): string;
}
/** Microsoft's shared address for work and school accounts of any directory. Its issuer is a template filled in per directory. */
export const MICROSOFT_ANY = 'organizations';
/** The directory every personal Microsoft account signs in from. Never an organisation: letting it in would let in everyone with a personal account. */
export const MICROSOFT_PERSONAL = '9188040d-6c67-4c5b-b112-36a304b66dad';
export const ISSUERS: Issuers = {
  google: 'https://accounts.google.com',
  microsoft: (tenant) => `https://login.microsoftonline.com/${tenant}/v2.0`,
};

/** The port that makes the outbound calls (discovery, token, keys). The standard `fetch` unless a test supplies another. */
export type OidcFetch = (url: string, init?: RequestInit) => Promise<Response>;

const MAX_BODY = 256_000;
const TIMEOUT_MS = 10_000;
const SKEW_S = 120;

export interface Discovery {
  issuer: string;
  authorization_endpoint: string;
  token_endpoint: string;
  jwks_uri: string;
}

/** Why signing in with Google or Microsoft did not work. */
export class OidcError extends Error {
  constructor(readonly reason: 'provider' | 'not_verified' | 'wrong_domain' | 'expired', message: string) {
    super(message);
  }
}

const isUrl = (v: unknown, allowHttp: boolean): v is string => {
  if (typeof v !== 'string' || v.length > 2048) return false;
  try {
    const u = new URL(v);
    return u.protocol === 'https:' || (allowHttp && u.protocol === 'http:');
  } catch {
    return false;
  }
};

async function getJson(f: OidcFetch, url: string, init?: RequestInit): Promise<Record<string, unknown>> {
  let res: Response;
  try {
    // A redirect is not followed and not `ok`, so it fails below. Not 'error': Cloudflare Workers reject
    // that before sending anything.
    res = await f(url, { ...init, redirect: 'manual', signal: AbortSignal.timeout(TIMEOUT_MS) });
  } catch {
    throw new OidcError('provider', 'could not reach the provider');
  }
  if (!res.ok) throw new OidcError('provider', `the provider answered ${res.status}`);
  const text = await res.text();
  if (text.length > MAX_BODY) throw new OidcError('provider', 'the provider answered too much');
  try {
    const v = JSON.parse(text);
    if (typeof v === 'object' && v !== null && !Array.isArray(v)) return v as Record<string, unknown>;
  } catch {
    /* falls through */
  }
  throw new OidcError('provider', 'the provider did not answer in JSON');
}

/** The provider's addresses, from its published configuration. `allowHttp` is for tests only. */
export async function discover(f: OidcFetch, issuer: string, allowHttp = false): Promise<Discovery> {
  const d = await getJson(f, `${issuer.replace(/\/+$/, '')}/.well-known/openid-configuration`);
  const { authorization_endpoint: a, token_endpoint: t, jwks_uri: k } = d as Record<string, unknown>;
  if (typeof d.issuer !== 'string' || !isUrl(a, allowHttp) || !isUrl(t, allowHttp) || !isUrl(k, allowHttp)) throw new OidcError('provider', 'incomplete provider configuration');
  return { issuer: d.issuer, authorization_endpoint: a, token_endpoint: t, jwks_uri: k };
}

export interface Pkce {
  verifier: string;
  challenge: string;
}
/** A fresh PKCE pair, so only who started a sign-in can finish it. */
export async function newPkce(): Promise<Pkce> {
  const verifier = b64url(randomBytes(32));
  return { verifier, challenge: b64url(await sha256Bytes(verifier)) };
}
const sha256Bytes = async (s: string): Promise<Uint8Array> => new Uint8Array(await crypto.subtle.digest('SHA-256', utf8(s) as Uint8Array<ArrayBuffer>));

/** Where to send the browser to sign in. */
export function authorizeUrl(d: Discovery, p: { clientId: string; redirect: string; state: string; nonce: string; challenge: string; hint?: string }): string {
  const u = new URL(d.authorization_endpoint);
  u.searchParams.set('response_type', 'code');
  u.searchParams.set('client_id', p.clientId);
  u.searchParams.set('redirect_uri', p.redirect);
  u.searchParams.set('scope', 'openid email profile');
  u.searchParams.set('state', p.state);
  u.searchParams.set('nonce', p.nonce);
  u.searchParams.set('code_challenge', p.challenge);
  u.searchParams.set('code_challenge_method', 'S256');
  // Always ask which account, so a browser already signed in to another one does not pick for the person.
  u.searchParams.set('prompt', 'select_account');
  return u.toString();
}

/** Trades the code for the signed id_token. */
export async function exchange(f: OidcFetch, d: Discovery, p: { clientId: string; clientSecret: string; redirect: string; code: string; verifier: string }): Promise<string> {
  const body = new URLSearchParams({ grant_type: 'authorization_code', code: p.code, redirect_uri: p.redirect, client_id: p.clientId, client_secret: p.clientSecret, code_verifier: p.verifier });
  const r = await getJson(f, d.token_endpoint, { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded', Accept: 'application/json' }, body: body.toString() });
  if (typeof r.id_token !== 'string') throw new OidcError('provider', 'no id_token in the answer');
  return r.id_token;
}

export interface Claims {
  sub: string;
  email: string;
  name: string;
  tid?: string;
  /** The address whose ending the provider itself vouches for, which may differ from `email`; null when there is none. */
  vouched: string | null;
}

const part = (s: string): Record<string, unknown> | null => {
  const raw = fromB64url(s);
  if (!raw) return null;
  try {
    const v = JSON.parse(new TextDecoder().decode(raw));
    return typeof v === 'object' && v !== null && !Array.isArray(v) ? (v as Record<string, unknown>) : null;
  } catch {
    return null;
  }
};

/** Whether `email` belongs to one of `domains` (lower case, no leading `@`). An empty list allows none. */
export const emailInDomains = (email: string, domains: readonly string[]): boolean => {
  const at = email.lastIndexOf('@');
  return at > 0 && domains.includes(email.slice(at + 1).toLowerCase());
};

const GUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/**
 * Checks an id_token and returns who it says signed in. Throws `OidcError` for anything wrong: a bad
 * signature, the wrong issuer, audience or nonce, an expired token, or an email the provider has not
 * verified. Every check is on the token itself and the provider's own keys, never on what the app says.
 */
export async function verifyIdToken(
  f: OidcFetch,
  d: Discovery,
  token: string,
  expect: { provider: Provider; tenant: string; clientId: string; nonce: string; now: number; anyTenant?: boolean },
  allowHttp = false,
): Promise<Claims> {
  // A provider whose issuer is a template (Microsoft's shared addresses) signs people in from any
  // directory. Only a caller that expects that (`anyTenant`: Openote's own sign-in, which then checks the
  // directory against the organisations an admin allowed) accepts it, and then the token's issuer must be
  // exactly the template filled in with the directory the token names.
  if (d.issuer.includes('{') !== !!expect.anyTenant) throw new OidcError('provider', 'wrong issuer');
  const segs = token.split('.');
  if (segs.length !== 3) throw new OidcError('provider', 'not a JWT');
  const header = part(segs[0]!);
  const claims = part(segs[1]!);
  const signature = fromB64url(segs[2]!);
  if (!header || !claims || !signature) throw new OidcError('provider', 'malformed id_token');
  if (header.alg !== 'RS256' || typeof header.kid !== 'string') throw new OidcError('provider', 'unsupported signature');

  // The provider's key for this id_token, by `kid`.
  if (!isUrl(d.jwks_uri, allowHttp)) throw new OidcError('provider', 'bad key address');
  const jwks = await getJson(f, d.jwks_uri);
  const keys = Array.isArray(jwks.keys) ? (jwks.keys as Record<string, unknown>[]) : [];
  const jwk = keys.find((k) => k.kid === header.kid && k.kty === 'RSA');
  if (!jwk) throw new OidcError('provider', 'no such signing key');
  let key: CryptoKey;
  try {
    key = await crypto.subtle.importKey('jwk', { kty: 'RSA', n: jwk.n as string, e: jwk.e as string, alg: 'RS256', ext: true }, { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' }, false, ['verify']);
  } catch {
    throw new OidcError('provider', 'bad signing key');
  }
  const signed = utf8(`${segs[0]}.${segs[1]}`) as Uint8Array<ArrayBuffer>;
  if (!(await crypto.subtle.verify('RSASSA-PKCS1-v1_5', key, signature as Uint8Array<ArrayBuffer>, signed))) throw new OidcError('provider', 'bad signature');

  // The claims.
  const tid = typeof claims.tid === 'string' ? claims.tid : undefined;
  if (expect.anyTenant && !(expect.provider === 'microsoft' && tid && GUID.test(tid))) throw new OidcError('provider', 'no directory');
  if (expect.anyTenant && tid!.toLowerCase() === MICROSOFT_PERSONAL) throw new OidcError('wrong_domain', 'a personal account is not an organisation');
  if (claims.iss !== (expect.anyTenant ? d.issuer.replace('{tenantid}', tid!.toLowerCase()) : d.issuer)) throw new OidcError('provider', 'wrong issuer');
  // Microsoft: the tenant asked for is the one that signed the person in, when it was named by id.
  if (expect.provider === 'microsoft' && GUID.test(expect.tenant) && tid?.toLowerCase() !== expect.tenant.toLowerCase()) throw new OidcError('wrong_domain', 'another tenant');
  const aud = claims.aud;
  if (!(aud === expect.clientId || (Array.isArray(aud) && aud.includes(expect.clientId)))) throw new OidcError('provider', 'wrong audience');
  const nowS = Math.floor(expect.now / 1000);
  if (typeof claims.exp !== 'number' || claims.exp + SKEW_S < nowS) throw new OidcError('expired', 'id_token expired');
  if (typeof claims.iat === 'number' && claims.iat - SKEW_S > nowS) throw new OidcError('provider', 'id_token from the future');
  if (claims.nonce !== expect.nonce) throw new OidcError('provider', 'wrong nonce');
  if (typeof claims.sub !== 'string' || !claims.sub || claims.sub.length > 255) throw new OidcError('provider', 'no subject');

  // The email must be one the provider vouches for. Google says so; for Microsoft the sign-in is
  // for one tenant (a directory the school or business runs), whose addresses it manages.
  const email = (typeof claims.email === 'string' ? claims.email : expect.provider === 'microsoft' && typeof claims.preferred_username === 'string' ? claims.preferred_username : '').trim().toLowerCase();
  if (!email || !email.includes('@') || email.length > 254) throw new OidcError('not_verified', 'no email');
  if (expect.provider === 'google' && claims.email_verified !== true) throw new OidcError('not_verified', 'email not verified');
  // An organisation's own provider is trusted for its people, but one that says the address is not verified is not.
  if (expect.provider === 'oidc' && claims.email_verified === false) throw new OidcError('not_verified', 'email not verified');
  if (expect.provider === 'microsoft' && !tid) throw new OidcError('not_verified', 'no tenant');
  // Microsoft's `email` is an attribute an administrator of that directory may set to anything. The name people sign
  // in with ends in a domain the directory has proved is its own; a guest's (`#EXT#`) says nothing about theirs.
  const upn = typeof claims.preferred_username === 'string' ? claims.preferred_username.trim().toLowerCase() : '';
  const vouched = expect.provider === 'microsoft' ? (upn.includes('@') && !upn.includes('#ext#') ? upn : null) : email;
  const name = (typeof claims.name === 'string' && claims.name.trim() ? claims.name.trim() : email.split('@')[0]!).slice(0, 120);
  return { sub: expect.provider === 'microsoft' ? `${tid}:${claims.sub}` : claims.sub, email, name, tid, vouched };
}
