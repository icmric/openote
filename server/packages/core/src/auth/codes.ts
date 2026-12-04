// Join codes, link tokens and recovery codes (02 §3.4, spec 15 §2.1, 05 §7).
import { b64url, randomBytes } from './bytes.js';

export const CODE_ALPHABET = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

/** Uniform random characters from the alphabet (rejection sampling: no letter is likelier). */
function randomFrom(alphabet: string, n: number): string {
  const limit = 256 - (256 % alphabet.length);
  let out = '';
  while (out.length < n) {
    for (const b of randomBytes(n * 2)) {
      if (b < limit && out.length < n) out += alphabet[b % alphabet.length];
    }
  }
  return out;
}

export const newShortCode = (): string => randomFrom(CODE_ALPHABET, 8);
/** 24 characters from the alphabet, shown as six groups of four. */
export const newRecoveryCode = (): string => randomFrom(CODE_ALPHABET, 24);
export const newLinkToken = (): string => b64url(randomBytes(32));

const SHORT = new RegExp(`^[${CODE_ALPHABET}]{4}[- ]?[${CODE_ALPHABET}]{4}$`);
/** Accepts any case and one `-` or space; returns the 8 characters, or null. */
export function normaliseShortCode(input: string): string | null {
  const up = input.trim().toUpperCase();
  return SHORT.test(up) ? up.replace(/[- ]/, '') : null;
}
export const showShortCode = (c: string): string => `${c.slice(0, 4)}-${c.slice(4)}`;

const RECOVERY = new RegExp(`^[${CODE_ALPHABET}]{24}$`);
export function normaliseRecoveryCode(input: string): string | null {
  const s = input.toUpperCase().replace(/[\s-]/g, '');
  return RECOVERY.test(s) ? s : null;
}
export const showRecoveryCode = (c: string): string => c.match(/.{4}/g)!.join('-');
