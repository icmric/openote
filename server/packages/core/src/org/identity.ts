// Sessions and joining (spec 15 §4.2, §4.3, §5; 02 §3.4, §3.5; 05 §6).
import { orgPublicKey } from './orgkey.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { b64url, fromB64url, randomBytes, sameBytes, sha256, utf8 } from '../auth/bytes.js';
import { sessionText, verifyEd25519 } from '../auth/sign.js';
import { makeToken, parseSessionKeys, TOKEN_LIFETIME_MS } from '../auth/token.js';
import { linkPasscode, linkToken } from './orgkey.js';
import { newLinkToken, newLongCode, newShortCode, normaliseShortCode, showShortCode } from '../auth/codes.js';
import { PROTOCOL_MAX } from '../version.js';
import { notebooksFor, notebooksOfPerson, resolve, touch, type NotebookRow } from './access.js';
import { memberAdded } from './spaces.js';
import { networkOf, type OrgActor } from './actor.js';
import { grantFor } from './devices.js';
import { deviceCheck, deviceHit, guesser } from './guessers.js';
import { bodyOf, gate, type Call, type Who } from './gate.js';
import { signinRequired } from './signin.js';
import * as panel from './panel.js';
import * as passkeys from './passkeys.js';
import type { Assertion } from '../auth/passkey.js';
import { can, opensTeams, rolesOf, signInCodeStands, ticksOf } from './permissions.js';
import { addLead, firstRole } from './roles.js';
import { Q } from './queries.js';
import { webAllowed } from './settings.js';
import type { CodeRow, DeviceRow, JoinRow, PersonRow, SpaceRow } from './rows.js';

const HOUR = 3_600_000;
const DAY = 24 * HOUR;
export const DEVICE_CODE_MS = 15 * 60_000; // Add device (05 §6)
/** How many browsers one person may have signed in at once. */
export const WEB_DEVICES_MAX = 3;
/** The browsers that have opened one view link, at most; past it the one unused longest is let go. */
export const LINK_VIEWERS_MAX = 300;
/** New browsers one network may bring in through view links in an hour. */
const LINK_JOINS_PER_NETWORK_HOUR = 5000;
/** Requests to join that one network may start in an hour, and waiting on one code: each is a row and a line in the log.
 *  A school of several thousand shares one address and must get in on the first day, so these only stop a flood. */
const JOIN_REQUESTS_PER_NETWORK_HOUR = 10_000;
const JOIN_WAITING_PER_CODE = 20_000;
/** What names the stand-in for everyone who opened one link: not a person, so it is never listed. */
export const GUEST_PREFIX = 'link:';
export const isGuest = (p: { member_id: string | null }): boolean => p.member_id?.startsWith(GUEST_PREFIX) === true;
export const SIGN_IN_CODE_MS = DAY; // sign-in code, and the first admin's code from setup
export const RECOVERY_CODE_MS = HOUR; // 05 §7
const PENDING_MS = 14 * DAY;

const roundHour = (t: number) => t - (t % HOUR);

// ---------------------------------------------------------------- codes

export interface MadeCode {
  row: CodeRow;
  link: string;
  shown: string;
}

/** Makes a code. The short code is kept (people are shown it); the link token only as a hash (02 §3.4). */
export async function makeCode(
  a: OrgActor,
  origin: string,
  opts: { scope: CodeRow['scope']; spaceId?: string | null; personId?: string | null; replacesDevice?: string | null; notebookId?: string | null; level?: 'read' | 'write' | 'manage' | null; mode?: 'approve' | 'open' | null; ttl?: number | null; by: string },
): Promise<MadeCode> {
  const sql = a.env.sql;
  const now = a.env.clock.now();
  for (let tries = 0; ; tries++) {
    const id = crypto.randomUUID();
    // A notebook's link carries a secret the owner's app can show again, so it comes from the organisation key.
    const token = opts.scope === 'notebook' ? await linkToken(a, id) : newLinkToken();
    const tokenHash = await sha256(token);
    // Device and admin codes sign in with no approval, so they are the long kind (22 Dec).
    const short = opts.scope === 'device' || opts.scope === 'admin' ? newLongCode() : newShortCode();
    if (sql.one(Q.codeByShort, short)) {
      if (tries > 10) throw new Error('could not make a unique code');
      continue;
    }
    sql.run(Q.codeInsert, id, opts.scope, opts.spaceId ?? null, opts.personId ?? null, opts.replacesDevice ?? null, opts.notebookId ?? null, opts.level ?? null, opts.mode ?? null, short, tokenHash, opts.ttl ? now + opts.ttl : null, opts.by, now);
    // A notebook's secret goes after the #, which a browser never sends: it is not in anyone's logs.
    const link = opts.scope === 'notebook' ? `${origin}/j/${short}#${token}` : `${origin}/j/${token}`;
    return { row: sql.one<CodeRow>(Q.codeGet, id)!, link, shown: showShortCode(short) };
  }
}

/** Why a code cannot be used now, or null when it can (spec §5.1 `reason`). */
export function closedReason(a: OrgActor, code: CodeRow): 'paused' | 'replaced' | 'closed' | 'full' | 'expired' | null {
  const now = a.env.clock.now();
  if (code.state === 'paused') return 'paused';
  if (code.state === 'replaced') return 'replaced';
  if (code.state === 'used') return 'closed';
  if (code.expires_at !== null && code.expires_at <= now) return 'expired';
  if (code.scope === 'space') {
    const space = a.env.sql.one<SpaceRow>(Q.spaceGet, code.space_id!);
    if (!space || space.state !== 'active') return 'closed';
    if (space.join_mode === 'open') {
      if (space.join_closes_at !== null && space.join_closes_at <= now) return 'closed';
      if (space.join_limit !== null && Number(a.env.sql.one<{ n: number }>(Q.spaceMemberCount, space.id)!.n) >= space.join_limit) return 'full';
    }
  }
  if (code.scope === 'notebook') {
    // A share code works only while its notebook is in use and sharing is allowed (14 §3.2).
    const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, code.notebook_id!);
    if (!nb || nb.state === 'deleted' || nb.state === 'archived' || a.org().kind !== 'personal') return 'closed';
  }
  if ((code.scope === 'device' || code.scope === 'admin') && code.person_id) {
    const p = a.env.sql.one<PersonRow>(Q.personGet, code.person_id);
    if (!p || p.status !== 'active') return 'closed';
    if (code.scope === 'device' && !signInCodeStands(a, code, p)) return 'closed';
  }
  return null;
}

/**
 * Whether a code of this shape could exist, so whether a wrong one is a guess. Codes of 6 digits (made
 * before the check digit) die out; once none is left, a 7-digit code missing a digit is only a mistake.
 */
export const couldBeCode = (a: OrgActor, short: string): boolean => short.length !== 6 || !!a.env.sql.one(Q.codeAnyOfLength, 6);

async function findCode(a: OrgActor, call: Call, req: { code?: string; token?: string }): Promise<CodeRow> {
  // A link's token is 256 random bits, so nobody can guess one: links are never limited, and still let
  // people in while typed codes are blocked.
  // The app signs its tries, so a device that keeps guessing is stopped by itself and not the network it
  // shares with everyone else. Nothing makes a guesser use the app: the network limit is for the rest.
  // A device signed in here is already known, so its wrong codes are never held against its network.
  const device = req.token === undefined && call.signer ? await guesser(a, call) : null;
  if (device) deviceCheck(a, device);
  const network = device?.device ? null : call.ip;
  if (req.token === undefined) a.lookupRate(network, 'check');
  let code: CodeRow | undefined;
  if (req.code !== undefined) {
    const short = normaliseShortCode(req.code);
    // Mistyped (the check digit says so): it can match nothing, so it is not a guess and is not counted.
    if (!short) fail('not_found', 'mistyped', { reason: 'mistyped' });
    code = a.env.sql.one<CodeRow>(Q.codeByShort, short!);
    if (!code && !couldBeCode(a, short!)) fail('not_found', 'mistyped', { reason: 'mistyped' });
  } else if (req.token !== undefined) {
    const raw = fromB64url(req.token);
    if (raw && raw.length === 32) code = a.env.sql.one<CodeRow>(Q.codeByTokenHash, await sha256(req.token));
  }
  // A discover code is used only by people already on the server (POST /notebooks/:id/join), so
  // typed or linked it does not exist.
  // Nor does one made for a single device's key (docs/server/28).
  if (!code || code.discover === 1 || code.bound_key) {
    if (req.token === undefined) {
      a.lookupRate(network, 'hit');
      if (device) deviceHit(a, device, call.ip);
    }
    fail('not_found', 'no such code');
  }
  return code!;
}

// ---------------------------------------------------------------- sessions

/** For devices this server does not know: anyone can make those up. */
const CHALLENGES_PER_NETWORK_HOUR = 6000;
/** For each device that belongs here, so a school of any size can sit behind one address and nobody in it can use up everyone's. */
const CHALLENGES_PER_DEVICE_HOUR = 120;
const CHALLENGES_OPEN_MAX = 20_000;

/** `POST /session/challenge`: something new for a device to sign. */
export function challenge(a: OrgActor, call: Call): Response {
  a.requireActive();
  const { device, passkey } = bodyOf<{ device: string; passkey?: boolean }>(call, 'http', 'challengeRequest');
  const now = a.env.clock.now();
  // Anyone may ask, so each network and the whole server have a ceiling: a flood must not fill the
  // database (a challenge lasts a minute; the daily clean-up alone is far too slow for that).
  const known = passkey ? undefined : a.env.sql.one<DeviceRow>(Q.deviceGet, device);
  if (known && known.revoked_at === null) a.rate(`challenge-${device}`, call.ip, 'hit', CHALLENGES_PER_DEVICE_HOUR);
  else a.rate('challenge', call.ip, 'hit', CHALLENGES_PER_NETWORK_HOUR);
  if (passkey) return passkeys.askToSignIn(a, call, device);
  a.env.sql.run(Q.challengePrune, now);
  if (a.env.sql.one<{ n: number }>(Q.challengeCount)!.n >= CHALLENGES_OPEN_MAX) fail('rate_limited', 'busy', { retryAfter: 60 });
  const nonce = b64url(randomBytes(32));
  // The same answer for an unknown device, so it does not reveal which devices exist (spec §4.2).
  a.env.sql.run(Q.challengeInsert, nonce, device, now + 60_000);
  return json({ nonce, expires: now + 60_000 });
}

/** `POST /session`: a signed challenge for a session token. */
export async function session(a: OrgActor, call: Call): Promise<Response> {
  a.requireActive();
  const req = bodyOf<{ device: string; nonce: string; signature: string }>(call, 'http', 'sessionRequest');
  const sql = a.env.sql;
  const now = a.env.clock.now();
  const taken = sql.one(Q.challengeTake, req.nonce, req.device, now);
  if (!taken) fail('bad_signature', 'no such challenge');
  const device = sql.one<DeviceRow>(Q.deviceGet, req.device);
  if (!device) fail('unknown_device');
  if (!(await verifyEd25519(device!.public_key, utf8(sessionText(call.origin, req.nonce)), fromB64url(req.signature)!))) fail('bad_signature');
  if (device!.revoked_at !== null) fail('device_revoked');
  const person = sql.one<PersonRow>(Q.personGet, device!.person_id)!;
  if (person.status === 'suspended') fail('person_suspended');
  if (person.status === 'pending') fail('person_pending');
  if (person.status !== 'active') fail('unknown_device');
  const managing = panel.of(a, device!.id);
  if (managing) panel.requireLive(a, managing, person);
  sql.run(Q.deviceSeen, roundHour(now), device!.id, roundHour(now));
  sql.run(Q.personSeen, roundHour(now), person.id, roundHour(now));
  return json(await sessionAnswer(a, person, device!));
}

/** What a device is told when it signs in: its token, who it is, and the notebooks it may open. */
export async function sessionAnswer(a: OrgActor, person: PersonRow, device: DeviceRow) {
  const keys = parseSessionKeys(await a.env.secrets.get('SESSION_KEY'));
  if (!keys) throw new Error('SESSION_KEY is not set');
  const now = a.env.clock.now();
  const org = a.org();
  const exp = now + TOKEN_LIFETIME_MS;
  const token = await makeToken(keys, { d: device.id, p: person.id, r: person.role, iat: now, exp, g: org.generation });
  const mine = a.env.sql.all<DeviceRow>(Q.devicesOfPerson, person.id);
  return {
    token,
    expires: exp,
    person: { id: person.id, name: person.name, role: person.role, roles: rolesOf(a, person), can: [...ticksOf(a, person)] },
    org: {
      id: org.id,
      name: org.name,
      kind: org.kind,
      timeZone: org.time_zone,
      key: await orgPublicKey(a),
      // Whether "Move to my server" may be offered to this person (14 §3.4; owner, 19 Dec 2026).
      addNotebooks:
        a.setting<boolean>('personal.allowed') &&
        can(a, person, 'notebooks.make'),
    },
    devices: {
      max: a.setting<number>('devices.max'),
      mine: mine.map((d) => ({ id: d.id, label: d.label, lastSeen: d.last_seen_at, this: d.id === device.id })),
    },
    spaces: a.env.sql.all(Q.spacesOfPerson, person.id),
    // A browser that manages the server is told their names, to arrange them; no notebook lets it in (docs/server/31).
    notebooks: notebooksFor(a, person.id, device.platform === 'web' && !panel.of(a, device.id)),
  };
}

/** A session on a request that may or may not have one (joining again as an existing person, spec §5.2). */
async function optionalSession(a: OrgActor, req: Request): Promise<Who | null> {
  if (!req.headers.has('Authorization')) return null;
  const c = await gate(a, new Request(req.url, { method: 'GET', headers: req.headers }), 'session');
  return c.who;
}

// ---------------------------------------------------------------- joining

/** `POST /join/lookup`: what a code is for, before anyone joins with it. */
export async function lookup(a: OrgActor, call: Call): Promise<Response> {
  a.requireActive();
  const req = bodyOf<{ code?: string; token?: string }>(call, 'http', 'lookupRequest');
  const code = await findCode(a, call, req);
  const org = a.org();
  const reason = closedReason(a, code);
  const out: Record<string, unknown> = { scope: code.scope === 'admin' ? 'device' : code.scope, org: org.name, open: reason === null };
  if (reason) out.reason = reason;
  if (code.scope === 'space') {
    const space = a.env.sql.one<SpaceRow>(Q.spaceGet, code.space_id!)!;
    out.space = { name: space.name, color: space.color, leads: a.env.sql.all<{ name: string }>(Q.spaceLeadNames, space.id).map((r) => r.name) };
    out.mode = space.join_mode;
  } else if (code.scope === 'notebook') {
    const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, code.notebook_id!);
    const owner = nb?.owner_id ? a.env.sql.one<PersonRow>(Q.personGet, nb.owner_id) : undefined;
    out.notebook = { title: nb?.title ?? '', owner: owner?.name ?? org.name };
    out.level = code.level;
    // The long secret in a view link lets people view without asking; a typed code asks unless the owner said not to.
    out.mode = req.token !== undefined && code.level === 'read' && !code.passcode ? 'open' : (code.mode ?? 'approve');
    // A passcode comes first: the person is asked for it, and it is the approval.
    if (code.passcode) out.passcode = true;
  } else if (code.scope === 'staff') {
    out.mode = a.setting<boolean>('join.staffApproval') ? 'approve' : 'open';
  } else {
    out.mode = 'open';
    // A code from Add device joins as the person who made it, so the app has no name to ask
    // for. A recovery code makes a new admin and has no one yet.
    const p = code.person_id ? a.env.sql.one<PersonRow>(Q.personGet, code.person_id) : undefined;
    if (p) out.as = p.name;
  }
  const needsId = code.scope === 'space' && a.setting<boolean>('join.requireMemberId');
  const pattern = a.setting<string>('join.memberIdPattern');
  out.needs = {
    memberId: needsId ? { pattern: pattern || '^.{1,64}$', example: '' } : null,
    email: code.scope === 'space' && a.setting<boolean>('join.requireEmail'),
  };
  return json(out);
}

interface JoinBody {
  code?: string;
  token?: string;
  /** The passcode of a link that has one. */
  passcode?: string;
  /** A device of this person already here let this one in, by its key (docs/server/28). */
  grant?: true;
  device: string;
  publicKey: string;
  boxKey?: string | null;
  name: string;
  memberId?: string | null;
  email?: string | null;
  platform: string;
  appVersion: string;
  label?: string;
  /** A browser that wants to manage the server, not read a notebook (docs/server/31). */
  panel?: true;
  /** Instead of a code, for a browser that manages the server. */
  passkey?: Assertion;
}

/** `POST /join`: joins with a code, or asks to. */
export async function join(a: OrgActor, req: Request, call: Call): Promise<Response> {
  a.requireActive();
  const b = bodyOf<JoinBody>(call, 'http', 'joinRequest');
  const publicKey = fromB64url(b.publicKey)!;
  // The request is signed with the key it brings (spec §3.2); a known device must bring its own key.
  if (call.signer!.device !== b.device || !sameBytes(call.signer!.publicKey, publicKey)) fail('bad_signature', 'signed with another key');
  const who = await optionalSession(a, req);
  if (who && who.device.id !== b.device) fail('bad_request', 'session is for another device', { field: 'device' });
  // No code to guess: the request is signed with the very key that was let in.
  if (b.passkey) {
    if (!b.panel || who) fail('bad_request', 'a passkey signs in a browser that manages the server', { field: 'passkey' });
    return panel.signInWithPasskey(a, call, { ...b, passkey: b.passkey }, publicKey);
  }
  const code = b.grant ? grantFor(a, b.device, publicKey) : await findCode(a, call, b);
  const reason = closedReason(a, code);
  if (reason) fail('code_closed', reason, { reason });
  if (b.panel) {
    if (who) fail('bad_request', 'already signed in', { field: 'panel' });
    return panel.signIn(a, b, code, publicKey);
  }
  // The app's Open button makes a code for a browser that manages the server, and for nothing else.
  if (code.panel === 1 || panel.of(a, b.device)) fail('forbidden', 'only for managing in a browser', { reason: 'panel_only' });
  // A browser asks only for a notebook whose manager has opened it to browsers (docs/server/27).
  const ssoBrowser = code.scope === 'device' && code.created_by === 'sso';
  if (b.platform === 'web' && !ssoBrowser) {
    const nb = code.scope === 'notebook' && code.notebook_id ? a.env.sql.one<NotebookRow>(Q.notebookGet, code.notebook_id) : undefined;
    if (!nb || nb.state === 'deleted' || nb.web_view !== 1 || !webAllowed(a)) fail('forbidden', 'web viewing is off', { reason: 'web_off' });
  }
  // Where the organisation asks for Google or Microsoft sign-in, a new person comes in that way first.
  if (!who && code.scope !== 'admin' && code.scope !== 'device' && signinRequired(a)) fail('forbidden', 'sign in with the organisation account first', { reason: 'sign_in_required' });
  // A link with a passcode lets in only those who give it, and that is the approval (owner, 30 Dec 2026).
  const withPasscode = code.scope === 'notebook' && !!code.passcode && !b.grant;
  if (withPasscode) await checkPasscode(a, code, b.passcode, call.ip, b.device);
  // A browser that opens a view link (the long secret, or the code and its passcode) reads that one notebook, with no name
  // and no one to approve it, and is not a person on the server (owner, 26 Dec 2026).
  if (b.platform === 'web' && (b.token !== undefined || withPasscode) && !who && !b.grant && code.scope === 'notebook' && code.level === 'read') return linkViewer(a, call, b, code, publicKey);

  const sql = a.env.sql;
  const now = a.env.clock.now();
  // A signed-out device joins as one never seen: the row is taken over when the request is approved.
  const known = sql.one<DeviceRow>(Q.deviceGet, b.device);
  const existingDevice = known && known.revoked_at === null ? known : null;
  if (existingDevice && !who && !(code.scope === 'device' && existingDevice.person_id === code.person_id && existingDevice.revoked_at === null)) {
    // A device already signed in joins again only with its session ("Join as the same person?", 07 A5).
    fail('forbidden', 'device already signed in; sign in first');
  }
  const again = sql.one<JoinRow>(Q.joinPendingForDeviceAndCode, b.device, code.id);
  if (again) return json(joinAnswer(a, again));

  let asPerson: PersonRow | null = who?.person ?? null;
  let replaces: DeviceRow | null = null;
  let memberId = b.memberId ?? null;

  if (code.scope === 'device' || code.scope === 'admin') {
    if (code.scope === 'device') {
      const target = sql.one<PersonRow>(Q.personGet, code.person_id!)!;
      if (asPerson && asPerson.id !== target.id) fail('forbidden', 'code is for someone else');
      asPerson = target;
      if (existingDevice && existingDevice.person_id === target.id && existingDevice.revoked_at === null) {
        // Already this person on this device: nothing to do.
        sql.run(Q.codeSetState, 'used', code.id);
        return json({ request: crypto.randomUUID(), state: 'approved', as: target.name });
      }
      // A browser is not one of the person's devices for the limit, and never takes a real device's place:
      // it only ever replaces the browser it has gone unused longest (docs/server/27).
      const web = b.platform === 'web';
      const active = web ? sql.all<DeviceRow>(Q.devicesOfPersonWeb, target.id) : sql.all<DeviceRow>(Q.devicesOfPersonNative, target.id);
      if (active.length >= (web ? WEB_DEVICES_MAX : a.setting<number>('devices.max'))) {
        replaces = (code.replaces_device ? active.find((d) => d.id === code.replaces_device) : undefined) ?? active[0]!;
      }
    }
  } else if (code.scope === 'staff') {
    if (asPerson && asPerson.role !== 'member') fail('already_member');
  } else if (code.scope === 'notebook') {
    // Someone who can already use the notebook at this level or more has nothing to join.
    if (asPerson) {
      const nb = sql.one<NotebookRow>(Q.notebookGet, code.notebook_id!)!;
      const have = resolve(a, nb, asPerson.id).get(asPerson.id);
      if (have === 'manage' || have === code.level || (have === 'write' && code.level === 'read')) fail('already_member');
    }
  } else {
    // space
    if (asPerson && sql.one(Q.spaceMembership, code.space_id!, asPerson.id)) fail('already_member');
    if (a.setting<boolean>('join.requireMemberId') && !asPerson) {
      const pattern = a.setting<string>('join.memberIdPattern');
      if (!memberId || (pattern && !safeTest(pattern, memberId))) fail('member_id_invalid', 'member id', { pattern });
    }
    if (a.setting<boolean>('join.requireEmail') && !asPerson && !b.email) fail('bad_request', 'email needed', { field: 'email' });
  }
  if (memberId !== null && !asPerson) {
    const holder = sql.one<PersonRow>(Q.personByMemberId, memberId);
    if (holder && holder.status !== 'erased') fail('member_id_taken');
    if (sql.one(Q.memberIdInRequests, memberId, b.device)) fail('member_id_taken');
  }
  if (asPerson) memberId = null;

  a.rate('join-request', call.ip, 'hit', JOIN_REQUESTS_PER_NETWORK_HOUR);
  if (Number(sql.one<{ n: number }>("SELECT COUNT(*) AS n FROM join_request WHERE code_id = ? AND state = 'pending'", code.id)!.n) >= JOIN_WAITING_PER_CODE) fail('rate_limited', 'too many waiting', { retryAfter: 3600 });
  const id = crypto.randomUUID();
  sql.run(
    Q.joinInsert,
    id,
    code.id,
    b.device,
    publicKey,
    b.boxKey ? fromB64url(b.boxKey) : null,
    asPerson ? asPerson.name : b.name.trim(),
    memberId,
    asPerson ? null : (b.email ?? null),
    asPerson?.id ?? null,
    replaces?.id ?? null,
    b.platform,
    b.appVersion,
    'pending',
    now,
    b.label?.trim() || null,
  );
  a.audit(asPerson, b.device, 'join.request', `request:${id}`, { scope: code.scope, code: code.id });

  const autoApprove =
    code.scope === 'admin' ||
    // A device code made after a verified Google or Microsoft sign-in: that is the approval, even if it replaces the oldest device.
    (code.scope === 'device' && code.created_by === 'sso') ||
    (code.scope === 'device' && !replaces) ||
    // The person was shown which device is signed out before they let this one in.
    (code.bound_key !== null && replaces?.id === code.replaces_device) ||
    // The recovery code on a personal server: its owner lost every device, so nobody is left to
    // approve the one this replaces (pages.ts recoverFinish).
    (code.scope === 'device' && code.created_by === 'recovery') ||
    (code.scope === 'staff' && !a.setting<boolean>('join.staffApproval')) ||
    (code.scope === 'space' && sql.one<SpaceRow>(Q.spaceGet, code.space_id!)!.join_mode === 'open' && !(asPerson && opensTeams(a, asPerson))) ||
    (code.scope === 'notebook' && code.mode === 'open') ||
    // The secret in a view link is the approval to view (an edit link still asks).
    (code.scope === 'notebook' && b.token !== undefined && code.level === 'read') ||
    // The passcode was right: that is the approval, to view or to edit.
    withPasscode;
  if (autoApprove) approve(a, id, null);
  return json(joinAnswer(a, sql.one<JoinRow>(Q.joinGet, id)!));
}

/** The browser of someone who opened a view link: one stand-in for all of them on this link (never listed,
 * never a member of anything), who may read this one notebook. Each browser is a device of the stand-in,
 * so it signs in as every device does; there are only so many, and the one unused longest makes way. A new
 * link or stopping sharing ends them all (endLinkViewers). */
async function linkViewer(a: OrgActor, call: Call, b: JoinBody, code: CodeRow, publicKey: Uint8Array): Promise<Response> {
  const sql = a.env.sql;
  const now = a.env.clock.now();
  const memberId = GUEST_PREFIX + code.id;
  const known = sql.one<DeviceRow>(Q.deviceGet, b.device);
  let guest = sql.one<PersonRow>(Q.personByMemberId, memberId);
  if (known && known.revoked_at === null) {
    // This browser came before, with this link: nothing new.
    if (guest && known.person_id === guest.id && sameBytes(known.public_key, publicKey)) return json({ request: crypto.randomUUID(), state: 'approved' });
    fail('forbidden', 'device already signed in; sign in first');
  }
  a.rate('link-viewer', call.ip, 'hit', LINK_JOINS_PER_NETWORK_HOUR);
  sql.tx(() => {
    if (!guest) {
      const id = crypto.randomUUID();
      sql.run(Q.personInsert, id, 'Web viewers', 'member', 'active', memberId, null, now, null, now, now);
      guest = sql.one<PersonRow>(Q.personGet, id)!;
      a.audit(null, null, 'link.viewers.start', `code:${code.id}`, { notebook: code.notebook_id });
    }
    const subject = `person:${guest.id}`;
    if (!sql.one(Q.grantGet, code.notebook_id!, subject)) sql.run(Q.grantPut, code.notebook_id!, subject, 'read', `code:${code.id}`, now);
    const active = sql.all<DeviceRow>(Q.devicesOfPersonWeb, guest.id);
    if (active.length >= LINK_VIEWERS_MAX) sql.run(Q.deviceRevoke, now, guest.id, now, active[0]!.id);
    const label = 'Browser';
    if (known) sql.run(Q.deviceReinstate, guest.id, publicKey, null, label, 'web', b.appVersion, PROTOCOL_MAX, roundHour(now), now, b.device);
    else sql.run(Q.deviceInsert, b.device, guest.id, publicKey, null, label, 'web', b.appVersion, PROTOCOL_MAX, now, roundHour(now), now);
    touch(a, [code.notebook_id!]);
  });
  return json({ request: crypto.randomUUID(), state: 'approved' });
}

/** Ends everyone who opened code [codeId]'s view link: their browsers are signed out and their access goes. */
export function endLinkViewers(a: OrgActor, notebookId: string, codeId: string): void {
  const sql = a.env.sql;
  const guest = sql.one<PersonRow>(Q.personByMemberId, GUEST_PREFIX + codeId);
  if (!guest) return;
  const now = a.env.clock.now();
  sql.tx(() => {
    for (const d of sql.all<DeviceRow>(Q.devicesOfPersonWeb, guest.id)) sql.run(Q.deviceRevoke, now, guest.id, now, d.id);
    sql.run(Q.grantDelete, notebookId, `person:${guest.id}`);
    sql.run(Q.personSetStatus, 'suspended', now, guest.id);
    touch(a, [notebookId]);
  });
}

/** How many browsers have opened the notebook's view links and are still signed in. */
export function linkViewerCount(a: OrgActor, codeIds: string[]): number {
  let n = 0;
  for (const id of codeIds) {
    const g = a.env.sql.one<PersonRow>(Q.personByMemberId, GUEST_PREFIX + id);
    if (g && g.status === 'active') n += a.env.sql.all(Q.devicesOfPersonWeb, g.id).length;
  }
  return n;
}

function safeTest(pattern: string, value: string): boolean {
  try {
    return new RegExp(pattern, 'u').test(value);
  } catch {
    return false; // a broken pattern fails safe: nobody passes it until an admin fixes it
  }
}

function joinAnswer(a: OrgActor, r: JoinRow) {
  const out: Record<string, unknown> = { request: r.id, state: r.state === 'approved' ? 'approved' : 'pending' };
  if (r.as_person) out.as = a.env.sql.one<PersonRow>(Q.personGet, r.as_person)?.name;
  if (r.replaces_device && r.state === 'pending') {
    const d = a.env.sql.one<DeviceRow>(Q.deviceGet, r.replaces_device);
    if (d) out.replaces = { device: d.id, label: d.label };
  }
  return out;
}

/**
 * Approves a pending request: makes or finds the person, registers the device, adds the space
 * membership, uses up one-time codes, and wakes anyone waiting. All in one transaction.
 */
export function approve(a: OrgActor, requestId: string, by: Who | null): PersonRow {
  const sql = a.env.sql;
  const now = a.env.clock.now();
  const person = sql.tx(() => {
    const r = sql.one<JoinRow>(Q.joinGet, requestId);
    if (!r || r.state !== 'pending') fail('not_found', 'no pending request');
    const code = sql.one<CodeRow>(Q.codeGet, r!.code_id)!;
    // A device or admin code lets in one device, and only while it is open: two devices that both
    // asked with it at the device limit must not both get in, and a 15-minute code must not be
    // confirmed days later. (A request on another kind of code is the approver's choice.)
    if (code.scope === 'device' || code.scope === 'admin') {
      const why = closedReason(a, code);
      if (why) fail('code_closed', why, { reason: why });
    }
    let person: PersonRow;
    if (r!.as_person) {
      person = sql.one<PersonRow>(Q.personGet, r!.as_person)!;
      if (code.scope === 'staff' && person.role === 'member') addLead(a, person, by?.person.id ?? null);
    } else {
      const id = crypto.randomUUID();
      const role = code.scope === 'admin' ? 'admin' : code.scope === 'staff' ? 'lead' : 'member';
      sql.run(Q.personInsert, id, r!.name, role, 'active', r!.member_id, r!.email, now, by?.person.id ?? null, now, now);
      // A new admin asks an established admin before the big actions (docs/server/23). One made by the
      // recovery code is new for a day only, and may suspend the other admin when there are two.
      if (role === 'admin') {
        const viaRecovery = code.created_by === 'recovery';
        sql.run(Q.personNewAdmin, viaRecovery ? now - 6 * 86_400_000 : now, viaRecovery ? 2 : 0, id);
      }
      // The address they typed is nobody's word but theirs, so it never chooses the role.
      if (role === 'member') firstRole(a, id, null);
      person = sql.one<PersonRow>(Q.personGet, id)!;
    }
    if (r!.replaces_device) sql.run(Q.deviceRevoke, now, person.id, now, r!.replaces_device);
    const found = sql.one<DeviceRow>(Q.deviceGet, r!.device_id);
    // A device signed out before (Forget, or removed by an admin) comes back as a new sign-in, with the
    // key and the person of this request.
    if (found && found.revoked_at !== null) {
      sql.run(Q.deviceReinstate, person.id, r!.public_key, r!.box_key, r!.label ?? labelFor(r!.platform), r!.platform, r!.app_version, PROTOCOL_MAX, roundHour(now), now, r!.device_id);
    }
    const existing = found && found.revoked_at === null ? found : null;
    if (!found) {
      sql.run(Q.deviceInsert, r!.device_id, person.id, r!.public_key, r!.box_key, r!.label ?? labelFor(r!.platform), r!.platform, r!.app_version, PROTOCOL_MAX, now, roundHour(now), now);
    }
    if (code.scope === 'space' && !sql.one(Q.spaceMembership, code.space_id!, person.id)) {
      sql.run(Q.spaceMemberInsert, code.space_id!, person.id, 'member', by ? by.person.id : `code:${code.id}`, now);
      memberAdded(a, sql.one<SpaceRow>(Q.spaceGet, code.space_id!)!, person, 'member', by ? by.person.id : `code:${code.id}`);
    }
    if (code.scope === 'notebook') {
      // The share code's level, never less than what they already had (14 §3.2).
      const subject = `person:${person.id}`;
      const had = sql.one<{ level: string }>(Q.grantGet, code.notebook_id!, subject)?.level;
      const rank = (l: string | undefined): number => (l === 'manage' ? 3 : l === 'write' ? 2 : l === 'read' ? 1 : 0);
      if (rank(had) < rank(code.level!)) sql.run(Q.grantPut, code.notebook_id!, subject, code.level!, by?.person.id ?? `code:${code.id}`, now);
      touch(a, [code.notebook_id!]);
    }
    if (r!.replaces_device || !existing) touch(a, notebooksOfPerson(a, person.id));
    if (code.scope === 'device' || code.scope === 'admin') sql.run(Q.codeSetState, 'used', code.id);
    sql.run(Q.joinDecide, 'approved', by?.person.id ?? null, now, r!.id);
    a.audit(by?.person ?? null, by?.device.id ?? null, 'join.approve', `person:${person.id}`, { request: r!.id, scope: code.scope, device: r!.device_id });
    return person;
  });
  a.wake(requestId);
  return person;
}

const labelFor = (platform: string): string =>
  ({ windows: 'Windows device', macos: 'Mac', linux: 'Linux device', android: 'Android device', ios: 'iPhone or iPad', web: 'Browser' })[platform] ?? 'Device';

function ownRequest(a: OrgActor, call: Call, id: string): JoinRow {
  const r = a.env.sql.one<JoinRow>(Q.joinGet, id);
  // Only the device that asked, with the key it asked with, may see or change its request.
  if (!r || r.device_id !== call.signer!.device || !sameBytes(r.public_key, call.signer!.publicKey)) fail('not_found');
  if (r!.state === 'pending' && r!.created_at <= a.env.clock.now() - PENDING_MS) {
    a.env.sql.run(Q.joinDecide, 'expired', null, a.env.clock.now(), r!.id);
    return a.env.sql.one<JoinRow>(Q.joinGet, id)!;
  }
  return r!;
}

/** `GET /join/:id`: waits for the answer to a request to join. */
export async function wait(a: OrgActor, call: Call, id: string): Promise<Response> {
  let r = ownRequest(a, call, id);
  if (r.state === 'pending' && (await a.waitFor(id, call))) r = a.env.sql.one<JoinRow>(Q.joinGet, id)!;
  return json({ state: r.state });
}

/** `DELETE /join/:id`: takes the request back. */
export function withdraw(a: OrgActor, call: Call, id: string): Response {
  const r = ownRequest(a, call, id);
  if (r.state === 'pending') {
    a.env.sql.run(Q.joinDecide, 'withdrawn', null, a.env.clock.now(), id);
    a.wake(id);
  }
  return json({ state: r.state === 'pending' ? 'withdrawn' : r.state });
}

/** `POST /join/:id/confirm`: yes, though it signs another device out. */
export function confirm(a: OrgActor, call: Call, id: string): Response {
  const r = ownRequest(a, call, id);
  if (r.state !== 'pending' || !r.replaces_device) fail('not_found', 'nothing to confirm');
  const person = approve(a, id, null);
  return json({ request: id, state: 'approved', as: person.name });
}


/** The link to a notebook's code as its managers see it: the short code, and the secret after the `#`. Null for
 * a code made before links carried one, which can be replaced to get one. */
export async function notebookLink(a: OrgActor, c: CodeRow, origin: string): Promise<string | null> {
  if (c.scope !== 'notebook' || !c.token_hash) return null;
  const token = await linkToken(a, c.id);
  const want = await sha256(token);
  const have = c.token_hash as Uint8Array;
  if (want.length !== have.length) return null;
  let diff = 0;
  for (let i = 0; i < want.length; i++) diff |= want[i]! ^ have[i]!;
  return diff === 0 ? `${origin}/j/${c.short}#${token}` : null;
}

/**
 * Wrong passcodes in an hour: 10 for one device or browser (what a person mistyping meets, and not shared), a few hundred for one
 * network (a whole school is often one network, so this must be far above what honest mistakes add up to), and 1000 for the link
 * as a whole. A passcode is 31^8 (about 850 billion), so even the link's 1000 an hour leaves a guesser nowhere. A device id is
 * free to make up, so the network and link limits are what hold a guesser. A right passcode is held while its limit is.
 */
const PASSCODE_TRIES_PER_DEVICE = 10;
const PASSCODE_TRIES_PER_NETWORK = 300;
const PASSCODE_TRIES_PER_LINK = 1000;
const passKeys = (code: CodeRow, ip: string, device: string) => ({ device: `passcode:${code.id}:d:${device}`, network: `passcode:${code.id}:${networkOf(ip)}`, link: `passcode:${code.id}` });

/** Checks the passcode of a link that has one: needed, right, and not tried too often. Refuses with reason `passcode`. */
async function checkPasscode(a: OrgActor, code: CodeRow, supplied: string | undefined, ip: string, device: string): Promise<void> {
  if (!code.passcode || code.scope !== 'notebook' || !code.notebook_id) return;
  const sql = a.env.sql;
  const now = a.env.clock.now();
  const keys = passKeys(code, ip, device);
  const window = (key: string) => {
    const row = sql.one<{ window_start: number; count: number }>(Q.rateGet, key);
    const fresh = !row || now - row.window_start >= HOUR;
    return { count: fresh ? 0 : row!.count, start: fresh ? now : row!.window_start };
  };
  const dev = window(keys.device);
  const net = window(keys.network);
  const link = window(keys.link);
  const held = dev.count >= PASSCODE_TRIES_PER_DEVICE ? dev : net.count >= PASSCODE_TRIES_PER_NETWORK ? net : link.count >= PASSCODE_TRIES_PER_LINK ? link : null;
  if (held) fail('rate_limited', 'too many tries', { retryAfter: Math.ceil((held.start + HOUR - now) / 1000), reason: 'passcode' });
  const given = (supplied ?? '').toUpperCase().replace(/[^A-Z0-9]/g, '');
  if (given === '') fail('forbidden', 'a passcode is needed', { reason: 'passcode' });
  const want = await linkPasscode(a, code.notebook_id, code.passcode);
  let diff = want.length ^ given.length;
  for (let i = 0; i < want.length; i++) diff |= want.charCodeAt(i) ^ (given.charCodeAt(i) || 0);
  if (diff !== 0) {
    sql.run(Q.ratePut, keys.device, dev.start, dev.count + 1);
    sql.run(Q.ratePut, keys.network, net.start, net.count + 1);
    sql.run(Q.ratePut, keys.link, link.start, link.count + 1);
    if (dev.count + 1 === PASSCODE_TRIES_PER_DEVICE || net.count + 1 === PASSCODE_TRIES_PER_NETWORK || link.count + 1 === PASSCODE_TRIES_PER_LINK) {
      a.audit(null, null, 'link.passcode.locked', `code:${code.id}`, { notebook: code.notebook_id, network: link.count + 1 === PASSCODE_TRIES_PER_LINK ? null : networkOf(ip), device: dev.count + 1 === PASSCODE_TRIES_PER_DEVICE ? device : null });
    }
    fail('forbidden', 'that passcode is not right', { reason: 'passcode' });
  }
}

/** Whether a stand-in person's link has ended (expired, replaced or stopped): its browsers then stop at once. */
export function linkEnded(a: OrgActor, p: { member_id: string | null }): boolean {
  if (!isGuest(p)) return false;
  const code = a.env.sql.one<CodeRow>(Q.codeGet, p.member_id!.slice(GUEST_PREFIX.length));
  return !code || code.state !== 'active' || (code.expires_at !== null && code.expires_at <= a.env.clock.now());
}
