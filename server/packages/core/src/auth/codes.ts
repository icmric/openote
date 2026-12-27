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

// Damm's check digit: one wrong digit, or two neighbours swapped, never passes. The table is public and
// a digit worked out from the other six adds nothing to guess, so there are still a million codes.
const DAMM = ['0317598642', '7092154863', '4206871359', '1750983426', '6123045978', '3674209581', '5869720134', '8945362017', '9438617205', '2581436790'];
const damm = (digits: string): number => [...digits].reduce((row, d) => Number(DAMM[row]![Number(d)]), 0);
export const checkDigit = (six: string): string => String(damm(six));

/**
 * Six random digits and a check digit, shown `482 9167` (owner, 24 Dec 2026): a mistyped code is caught
 * before it counts as a guess. Codes made before were 6 digits, or 8 characters, and still work.
 */
export const newShortCode = (): string => {
  const six = randomFrom('0123456789', 6);
  return six + checkDigit(six);
};
/**
 * Eight characters from the alphabet, shown `ABCD-EFGH` (about 40 bits), for the codes that sign a
 * device or an administrator in with no one to approve it. Owner, 22 Dec: more for higher risk.
 */
export const newLongCode = (): string => randomFrom(CODE_ALPHABET, 8);
/** 24 characters from the alphabet, shown as six groups of four. */
export const newRecoveryCode = (): string => randomFrom(CODE_ALPHABET, 24);
export const newLinkToken = (): string => b64url(randomBytes(32));

const SHORT = new RegExp(`^(\\d{3}[- ]?\\d{3,4}|[${CODE_ALPHABET}]{4}[- ]?[${CODE_ALPHABET}]{4})$`);
/** Accepts any case and one `-` or space; returns the digits (or an 8-character code), or null, also when the check digit is wrong. */
export function normaliseShortCode(input: string): string | null {
  const up = input.trim().toUpperCase();
  if (!SHORT.test(up)) return null;
  const c = up.replace(/[- ]/, '');
  return c.length === 7 && damm(c) !== 0 ? null : c;
}
export const showShortCode = (c: string): string => (c.length <= 7 ? `${c.slice(0, 3)} ${c.slice(3)}` : `${c.slice(0, 4)}-${c.slice(4)}`);

const RECOVERY = new RegExp(`^[${CODE_ALPHABET}]{24}$`);
/** A recovery code as typed, in its one true form; null when it cannot be one. */
export function normaliseRecoveryCode(input: string): string | null {
  const s = input.toUpperCase().replace(/[\s-]/g, '');
  return RECOVERY.test(s) ? s : null;
}
export const showRecoveryCode = (c: string): string => c.match(/.{4}/g)!.join('-');
