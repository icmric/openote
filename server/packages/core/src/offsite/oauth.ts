// Signing in to Google Drive or OneDrive from a server that has no browser: the "device" sign-in. The server
// asks for a short code, the admin types it at Google's or Microsoft's own page on any device, and the server
// asks until it is given a token. The password never comes near the server.
//   Google: https://developers.google.com/identity/protocols/oauth2/limited-input-device
//   Microsoft: https://learn.microsoft.com/entra/identity-platform/v2-oauth2-device-code
import type { DriveApp, DriveKind } from './apps.js';
import { TargetError, type Fetch } from './target.js';

/** Only what Openote itself put there: Google's `drive.file`, Microsoft's own-folder permission. */
const SCOPE: Record<DriveKind, string> = {
  google: 'https://www.googleapis.com/auth/drive.file',
  microsoft: 'Files.ReadWrite.AppFolder offline_access',
};
const START: Record<DriveKind, string> = {
  google: 'https://oauth2.googleapis.com/device/code',
  microsoft: 'https://login.microsoftonline.com/common/oauth2/v2.0/devicecode',
};
const TOKEN: Record<DriveKind, string> = {
  google: 'https://oauth2.googleapis.com/token',
  microsoft: 'https://login.microsoftonline.com/common/oauth2/v2.0/token',
};

export interface DeviceCode {
  deviceCode: string;
  userCode: string;
  url: string;
  /** Seconds. */
  interval: number;
  expiresIn: number;
}
export interface Tokens {
  access: string;
  /** Seconds. */
  expiresIn: number;
  /** Microsoft gives a new one each time, Google only the first. */
  refresh?: string;
}

async function post(f: Fetch, url: string, fields: Record<string, string>): Promise<{ status: number; body: Record<string, unknown> }> {
  let res: Response;
  try {
    res = await f(url, { method: 'POST', headers: { 'Content-Type': 'application/x-www-form-urlencoded', Accept: 'application/json' }, body: new URLSearchParams(fields).toString(), redirect: 'manual' });
  } catch (e) {
    throw new TargetError('unreachable', String(e));
  }
  const body = (await res.json().catch(() => ({}))) as Record<string, unknown>;
  return { status: res.status, body: typeof body === 'object' && body !== null ? body : {} };
}
const text = (v: unknown): string => (typeof v === 'string' ? v : '');
const whole = (v: unknown, or: number): number => (Number.isFinite(Number(v)) && Number(v) > 0 ? Math.ceil(Number(v)) : or);

/** Asks for the code to show. */
export async function startDevice(f: Fetch, kind: DriveKind, app: DriveApp): Promise<DeviceCode> {
  const { status, body } = await post(f, START[kind], { client_id: app.id, scope: SCOPE[kind] });
  // Google says `verification_url`, Microsoft `verification_uri`.
  const url = text(body.verification_url) || text(body.verification_uri);
  if (status !== 200 || !text(body.device_code) || !text(body.user_code) || !url.startsWith('https://')) throw new TargetError('bad_answer', `device code ${status} ${text(body.error) || text(body.error_code)}`);
  return { deviceCode: text(body.device_code), userCode: text(body.user_code), url, interval: whole(body.interval, 5), expiresIn: whole(body.expires_in, 900) };
}

export type Polled = { state: 'waiting' | 'slower' | 'declined' | 'expired' } | { state: 'done'; tokens: Tokens & { refresh: string } };

/** Asks whether the admin has finished. */
export async function pollDevice(f: Fetch, kind: DriveKind, app: DriveApp, deviceCode: string): Promise<Polled> {
  const { status, body } = await post(f, TOKEN[kind], { client_id: app.id, ...(app.secret ? { client_secret: app.secret } : {}), device_code: deviceCode, grant_type: 'urn:ietf:params:oauth:grant-type:device_code' });
  if (status === 200) {
    const t = tokensOf(body);
    // Google lets a person untick the one permission this needs, and still says yes.
    const allowed = kind === 'google' ? text(body.scope).split(' ').includes(SCOPE.google) : /files\.readwrite\.appfolder/i.test(text(body.scope));
    if (!t.refresh || !allowed) return { state: 'declined' };
    return { state: 'done', tokens: { ...t, refresh: t.refresh } };
  }
  switch (text(body.error)) {
    case 'authorization_pending':
      return { state: 'waiting' };
    case 'slow_down':
      return { state: 'slower' };
    case 'access_denied':
    case 'authorization_declined':
    case 'admin_policy_enforced':
    case 'org_internal':
      return { state: 'declined' };
    case 'expired_token':
    case 'invalid_grant':
    case 'bad_verification_code':
      return { state: 'expired' };
  }
  if (status >= 500 || status === 429) return { state: 'slower' };
  throw new TargetError('bad_answer', `token ${status} ${text(body.error)}`);
}

/** A fresh access token. `signin` means the person must sign in again: taken back, expired, or a changed password. */
export async function refresh(f: Fetch, kind: DriveKind, app: DriveApp, token: string): Promise<Tokens> {
  const { status, body } = await post(f, TOKEN[kind], { client_id: app.id, ...(app.secret ? { client_secret: app.secret } : {}), refresh_token: token, grant_type: 'refresh_token', ...(kind === 'microsoft' ? { scope: SCOPE.microsoft } : {}) });
  if (status === 200 && text(body.access_token)) return tokensOf(body);
  if (['invalid_grant', 'interaction_required', 'consent_required', 'login_required'].includes(text(body.error))) throw new TargetError('signin', `refresh ${text(body.error)}`);
  throw new TargetError(status === 429 || status >= 500 ? 'unreachable' : 'bad_answer', `refresh ${status} ${text(body.error)}`);
}

function tokensOf(body: Record<string, unknown>): Tokens {
  return { access: text(body.access_token), expiresIn: whole(body.expires_in, 3600), ...(text(body.refresh_token) ? { refresh: text(body.refresh_token) } : {}) };
}
