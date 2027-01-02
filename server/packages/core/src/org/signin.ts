// Sign in with Google or Microsoft (docs/server/21-setup-joining-admin-plan.md, S-S1 to S-S3).
//
// The device key stays the way every request is proved. This adds a second way to *get* a device in:
// a person who has linked their Google or Microsoft account signs in on a new device with it, and the
// server answers with a one-use device code for that person, which the app uses the way it uses any
// "Add one of my devices" code. So nothing about sessions, signing or admin rights changes: an admin
// who signs in this way is an admin on that device, because they are the same person.
//
// The browser round trip is the server's own (its address is the redirect), so the app needs no
// redirect address of its own and the same flow works on every platform:
//   1. the app asks to start (signed by the device key) and opens the address it is given;
//   2. the provider sends the person's browser to `/auth/callback`;
//   3. the server checks the id_token, decides who signed in, and keeps the answer for the app;
//   4. the app, asking again with the same device key, gets the code.
import { oneLine } from '../util/one-line.js';
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { b64url, fromB64url, randomBytes, sameBytes, sha256 } from '../auth/bytes.js';
import { BUILT_IN, isBuiltIn, type BuiltInProvider } from '../auth/builtin.js';
import { authorizeUrl, discover, emailInDomains, exchange, ISSUERS, MICROSOFT_ANY, MICROSOFT_PERSONAL, newPkce, OidcError, verifyIdToken, type Claims, type Discovery, type OidcFetch, type Provider } from '../auth/oidc.js';
import type { OrgActor } from './actor.js';
import { bodyOf, requireAdmin, type Call } from './gate.js';
import { DEVICE_CODE_MS, makeCode } from './identity.js';
import * as pages from './pages.js';
import { Q } from './queries.js';
import { firstRole } from './roles.js';
import type { DeviceRow, PersonRow } from './rows.js';

const ATTEMPT_MS = 10 * 60_000;
const SHARED_TENANTS = new Set(['common', 'organizations', 'consumers']);

interface ConfigRow {
  [k: string]: string | number | null;
  provider: Provider;
  tenant: string;
  client_id: string;
  client_secret: string;
  domains: string;
  required: number;
}
interface AttemptRow {
  [k: string]: string | number | null;
  id: string;
  state: string;
  purpose: 'in' | 'link';
  device_id: string;
  person_id: string | null;
  nonce: string;
  verifier: string;
  port: number | null;
  secret_hash: string | null;
  status: 'waiting' | 'verified' | 'done' | 'failed' | 'used';
  platform: string;
  label: string | null;
  claims: string | null;
  reason: string | null;
  code: string | null;
  as_name: string | null;
  expires_at: number;
}
interface IdentityRow {
  [k: string]: string | number | null;
  provider: Provider;
  subject: string;
  person_id: string;
  email: string;
}

const config = (a: OrgActor): ConfigRow | undefined => a.env.sql.one<ConfigRow>(Q.signinConfigGet);
const domainsOf = (c: ConfigRow): string[] => JSON.parse(c.domains) as string[];
const redirectOf = (origin: string) => `${origin}/auth/callback`;

/** Whether joining as a new person needs Google or Microsoft sign-in first (identity.ts asks). */
export const signinRequired = (a: OrgActor): boolean => config(a)?.required === 1;

const http = (a: OrgActor): { fetch: OidcFetch; issuers: typeof ISSUERS; allowHttp: boolean } => a.env.oidc ?? { fetch: (u, i) => fetch(u, i), issuers: ISSUERS, allowHttp: false };

const issuerOf = (a: OrgActor, c: Pick<ConfigRow, 'provider' | 'tenant'>): string => {
  const i = http(a).issuers;
  return c.provider === 'google' ? i.google : i.microsoft(c.tenant);
};

// ---------------------------------------------------------------- what an admin sets

function configOut(a: OrgActor, call: Call, who: PersonRow | null) {
  const c = config(a);
  return {
    provider: c?.provider ?? null,
    tenant: c?.tenant ?? '',
    clientId: c?.client_id ?? '',
    hasSecret: !!c,
    domains: c ? domainsOf(c) : [],
    required: c?.required === 1,
    redirect: redirectOf(call.origin),
    linked: who ? a.env.sql.all<IdentityRow>(Q.identityOfPerson, who.id).map((i) => ({ provider: i.provider, email: i.email })) : [],
  };
}

/** What anyone may ask before they have an account: whether sign-in is offered, and whether it is the only way in. */
export function options(a: OrgActor): Response {
  const c = config(a);
  return json({ provider: c?.provider ?? null, required: c?.required === 1 });
}

/** `GET /org/sign-in`: how signing in with an account is set up. */
export function configGet(a: OrgActor, call: Call): Response {
  return json(configOut(a, call, call.who!.person));
}

/** `PUT /org/sign-in`: sets it up. */
export function configPut(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  const b = bodyOf<{ provider: Provider; tenant?: string; clientId: string; clientSecret?: string; domains: string[]; required: boolean }>(call, 'management', 'signinConfigPut');
  const old = config(a);
  const secret = b.clientSecret ?? (old && old.provider === b.provider ? old.client_secret : undefined);
  if (!secret) fail('bad_request', 'client secret needed', { field: 'clientSecret' });
  const tenant = (b.tenant ?? '').trim();
  if (b.provider === 'microsoft' && !/^[A-Za-z0-9.-]{1,120}$/.test(tenant)) fail('bad_request', 'tenant needed', { field: 'tenant' });
  // Not Microsoft's shared sign-in addresses: they let in people from every directory, whose address
  // claims are their own to set.
  if (b.provider === 'microsoft' && SHARED_TENANTS.has(tenant.toLowerCase())) fail('bad_request', 'name your own directory', { field: 'tenant' });
  const domains = [...new Set(b.domains.map((d) => d.trim().toLowerCase().replace(/^@/, '')).filter(Boolean))];
  if (domains.some((d) => !/^[a-z0-9.-]{1,253}$/.test(d))) fail('bad_request', 'not a domain', { field: 'domains' });
  if (b.required && domains.length === 0) fail('bad_request', 'sign-in that is required needs the domains that may sign in', { field: 'domains' });
  a.env.sql.run(Q.signinConfigPut, b.provider, b.provider === 'microsoft' ? tenant : '', b.clientId.trim(), secret!, JSON.stringify(domains), b.required ? 1 : 0, w.person.id, a.env.clock.now());
  a.audit(w.person, w.device.id, 'signin.config', 'org', { provider: b.provider, required: b.required });
  return json(configOut(a, call, w.person));
}

/** `DELETE /org/sign-in`: turns it off; links people made stay. */
export function configDelete(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  a.env.sql.run(Q.signinConfigDelete);
  a.audit(w.person, w.device.id, 'signin.off', 'org');
  return json(configOut(a, call, w.person));
}

/** `DELETE /me/sign-in/:provider`: forgets this person's own account. */
export function unlink(a: OrgActor, call: Call, provider: string): Response {
  const w = call.who!;
  if (provider !== 'google' && provider !== 'microsoft') fail('not_found');
  a.env.sql.run(Q.identityDeleteOfPerson, w.person.id, provider);
  a.audit(w.person, w.device.id, 'signin.unlink', `person:${w.person.id}`, { provider });
  return json(configOut(a, call, w.person));
}

// ---------------------------------------------------------------- starting

async function begin(a: OrgActor, call: Call, purpose: 'in' | 'link', person: PersonRow | null, device: { platform: string; label: string | null }, port: number | null = null): Promise<Response> {
  a.requireActive();
  const c = config(a);
  if (!c) fail('not_found', 'sign-in is not set up');
  a.rate('signin', call.ip, 'hit', 300);
  const now = a.env.clock.now();
  a.env.sql.run(Q.attemptPrune, now - 60 * 60_000);
  let d: Discovery;
  try {
    d = await discover(http(a).fetch, issuerOf(a, c!), http(a).allowHttp);
  } catch {
    fail('busy', 'the provider could not be reached', { retryAfter: 30 });
  }
  const id = crypto.randomUUID();
  const state = b64url(randomBytes(32));
  const nonce = b64url(randomBytes(32));
  const pkce = await newPkce();
  a.env.sql.run(Q.attemptInsert, id, state, purpose, call.signer!.device, call.signer!.publicKey, device.platform, device.label, person?.id ?? null, nonce, pkce.verifier, port, now, now + ATTEMPT_MS);
  const url = authorizeUrl(d!, { clientId: c!.client_id, redirect: redirectOf(call.origin), state, nonce, challenge: pkce.challenge });
  return json({ id, url, expires: now + ATTEMPT_MS });
}

/** A device that is not signed in on this server asks to sign in with the account the server offers. */
export async function start(a: OrgActor, call: Call): Promise<Response> {
  const b = bodyOf<{ device: string; publicKey: string; platform: string; label?: string; port?: number }>(call, 'http', 'signinStartRequest');
  const key = fromB64url(b.publicKey)!;
  if (call.signer!.device !== b.device || !sameBytes(call.signer!.publicKey, key)) fail('bad_signature', 'signed with another key');
  const known = a.env.sql.one<DeviceRow>(Q.deviceGet, b.device);
  if (known && known.revoked_at === null) fail('forbidden', 'device already signed in; sign in first');
  // An app is told where it listens; a browser page has no such address, and gets its answer back at its own
  // address instead (see confirm). One or the other, never both and never neither.
  const web = b.platform === 'web';
  if (web === (b.port !== undefined)) fail('bad_request', web ? 'a browser sends no port' : 'port needed', { field: 'port' });
  return begin(a, call, 'in', null, { platform: b.platform, label: b.label?.trim() || null }, web ? undefined : b.port);
}

/** A signed-in person links their own Google or Microsoft account, so a new device can sign in with it. */
export async function startLink(a: OrgActor, call: Call): Promise<Response> {
  const d = call.who!.device;
  return begin(a, call, 'link', call.who!.person, { platform: d.platform, label: d.label });
}

// ---------------------------------------------------------------- the way back

/** The provider sends the person's browser here. Nothing in the address is trusted but `state`, which was made here. */
export async function callback(a: OrgActor, req: Request, call: Call): Promise<Response> {
  a.rate('signin-callback', call.ip, 'hit', 600);
  const state = call.url.searchParams.get('state') ?? '';
  const attempt = state ? a.env.sql.one<AttemptRow>(Q.attemptByState, state) : undefined;
  if (!attempt || attempt.status !== 'waiting' || attempt.expires_at <= a.env.clock.now()) return pages.signinResult(a, req, false);

  const fail_ = (reason: string): Response => {
    a.env.sql.run(Q.attemptFail, reason, attempt.id);
    return pages.signinResult(a, req, false);
  };
  const c = config(a);
  if (!c) return fail_('provider');
  const code = call.url.searchParams.get('code');
  if (call.url.searchParams.get('error') || !code || code.length > 2048) return fail_('cancelled');

  const net = http(a);
  let claims;
  try {
    const d = await discover(net.fetch, issuerOf(a, c), net.allowHttp);
    const token = await exchange(net.fetch, d, { clientId: c.client_id, clientSecret: c.client_secret, redirect: redirectOf(call.origin), code, verifier: attempt.verifier });
    claims = await verifyIdToken(net.fetch, d, token, { provider: c.provider, tenant: c.tenant, clientId: c.client_id, nonce: attempt.nonce, now: a.env.clock.now() }, net.allowHttp);
  } catch (e) {
    return fail_(e instanceof OidcError ? e.reason : 'provider');
  }

  // The provider vouches for who this is. Before anything is decided, the person is shown which device
  // is asking and chooses (confirm below), so a link someone else sent cannot let in a device quietly.
  a.env.sql.run(Q.attemptVerified, JSON.stringify(claims), attempt.id);
  return pages.signinConfirm(a, req, { state, purpose: attempt.purpose, device: deviceName(attempt), at: Number(attempt.created_at), label: ownName(attempt), email: claims.email, name: attempt.person_id ? a.env.sql.one<PersonRow>(Q.personGet, attempt.person_id)?.name ?? '' : '' });
}

/** What the device calls itself, made safe to show. */
const ownName = (at: AttemptRow): string | null => {
  return oneLine(at.label as string | null) || null;
};
/** The kind of device, from a fixed list: the platform it says is used only to pick a name from here. */
const deviceName = (at: AttemptRow): string => ({ windows: 'A Windows device', macos: 'A Mac', linux: 'A Linux device', android: 'An Android device', ios: 'An iPhone or iPad', web: 'A browser' } as Record<string, string>)[at.platform as string] || 'A device';

/** The person's answer on the page: let the device in, or cancel. */
export async function confirm(a: OrgActor, req: Request, call: Call): Promise<Response> {
  a.rate('signin-callback', call.ip, 'hit', 600);
  const f = await pages.formOrJson(req, call);
  const attempt = f.state ? a.env.sql.one<AttemptRow>(Q.attemptByState, f.state) : undefined;
  if (!attempt || attempt.status !== 'verified' || attempt.expires_at <= a.env.clock.now() || !attempt.claims) return pages.signinResult(a, req, false);
  if (f.choice !== 'allow') {
    a.env.sql.run(Q.attemptFail, 'cancelled', attempt.id);
    return pages.signinResult(a, req, false);
  }
  const c = config(a);
  if (!c) {
    a.env.sql.run(Q.attemptFail, 'provider', attempt.id);
    return pages.signinResult(a, req, false);
  }
  const reason = await finish(a, call, c, attempt, JSON.parse(attempt.claims) as Claims);
  if (reason) a.env.sql.run(Q.attemptFail, reason, attempt.id);
  if (reason !== null || attempt.purpose !== 'in') return pages.signinResult(a, req, reason === null);
  // A browser page is sent back to the viewer carrying the secret, in the address's fragment (never sent
  // anywhere). Only the tab that began the sign-in kept what it needs to use it, so a link sent to someone
  // else ends on their page, where the secret opens nothing.
  if (!attempt.port && attempt.platform === 'web') {
    const secret = b64url(randomBytes(32));
    a.env.sql.run(Q.attemptSecret, b64url(await sha256(secret)), attempt.id);
    return pages.signinResult(a, req, true, `/web/#signin=${secret}`);
  }
  if (!attempt.port) return pages.signinResult(a, req, reason === null);
  // The device's answer is released only to a browser on that same device: this browser is sent to the
  // app's own loopback address, carrying a secret the app then shows when it asks. A link forwarded to
  // someone else ends up on their device, where nothing is listening, so the sender never gets it.
  const secret = b64url(randomBytes(32));
  a.env.sql.run(Q.attemptSecret, b64url(await sha256(secret)), attempt.id);
  return pages.signinResult(a, req, true, `http://127.0.0.1:${attempt.port}/signin?secret=${secret}`);
}

/** Decides who the verified account is. Returns why not, or null when the app can now be given its answer. */
async function finish(a: OrgActor, call: Call, c: ConfigRow, attempt: AttemptRow, claims: Claims): Promise<string | null> {
  const domains = domainsOf(c);
  const allowed = emailInDomains(claims.email, domains);
  // Link: the account belongs to the person who is signed in. With domains named, only those accounts.
  if (attempt.purpose === 'link') {
    if (domains.length > 0 && !allowed) return 'wrong_domain';
    const held = a.env.sql.one<IdentityRow>(Q.identityGet, c.provider, claims.sub);
    if (held && held.person_id !== attempt.person_id) return 'taken';
    const who = a.env.sql.one<PersonRow>(Q.personGet, attempt.person_id!);
    if (!who || who.status !== 'active') return 'no_account';
    if (!held) {
      a.env.sql.run(Q.identityDeleteOfPerson, who.id, c.provider);
      a.env.sql.run(Q.identityInsert, c.provider, claims.sub, who.id, claims.email, a.env.clock.now());
      a.audit(who, attempt.device_id, 'signin.link', `person:${who.id}`, { provider: c.provider });
    }
    a.env.sql.run(Q.attemptDone, null, who.name, attempt.id);
    return null;
  }

  // Sign in: the account is already linked, or its domain is one the organisation lets in.
  const held = a.env.sql.one<IdentityRow>(Q.identityGet, c.provider, claims.sub);
  let person: PersonRow | undefined = held ? a.env.sql.one<PersonRow>(Q.personGet, held.person_id) : undefined;
  if (held && (!person || person.status !== 'active')) return 'no_account';
  if (!person) {
    if (!allowed) return domains.length > 0 ? 'wrong_domain' : 'no_account';
    const now = a.env.clock.now();
    const id = crypto.randomUUID();
    a.env.sql.run(Q.personInsert, id, claims.name, 'member', 'active', null, claims.email, now, null, now, now);
    a.env.sql.run(Q.identityInsert, c.provider, claims.sub, id, claims.email, now);
    firstRole(a, id, claims.vouched);
    person = a.env.sql.one<PersonRow>(Q.personGet, id)!;
    a.audit(person, attempt.device_id, 'signin.create', `person:${id}`, { provider: c.provider });
  }
  const made = await makeCode(a, call.origin, { scope: 'device', personId: person.id, ttl: DEVICE_CODE_MS, by: 'sso' });
  a.env.sql.run(Q.attemptDone, made.row.short, person.name, attempt.id);
  a.audit(person, attempt.device_id, 'signin', `person:${person.id}`, { provider: c.provider });
  return null;
}

/** The app asks again, with the key that started it, until the browser has finished. */
export async function poll(a: OrgActor, call: Call, id: string): Promise<Response> {
  const at = a.env.sql.one<AttemptRow>(Q.attemptGet, id);
  // The same answer for another device's attempt as for none, so nothing is revealed.
  if (!at || at.device_id !== call.signer!.device) fail('not_found');
  if (at!.status === 'waiting' || at!.status === 'verified') {
    if (at!.expires_at <= a.env.clock.now()) {
      a.env.sql.run(Q.attemptFail, 'expired', at!.id);
      return json({ state: 'failed', reason: 'expired' });
    }
    return json({ state: 'waiting' });
  }
  if (at!.status === 'failed') return json({ state: 'failed', reason: at!.reason ?? 'provider' });
  if (at!.status === 'used') return json({ state: 'failed', reason: 'expired' });
  // Done. A sign-in's code is handed over once, to the device that asked, and only when it shows the secret
  // its own browser was given (see confirm). Without it the answer is the same as not finished yet.
  if (at!.purpose === 'in' && at!.secret_hash) {
    const shown = call.url.searchParams.get('secret') ?? '';
    if (shown.length > 100 || b64url(await sha256(shown)) !== at!.secret_hash) return json({ state: 'waiting' });
  }
  const out: Record<string, unknown> = { state: 'done', as: at!.as_name };
  if (at!.code) {
    out.code = at!.code;
    a.env.sql.run(Q.attemptUsed, at!.id);
  }
  return json(out);
}

// ---------------------------------------------------------------- sign in with an account Openote is registered with
//
// No registration by the server's owner: the app does the browser sign-in itself (PKCE, on the device's own
// loopback address) with Openote's public client id, and gives the provider's signed token to the server. The
// token is good only here because it carries the nonce this server made for this one attempt, and the attempt
// belongs to the device key that signs the finish. Nothing is trusted but the token and the provider's own keys.

const builtInId = (a: OrgActor, p: BuiltInProvider): string => a.env.oidc?.builtIn?.[p] ?? BUILT_IN[p].clientId;

interface OrgRow {
  [k: string]: string | number | null;
  provider: string;
  tenant: string;
  label: string;
}

interface CustomRow {
  [k: string]: string | number | null;
  issuer: string;
  client_id: string;
  label: string;
  domains: string;
}
const customOf = (a: OrgActor): CustomRow | undefined => a.env.sql.one<CustomRow>(Q.signinCustomGet);
/** Calls an admin-named address, so through the host's guarded fetch where there is one (no private places). */
const customFetch = (a: OrgActor): OidcFetch => a.env.oidc?.fetch ?? a.env.fetch ?? ((u, i) => fetch(u, i));

/** What anyone may ask before they have an account: which providers can sign them in. */
export function appOptions(a: OrgActor): Response {
  const providers: Record<string, string>[] = (Object.keys(BUILT_IN) as BuiltInProvider[]).map((provider) => ({ provider, clientId: builtInId(a, provider) })).filter((p) => p.clientId);
  const c = customOf(a);
  if (c) providers.push({ provider: 'oidc', clientId: c.client_id, issuer: c.issuer, ...(c.label ? { label: c.label } : {}) });
  return json({ providers });
}

const customOut = (c: CustomRow | undefined) => ({ issuer: c?.issuer ?? '', clientId: c?.client_id ?? '', label: c?.label ?? '', domains: c ? (JSON.parse(c.domains) as string[]) : [] });

export function customGet(a: OrgActor): Response {
  return json(customOut(customOf(a)));
}

/** An admin names their organisation's own sign-in: its address, the id it registered for Openote, and who may join. */
export async function customPut(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const b = bodyOf<{ issuer: string; clientId: string; label?: string; domains: string[] }>(call, 'management', 'signinCustomPut');
  const net = http(a);
  const issuer = b.issuer.trim().replace(/\/+$/, '');
  let u: URL;
  try {
    u = new URL(issuer);
  } catch {
    fail('bad_request', 'not an address', { field: 'issuer' });
  }
  if ((u!.protocol !== 'https:' && !(net.allowHttp && u!.protocol === 'http:')) || u!.search || u!.hash || u!.username) fail('bad_request', 'an https address', { field: 'issuer' });
  const domains = [...new Set(b.domains.map((d) => d.trim().toLowerCase().replace(/^@/, '')).filter(Boolean))];
  // Only people at these addresses join, so there is always a list: a provider that signs in everyone (a public one)
  // must never let in everyone.
  if (domains.length === 0 || domains.some((d) => !/^[a-z0-9.-]{1,253}$/.test(d))) fail('bad_request', 'the email domains that may join', { field: 'domains' });
  // The address must really be a sign-in provider that names itself as that address.
  try {
    const d = await discover(customFetch(a), issuer, net.allowHttp);
    if (d.issuer !== issuer) throw new OidcError('provider', 'issuer differs');
  } catch {
    fail('bad_request', 'that address is not a sign-in provider', { field: 'issuer' });
  }
  a.env.sql.run(Q.signinCustomPut, issuer, b.clientId.trim(), oneLine(b.label ?? '') ?? '', JSON.stringify(domains), w.person.id, a.env.clock.now());
  a.audit(w.person, w.device.id, 'signin.custom', 'org', { issuer });
  return json(customOut(customOf(a)));
}

export function customDelete(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  a.env.sql.run(Q.signinCustomDelete);
  a.audit(w.person, w.device.id, 'signin.custom.off', 'org');
  return json(customOut(undefined));
}

/** The organisations an admin has let in. */
export function orgsGet(a: OrgActor): Response {
  return json({ provider: 'microsoft', orgs: a.env.sql.all<OrgRow>(Q.signinOrgList, 'microsoft').map((o) => ({ tenant: o.tenant, label: o.label })) });
}

/** An admin names the organisations whose people join by signing in. Replaces the list. */
export function orgsPut(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  const b = bodyOf<{ provider: 'microsoft'; orgs: { tenant: string; label?: string }[] }>(call, 'management', 'signinOrgsPut');
  const now = a.env.clock.now();
  const seen = new Set<string>();
  if (b.orgs.some((o) => o.tenant.toLowerCase() === MICROSOFT_PERSONAL)) fail('bad_request', 'personal accounts are not an organisation', { field: 'orgs' });
  a.env.sql.run(Q.signinOrgClear, b.provider);
  for (const o of b.orgs) {
    const tenant = o.tenant.toLowerCase();
    if (seen.has(tenant)) continue;
    seen.add(tenant);
    a.env.sql.run(Q.signinOrgInsert, b.provider, tenant, oneLine(o.label ?? '') ?? '', w.person.id, now);
  }
  a.audit(w.person, w.device.id, 'signin.orgs', 'org', { provider: b.provider, count: seen.size });
  return orgsGet(a);
}

/** A device that is not on this server yet asks to sign in with an account. The answer carries the nonce to put in the sign-in request. */
export async function appStart(a: OrgActor, call: Call): Promise<Response> {
  a.requireActive();
  const b = bodyOf<{ device: string; publicKey: string; platform: string; label?: string }>(call, 'http', 'signinStartRequest');
  const key = fromB64url(b.publicKey)!;
  if (call.signer!.device !== b.device || !sameBytes(call.signer!.publicKey, key)) fail('bad_signature', 'signed with another key');
  const known = a.env.sql.one<DeviceRow>(Q.deviceGet, b.device);
  if (known && known.revoked_at === null) fail('forbidden', 'device already signed in; sign in first');
  a.rate('signin', call.ip, 'hit', 300);
  const now = a.env.clock.now();
  a.env.sql.run(Q.attemptPrune, now - 60 * 60_000);
  const id = crypto.randomUUID();
  const nonce = b64url(randomBytes(32));
  a.env.sql.run(Q.attemptInsert, id, b64url(randomBytes(32)), 'in', b.device, call.signer!.publicKey, b.platform, b.label?.trim() || null, null, nonce, '', null, now, now + ATTEMPT_MS);
  return json({ id, nonce, expires: now + ATTEMPT_MS });
}

const refused = (reason: string): Response => json({ state: 'failed', reason });

/** The device hands over the provider's signed token. Decided here, and the code is handed back in the same answer. */
export async function appFinish(a: OrgActor, call: Call): Promise<Response> {
  a.requireActive();
  a.rate('signin', call.ip, 'hit', 300);
  const b = bodyOf<{ id: string; provider: string; idToken: string }>(call, 'http', 'signinAppFinishRequest');
  if (!isBuiltIn(b.provider) && b.provider !== 'oidc') fail('bad_request', 'unknown provider', { field: 'provider' });
  const found = a.env.sql.one<AttemptRow>(Q.attemptGet, b.id);
  // The same answer for another device's attempt as for none, so nothing is revealed.
  if (!found || found.device_id !== call.signer!.device || found.purpose !== 'in' || found.port !== null || found.verifier !== '') fail('not_found');
  const at = found!;
  const provider = b.provider as BuiltInProvider | 'oidc';
  if (at.status !== 'waiting') return refused('expired');
  // One go: the attempt is spent before anything is checked, so a stolen or replayed token cannot try again.
  a.env.sql.run(Q.attemptUsed, at.id);
  if (at.expires_at <= a.env.clock.now()) return refused('expired');
  const custom = provider === 'oidc' ? customOf(a) : undefined;
  const clientId = provider === 'oidc' ? custom?.client_id : builtInId(a, provider);
  if (!clientId) return refused('provider');

  const net = http(a);
  let claims: Claims;
  try {
    if (provider === 'oidc') {
      const d = await discover(customFetch(a), custom!.issuer, net.allowHttp);
      if (d.issuer !== custom!.issuer) throw new OidcError('provider', 'issuer differs');
      claims = await verifyIdToken(customFetch(a), d, b.idToken, { provider: 'oidc', tenant: '', clientId, nonce: at.nonce, now: a.env.clock.now() }, net.allowHttp);
    } else {
      const d = await discover(net.fetch, net.issuers.microsoft(MICROSOFT_ANY), net.allowHttp);
      claims = await verifyIdToken(net.fetch, d, b.idToken, { provider: 'microsoft', tenant: MICROSOFT_ANY, clientId, nonce: at.nonce, now: a.env.clock.now(), anyTenant: true }, net.allowHttp);
    }
  } catch (e) {
    return refused(e instanceof OidcError ? e.reason : 'provider');
  }

  // Already linked to a person: they are that person. Otherwise only an organisation an admin allowed joins,
  // and only as an ordinary member: the directory is named by the signed token, never by anything the app says.
  const held = a.env.sql.one<IdentityRow>(Q.identityGet, provider, claims.sub);
  let person: PersonRow | undefined = held ? a.env.sql.one<PersonRow>(Q.personGet, held.person_id) : undefined;
  if (held && (!person || person.status !== 'active')) return refused('no_account');
  if (!person) {
    // Microsoft: the directory the signed token names is one an admin allowed. An organisation's own provider:
    // the address in the signed token is at one of the domains the admin listed.
    const allowed = provider === 'oidc' ? emailInDomains(claims.email, JSON.parse(custom!.domains) as string[]) : !!a.env.sql.one<OrgRow>(Q.signinOrgGet, provider, (claims.tid ?? '').toLowerCase());
    if (!allowed) return refused('wrong_domain');
    const now = a.env.clock.now();
    const id = crypto.randomUUID();
    a.env.sql.run(Q.personInsert, id, claims.name, 'member', 'active', null, claims.email, now, null, now, now);
    a.env.sql.run(Q.identityInsert, provider, claims.sub, id, claims.email, now);
    firstRole(a, id, claims.vouched);
    person = a.env.sql.one<PersonRow>(Q.personGet, id)!;
    a.audit(person, at.device_id, 'signin.create', `person:${id}`, { provider });
  }
  const made = await makeCode(a, call.origin, { scope: 'device', personId: person.id, ttl: DEVICE_CODE_MS, by: 'sso' });
  a.audit(person, at.device_id, 'signin', `person:${person.id}`, { provider });
  return json({ state: 'done', code: made.row.short, as: person.name });
}

/**
 * An admin adds their own organisation by signing in to it: the server asks for a one-off number, the app
 * signs the admin in at Microsoft with it, and the directory the signed token names is added. Nobody has to
 * find or type a directory ID.
 */
export async function orgStart(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  a.requireActive();
  a.rate('signin', call.ip, 'hit', 300);
  const now = a.env.clock.now();
  a.env.sql.run(Q.attemptPrune, now - 60 * 60_000);
  const id = crypto.randomUUID();
  const nonce = b64url(randomBytes(32));
  a.env.sql.run(Q.attemptInsert, id, b64url(randomBytes(32)), 'link', w.device.id, call.signer!.publicKey, w.device.platform, null, w.person.id, nonce, '', null, now, now + ATTEMPT_MS);
  return json({ id, nonce, expires: now + ATTEMPT_MS });
}

/**
 * Step two, not asked about: the admin's signed token is checked now (it only lasts minutes) and the
 * directory it names is kept on the attempt. Nothing is added yet; `orgAdd` does that, and is one of the
 * big actions a new admin asks about.
 */
export async function orgVerify(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  a.rate('signin', call.ip, 'hit', 300);
  const b = bodyOf<{ id: string; idToken: string }>(call, 'management', 'signinOrgVerifyRequest');
  const found = a.env.sql.one<AttemptRow>(Q.attemptGet, b.id);
  if (!found || found.person_id !== w.person.id || found.device_id !== w.device.id || found.purpose !== 'link' || found.verifier !== '') fail('not_found');
  const at = found!;
  if (at.status !== 'waiting' || at.expires_at <= a.env.clock.now()) fail('bad_request', 'expired', { field: 'id' });
  const clientId = builtInId(a, 'microsoft');
  if (!clientId) fail('bad_request', 'sign-in not available', { field: 'id' });
  const net = http(a);
  let claims: Claims;
  try {
    const d = await discover(net.fetch, net.issuers.microsoft(MICROSOFT_ANY), net.allowHttp);
    claims = await verifyIdToken(net.fetch, d, b.idToken, { provider: 'microsoft', tenant: MICROSOFT_ANY, clientId, nonce: at.nonce, now: a.env.clock.now(), anyTenant: true }, net.allowHttp);
  } catch (e) {
    // One go: a token that did not hold uses the attempt up.
    a.env.sql.run(Q.attemptFail, 'provider', at.id);
    fail('bad_request', e instanceof OidcError && e.reason === 'wrong_domain' ? 'personal' : 'provider', { field: 'idToken' });
  }
  const tenant = claims!.tid!.toLowerCase();
  // Named after the address the admin signed in with, as a first guess they can see in the list.
  const label = oneLine(claims!.email.slice(claims!.email.lastIndexOf('@') + 1)) ?? '';
  a.env.sql.run(Q.attemptVerified, JSON.stringify({ tenant, label }), at.id);
  // Kept as long as a request waits for another admin (approvals.ts), so approving later still works.
  a.env.sql.run(Q.attemptExtend, a.env.clock.now() + 3 * 86_400_000 + ATTEMPT_MS, at.id);
  return json({ id: at.id, tenant, label });
}

/** Step three, a big action: adds the directory the admin proved they belong to. A new admin's goes to the others to approve. */
export function orgAdd(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  const b = bodyOf<{ id: string }>(call, 'management', 'signinOrgAddRequest');
  const found = a.env.sql.one<AttemptRow>(Q.attemptGet, b.id);
  if (!found || found.person_id !== w.person.id || found.purpose !== 'link' || found.verifier !== '' || found.status !== 'verified' || !found.claims || found.expires_at <= a.env.clock.now()) fail('not_found');
  const { tenant, label } = JSON.parse(found!.claims!) as { tenant: string; label: string };
  a.env.sql.run(Q.attemptUsed, found!.id);
  if (!a.env.sql.one<OrgRow>(Q.signinOrgGet, 'microsoft', tenant)) {
    a.env.sql.run(Q.signinOrgInsert, 'microsoft', tenant, label, w.person.id, a.env.clock.now());
    a.audit(w.person, w.device.id, 'signin.orgs', 'org', { provider: 'microsoft', added: tenant });
  }
  return orgsGet(a);
}
