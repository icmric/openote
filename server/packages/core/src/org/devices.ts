// A person's own devices (docs/server/28-your-devices.md): putting two devices in touch, letting one in by
// its key, and the messages they leave for each other.
//
// The server is not trusted with any of it. Of the code a person types it is given the first three letters,
// which only find the waiting device; the two devices prove the rest to each other in messages it passes on
// and cannot read. What it does decide is what it always has: whether this person may add a device here.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { fromB64url, sameBytes } from '../auth/bytes.js';
import type { OrgActor } from './actor.js';
import { bodyOf, type Call, type Who } from './gate.js';
import { deviceCheck, deviceHit, guesser } from './guessers.js';
import { DEVICE_CODE_MS, makeCode } from './identity.js';
import { maySelfAdd, nextReplaces } from './manage.js';
import { Q } from './queries.js';
import type { CodeRow, DeviceRow, PairingRow, PairingTryRow } from './rows.js';

/** Tries at one code, whoever makes them. The devices count them too, for a server that does not. */
export const PAIRING_TRIES = 3;
/** Messages in one try, both ways: the real exchange takes seven. */
const TRY_MESSAGES = 12;
/** One try at a time: a second waits until the first is given up, or this long. */
const TRY_MS = 5 * 60_000;
/** How long a device that was let in has to join. */
export const GRANT_MS = 24 * 3_600_000;
export const MAIL_MS = 14 * 24 * 3_600_000;
/** Messages waiting for one device, and from one device among them. */
export const MAIL_MAX = 200;
export const MAIL_FROM_MAX = 50;

const pairKey = (id: string) => `pair:${id}`;
const after = (call: Call) => Math.max(0, Number(call.url.searchParams.get('after') ?? '0') || 0);

// ---------------------------------------------------------------- clean-up

function drop(a: OrgActor, pairing: string): void {
  const sql = a.env.sql;
  sql.run(Q.tryMessagesDelete, pairing);
  sql.run(Q.triesEnd, pairing); // kept a while, so the new device is told it is over
  sql.run(Q.pairingDelete, pairing);
  a.wake(pairKey(pairing));
}

/** Ends what has run out, and with `device` that device's own waiting code. */
export function prune(a: OrgActor, device = ''): void {
  const now = a.env.clock.now();
  for (const p of a.env.sql.all<{ id: string }>(Q.pairingsGone, now, device)) drop(a, p.id);
  a.env.sql.run(Q.triesPrune, now - 4 * DEVICE_CODE_MS);
  a.env.sql.run(Q.ownMailPrune, now - MAIL_MS);
}

/** A device was signed out: what its person had under way ends, and nothing is kept for it or from it. */
export function endDevice(a: OrgActor, person: string, device: string): void {
  for (const p of a.env.sql.all<{ id: string }>(Q.pairingsOfPerson, person)) drop(a, p.id);
  a.env.sql.run(Q.ownMailOfDevice, device, device);
}

// ---------------------------------------------------------------- the device already here

/** `POST /me/pairings`: waits for this person's next device under the first letters of the code. */
export function open(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const { locator } = bodyOf<{ locator: string }>(call, 'http', 'pairingOpen');
  maySelfAdd(a, w);
  prune(a, w.device.id); // one at a time: a new code ends the last
  const id = crypto.randomUUID();
  const expires = a.env.clock.now() + DEVICE_CODE_MS;
  // Taken by someone else waiting right now: the app makes another code.
  if (a.env.sql.run(Q.pairingInsert, id, locator, w.person.id, w.device.id, expires).changes === 0) return json({ taken: true });
  const r = nextReplaces(a, w, w.person.id);
  return json({ id, expires, replaces: r ? { device: r.id, label: r.label } : null }, 201);
}

function mine(a: OrgActor, call: Call, id: string): PairingRow | null {
  const p = a.env.sql.one<PairingRow>(Q.pairingGet, id);
  return p && p.device_id === call.who!.device.id && p.expires_at > a.env.clock.now() ? p : null;
}

const messages = (a: OrgActor, tryId: string, from: number, side: 'old' | 'new') =>
  a.env.sql.all<{ n: number; side: string; body: string }>(Q.tryMessages, tryId, from).filter((m) => m.side === side).map((m) => ({ n: m.n, body: m.body }));

/** `GET /me/pairings/:id`: the try under way and what the new device has said since `after`. */
export async function oldRead(a: OrgActor, call: Call, id: string): Promise<Response> {
  const read = () => {
    const p = mine(a, call, id);
    if (!p) return { state: 'closed' as const };
    const t = a.env.sql.one<PairingTryRow>(Q.tryOpen, id);
    // `after` counts within one try: a new one is read from its start.
    const same = t && call.url.searchParams.get('try') === t.id;
    return { state: 'open' as const, try: t ? { id: t.id, device: t.device_id } : null, messages: t ? messages(a, t.id, same ? after(call) : 0, 'new') : [] };
  };
  let r = read();
  if (r.state === 'open' && r.messages.length === 0 && (r.try?.id ?? '') === (call.url.searchParams.get('try') ?? '') && (await a.waitFor(pairKey(id), call))) r = read();
  return json(r);
}

function say(a: OrgActor, t: PairingTryRow, side: 'old' | 'new', text: string): void {
  const n = Number(a.env.sql.one<{ n: number }>(Q.tryMessageCount, t.id)!.n);
  if (n >= TRY_MESSAGES) fail('too_large', 'too many messages');
  a.env.sql.run(Q.tryMessageInsert, t.id, n + 1, side, text);
  a.wake(pairKey(t.pairing_id));
}

/** `POST /me/pairings/:id`: a message for the try, or the end of it (`close`). */
export function oldSend(a: OrgActor, call: Call, id: string): Response {
  const b = bodyOf<{ try: string; body?: string; close?: boolean }>(call, 'http', 'pairingSend');
  const p = mine(a, call, id);
  const t = a.env.sql.one<PairingTryRow>(Q.tryGet, b.try);
  if (!p || !t || t.pairing_id !== p.id || t.state !== 'open') fail('not_found', 'no such try');
  if (b.body !== undefined) say(a, t!, 'old', b.body);
  if (b.close) {
    a.env.sql.run(Q.tryClose, t!.id);
    a.wake(pairKey(id));
    if (p!.tries >= PAIRING_TRIES) drop(a, id);
  }
  return json({ ok: true });
}

/** `DELETE /me/pairings/:id`: ends a code that is being shown. */
export function close(a: OrgActor, call: Call, id: string): Response {
  if (mine(a, call, id)) drop(a, id);
  return json({ ok: true });
}

// ---------------------------------------------------------------- the new device

/** `POST /pair`: the first letters of the code, and the first message for the device waiting behind them. */
export async function begin(a: OrgActor, call: Call): Promise<Response> {
  a.requireActive();
  const b = bodyOf<{ locator: string; device: string; publicKey: string; body: string }>(call, 'http', 'pairBegin');
  const key = fromB64url(b.publicKey)!;
  if (call.signer!.device !== b.device || !sameBytes(call.signer!.publicKey, key)) fail('bad_signature', 'signed with another key');
  const sql = a.env.sql;
  // Counted as any wrong code is, so nobody can look for waiting devices.
  const g = await guesser(a, call);
  deviceCheck(a, g);
  a.lookupRate(call.ip, 'check');
  prune(a);
  const p = sql.one<PairingRow>(Q.pairingByLocator, b.locator);
  if (!p) {
    a.lookupRate(call.ip, 'hit');
    deviceHit(a, g, call.ip);
    fail('not_found', 'no such code');
  }
  // On the server already: fine for the same person's device with the same key (the two only get to know
  // each other, and nothing here lets it in twice), and for nobody else.
  const known = sql.one<DeviceRow>(Q.deviceGet, b.device);
  if (known && known.revoked_at === null && (known.person_id !== p!.person_id || !sameBytes(known.public_key, key))) fail('forbidden', 'already signed in here', { reason: 'signed_in' });
  const busy = sql.one<PairingTryRow>(Q.tryOpen, p!.id);
  if (busy) {
    if (busy.device_id !== b.device && a.env.clock.now() - busy.created_at < TRY_MS) fail('busy', 'another device is using this code', { retryAfter: 30, reason: 'pairing' });
    sql.run(Q.tryClose, busy.id);
  }
  if (p!.tries >= PAIRING_TRIES) {
    drop(a, p!.id);
    fail('code_closed', 'closed', { reason: 'closed' });
  }
  const id = crypto.randomUUID();
  sql.tx(() => {
    sql.run(Q.pairingTried, p!.id);
    sql.run(Q.tryInsert, id, p!.id, b.device, key, a.env.clock.now());
    say(a, sql.one<PairingTryRow>(Q.tryGet, id)!, 'new', b.body);
  });
  return json({ id, left: PAIRING_TRIES - p!.tries - 1 }, 201);
}

function ownTry(a: OrgActor, call: Call, id: string): PairingTryRow {
  const t = a.env.sql.one<PairingTryRow>(Q.tryGet, id);
  if (!t || t.device_id !== call.signer!.device || !sameBytes(t.public_key, call.signer!.publicKey)) fail('not_found');
  return t!;
}

const live = (a: OrgActor, t: PairingTryRow): boolean =>
  t.state === 'open' && (a.env.sql.one<PairingRow>(Q.pairingGet, t.pairing_id)?.expires_at ?? 0) > a.env.clock.now();

/** `GET /pair/:id`: the new device waits for what the old one says. */
export async function newRead(a: OrgActor, call: Call, id: string): Promise<Response> {
  const t = ownTry(a, call, id);
  const read = () => {
    // The try is gone with its code once that is closed.
    const now = a.env.sql.one<PairingTryRow>(Q.tryGet, id);
    return { state: now && live(a, now) ? 'open' : 'closed', messages: messages(a, id, after(call), 'old') };
  };
  let r = read();
  if (r.state === 'open' && r.messages.length === 0 && (await a.waitFor(pairKey(t.pairing_id), call))) r = read();
  return json(r);
}

/** `POST /pair/:id`: the new device answers. */
export function newSend(a: OrgActor, call: Call, id: string): Response {
  const b = bodyOf<{ body: string }>(call, 'http', 'pairSay');
  const t = ownTry(a, call, id);
  if (!live(a, t)) fail('code_closed', 'closed', { reason: 'closed' });
  say(a, t, 'new', b.body);
  return json({ ok: true });
}

/** `DELETE /pair/:id`: the new device stops asking. */
export function giveUp(a: OrgActor, call: Call, id: string): Response {
  const t = ownTry(a, call, id);
  a.env.sql.run(Q.tryClose, t.id);
  a.wake(pairKey(t.pairing_id));
  return json({ ok: true });
}

// ---------------------------------------------------------------- letting one in

/**
 * `POST /me/grants`: this person's device with this very key may join as them, once, in the next day.
 * It is a device code nobody is shown, tied to the key, so every rule of joining stays in one place.
 */
export async function grant(a: OrgActor, call: Call): Promise<Response> {
  const w: Who = call.who!;
  const b = bodyOf<{ device: string; publicKey: string; replaces: string | null }>(call, 'http', 'grant');
  maySelfAdd(a, w);
  const r = nextReplaces(a, w, w.person.id);
  // At the limit, only once the person has seen which device is signed out.
  if ((r?.id ?? null) !== b.replaces) fail('confirm_required', 'another device is signed out', { reason: 'replaces', device: r?.id ?? null, label: r?.label ?? null });
  const sql = a.env.sql;
  const m = await makeCode(a, call.origin, { scope: 'device', personId: w.person.id, replacesDevice: r?.id ?? null, ttl: GRANT_MS, by: w.person.id });
  sql.tx(() => {
    sql.run(Q.codesEndBoundTo, b.device, w.person.id); // the newest answer is the one that counts
    sql.run(Q.codeBind, b.device, fromB64url(b.publicKey)!, m.row.id);
  });
  a.audit(w.person, w.device.id, 'device.code', `person:${w.person.id}`, { code: m.row.id, for: b.device });
  return json({ expires: m.row.expires_at }, 201);
}

/** What lets this device in, by the key it signed with. */
export function grantFor(a: OrgActor, device: string, key: Uint8Array): CodeRow {
  const c = a.env.sql.all<CodeRow>(Q.codeBoundTo, device).find((r) => sameBytes(r.bound_key!, key));
  return c ?? fail('not_found', 'not let in');
}

// ---------------------------------------------------------------- messages between a person's own devices

/** `GET /me/mail`: waits for messages from this person's other devices. */
export async function mailRead(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  prune(a);
  const items = () => a.env.sql.all<{ id: number; from_device: string; body: string; created_at: number }>(Q.ownMailFor, w.device.id).map((m) => ({ id: m.id, from: m.from_device, body: m.body, at: m.created_at }));
  let r = items();
  if (r.length === 0 && (await a.waitFor(`mail:${w.device.id}`, call))) r = items();
  return json({ items: r });
}

/** `POST /me/mail`: a sealed message to another device of the same person. */
export function mailSend(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const b = bodyOf<{ to: string; body: string }>(call, 'http', 'ownMail');
  const sql = a.env.sql;
  const to = sql.one<DeviceRow>(Q.deviceGet, b.to);
  // Only between one person's own devices, and never to a browser.
  if (!to || to.person_id !== w.person.id || to.revoked_at !== null || to.platform === 'web' || to.id === w.device.id) fail('not_found', 'no such device');
  sql.run(Q.ownMailPrune, a.env.clock.now() - MAIL_MS);
  const waiting = Number(sql.one<{ n: number }>(Q.ownMailCount, b.to)!.n);
  const fromHere = Number(sql.one<{ n: number }>(Q.ownMailCountFrom, b.to, w.device.id)!.n);
  if (waiting >= MAIL_MAX || fromHere >= MAIL_FROM_MAX) fail('over_limit', 'too many messages waiting', { reason: 'mail' });
  sql.run(Q.ownMailInsert, b.to, w.device.id, b.body, a.env.clock.now());
  a.wake(`mail:${b.to}`);
  return json({ ok: true }, 201);
}

/** `DELETE /me/mail/:id`: a message has been read, so it goes. */
export function mailTake(a: OrgActor, call: Call, id: string): Response {
  a.env.sql.run(Q.ownMailTake, Number(id) || 0, call.who!.device.id);
  return json({ ok: true });
}
