// Locking an organisation archive (docs/server/05 §8, board B8). The archive is a text file of lines,
// one per page, and each line is locked with AES-256-GCM under a key made from the archive key (the
// 24 characters the admin is shown once). The page's place and whether it is the last are part of what
// the lock covers, so a line cannot be moved, repeated in another archive, or cut off without failing.
// Web Crypto only: the same code runs on Node and on Cloudflare Workers.
import { b64url, fromB64url, fromUtf8, utf8 } from '../auth/bytes.js';
import { normaliseRecoveryCode } from '../auth/codes.js';
import { fail } from '../http/errors.js';

export const ARCHIVE_FORMAT = 1;

/** One line of an archive file. */
export interface ArchiveLine {
  openote_archive: number;
  id: string;
  n: number;
  last: boolean;
  iv: string;
  ct: string;
}

async function keyFor(code: string, id: string): Promise<CryptoKey> {
  const c = normaliseRecoveryCode(code);
  if (!c) fail('bad_request', 'That is not an archive key. It has 24 letters and numbers, in groups of four.', { field: 'key' });
  const base = await crypto.subtle.importKey('raw', utf8(c!) as Uint8Array<ArrayBuffer>, 'HKDF', false, ['deriveKey']);
  return crypto.subtle.deriveKey(
    { name: 'HKDF', hash: 'SHA-256', salt: utf8(id) as Uint8Array<ArrayBuffer>, info: utf8('openote-archive-v1') as Uint8Array<ArrayBuffer> },
    base,
    { name: 'AES-GCM', length: 256 },
    false,
    ['encrypt', 'decrypt'],
  );
}

const aad = (id: string, n: number, last: boolean) => utf8(`${id}:${n}:${last ? 1 : 0}`) as Uint8Array<ArrayBuffer>;

/** One page of an archive, locked with its code. */
export async function lockPage(code: string, id: string, n: number, last: boolean, plain: unknown): Promise<ArchiveLine> {
  const key = await keyFor(code, id);
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const ct = new Uint8Array(await crypto.subtle.encrypt({ name: 'AES-GCM', iv, additionalData: aad(id, n, last) }, key, utf8(JSON.stringify(plain)) as Uint8Array<ArrayBuffer>));
  return { openote_archive: ARCHIVE_FORMAT, id, n, last, iv: b64url(iv), ct: b64url(ct) };
}

/** Opens a line. Says plainly when the key is wrong or the line was changed; never returns guessed content. */
export async function openPage(code: string, line: unknown): Promise<{ id: string; n: number; last: boolean; plain: Record<string, unknown> }> {
  const l = line as Partial<ArchiveLine> | null;
  if (!l || typeof l !== 'object' || typeof l.openote_archive !== 'number') fail('bad_request', 'This is not an Openote archive.');
  if (l!.openote_archive! > ARCHIVE_FORMAT) fail('bad_request', 'This archive is from a newer Openote. Update this server first.');
  if (typeof l!.id !== 'string' || l!.id.length > 64 || !Number.isInteger(l!.n) || l!.n! < 0 || typeof l!.last !== 'boolean' || typeof l!.iv !== 'string' || typeof l!.ct !== 'string') fail('bad_request', 'This archive is damaged.');
  const iv = fromB64url(l!.iv!);
  const ct = fromB64url(l!.ct!);
  if (!iv || iv.length !== 12 || !ct || ct.length < 16) fail('bad_request', 'This archive is damaged.');
  const key = await keyFor(code, l!.id!);
  try {
    const plain = await crypto.subtle.decrypt({ name: 'AES-GCM', iv: iv as Uint8Array<ArrayBuffer>, additionalData: aad(l!.id!, l!.n!, l!.last!) }, key, ct as Uint8Array<ArrayBuffer>);
    const obj = JSON.parse(fromUtf8(new Uint8Array(plain)));
    return { id: l!.id!, n: l!.n!, last: l!.last!, plain: obj };
  } catch {
    fail('bad_request', 'That archive key does not open this archive, or the archive was changed.', { field: 'key' });
    throw new Error('unreachable');
  }
}
