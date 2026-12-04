// A test client: an app's device with its own Ed25519 key, speaking spec 15 over a fetch function.
// Used by the tests on every host (and the basis of `openote-try`, build plan 12 §7).
export type Fetch = (path: string, init?: RequestInit) => Promise<Response>;

// No Node APIs here: this client also runs inside Cloudflare's runtime in the host tests.
const b64url = (b: Uint8Array) => {
  let s = '';
  for (const x of b) s += String.fromCharCode(x);
  return btoa(s).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
};
const hex = (b: ArrayBuffer) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');

export class TestDevice {
  token: string | null = null;
  person: { id: string; name: string; role: string } | null = null;
  private constructor(
    readonly fetchFn: Fetch,
    readonly origin: string,
    readonly id: string,
    private readonly keys: CryptoKeyPair,
    readonly publicKey: string,
    readonly now: () => number,
  ) {}

  static async make(fetchFn: Fetch, origin: string, opts: { id?: string; now?: () => number } = {}): Promise<TestDevice> {
    const keys = (await crypto.subtle.generateKey({ name: 'Ed25519' }, true, ['sign', 'verify'])) as CryptoKeyPair;
    const raw = new Uint8Array((await crypto.subtle.exportKey('raw', keys.publicKey)) as ArrayBuffer);
    return new TestDevice(fetchFn, origin, opts.id ?? crypto.randomUUID(), keys, b64url(raw), opts.now ?? Date.now);
  }

  async sign(text: string): Promise<string> {
    return b64url(new Uint8Array(await crypto.subtle.sign({ name: 'Ed25519' }, this.keys.privateKey, new TextEncoder().encode(text) as Uint8Array<ArrayBuffer>)));
  }

  /** A request, signed (spec §3.2) and with the session token when there is one. */
  async req(method: string, path: string, body?: unknown, opts: { sign?: boolean; session?: boolean; time?: number; headers?: Record<string, string> } = {}): Promise<Response> {
    const bytes = body === undefined ? new Uint8Array(0) : new TextEncoder().encode(JSON.stringify(body));
    const headers: Record<string, string> = { 'Openote-Protocol': '1', 'Openote-App': '1.1.0 linux', ...(opts.headers ?? {}) };
    if (body !== undefined) headers['Content-Type'] = 'application/json';
    if (opts.sign !== false) {
      const t = opts.time ?? this.now();
      const text = `openote-req-v1\n${this.origin}\n${method}\n${path}\n${t}\n${hex(await crypto.subtle.digest('SHA-256', bytes))}`;
      headers['Openote-Signature'] = `t=${t},d=${this.id},s=${await this.sign(text)}`;
    }
    if (opts.session !== false && this.token) headers['Authorization'] = `Bearer ${this.token}`;
    return this.fetchFn(path, { method, headers, ...(body === undefined ? {} : { body: bytes }) });
  }

  /** Asks to join with a code; returns the answer. */
  async join(code: string, name: string, extra: Record<string, unknown> = {}, time?: number): Promise<Response> {
    return this.req('POST', '/api/v1/join', { code, device: this.id, publicKey: this.publicKey, boxKey: null, name, platform: 'linux', appVersion: '1.1.0', ...extra }, time === undefined ? {} : { time });
  }

  /** Signs in (challenge, then session) and keeps the token. */
  async signIn(): Promise<Response> {
    const c = await this.fetchFn('/api/v1/session/challenge', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ device: this.id }) });
    const { nonce } = (await c.json()) as { nonce: string };
    const signature = await this.sign(`openote-session-v1\n${this.origin}\n${nonce}`);
    const res = await this.fetchFn('/api/v1/session', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify({ device: this.id, nonce, signature }) });
    if (res.ok) {
      const body = (await res.clone().json()) as { token: string; person: TestDevice['person'] };
      this.token = body.token;
      this.person = body.person;
    }
    return res;
  }
}
