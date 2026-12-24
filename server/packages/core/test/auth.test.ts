import { describe, expect, it } from 'vitest';
import { vectors } from './vectors.js';
import { checkSignedRequest, parseSignatureHeader, sessionText, verifyEd25519 } from '../src/auth/sign.js';
import { makeToken, parseSessionKeys, readToken } from '../src/auth/token.js';
import { checkDigit, CODE_ALPHABET, newRecoveryCode, newShortCode, normaliseShortCode } from '../src/auth/codes.js';
import { b64url, fromB64url, utf8 } from '../src/auth/bytes.js';

describe('signed requests (vectors/15/signatures.json)', () => {
  const v = vectors('signatures.json');
  const pub = fromB64url(v.publicKey)!;
  for (const c of v.requests) {
    it(`${c.name}: ${c.valid ? 'accepted' : 'refused'}`, async () => {
      const header = parseSignatureHeader(c.header)!;
      expect(header).not.toBeNull();
      const r = await checkSignedRequest({
        origin: c.checkOrigin ?? v.origin,
        method: c.method,
        pathAndQuery: c.path,
        body: utf8(c.body),
        header,
        publicKey: pub,
        now: c.serverTime ?? c.time,
      });
      // A time outside the window is told apart as 'clock' inside the server; on the wire it is
      // still bad_signature (with the server's time added), which is what the vectors give.
      const wire = r === 'clock' ? 'bad_signature' : r;
      expect(wire).toBe(c.valid ? null : c.error);
      if (c.serverTime !== undefined && Math.abs(c.serverTime - c.time) > 60_000) expect(r).toBe('clock');
    });
  }
  it('session challenge signature', async () => {
    expect(await verifyEd25519(pub, utf8(sessionText(v.origin, v.session.nonce)), fromB64url(v.session.signature)!)).toBe(true);
    expect(await verifyEd25519(pub, utf8(sessionText('https://other.example', v.session.nonce)), fromB64url(v.session.signature)!)).toBe(false);
  });
  it('refuses malformed headers', () => {
    for (const h of [null, '', 't=1,d=x,s=y', 't=abc,d=0198f3c2-0000-7000-8000-00000000d001,s=' + 'A'.repeat(86)]) expect(parseSignatureHeader(h)).toBeNull();
  });
});

describe('tokens (vectors/15/tokens.json)', () => {
  const v = vectors('tokens.json');
  const keys = parseSessionKeys(`k1:${v.keys.k1}`)!;
  for (const c of v.cases) {
    it(`${c.name}: ${c.valid ? 'accepted' : 'refused'}`, async () => {
      const p = await readToken(keys, c.token, c.now);
      const ok = p !== null && p.g >= c.orgGeneration;
      expect(ok).toBe(c.valid);
    });
  }
  it('makes the same token as the vector', async () => {
    const c = v.cases[0];
    const { k: _k, ...rest } = c.payload;
    expect(await makeToken(keys, rest)).toBe(c.token);
  });
  it('rotation: an old key still verifies, the new one signs', async () => {
    const old = parseSessionKeys(`k1:${v.keys.k1}`)!;
    const rotated = parseSessionKeys(`k2:${b64url(new Uint8Array(32).fill(7))},k1:${v.keys.k1}`)!;
    expect(await readToken(rotated, v.cases[0].token, v.cases[0].now)).not.toBeNull();
    const t = await makeToken(rotated, { d: 'd', p: 'p', r: 'member', iat: 1, exp: 2, g: 1 });
    expect(JSON.parse(atob(t.split('.')[1]!.replace(/-/g, '+').replace(/_/g, '/'))).k).toBe('k2');
    expect(await readToken(old, t, 1)).toBeNull();
  });
  it('refuses bad key strings', () => {
    for (const s of [undefined, '', 'k1', 'k1:short', 'bad id!:' + 'A'.repeat(43)]) expect(parseSessionKeys(s)).toBeNull();
  });
});

describe('codes (vectors/15/codes.json)', () => {
  const v = vectors('codes.json');
  for (const c of v.cases) {
    it(`${c.input}`, () => expect(normaliseShortCode(c.input)).toBe(c.valid ? c.normal : null));
  }
  it('the check digit catches every single wrong digit and every neighbouring swap', () => {
    for (let n = 0; n < 1_000_000; n += 9973) {
      const six = String(n).padStart(6, '0');
      const c = six + checkDigit(six);
      for (let i = 0; i < 7; i++) {
        for (let d = 0; d < 10; d++) {
          const t = c.slice(0, i) + d + c.slice(i + 1);
          expect(normaliseShortCode(t)).toBe(t === c ? c : null);
        }
        const swapped = c.slice(0, i) + (c[i + 1] ?? '') + c[i] + c.slice(i + 2);
        if (swapped !== c) expect(normaliseShortCode(swapped)).toBeNull();
      }
    }
  });
  it('makes six even digits and a check digit that catches a wrong or swapped digit', () => {
    const counts = new Map<string, number>();
    for (let i = 0; i < 2000; i++) {
      const c = newShortCode();
      expect(c).toMatch(/^\d{7}$/);
      expect(normaliseShortCode(c)).toBe(c);
      for (const ch of c.slice(0, 6)) counts.set(ch, (counts.get(ch) ?? 0) + 1);
    }
    expect(counts.size).toBe(10);
    for (const n of counts.values()) expect(n).toBeGreaterThan(12000 / 10 * 0.7);
    expect(newRecoveryCode()).toMatch(new RegExp(`^[${CODE_ALPHABET}]{24}$`));
  });
});

describe('base64url', () => {
  it('round-trips and refuses non-canonical input', () => {
    const b = new Uint8Array([0, 1, 250, 255]);
    expect(fromB64url(b64url(b))).toEqual(b);
    expect(fromB64url('AB+/')).toBeNull();
    expect(fromB64url('AAA')).not.toBeNull();
    expect(fromB64url('AAB')).toBeNull(); // stray bits
  });
});
