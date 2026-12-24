// A device that keeps trying wrong codes (10 §3.4): the app signs every try, so the server can stop that
// device alone, for longer than it stops a network, and tell the admins which one it was. It is known by
// its key and not by the id it gives, so nobody can get someone else's device blocked.
import { hex, sha256 } from '../auth/bytes.js';
import { fail } from '../http/errors.js';
import { oneLine } from '../util/one-line.js';
import { networkOf, type OrgActor } from './actor.js';
import type { Call } from './gate.js';
import { Q } from './queries.js';
import type { DeviceRow, PersonRow } from './rows.js';

/** Wrong codes one device may try in a day, and how long it is then blocked from the last of them. */
export const DEVICE_TRIES = 10;
export const DEVICE_BLOCK_MS = 86_400_000;

const PLATFORMS = ['windows', 'macos', 'linux', 'android', 'ios', 'web'];

export interface Guesser {
  /** From its key: 32 hex digits. */
  key: string;
  /** The device's id when it is signed in here: the log can name its person, and only it is counted, not its network. */
  device: string | null;
  label: string;
  platform: string | null;
}

/** The device that signed this try. */
export async function guesser(a: OrgActor, call: Call): Promise<Guesser> {
  const key = hex(await sha256(call.signer!.publicKey)).slice(0, 32);
  const d = a.env.sql.one<DeviceRow>(Q.deviceGet, call.signer!.device);
  const mine = d && d.revoked_at === null && a.env.sql.one<PersonRow>(Q.personGet, d.person_id)?.status === 'active' ? d : null;
  const b = call.json<{ label?: unknown; platform?: unknown }>();
  const said = (v: unknown) => (typeof v === 'string' ? v : '');
  const platform = mine ? String(mine.platform) : said(b.platform);
  return { key, device: mine?.id ?? null, label: oneLine(mine ? (mine.label as string | null) : said(b.label)), platform: PLATFORMS.includes(platform) ? platform : null };
}

export const guesserKey = (key: string) => `code-device:${key}`;
const rowOf = (a: OrgActor, key: string) => a.env.sql.one<{ window_start: number; count: number }>(Q.rateGet, guesserKey(key));

/** Refuses a device that is blocked. */
export function deviceCheck(a: OrgActor, g: Guesser): void {
  const row = rowOf(a, g.key);
  const now = a.env.clock.now();
  if (!row || row.count < DEVICE_TRIES || now - row.window_start >= DEVICE_BLOCK_MS) return;
  fail('rate_limited', 'too many wrong codes from this device', { retryAfter: Math.ceil((row.window_start + DEVICE_BLOCK_MS - now) / 1000), reason: 'device' });
}

/** Counts a wrong code. The last one allowed starts the block, and is what the admins are told about. */
export function deviceHit(a: OrgActor, g: Guesser, ip: string): void {
  const row = rowOf(a, g.key);
  const now = a.env.clock.now();
  const fresh = !row || now - row.window_start >= DEVICE_BLOCK_MS;
  const count = (fresh ? 0 : row.count) + 1;
  const blocked = count >= DEVICE_TRIES;
  a.env.sql.run(Q.ratePut, guesserKey(g.key), fresh || blocked ? now : row.window_start, count);
  if (blocked) a.audit(null, null, 'join.blocked', `org:${a.org().id}`, { what: 'device', network: networkOf(ip), tries: count, until: now + DEVICE_BLOCK_MS, ...g });
}
