// A passkey in software: what a browser's `navigator.credentials` answers, for the tests (docs/server/31).
const b64url = (b: Uint8Array): string => btoa(String.fromCharCode(...b)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
const sha = async (b: Uint8Array): Promise<Uint8Array> => new Uint8Array(await crypto.subtle.digest('SHA-256', b as Uint8Array<ArrayBuffer>));
const join = (...p: Uint8Array[]): Uint8Array => new Uint8Array(p.flatMap((x) => [...x]));

export interface PasskeyTweak {
  origin?: string;
  rp?: string;
  /** 0x01 present, 0x04 checked (fingerprint, face or PIN). */
  flags?: number;
  type?: string;
  count?: number;
  more?: Record<string, unknown>;
}

export class SoftPasskey {
  private constructor(
    readonly id: string,
    private readonly keys: CryptoKeyPair,
    private readonly rsa: boolean,
    readonly origin: string,
  ) {}

  static async make(origin: string, kind: 'es256' | 'rs256' = 'es256'): Promise<SoftPasskey> {
    const alg = kind === 'es256' ? { name: 'ECDSA', namedCurve: 'P-256' } : { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256', modulusLength: 2048, publicExponent: new Uint8Array([1, 0, 1]) };
    const keys = (await crypto.subtle.generateKey(alg, true, ['sign', 'verify'])) as CryptoKeyPair;
    return new SoftPasskey(b64url(crypto.getRandomValues(new Uint8Array(16))), keys, kind === 'rs256', origin);
  }

  private async parts(type: string, challenge: string, flags: number, t: PasskeyTweak) {
    const client = new TextEncoder().encode(JSON.stringify({ type: t.type ?? type, challenge, origin: t.origin ?? this.origin, crossOrigin: false, ...t.more }));
    const n = t.count ?? 0;
    const auth = join(await sha(new TextEncoder().encode(t.rp ?? new URL(this.origin).hostname)), new Uint8Array([t.flags ?? flags, n >>> 24, (n >>> 16) & 255, (n >>> 8) & 255, n & 255]));
    return { client, auth };
  }

  /** `navigator.credentials.create`. */
  async create(challenge: string, t: PasskeyTweak = {}) {
    const { client, auth } = await this.parts('webauthn.create', challenge, 0x45, t);
    const id = Uint8Array.from(atob(this.id.replace(/-/g, '+').replace(/_/g, '/')), (c) => c.charCodeAt(0));
    const spki = new Uint8Array((await crypto.subtle.exportKey('spki', this.keys.publicKey)) as ArrayBuffer);
    return { authData: b64url(join(auth, new Uint8Array(16), new Uint8Array([0, id.length]), id)), clientData: b64url(client), publicKey: b64url(spki) };
  }

  /** `navigator.credentials.get`. */
  async get(challenge: string, t: PasskeyTweak = {}) {
    const { client, auth } = await this.parts('webauthn.get', challenge, 0x05, t);
    const text = join(auth, await sha(client)) as Uint8Array<ArrayBuffer>;
    const sig = new Uint8Array(await crypto.subtle.sign(this.rsa ? { name: 'RSASSA-PKCS1-v1_5' } : { name: 'ECDSA', hash: 'SHA-256' }, this.keys.privateKey, text));
    return { id: this.id, authData: b64url(auth), clientData: b64url(client), signature: b64url(this.rsa ? sig : der(sig)) };
  }

  /** The header a confirmed change carries. */
  async header(challenge: string, t: PasskeyTweak = {}): Promise<Record<string, string>> {
    const a = await this.get(challenge, t);
    return { 'Openote-Passkey': [a.id, a.authData, a.clientData, a.signature].join('.') };
  }
}

/** r and s as browsers give them: DER, without leading zeros, and with one where the first bit is set. */
function der(raw: Uint8Array): Uint8Array {
  const int = (v: Uint8Array): number[] => {
    let i = 0;
    while (i < v.length - 1 && v[i] === 0) i++;
    const b = [...v.subarray(i)];
    if (b[0]! & 0x80) b.unshift(0);
    return [2, b.length, ...b];
  };
  const body = [...int(raw.subarray(0, 32)), ...int(raw.subarray(32))];
  return new Uint8Array([0x30, body.length, ...body]);
}
