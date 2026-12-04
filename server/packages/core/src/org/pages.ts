// The server's own pages (07 §6): setup, recovery, status, join links. Plain HTML, no scripts, no
// outside resources. Their words are in one table (WORDS) so they can be translated into the seven
// languages before a release (CLAUDE.md); English only for now, noted in PROGRESS.md.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { fromUtf8, sameBytes, sameText, sha256 } from '../auth/bytes.js';
import { newRecoveryCode, normaliseRecoveryCode, showRecoveryCode } from '../auth/codes.js';
import { SERVER_VERSION } from '../version.js';
import type { OrgActor } from './actor.js';
import type { Call } from './gate.js';
import { Q } from './queries.js';
import { putSetting } from './settings.js';
import { makeCode, RECOVERY_CODE_MS, SIGN_IN_CODE_MS } from './identity.js';
import type { CodeRow, PersonRow } from './rows.js';

const WORDS = {
  title: 'Openote server',
  working: 'Working',
  waiting: 'Waiting to be set up',
  moved: 'This server has moved.',
  version: 'Version',
  setupTitle: 'Set up your Openote server',
  kind: 'What kind of organisation?',
  school: 'School',
  business: 'Business',
  personal: 'Just me',
  name: 'Name of the organisation',
  timeZone: 'Time zone',
  language: 'Language',
  updates: 'Update automatically',
  updatesTime: 'Update time',
  adminName: 'Your name',
  adminHint: 'You will be the first admin.',
  recovery: 'Recovery code',
  recoveryHint: 'Keep this somewhere safe. It is the only way back in if every admin device is lost. It is shown once.',
  saved: "I've saved the recovery code",
  finish: 'Finish',
  doneTitle: 'Your server is ready',
  doneHint: 'Join from Openote on your device: Notebooks, Add notebook, Join with a code. Type the address and this code. It works once, for 24 hours.',
  address: 'Address',
  code: 'Code',
  openLink: 'Open in Openote',
  recoverTitle: 'Recover admin access',
  recoverHint: 'Type the recovery code. You will get a one-time admin code, valid for an hour, and a new recovery code.',
  recoverButton: 'Recover',
  newRecovery: 'Your new recovery code. The old one no longer works.',
  joinTitle: 'Join in Openote',
  joinHint: 'Open Openote on your device, then Notebooks, Add notebook, Join with a code, and type this address and code.',
  getApp: 'Get Openote',
  badLink: 'This link no longer works. Ask for a new one.',
};

const esc = (s: string) => s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]!);

/** Openote's colours as plain CSS (style guide tokens: ink, paper), light and dark. */
const CSS = `:root{--ink:#1d2a3a;--paper:#fbfaf7;--line:#d9d5cc;--muted:#5b6573;--accent:#24456b}
@media (prefers-color-scheme:dark){:root{--ink:#e8e6e1;--paper:#16191d;--line:#343a42;--muted:#a3abb6;--accent:#9fbfe6}}
body{margin:0;background:var(--paper);color:var(--ink);font:16px/1.5 system-ui,sans-serif}
main{max-width:560px;margin:0 auto;padding:32px 16px}h1{font-size:24px;margin:0 0 16px}
label{display:block;margin:16px 0 4px;font-weight:600}input,select{font:inherit;padding:8px;border:1px solid var(--line);border-radius:6px;background:transparent;color:inherit;width:100%;box-sizing:border-box}
.check{display:flex;gap:8px;align-items:center;font-weight:400}.check input{width:auto}
.big{font:600 32px/1.3 ui-monospace,monospace;letter-spacing:.06em;word-break:break-all}
.hint{color:var(--muted)}button,.button{font:inherit;font-weight:600;margin-top:24px;padding:10px 18px;border-radius:6px;border:0;background:var(--accent);color:var(--paper);cursor:pointer;text-decoration:none;display:inline-block}`;

function page(title: string, body: string, status = 200): Response {
  return new Response(
    `<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${esc(title)}</title><style>${CSS}</style></head><body><main>${body}</main></body></html>`,
    {
      status,
      headers: {
        'Content-Type': 'text/html; charset=utf-8',
        'Content-Security-Policy': "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'",
      },
    },
  );
}

export function status(a: OrgActor): Response {
  const o = a.org();
  const state = o.state === 'setup' ? WORDS.waiting : o.state === 'moved' ? WORDS.moved : WORDS.working;
  return page(WORDS.title, `<h1>${esc(WORDS.title)}</h1><p>${esc(state)}</p><p class="hint">${esc(WORDS.version)} ${esc(SERVER_VERSION)}</p>`);
}

/** Setup is possible only in `setup` state and only with the setup token; no token set means never (12 §9). */
async function setupAllowed(a: OrgActor, code: string | null): Promise<void> {
  if (a.org().state !== 'setup') fail('not_found');
  const expected = await a.env.secrets.get('SETUP_TOKEN');
  if (!expected || !code || !sameText(code, expected)) fail('forbidden', 'setup code');
}

export async function setupForm(a: OrgActor, call: Call): Promise<Response> {
  const code = call.url.searchParams.get('code');
  await setupAllowed(a, code);
  const recovery = showRecoveryCode(newRecoveryCode());
  return page(
    WORDS.setupTitle,
    `<h1>${esc(WORDS.setupTitle)}</h1><form method="post" action="/setup">
<input type="hidden" name="code" value="${esc(code!)}"><input type="hidden" name="recoveryCode" value="${esc(recovery)}">
<label>${esc(WORDS.kind)}</label><label class="check"><input type="radio" name="kind" value="school" checked> ${esc(WORDS.school)}</label><label class="check"><input type="radio" name="kind" value="business"> ${esc(WORDS.business)}</label><label class="check"><input type="radio" name="kind" value="personal"> ${esc(WORDS.personal)}</label>
<label for="name">${esc(WORDS.name)}</label><input id="name" name="name" required maxlength="120">
<label for="tz">${esc(WORDS.timeZone)}</label><input id="tz" name="timeZone" value="Australia/Sydney" required maxlength="64">
<label for="lang">${esc(WORDS.language)}</label><select id="lang" name="locale"><option value="en-AU">English</option><option value="de">Deutsch</option><option value="es">Español</option><option value="fr">Français</option><option value="it">Italiano</option><option value="pt">Português</option><option value="zh">中文</option></select>
<label class="check"><input type="checkbox" name="updatesAuto" value="true" checked> ${esc(WORDS.updates)}</label>
<label for="ut">${esc(WORDS.updatesTime)}</label><input id="ut" name="updatesTime" value="00:00" pattern="([01][0-9]|2[0-3]):[0-5][0-9]" required>
<label for="admin">${esc(WORDS.adminName)}</label><input id="admin" name="adminName" required maxlength="120"><p class="hint">${esc(WORDS.adminHint)}</p>
<label>${esc(WORDS.recovery)}</label><p class="big">${esc(recovery)}</p><p class="hint">${esc(WORDS.recoveryHint)}</p>
<label class="check"><input type="checkbox" name="saved" value="true" required> ${esc(WORDS.saved)}</label>
<button type="submit">${esc(WORDS.finish)}</button></form>`,
  );
}

async function formOrJson(req: Request, call: Call): Promise<Record<string, string>> {
  const type = req.headers.get('Content-Type') ?? '';
  if (type.startsWith('application/x-www-form-urlencoded')) {
    return Object.fromEntries(new URLSearchParams(fromUtf8(call.body)));
  }
  const j = call.json<Record<string, unknown>>();
  return Object.fromEntries(Object.entries(j).map(([k, v]) => [k, String(v)]));
}

const NAME = /^[^\u0000-\u001f\u007f]{1,120}$/;

export async function setupFinish(a: OrgActor, req: Request, call: Call): Promise<Response> {
  const f = await formOrJson(req, call);
  await setupAllowed(a, f.code ?? null);
  const kind = f.kind === 'business' || f.kind === 'personal' ? f.kind : 'school';
  const name = (f.name ?? '').trim();
  const adminName = (f.adminName ?? '').trim();
  const timeZone = (f.timeZone ?? '').trim();
  const locale = ['en-AU', 'de', 'es', 'fr', 'it', 'pt', 'zh'].includes(f.locale ?? '') ? f.locale! : 'en-AU';
  const recovery = normaliseRecoveryCode(f.recoveryCode ?? '');
  if (!NAME.test(name)) fail('bad_request', 'name', { field: 'name' });
  if (!NAME.test(adminName)) fail('bad_request', 'adminName', { field: 'adminName' });
  if (!/^[A-Za-z0-9_+\-/]{1,64}$/.test(timeZone)) fail('bad_request', 'timeZone', { field: 'timeZone' });
  if (!recovery) fail('bad_request', 'recoveryCode', { field: 'recoveryCode' });
  if (f.saved !== 'true') fail('bad_request', 'saved', { field: 'saved' });
  const updatesTime = /^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(f.updatesTime ?? '') ? f.updatesTime! : '00:00';

  const sql = a.env.sql;
  const now = a.env.clock.now();
  const recoveryHash = await sha256(recovery!);
  const adminId = crypto.randomUUID();
  sql.tx(() => {
    if (sql.run(Q.orgFinishSetup, name, kind, timeZone, locale, now).changes !== 1) fail('not_found');
    sql.run(Q.personInsert, adminId, adminName, 'admin', 'active', null, null, now, null, now, now);
    sql.run(Q.secretHashPut, 'recovery', recoveryHash, now);
    putSetting(sql, 'updates.auto', f.updatesAuto === 'true', adminId, now);
    putSetting(sql, 'updates.time', updatesTime, adminId, now);
  });
  const admin = sql.one<PersonRow>(Q.personGet, adminId)!;
  const made = await makeCode(a, call.origin, { scope: 'device', personId: adminId, ttl: SIGN_IN_CODE_MS, by: adminId });
  a.audit(admin, null, 'org.setup', `org:${a.org().id}`, { kind });
  return done(req, call.origin, made.shown, made.link, made.row, WORDS.doneTitle, WORDS.doneHint, null);
}

function done(req: Request, origin: string, code: string, link: string, row: CodeRow, title: string, hint: string, newRecovery: string | null): Response {
  if ((req.headers.get('Accept') ?? '').includes('application/json')) {
    return json({ address: origin, code, link, expires: row.expires_at, ...(newRecovery ? { recoveryCode: newRecovery } : {}) }, 201);
  }
  return page(
    title,
    `<h1>${esc(title)}</h1><p class="hint">${esc(hint)}</p><label>${esc(WORDS.address)}</label><p class="big">${esc(origin)}</p><label>${esc(WORDS.code)}</label><p class="big">${esc(code)}</p>
<a class="button" href="${esc(link)}">${esc(WORDS.openLink)}</a>${newRecovery ? `<label>${esc(WORDS.recovery)}</label><p class="hint">${esc(WORDS.newRecovery)}</p><p class="big">${esc(newRecovery)}</p>` : ''}`,
    201,
  );
}

export function recoverForm(a: OrgActor, _call: Call): Response {
  if (a.org().state !== 'active') fail('not_found');
  return page(
    WORDS.recoverTitle,
    `<h1>${esc(WORDS.recoverTitle)}</h1><p class="hint">${esc(WORDS.recoverHint)}</p><form method="post" action="/recover"><label for="rc">${esc(WORDS.recovery)}</label><input id="rc" name="recoveryCode" required autocomplete="off"><button type="submit">${esc(WORDS.recoverButton)}</button></form>`,
  );
}

export async function recoverFinish(a: OrgActor, req: Request, call: Call): Promise<Response> {
  if (a.org().state !== 'active') fail('not_found');
  a.rate('recover', call.ip, 'check', 10);
  const f = await formOrJson(req, call);
  const given = normaliseRecoveryCode(f.recoveryCode ?? '');
  const stored = a.env.sql.one<{ hash: Uint8Array }>(Q.secretHashGet, 'recovery');
  if (!given || !stored || !sameBytes(await sha256(given), stored.hash)) {
    a.rate('recover', call.ip, 'hit', 10);
    fail('forbidden', 'recovery code');
  }
  // A one-time code that makes a new admin (05 §7), and a new recovery code, shown once.
  const fresh = newRecoveryCode();
  a.env.sql.run(Q.secretHashPut, 'recovery', await sha256(fresh), a.env.clock.now());
  const made = await makeCode(a, call.origin, { scope: 'admin', ttl: RECOVERY_CODE_MS, by: 'recovery' });
  a.audit(null, null, 'org.recovery', `code:${made.row.id}`, { ip: call.ip });
  return done(req, call.origin, made.shown, made.link, made.row, WORDS.doneTitle, WORDS.doneHint, showRecoveryCode(fresh));
}

/** `/j/<token>` opened in a browser (07 S2): the address and code to type. */
export async function joinLink(a: OrgActor, call: Call, token: string): Promise<Response> {
  const row = /^[A-Za-z0-9_-]{43}$/.test(token) ? a.env.sql.one<CodeRow>(Q.codeByTokenHash, await sha256(token)) : undefined;
  if (!row || row.state !== 'active' || (row.expires_at !== null && row.expires_at <= a.env.clock.now())) {
    return page(WORDS.joinTitle, `<h1>${esc(WORDS.joinTitle)}</h1><p>${esc(WORDS.badLink)}</p>`, 404);
  }
  const shown = `${row.short.slice(0, 4)}-${row.short.slice(4)}`;
  return page(
    WORDS.joinTitle,
    `<h1>${esc(WORDS.joinTitle)}</h1><p class="hint">${esc(WORDS.joinHint)}</p><label>${esc(WORDS.address)}</label><p class="big">${esc(call.origin)}</p><label>${esc(WORDS.code)}</label><p class="big">${esc(shown)}</p><a class="button" href="https://openote.org/">${esc(WORDS.getApp)}</a>`,
  );
}

