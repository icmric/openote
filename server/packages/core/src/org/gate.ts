// The auth gate for the Org actor (spec 15 §2.4, §3.2, §4.3; 04 §5; build plan 12 §9 item 7).
// One function decides `open`, `open+signed`, `signed`, `session` and `session+signed`, so no route can forget a check.
import { validate } from '@openote/protocol';
import type { Auth } from '../http/router.js';
import { ApiError, fail } from '../http/errors.js';
import { readBytes, JSON_LIMIT } from '../http/respond.js';
import { fromB64url, fromUtf8 } from '../auth/bytes.js';
import { checkSignedRequest, clockExtra, parseSignatureHeader, REPLAY_MEMORY_MS } from '../auth/sign.js';
import { parseSessionKeys, readToken, type TokenPayload } from '../auth/token.js';
import { INTERNAL_PREFIX } from '../internal.js';
import type { OrgActor } from './actor.js';
import { linkEnded } from './identity.js';
import * as panel from './panel.js';
import * as passkeys from './passkeys.js';
import { managesServer } from './permissions.js';
import { Q } from './queries.js';
import type { DeviceRow, PersonRow } from './rows.js';

export interface Who {
  person: PersonRow;
  device: DeviceRow;
  token: TokenPayload;
}

/** Whether the caller is an admin of this server. */
export const isAdmin = (w: Pick<Who, 'person'>): boolean => w.person.role === 'admin';
/** Stops a request that only an admin may make. One place, so every such route says the same thing. */
export const requireAdmin = (w: Who): void => {
  if (!isAdmin(w)) fail('forbidden', 'admins only');
};

/** Everything a handler gets besides the request. */
export interface Call {
  url: URL;
  /** The server's origin as the client used it; part of every signature (spec §3.2). */
  origin: string;
  ip: string;
  body: Uint8Array;
  json<T = Record<string, unknown>>(): T;
  /** Set for `session` and `session+signed`. */
  who: Who | null;
  /** Set for `signed` and `session+signed`, and for `open+signed` when the client signed: the device that signed, and the key that verified. */
  signer: { device: string; publicKey: Uint8Array } | null;
  /** Set only when an established admin has approved this very request (org/approvals.ts); the handler then runs as asked. */
  approved?: string;
}

/** The body of `call` as the schema's `def` says it must be; `bad_request` names the first field that is not. No body at all counts as `{}`. */
export function bodyOf<T>(call: Call, schema: 'http' | 'management', def: string): T {
  const value = call.body.length ? call.json() : {};
  const errors = validate(schema, def, value);
  if (errors.length) fail('bad_request', errors[0], { field: errors[0]!.split(' ')[0] });
  return value as T;
}

/** An archive page is bigger than any other request, and is read only by a server that is not yet set up. */
const ARCHIVE_IMPORT = '/api/v1/org/archive/import';
const ARCHIVE_PAGE_LIMIT = 6 * 1024 * 1024;

/** Management changes one person may send in an hour (page edits go to the notebook and are not counted): an everyday member, and anyone who looks after people or teams. */
const WRITES_PLAIN_PER_HOUR = 300;
const WRITES_PER_HOUR = 3000;
/** All who opened view links from one address, counted together. */
const WRITES_VIEWERS_PER_HOUR = 5000;

/** The only organisation routes a browser's session may use. */
const WEB_MAY = /^\/api\/v1\/me\/devices(\/[^/]+)?$/;

/** Checks who is asking, by the kind of proof the route wants, before its handler runs. `route` names the route, for what only some may use. */
export async function gate(actor: OrgActor, req: Request, auth: Auth, route = ''): Promise<Call> {
  const url = new URL(req.url);
  const body = req.method === 'GET' || req.method === 'HEAD' ? new Uint8Array(0) : await readBytes(req, url.pathname === ARCHIVE_IMPORT && actor.org().state === 'setup' ? ARCHIVE_PAGE_LIMIT : JSON_LIMIT);
  let parsed: unknown;
  const call: Call = {
    url,
    origin: url.origin,
    ip: req.headers.get(`${INTERNAL_PREFIX}ip`) ?? 'unknown',
    body,
    json<T>() {
      if (parsed === undefined) {
        try {
          parsed = JSON.parse(fromUtf8(body));
        } catch {
          throw new ApiError('bad_request', 'not JSON');
        }
        if (typeof parsed !== 'object' || parsed === null || Array.isArray(parsed)) throw new ApiError('bad_request', 'not an object');
      }
      return parsed as T;
    },
    who: null,
    signer: null,
  };

  switch (auth) {
    case 'open':
    case 'setup':
    case 'recovery':
      return call; // setup and recovery check their own code in the handler, in constant time.
    case 'internal':
      if (req.headers.get(`${INTERNAL_PREFIX}caller`) === null) fail('forbidden', 'internal only');
      return call;
    case 'session': {
      const s = await session(actor, req, route, call);
      // Only a signed request can carry a passkey's word for what it changes.
      if (s.confirm) fail('forbidden', 'needs the passkey', { reason: 'passkey_required', passkeys: [] });
      call.who = s.who;
      return call;
    }
    case 'open+signed':
      // Open to anyone; a request that is signed must be signed properly, and then says which device it is.
      if (req.headers.has('Openote-Signature')) call.signer = await signed(actor, req, call, null);
      return call;
    case 'signed':
      call.signer = await signed(actor, req, call, null);
      return call;
    case 'session+signed': {
      const s = await session(actor, req, route, call);
      call.who = s.who;
      call.signer = await signed(actor, req, call, call.who.device);
      if (s.confirm) await passkeys.confirm(actor, req, call, call.who);
      return call;
    }
  }
}

/** Who is asking; `confirm` when it is a browser that manages the server and this is a change its passkey must agree to. */
async function session(actor: OrgActor, req: Request, route: string, call: Call): Promise<{ who: Who; confirm: boolean }> {
  const h = req.headers.get('Authorization');
  if (!h || !h.startsWith('Bearer ')) fail('unauthorised', 'no token');
  const keys = parseSessionKeys(await actor.env.secrets.get('SESSION_KEY'));
  if (!keys) throw new Error('SESSION_KEY is not set');
  const now = actor.env.clock.now();
  const token = await readToken(keys, h!.slice(7).trim(), now);
  if (!token) fail('unauthorised', 'bad token');
  const org = actor.org();
  if (token!.g < org.generation) fail('unauthorised', 'signed out');
  const sql = actor.env.sql;
  const device = sql.one<DeviceRow>(Q.deviceGet, token!.d);
  if (!device || device.person_id !== token!.p) fail('unauthorised', 'unknown device');
  if (device!.revoked_at !== null) fail('device_revoked');
  const person = sql.one<PersonRow>(Q.personGet, token!.p)!;
  if (person.status === 'suspended') fail('person_suspended');
  if (person.status === 'pending') fail('person_pending');
  if (person.status !== 'active') fail('unauthorised', 'not active');
  if (org.state === 'moved') fail('org_moved', 'moved', { to: org.moved_to });
  // A browser that opened a view link stops when the link ends: it is not a person with a notebook of their own.
  if (linkEnded(actor, person)) fail('forbidden', 'the link has ended', { reason: 'link_ended' });
  // A browser reads notebooks and nothing else here: no management, no sharing, no settings (docs/server/27).
  // Adding one of the person's own devices stays open (it is how a viewer becomes the app).
  // A browser signed in to manage the server is the other kind, with its own list (docs/server/31).
  // Each change is a row and usually a line in the log, which is never trimmed: one person, or one network for those who
  // opened a view link (all one person here), may make only so many in an hour. Far more than the app makes in use.
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    const plain = person.role === 'member' && !managesServer(actor, person);
    const viewer = !!person.member_id?.startsWith('link:');
    actor.rate('writes', viewer ? (req.headers.get(`${INTERNAL_PREFIX}ip`) ?? 'unknown') : person.id, 'hit', viewer ? WRITES_VIEWERS_PER_HOUR : plain ? WRITES_PLAIN_PER_HOUR : WRITES_PER_HOUR);
  }
  const managing = device!.platform === 'web' ? panel.of(actor, device!.id) : undefined;
  const confirm = managing !== undefined && panel.check(actor, managing, person, route, call);
  if (!managing && device!.platform === 'web' && !WEB_MAY.test(new URL(req.url).pathname)) fail('forbidden', 'not for a web browser', { reason: 'web_device' });
  return { who: { person, device: device!, token: token! }, confirm };
}

/**
 * Finds the key to check a signature with: a registered device's; else the key of that device id's
 * latest join request (waiting, withdrawing, confirming); else the `publicKey` in the body (asking to
 * join). Handlers that act on a join request check the key matches it.
 */
async function signed(actor: OrgActor, req: Request, call: Call, mustBe: DeviceRow | null): Promise<Call['signer']> {
  const header = parseSignatureHeader(req.headers.get('Openote-Signature'));
  if (!header) fail('bad_signature', 'no signature');
  const sql = actor.env.sql;
  if (mustBe && header!.device !== mustBe.id) fail('bad_signature', 'signed by another device');
  let publicKey: Uint8Array | null = null;
  const device = sql.one<DeviceRow>(Q.deviceGet, header!.device);
  // A signed-out device may only ask to join again, as a device never seen
  // (owner, 18 Dec 2026: "if someone forgets and leaves a server they should
  // be able to join it as if they have never joined it before"). Every
  // 'signed' route is a join route, and each works for an unknown device.
  if (device && device.revoked_at === null) {
    publicKey = device.public_key;
  } else {
    const pending = sql.one<{ public_key: Uint8Array; state: string }>(Q.joinLatestForDevice, header!.device);
    const bodyKey = (() => {
      if (call.body.length === 0) return null;
      const k = call.json<{ publicKey?: unknown }>().publicKey;
      return typeof k === 'string' ? fromB64url(k) : null;
    })();
    // A sign-in with Google or Microsoft in progress keeps the key it started with, for the app's polling.
    const attempt = sql.one<{ public_key: Uint8Array }>(Q.attemptKeyForDevice, header!.device, actor.env.clock.now() - 60 * 60_000);
    // So does a device answering a code of Your devices (docs/server/28), for the messages after its first.
    const pairing = call.url.pathname.startsWith('/api/v1/pair/') ? sql.one<{ public_key: Uint8Array }>(Q.tryKeyForDevice, header!.device) : undefined;
    publicKey = bodyKey ?? pairing?.public_key ?? pending?.public_key ?? attempt?.public_key ?? null;
  }
  if (!publicKey) fail('bad_signature', 'no key');
  const now = actor.env.clock.now();
  const bad = await checkSignedRequest({
    origin: call.origin,
    method: req.method,
    pathAndQuery: call.url.pathname + call.url.search,
    body: call.body,
    header: header!,
    publicKey: publicKey!,
    now,
  });
  if (bad) fail('bad_signature', bad, bad === 'clock' ? clockExtra(now) : {});
  // A signature is good once (spec §3.2 SHOULD): remember it for its window.
  if (sql.run(Q.signatureSeen, header!.signature, now).changes === 0) fail('replayed');
  sql.run(Q.signaturePrune, now - REPLAY_MEMORY_MS);
  return { device: header!.device, publicKey: publicKey! };
}
