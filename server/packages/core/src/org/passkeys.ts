// Passkeys for managing the server in a browser (docs/server/31 §2): save one, sign in with it, and use it again for
// each big change. A change is tied to its passkey by the challenge, which the server keeps with the method, the path
// and a hash of the body, for one use within five.
import { b64url, hex, randomBytes, sha256, utf8 } from '../auth/bytes.js';
import { challengeIn, readCreated, rpIdOf, verifyAssertion, type Assertion, type Created } from '../auth/passkey.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import type { OrgActor } from './actor.js';
import { bodyOf, isAdmin, type Call, type Who } from './gate.js';
import { confirmed } from './manage.js';
import { can, mayActOn } from './permissions.js';
import * as panel from './panel.js';
import { Q } from './queries.js';
import type { PasskeyRow, PersonRow } from './rows.js';

/** Long enough to fetch a phone and scan the browser's code with it. The page waits as long. */
const ASK_MS = 5 * 60_000;
/** How long after signing in with a code from the app a browser may save a passkey on that code's word. */
export const FRESH_MS = 10 * 60_000;
const EACH = 10;
const SAVE = 'save';
const SIGN_IN = 'sign-in';
/** Anyone may ask to sign in, so the open questions have a ceiling of their own. */
const SIGN_INS_OPEN_MAX = 20_000;
const SIGN_INS_PER_NETWORK_HOUR = 300;
/** Kept apart from what a signed-in browser of that id is being asked, which asking here must never push out. */
const joining = (device: string): string => `join:${device}`;

const now = (a: OrgActor) => a.env.clock.now();

/** A person's passkeys that work at this address. */
const usable = (a: OrgActor, person: string, origin: string) => a.env.sql.all<PasskeyRow>(Q.passkeysOfPerson, person).filter((k) => k.rp_id === rpIdOf(origin));

function ask(a: OrgActor, device: string, purpose: string): string {
  const nonce = b64url(randomBytes(32));
  a.env.sql.run(Q.passkeyAskPrune, now(a));
  a.env.sql.run(Q.passkeyAskTrim, device, device);
  a.env.sql.run(Q.passkeyAskInsert, nonce, device, purpose, now(a) + ASK_MS);
  return nonce;
}

/** `POST /session/challenge` with `passkey`: what a saved passkey signs to sign a browser in. */
export function askToSignIn(a: OrgActor, call: Call, device: string): Response {
  a.rate('passkey', call.ip, 'hit', SIGN_INS_PER_NETWORK_HOUR);
  a.env.sql.run(Q.passkeyAskPrune, now(a));
  if (a.env.sql.one<{ n: number }>(Q.passkeyAskCount, SIGN_IN)!.n >= SIGN_INS_OPEN_MAX) fail('rate_limited', 'busy', { retryAfter: 60 });
  return json({ nonce: ask(a, joining(device), SIGN_IN), expires: now(a) + ASK_MS });
}

/** Takes the challenge `clientData` answers, once; null when it was not asked of this device for this purpose. */
function take(a: OrgActor, device: string, purpose: string, clientData: string): string | null {
  const nonce = challengeIn(clientData);
  return nonce && a.env.sql.one(Q.passkeyAskTake, nonce, device, purpose, now(a)) ? nonce : null;
}

async function use(a: OrgActor, origin: string, nonce: string, k: PasskeyRow | undefined, b: Assertion): Promise<boolean> {
  if (!k || k.rp_id !== rpIdOf(origin)) return false;
  const count = await verifyAssertion(origin, nonce, { spki: k.public_key, count: k.count }, b);
  if (count === null) return false;
  // Removed, or used elsewhere with a later count, while this was being checked.
  return !!a.env.sql.one(Q.passkeyUsed, count, now(a), k.id, k.count);
}

/** The header a confirmed change carries: the four parts of the passkey's answer, in this order. */
export const PASSKEY_HEADER = 'Openote-Passkey';
function readHeader(h: string): Assertion | null {
  const p = h.length <= 8192 ? h.split('.') : [];
  return p.length === 4 && p.every((x) => /^[A-Za-z0-9_-]+$/.test(x)) ? { id: p[0]!, authData: p[1]!, clientData: p[2]!, signature: p[3]! } : null;
}

/** Lets a big change through only with a passkey's answer to a challenge made for that very change. */
export async function confirm(a: OrgActor, req: Request, call: Call, w: Who): Promise<void> {
  const purpose = `${req.method}\n${call.url.pathname}${call.url.search}\n${hex(await sha256(call.body))}`;
  const keys = usable(a, w.person.id, call.origin);
  const given = readHeader(req.headers.get(PASSKEY_HEADER) ?? '');
  if (given) {
    const nonce = take(a, w.device.id, purpose, given.clientData);
    if (nonce && (await use(a, call.origin, nonce, keys.find((k) => k.id === given.id), given))) return;
  }
  // None saved: there is nothing to answer a challenge with, and the page offers to save one.
  const extra = keys.length ? { challenge: ask(a, w.device.id, purpose), passkeys: keys.map((k) => k.id) } : { passkeys: [] };
  fail('forbidden', 'needs the passkey', { reason: 'passkey_required', ...extra });
}

/** `POST /me/passkeys/start`: what the browser needs to make a passkey. */
export function start(a: OrgActor, call: Call): Response {
  const w = call.who!;
  const p = w.person;
  // Said before the browser makes one, so none is left on the device that the server would not keep.
  const here = panel.of(a, w.device.id);
  if (here && !panel.maySaveFirst(a, here) && !usable(a, p.id, call.origin).length) fail('forbidden', 'needs a new code', { reason: 'passkey_required', passkeys: [] });
  return json({
    challenge: ask(a, w.device.id, SAVE),
    rp: { id: rpIdOf(call.origin), name: a.org().name },
    user: { id: b64url(utf8(p.id)), name: p.email ?? p.name, displayName: p.name },
    exclude: usable(a, p.id, call.origin).map((k) => k.id),
  });
}

/** `POST /me/passkeys`: keeps a new passkey. The gate let it through on a fresh code from the app, or an existing passkey. */
export async function save(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  const b = bodyOf<Created & { label?: string }>(call, 'http', 'passkeyRequest');
  if (!panel.of(a, w.device.id)) fail('forbidden', 'only a browser that manages the server', { reason: 'panel_only' });
  const nonce = take(a, w.device.id, SAVE, b.clientData);
  const made = nonce ? await readCreated(call.origin, nonce, b) : null;
  if (!made) return fail('bad_request', 'not a passkey for this server', { reason: 'passkey' });
  const sql = a.env.sql;
  if (sql.one(Q.passkeyGet, made.id)) fail('forbidden', 'already saved', { reason: 'passkey_known' });
  if (sql.all(Q.passkeysOfPerson, w.person.id).length >= EACH) fail('forbidden', 'too many passkeys', { reason: 'passkey_limit', limit: EACH });
  const t = now(a);
  sql.tx(() => {
    sql.run(Q.passkeyInsert, made!.id, w.person.id, made!.spki, rpIdOf(call.origin), made!.count, b.label?.trim() || 'Browser', t, t);
    // One code from the app is good for one passkey.
    sql.run(Q.panelFreshUsed, w.device.id);
  });
  a.audit(w.person, w.device.id, 'passkey.add', `person:${w.person.id}`, { label: b.label?.trim() || 'Browser' });
  return json({ id: made.id }, 201);
}

/** Who a passkey signs in, for `POST /join` with `panel` and `passkey`. The challenge is `askToSignIn`'s. */
export async function whoSignsIn(a: OrgActor, call: Call, device: string, b: Assertion): Promise<{ person: PersonRow; key: string }> {
  const nonce = take(a, joining(device), SIGN_IN, b.clientData);
  const k = a.env.sql.one<PasskeyRow>(Q.passkeyGet, b.id);
  const ok = nonce && (await use(a, call.origin, nonce, k, b));
  if (!ok) fail('not_found', 'no such passkey', { reason: 'passkey' });
  return { person: a.env.sql.one<PersonRow>(Q.personGet, k!.person_id)!, key: k!.id };
}

/** `DELETE /org/people/:id/passkeys/:key`: one's own, or someone's this person may act on. Signs out the browsers it signed in. */
export function remove(a: OrgActor, call: Call, personId: string, id: string): Response {
  const w = call.who!;
  const k = a.env.sql.one<PasskeyRow>(Q.passkeyGet, id);
  const owner = a.env.sql.one<PersonRow>(Q.personGet, personId);
  if (personId !== w.person.id && !can(a, w.person, 'people.manage')) fail('forbidden', 'needs people.manage', { reason: 'role' });
  if (!k || !owner || k.person_id !== personId) return fail('not_found');
  if (owner.id !== w.person.id) {
    if (!mayActOn(a, w, owner)) fail('forbidden', 'they can do more than you', { reason: 'outranked' });
    if (isAdmin({ person: owner })) confirmed(call, owner.name);
  }
  a.env.sql.tx(() => {
    a.env.sql.run(Q.passkeyDelete, id);
    panel.endSignedInBy(a, id, w.device.id);
  });
  a.audit(w.person, w.device.id, 'passkey.remove', `person:${personId}`, { label: k.label });
  return json({ removed: id });
}

/** For `GET /org/panels`: every passkey to an admin, a person's own to anyone else. */
export const listed = (a: OrgActor, w: Who) =>
  a.env.sql
    .all<PasskeyRow & { name: string }>(Q.passkeysAll)
    .filter((k) => isAdmin(w) || k.person_id === w.person.id)
    .map((k) => ({ id: k.id, person: k.person_id, name: k.name, label: k.label, created: k.created_at, lastUsed: k.used_at }));
