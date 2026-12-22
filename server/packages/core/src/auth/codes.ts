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

/** Six digits, shown `482 916` (Eric, 20 Dec). Codes made before this were 8 characters and still work. */
export const newShortCode = (): string => randomFrom('0123456789', 6);
/**
 * Eight characters from the alphabet, shown `ABCD-EFGH` (about 40 bits), for the codes that sign a
 * device or an administrator in with no one to approve it. Owner, 22 Dec: more for higher risk.
 */
export const newLongCode = (): string => randomFrom(CODE_ALPHABET, 8);
/** 24 characters from the alphabet, shown as six groups of four. */
export const newRecoveryCode = (): string => randomFrom(CODE_ALPHABET, 24);
export const newLinkToken = (): string => b64url(randomBytes(32));

const SHORT = new RegExp(`^(\\d{3}[- ]?\\d{3}|[${CODE_ALPHABET}]{4}[- ]?[${CODE_ALPHABET}]{4})$`);
/** Accepts any case and one `-` or space; returns the 6 digits (or an older 8-character code), or null. */
export function normaliseShortCode(input: string): string | null {
  const up = input.trim().toUpperCase();
  return SHORT.test(up) ? up.replace(/[- ]/, '') : null;
}
export const showShortCode = (c: string): string => (c.length === 6 ? `${c.slice(0, 3)} ${c.slice(3)}` : `${c.slice(0, 4)}-${c.slice(4)}`);

const RECOVERY = new RegExp(`^[${CODE_ALPHABET}]{24}$`);
export function normaliseRecoveryCode(input: string): string | null {
  const s = input.toUpperCase().replace(/[\s-]/g, '');
  return RECOVERY.test(s) ? s : null;
}
export const showRecoveryCode = (c: string): string => c.match(/.{4}/g)!.join('-');
