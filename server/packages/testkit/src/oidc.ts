// A stand-in for Google or Microsoft sign-in, for tests and for the try tool: it speaks just enough
// OpenID Connect (discovery, keys, the token call) for the server to run its real checks against, and
// signs id_tokens with its own RSA key. Nothing here ever reaches a real provider.
import { b64url, sha256 } from '../../core/src/auth/bytes.js';

const enc = new TextEncoder();

/** What the person "typed" at the provider: the claims it signs, with room to make them wrong on purpose. */
export interface Consent {
  sub: string;
  email: string;
  name?: string;
  emailVerified?: boolean;
  tid?: string;
  /** Changes to the claims after they are made (wrong audience, expired, ...). */
  claims?: Record<string, unknown>;
  /** Signs with a different key than the one the provider publishes. */
  badSignature?: boolean;
}

interface Issued {
  consent: Consent;
  nonce: string;
  challenge: string;
  clientId: string;
  redirect: string;
  issuer: string;
}

/** Stands in for Google and Microsoft. */
export class StandInProvider {
  readonly host = 'https://idp.test.example';
  /** The client the provider knows, as an admin would register it. */
  readonly client = { id: 'client-123.apps.test', secret: 'shh-its-a-secret' };
  /** Every call the server made, for tests to look at. */
  readonly calls: string[] = [];
  /** Set to make the next token call fail. */
  tokenFails = false;
  private readonly issued = new Map<string, Issued>();
  private constructor(
    private readonly key: CryptoKeyPair,
    private readonly other: CryptoKeyPair,
    private readonly jwk: JsonWebKey,
    private readonly now: () => number,
  ) {}

  static async create(now: () => number = Date.now): Promise<StandInProvider> {
    const make = () => crypto.subtle.generateKey({ name: 'RSASSA-PKCS1-v1_5', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]), hash: 'SHA-256' }, true, ['sign', 'verify']) as Promise<CryptoKeyPair>;
    const key = await make();
    const jwk = await crypto.subtle.exportKey('jwk', key.publicKey);
    return new StandInProvider(key, await make(), jwk, now);
  }

  /** What the server's `env.oidc` is set to in a test. */
  oidc() {
    return {
      fetch: (url: string, init?: RequestInit) => this.fetch(url, init),
      issuers: { google: this.host, microsoft: (tenant: string) => `${this.host}/${tenant}/v2.0` },
      allowHttp: false,
    };
  }

  private json(v: unknown, status = 200): Response {
    return new Response(JSON.stringify(v), { status, headers: { 'Content-Type': 'application/json' } });
  }

  async fetch(url: string, init?: RequestInit): Promise<Response> {
    this.calls.push(`${init?.method ?? 'GET'} ${url}`);
    const u = new URL(url);
    if (u.origin !== this.host) return new Response('no', { status: 404 });
    if (u.pathname.endsWith('/.well-known/openid-configuration')) {
      const prefix = u.pathname.slice(0, -'/.well-known/openid-configuration'.length);
      // Microsoft's shared address for any work or school directory names its issuer as a template.
      const issuer = prefix === '/organizations/v2.0' ? `${this.host}/{tenantid}/v2.0` : `${this.host}${prefix}`;
      return this.json({ issuer, authorization_endpoint: `${this.host}/authorize`, token_endpoint: `${this.host}/token`, jwks_uri: `${this.host}/jwks` });
    }
    if (u.pathname === '/jwks') return this.json({ keys: [{ ...this.jwk, kid: 'k1', use: 'sig', alg: 'RS256' }] });
    if (u.pathname === '/token' && init?.method === 'POST') return this.token(new URLSearchParams(String(init.body)));
    return new Response('no', { status: 404 });
  }

  /**
   * The person's browser at the provider, agreeing: reads what the server put in the address and
   * answers with where the browser would be sent back to (the server's `/auth/callback`).
   */
  async consent(authorizeUrl: string, who: Consent, issuerPrefix = ''): Promise<string> {
    const u = new URL(authorizeUrl);
    const p = u.searchParams;
    const code = b64url(crypto.getRandomValues(new Uint8Array(24)));
    this.issued.set(code, { consent: who, nonce: p.get('nonce')!, challenge: p.get('code_challenge')!, clientId: p.get('client_id')!, redirect: p.get('redirect_uri')!, issuer: `${this.host}${issuerPrefix}` });
    const back = new URL(p.get('redirect_uri')!);
    back.searchParams.set('code', code);
    back.searchParams.set('state', p.get('state')!);
    return back.toString();
  }

  /** The browser at the provider, declining. */
  decline(authorizeUrl: string): string {
    const p = new URL(authorizeUrl).searchParams;
    const back = new URL(p.get('redirect_uri')!);
    back.searchParams.set('error', 'access_denied');
    back.searchParams.set('state', p.get('state')!);
    return back.toString();
  }

  private async token(f: URLSearchParams): Promise<Response> {
    if (this.tokenFails) return this.json({ error: 'server_error' }, 500);
    const it = this.issued.get(f.get('code') ?? '');
    if (!it) return this.json({ error: 'invalid_grant' }, 400);
    this.issued.delete(f.get('code')!); // a code is good once
    if (f.get('client_id') !== this.client.id || f.get('client_secret') !== this.client.secret) return this.json({ error: 'invalid_client' }, 401);
    if (f.get('redirect_uri') !== it.redirect) return this.json({ error: 'invalid_grant' }, 400);
    if (b64url(await sha256(f.get('code_verifier') ?? '')) !== it.challenge) return this.json({ error: 'invalid_grant', error_description: 'PKCE' }, 400);
    return this.mint(it);
  }

  /**
   * What the app itself gets from the provider after its own sign-in (PKCE, no secret): the signed token for
   * `nonce`, as the person agreed to it.
   */
  async idTokenFor(who: Consent, p: { nonce: string; clientId: string; issuer?: string }): Promise<string> {
    const res = await this.mint({ consent: who, nonce: p.nonce, challenge: '', clientId: p.clientId, redirect: '', issuer: p.issuer ?? `${this.host}/{tenantid}/v2.0` });
    return ((await res.json()) as { id_token: string }).id_token;
  }

  private async mint(it: Issued): Promise<Response> {
    const c = it.consent;
    const nowS = Math.floor(this.now() / 1000);
    const claims: Record<string, unknown> = {
      iss: it.issuer.replace('{tenantid}', c.tid ?? ''),
      aud: it.clientId,
      sub: c.sub,
      email: c.email,
      email_verified: c.emailVerified ?? true,
      name: c.name ?? 'Test Person',
      nonce: it.nonce,
      iat: nowS,
      exp: nowS + 3600,
      ...(c.tid ? { tid: c.tid } : {}),
      ...(c.claims ?? {}),
    };
    const seg = (o: unknown) => b64url(enc.encode(JSON.stringify(o)));
    const input = `${seg({ alg: 'RS256', typ: 'JWT', kid: 'k1' })}.${seg(claims)}`;
    const sig = new Uint8Array(await crypto.subtle.sign('RSASSA-PKCS1-v1_5', (c.badSignature ? this.other : this.key).privateKey, enc.encode(input)));
    return this.json({ id_token: `${input}.${b64url(sig)}`, access_token: 'unused', token_type: 'Bearer' });
  }
}
