// The server's own pages (07 §6, mockups S1 to S3): setup, recovery, status, join links. Plain HTML,
// no scripts, no outside resources. Their words, in the seven languages, are in page-words.ts.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { fromUtf8, sameBytes, sameText, sha256 } from '../auth/bytes.js';
import { newRecoveryCode, normaliseRecoveryCode, normaliseShortCode, showRecoveryCode, showShortCode } from '../auth/codes.js';
import { SERVER_VERSION } from '../version.js';
import { INTERNAL_PREFIX } from '../internal.js';
import { pickLang, wordsFor, type Lang, type Words } from './page-words.js';
import { RECOVER_PER_NETWORK_HOUR, type OrgActor } from './actor.js';
import type { Call } from './gate.js';
import { Q } from './queries.js';
import { putSetting, TOGETHER, webAllowed } from './settings.js';
import { dropHalfImport } from '../archive/org.js';
import { couldBeCode, makeCode, RECOVERY_CODE_MS, SIGN_IN_CODE_MS } from './identity.js';
import type { CodeRow, PersonRow, SpaceRow } from './rows.js';
import type { NotebookRow } from './access.js';

const esc = (s: string) => s.replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]!);

/** A page's words and language, from the organisation's language once set up, else the browser's. */
function wordsOf(a: OrgActor, req: Request): { w: Words; lang: Lang } {
  const o = a.org();
  const lang = pickLang(o.state === 'setup' ? null : o.locale, req.headers.get('Accept-Language'));
  return { w: wordsFor(lang), lang };
}

/**
 * Openote's look as plain CSS (style guide tokens): paper and ink in light, night and moon in dark;
 * one filled ink button per page, outlined for the rest; 8 px rounded rectangles; brass only in the mark.
 */
const CSS = `:root{color-scheme:light dark;--bg:#faf9f7;--card:#fff;--text:#211f1b;--muted:#6e6b63;--line:#e7e5df;--ink:#4a45d6;--on-ink:#fff;--tint:#eef0ff;--ok:#2e8b57;--wait:#9a968c;--panel:#f2f1ed}
@media (prefers-color-scheme:dark){:root{--bg:#17161c;--card:#1e1d24;--text:#f6f4fa;--muted:#a8a4b3;--line:#33313c;--ink:#9aa0f5;--on-ink:#17161c;--tint:#26252e;--panel:#26252e}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--text);font:15px/1.5 system-ui,-apple-system,"Segoe UI",sans-serif}
main{max-width:560px;margin:0 auto;padding:40px 16px 56px}
.brand{display:flex;align-items:center;gap:10px;font-weight:600;margin-bottom:24px}.brand svg{flex:none}
h1{font-size:24px;line-height:1.25;margin:0 0 8px}.lead,.hint{color:var(--muted)}.lead{margin:0 0 20px}.hint{font-size:13px;margin:4px 0 0}
.note{background:var(--panel);border-radius:8px;padding:10px 12px;font-size:13px;margin:0 0 20px}
section{display:grid;grid-template-columns:28px 1fr;gap:0 12px;border-top:1px solid var(--line);padding:18px 0}
.n{width:24px;height:24px;border-radius:50%;background:var(--tint);color:var(--ink);font-size:12px;font-weight:600;display:flex;align-items:center;justify-content:center}
h2{font-size:15px;margin:2px 0 8px}label{display:block;font-size:13px;color:var(--muted);margin:12px 0 4px}h2+label{margin-top:0}
input[type=text],input:not([type]),select{font:inherit;padding:8px 10px;border:1px solid var(--line);border-radius:8px;background:var(--card);color:inherit;width:100%}
input:focus-visible,select:focus-visible,.button:focus-visible,button:focus-visible{outline:2px solid var(--ink);outline-offset:1px}
.choice{display:grid;grid-template-columns:20px 1fr;gap:2px 10px;border:1px solid var(--line);border-radius:8px;padding:10px 12px;margin:0 0 8px;background:var(--card);color:var(--text);cursor:pointer}
.choice:has(input:checked){border-color:var(--ink);background:var(--tint)}.choice input{margin:3px 0 0;accent-color:var(--ink)}.choice b{font-weight:600}.choice span{grid-column:2;font-size:13px;color:var(--muted)}
.check{display:flex;gap:10px;align-items:center;color:var(--text);font-size:15px;margin:10px 0 0;cursor:pointer}.check input{accent-color:var(--ink);width:16px;height:16px;margin:0}
.row{display:flex;gap:12px;align-items:center}.row .check{flex:1;margin:0}.row input[name=updatesTime]{width:120px}
.code{font:600 20px/1.3 ui-monospace,"Cascadia Mono",Menlo,monospace;letter-spacing:.08em;text-align:center;background:var(--panel);border:1px dashed var(--line);border-radius:8px;padding:14px;word-break:break-all;user-select:all}
.big{font:600 30px/1.25 ui-monospace,"Cascadia Mono",Menlo,monospace;letter-spacing:.06em;margin:2px 0 0;word-break:break-all;user-select:all}.addr{font:500 17px/1.4 ui-monospace,"Cascadia Mono",Menlo,monospace;margin:2px 0 0;word-break:break-all;user-select:all}
ol{padding-left:20px;margin:0 0 20px}li{margin:4px 0}
.button,button{font:inherit;font-weight:600;padding:10px 18px;border-radius:8px;border:1px solid var(--ink);background:var(--ink);color:var(--on-ink);cursor:pointer;text-decoration:none;display:inline-block;text-align:center}
.wide{width:100%;margin-top:20px}.outlined{background:transparent;color:var(--ink);border-color:var(--line)}
.status{display:flex;align-items:center;gap:10px;font-size:18px;margin:4px 0}.dot{width:10px;height:10px;border-radius:50%;background:var(--ok)}.dot.wait{background:var(--wait)}
.centre{text-align:center}.centre .brand{justify-content:center}.stack{display:grid;gap:10px;margin-top:20px}
.panel{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:16px 20px;margin:0 0 16px;text-align:left}.panel ol{margin:0}.panel label:first-of-type{margin-top:0}
h1+.panel{margin-top:16px}
hr{border:0;border-top:1px solid var(--line);margin:14px 0}
.gated a.button:first-child{pointer-events:none;opacity:.45}label:has(#saved:checked)+.gated a.button:first-child{pointer-events:auto;opacity:1}.panel button.small{margin:2px 0 8px}.actions{display:flex;gap:8px;justify-content:center;margin-top:10px}.small{padding:6px 12px;font-size:13px;display:inline-flex;align-items:center;gap:6px}.small svg{flex:none}`;

/** A download arrow, in the button's own colour. */
const DOWNLOAD = `<svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true"><path d="M8 2.5v7.5M4.5 6.8 8 10.2l3.5-3.4M3 13h10" fill="none" stroke="currentColor" stroke-width="1.6" stroke-linecap="round" stroke-linejoin="round"/></svg>`;

/**
 * The recovery code in its panel, with Download: a plain text file made in the page itself (a
 * data link), so it needs no script and nothing leaves the browser.
 */
function recoveryPanel(w: Words, origin: string, code: string): string {
  const text = `${w.recovery}: ${code}\r\n${w.address}: ${origin}\r\n`;
  const href = `data:text/plain;charset=utf-8,${encodeURIComponent(text)}`;
  return `<p class="code">${esc(code)}</p><div class="actions"><a class="button outlined small" download="${esc(w.fileName)}.txt" href="${esc(href)}">${DOWNLOAD}${esc(w.download)}</a></div>`;
}

/** The address and code to type, in a panel under the steps that say where. */
function codePanel(steps: string[], w: Words, origin: string, code: string, copy = false): string {
  // Copy needs the page's one small script (see `page`); without it the buttons are left out.
  const btn = (text: string) => (copy ? `<button type="button" class="outlined small" data-copy="${esc(text)}" data-done="${esc(w.copied)}">${esc(w.copy)}</button>` : '');
  return `<div class="panel"><ol>${steps.map((x) => `<li>${esc(x)}</li>`).join('')}</ol><hr><label>${esc(w.address)}</label><p class="addr">${esc(origin)}</p>${btn(origin)}<label>${esc(w.code)}</label><p class="big">${esc(code)}</p>${btn(code)}</div>`;
}

/** The Openote mark: an open white ring with a brass dot, on ink. */
const MARK = `<svg width="28" height="28" viewBox="0 0 28 28" aria-hidden="true"><rect width="28" height="28" rx="7" fill="#4a45d6"/><path d="M19.2 9.6A7 7 0 1 0 21 14" fill="none" stroke="#fff" stroke-width="2.6" stroke-linecap="round"/><circle cx="19.6" cy="9.4" r="2.4" fill="#d9971f"/></svg>`;

/** The Copy buttons' script: allowed by a nonce made for the one response (see `page`). */
const COPY_SCRIPT = `for(const b of document.querySelectorAll('[data-copy]'))b.addEventListener('click',()=>{navigator.clipboard.writeText(b.dataset.copy).then(()=>{b.textContent=b.dataset.done})})`;

/**
 * The link page's one script: it tries the app, and when the page stays
 * in front for 2.5 seconds, nothing took over, so it moves on to the web viewer. A browser cannot be told
 * whether an app is installed; it may ask the person ("Open Openote?"), which stops the countdown, and then the
 * buttons are there. Phones are sent straight on, since there is no app for them yet. Its hash is in the page's
 * policy, so it is the only script that may run; a test keeps the two in step.
 */
export const LINK_SCRIPT = "(function(){var b=document.body,a=b.dataset.app,w=b.dataset.web,h=location.hash.slice(1),k=/^[A-Za-z0-9_-]{43}$/.test(h)?h:\"\",n=document.getElementById(\"nt\");if(k){if(a)a+=\"&token=\"+k;if(w)w+=\".\"+k;var l=document.querySelectorAll(\"a[data-k]\");for(var i=0;i<l.length;i++)l[i].href=l[i].dataset.k==\"a\"?a:w}else if(n&&w)n.hidden=false;if(!a||/Android|iPhone|iPad|Mobile/i.test(navigator.userAgent)){if(w)location.replace(w);return}var t=w?setTimeout(function(){location.replace(w)},2500):0;function stop(){clearTimeout(t)}addEventListener(\"blur\",stop);addEventListener(\"pagehide\",stop);document.addEventListener(\"visibilitychange\",function(){if(document.hidden)stop()});location.href=a})();";
export const LINK_SCRIPT_HASH = 'sha256-P5wcpnheedWJC/Xcz9cv0hrKUQ1fIQ30Vv/BTjYwnBA=';

function page(lang: Lang, title: string, heading: string, body: string, status = 200, centre = false, attrs = '', script = false, withCopy = false): Response {
  let nonce = '';
  if (withCopy) {
    const n = new Uint8Array(16);
    crypto.getRandomValues(n);
    nonce = btoa(String.fromCharCode(...n));
  }
  const sources = [script ? `'${LINK_SCRIPT_HASH}'` : '', withCopy ? `'nonce-${nonce}'` : ''].filter(Boolean).join(' ');
  return new Response(
    `<!doctype html><html lang="${lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>${esc(title)}</title><style>${CSS}</style></head><body${attrs}><main${centre ? ' class="centre"' : ''}><div class="brand">${MARK}<span>${esc(heading)}</span></div>${body}</main>${script ? `<script>${LINK_SCRIPT}</script>` : ''}${withCopy ? `<script nonce="${nonce}">${COPY_SCRIPT}</script>` : ''}</body></html>`,
    {
      status,
      headers: {
        'Content-Type': 'text/html; charset=utf-8',
        'Referrer-Policy': 'no-referrer',
        'Content-Security-Policy': `default-src 'none'; style-src 'unsafe-inline'; ${sources ? `script-src ${sources}; ` : ''}form-action 'self'; frame-ancestors 'none'; base-uri 'none'`,
      },
    },
  );
}

/** `GET /web/…` on a server that carries no viewer: say so, rather than the API's "no route". */
export function webOff(a: OrgActor, req: Request): Response {
  const { w, lang } = wordsOf(a, req);
  const org = brandOf(a);
  return page(lang, org, org, `<p class="lead">${esc(w.noWeb)}</p><div class="stack"><a class="button" href="https://openote.org/download">${esc(w.getApp)}</a></div>`, 404, true);
}

/** The heading beside the mark: the organisation's name once it has one. */
const brandOf = (a: OrgActor) => (a.org().state === 'setup' || !a.org().name ? 'Openote Server' : a.org().name);

/** `GET /status`: the server's own page, or its facts as JSON. */
export function status(a: OrgActor, req: Request): Response {
  const { w, lang } = wordsOf(a, req);
  const o = a.org();
  const state = o.state === 'setup' ? w.waiting : o.state === 'moved' ? w.moved : w.working;
  return page(
    lang,
    brandOf(a),
    brandOf(a),
    `<p class="status"><span class="dot${o.state === 'active' ? '' : ' wait'}"></span>${esc(state)}</p><p class="hint">Openote Server ${esc(SERVER_VERSION)}</p>`,
  );
}

/** Setup is possible only in `setup` state and only with the setup token; no token set means never (12 §9). */
export async function setupAllowed(a: OrgActor, code: string | null): Promise<void> {
  const refused = await setupRefusal(a, code);
  if (refused === 'done') fail('not_found');
  if (refused === 'code') fail('forbidden', 'setup code');
}

/** Why setup is refused: already set up, or the setup code is missing or wrong; null when allowed. */
async function setupRefusal(a: OrgActor, code: string | null): Promise<'done' | 'code' | null> {
  if (a.org().state !== 'setup') return 'done';
  const expected = await a.env.secrets.get('SETUP_TOKEN');
  if (!expected || !code || !sameText(code, expected)) return 'code';
  return null;
}

const TIME_ZONE = /^[A-Za-z0-9_+\-/]{1,64}$/;

/** `GET /setup`: the setup page. */
export async function setupForm(a: OrgActor, req: Request, call: Call): Promise<Response> {
  const code = call.url.searchParams.get('code');
  const { w, lang } = wordsOf(a, req);
  // Someone opening the setup page in a browser reads a sentence, not the API's answer.
  const refused = await setupRefusal(a, code);
  if (refused) {
    const brand = brandOf(a);
    return page(lang, brand, brand, `<p class="lead">${esc(refused === 'done' ? w.setupDone : w.setupBadCode)}</p>`, refused === 'done' ? 404 : 403, true);
  }
  const recovery = showRecoveryCode(newRecoveryCode());
  // Only a time zone the host knows for the visitor (Cloudflare does); never one guessed.
  const tzHint = req.headers.get(`${INTERNAL_PREFIX}tz`) ?? '';
  const tz = TIME_ZONE.test(tzHint) && tzHint.includes('/') ? tzHint : '';
  const locale = lang === 'en' ? 'en-AU' : lang;
  const langs: [string, string][] = [['en-AU', 'English'], ['de', 'Deutsch'], ['es', 'Español'], ['fr', 'Français'], ['it', 'Italiano'], ['pt', 'Português'], ['zh', '中文']];
  const choice = (v: string, name: string, hint: string, on: boolean) =>
    `<label class="choice"><input type="radio" name="kind" value="${v}"${on ? ' checked' : ''}><b>${esc(name)}</b><span>${esc(hint)}</span></label>`;
  const sec = (n: number, title: string, inner: string) => `<section><div class="n">${n}</div><div><h2>${esc(title)}</h2>${inner}</div></section>`;
  return page(
    lang,
    w.setupTitle,
    'Openote Server',
    `<h1>${esc(w.setupTitle)}</h1><p class="lead">${esc(w.setupLead)}</p><p class="note">${esc(w.setupApp)}</p>
<form method="post" action="/setup"><input type="hidden" name="code" value="${esc(code!)}"><input type="hidden" name="recoveryCode" value="${esc(recovery)}">
${sec(1, w.kind, choice('personal', w.personal, w.personalHint, true) + choice('organisation', w.organisation, w.organisationHint, false)
  + `<div id="together"><h3>${esc(w.members)}</h3>` + `<label class="choice"><input type="radio" name="together" value="false" checked><b>${esc(w.membersApart)}</b><span>${esc(w.membersApartHint)}</span></label><label class="choice"><input type="radio" name="together" value="true"><b>${esc(w.membersTogether)}</b><span>${esc(w.membersTogetherHint)}</span></label></div>`)}
${sec(
  2,
  w.about,
  `<label for="name">${esc(w.name)}</label><input id="name" name="name" required maxlength="120"><p class="hint">${esc(w.nameHint)}</p>
<label for="tz">${esc(w.timeZone)}</label><input id="tz" name="timeZone" value="${esc(tz)}" required maxlength="64" pattern="[A-Za-z0-9_+/\\-]+" placeholder="${esc(w.timeZoneHint)}">
<label for="lang">${esc(w.language)}</label><select id="lang" name="locale">${langs.map(([v, n]) => `<option value="${v}"${v === locale ? ' selected' : ''}>${n}</option>`).join('')}</select>`,
)}
${sec(3, w.updates, `<div class="row"><label class="check"><input type="checkbox" name="updatesAuto" value="true" checked> ${esc(w.updatesAuto)}</label><input name="updatesTime" value="03:00" pattern="([01][0-9]|2[0-3]):[0-5][0-9]" required aria-label="${esc(w.updatesTime)}"></div>`)}
${sec(4, w.you, `<label for="admin">${esc(w.adminName)}</label><input id="admin" name="adminName" required maxlength="120"><p class="hint">${esc(w.adminHint)}</p>`)}
${sec(5, w.recovery, `<p class="hint" style="margin:0 0 10px">${esc(w.recoveryHint)}</p>${recoveryPanel(w, call.origin, recovery)}<label class="check"><input type="checkbox" name="saved" value="true" required> ${esc(w.saved)}</label>`)}
<button type="submit" class="wide">${esc(w.finish)}</button></form>`,
  );
}

/** What a page's form, or the app's JSON, sent. */
export async function formOrJson(req: Request, call: Call): Promise<Record<string, string>> {
  const type = req.headers.get('Content-Type') ?? '';
  if (type.startsWith('application/x-www-form-urlencoded')) {
    return Object.fromEntries(new URLSearchParams(fromUtf8(call.body)));
  }
  const j = call.json<Record<string, unknown>>();
  return Object.fromEntries(Object.entries(j).map(([k, v]) => [k, String(v)]));
}

const NAME = /^[^\u0000-\u001f\u007f]{1,120}$/;

/** `POST /setup`: makes the organisation and its first admin. */
export async function setupFinish(a: OrgActor, req: Request, call: Call): Promise<Response> {
  const f = await formOrJson(req, call);
  await setupAllowed(a, f.code ?? null);
  // An older app may still send 'school' or 'business': both are an organisation now.
  const kind = f.kind === 'personal' ? 'personal' : 'organisation';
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
  dropHalfImport(a);
  const adminId = crypto.randomUUID();
  sql.tx(() => {
    if (sql.run(Q.orgFinishSetup, name, kind, timeZone, locale, now).changes !== 1) fail('not_found');
    sql.run(Q.personInsert, adminId, adminName, 'admin', 'active', null, null, now, null, now, now);
    sql.run(Q.secretHashPut, 'recovery', recoveryHash, now);
    putSetting(sql, 'updates.auto', f.updatesAuto === 'true', adminId, now);
    putSetting(sql, 'updates.time', updatesTime, adminId, now);
    if (kind === 'organisation' && f.together === 'true') for (const [k, v] of Object.entries(TOGETHER)) putSetting(sql, k, v, adminId, now);
  });
  const admin = sql.one<PersonRow>(Q.personGet, adminId)!;
  const made = await makeCode(a, call.origin, { scope: 'device', personId: adminId, ttl: SIGN_IN_CODE_MS, by: adminId });
  a.audit(admin, null, 'org.setup', `org:${a.org().id}`, { kind });
  const { w, lang } = wordsOf(a, req);
  return done(req, lang, a.org().name, call.origin, made.shown, made.link, made.row, w.doneTitle, w.step3Day, w, null);
}

function done(req: Request, lang: Lang, brand: string, origin: string, code: string, link: string, row: CodeRow, title: string, step3: string, w: Words, newRecovery: string | null): Response {
  if ((req.headers.get('Accept') ?? '').includes('application/json')) {
    return json({ address: origin, code, link, expires: row.expires_at, ...(newRecovery ? { recoveryCode: newRecovery } : {}) }, 201);
  }
  // What the app registers to open (Windows, Mac, Linux): the server's own address and the code. After a
  // recovery the new recovery code comes first and the button stays off until it is ticked as saved,
  // by style alone (a checkbox before the button), so it works without a script.
  const openLink = `openote://join?server=${encodeURIComponent(origin)}&code=${row.short}`;
  const gate = newRecovery ? `<label class="check" style="justify-content:center"><input type="checkbox" id="saved"> ${esc(w.saved)}</label>` : '';
  return page(
    lang,
    title,
    brand,
    `<h1>${esc(title)}</h1><p class="lead">${esc(w.keepOpen)}</p>${
      newRecovery ? `<div class="panel"><h2>${esc(w.recovery)}</h2><p class="hint" style="margin:0 0 10px">${esc(w.newRecovery)}</p>${recoveryPanel(w, origin, newRecovery)}</div>` : ''
    }${codePanel([w.step1, w.step2, step3], w, origin, code, true)}${gate}<div class="stack${newRecovery ? ' gated' : ''}"><a class="button" href="${esc(openLink)}">${esc(w.openApp)}</a><a class="button outlined" href="https://openote.org/download">${esc(w.getApp)}</a></div>`,
    201,
    true,
    '',
    false,
    true,
  );
}

/** `GET /recover`: the page that takes a recovery code. */
export function recoverForm(a: OrgActor, req: Request, _call: Call): Response {
  if (a.org().state !== 'active') fail('not_found');
  const { w, lang } = wordsOf(a, req);
  // On a personal server the code brings back its owner, not a new admin (owner, 19 Dec 2026).
  const personal = a.org().kind === 'personal';
  return page(
    lang,
    personal ? w.recoverOwnerTitle : w.recoverTitle,
    brandOf(a),
    `<h1>${esc(personal ? w.recoverOwnerTitle : w.recoverTitle)}</h1><p class="lead">${esc(personal ? w.recoverOwnerHint : w.recoverHint)}</p><form method="post" action="/recover"><label for="rc">${esc(w.recovery)}</label><input id="rc" name="recoveryCode" required autocomplete="off" spellcheck="false" style="font-family:ui-monospace,Menlo,monospace" placeholder="XXXX-XXXX-XXXX-XXXX-XXXX-XXXX"><button type="submit" style="margin-top:16px">${esc(w.continue)}</button></form>`,
  );
}

/** How long a repeat of a recovery whose answer was lost is still answered (see `recoverFinish`). */
const RECOVER_RETRY_MS = 24 * 3_600_000;
const RECOVER_RETRY_ROW = 'recovery.retry';

/**
 * `POST /recover`: uses the recovery code.
 *
 * The caller may bring the NEW recovery code itself (`newRecoveryCode`, made on its device and kept
 * there before asking). That makes the call safe to repeat: the answer can be lost on the way back,
 * and without this the old code is gone and nobody ever saw the new one. A repeat with the same old
 * code AND the same new code, while that new code is still the one in force, is answered again
 * without changing the recovery code. Someone holding only the old code cannot do that: they would
 * have to know the new one. Without `newRecoveryCode` (the server's own page, older apps) the
 * server makes the new code, as it always did.
 */
export async function recoverFinish(a: OrgActor, req: Request, call: Call): Promise<Response> {
  if (a.org().state !== 'active') fail('not_found');
  a.rate('recover', call.ip, 'check', RECOVER_PER_NETWORK_HOUR);
  const f = await formOrJson(req, call);
  const given = normaliseRecoveryCode(f.recoveryCode ?? '');
  const proposed = f.newRecoveryCode ? normaliseRecoveryCode(f.newRecoveryCode) : null;
  if (f.newRecoveryCode && (!proposed || proposed === given)) fail('bad_request', 'newRecoveryCode', { field: 'newRecoveryCode' });
  const sql = a.env.sql;
  const now = a.env.clock.now();
  const stored = sql.one<{ hash: Uint8Array }>(Q.secretHashGet, 'recovery');
  const matches = !!given && !!stored && sameBytes(await sha256(given), stored.hash);
  // A repeat of a recovery that already happened: same old code, same new code, new code still in force.
  let repeat = false;
  if (!matches && given && proposed && stored) {
    const before = sql.one<{ hash: Uint8Array; updated_at: number }>(Q.secretHashGetAt, RECOVER_RETRY_ROW);
    repeat =
      !!before &&
      now - before.updated_at <= RECOVER_RETRY_MS &&
      sameBytes(await sha256(proposed), stored.hash) &&
      sameBytes(await sha256(`${given}:${proposed}`), before.hash);
  }
  if (!matches && !repeat) {
    a.rate('recover', call.ip, 'hit', RECOVER_PER_NETWORK_HOUR);
    fail('forbidden', 'recovery code');
  }
  // A one-time code that makes a new admin (05 §7), and a new recovery code, shown once.
  const fresh = proposed ?? newRecoveryCode();
  if (matches) {
    const freshHash = await sha256(fresh);
    const pair = proposed ? await sha256(`${given}:${proposed}`) : null;
    sql.tx(() => {
      sql.run(Q.secretHashPut, 'recovery', freshHash, now);
      // Remembered so the same call can be answered again; a recovery that chose its own code forgets it.
      if (pair) sql.run(Q.secretHashPut, RECOVER_RETRY_ROW, pair, now);
      else sql.run(Q.secretHashDelete, RECOVER_RETRY_ROW);
    });
  }
  // On a personal server it is a device code for its owner, so the device that uses it is the owner
  // again, with every notebook; anywhere else, a new admin (05 §7). Owner, 19 Dec 2026.
  const owner = a.org().kind === 'personal' ? sql.one<PersonRow>(Q.personFirstAdmin) : undefined;
  const made = owner
    ? await makeCode(a, call.origin, { scope: 'device', personId: owner.id, ttl: RECOVERY_CODE_MS, by: 'recovery' })
    : await makeCode(a, call.origin, { scope: 'admin', ttl: RECOVERY_CODE_MS, by: 'recovery' });
  a.audit(null, null, 'org.recovery', `code:${made.row.id}`, { ip: call.ip, owner: owner ? owner.id : null, ...(repeat ? { repeat: true } : {}) });
  const { w, lang } = wordsOf(a, req);
  return done(req, lang, brandOf(a), call.origin, made.shown, made.link, made.row, owner ? w.ownerTitle : w.adminTitle, w.step3Hour, w, showRecoveryCode(fresh));
}

/** `/j/<token>` opened in a browser (07 S2): what it joins, and the address and code to type. */
export async function joinLink(a: OrgActor, req: Request, call: Call, token: string): Promise<Response> {
  const { w, lang } = wordsOf(a, req);
  // The link is the server's own address with the token, or with the short code (what Share copies:
  // the same secret as typing the code, so the same rate limit).
  const short = normaliseShortCode(token);
  if (short) a.lookupRate(call.ip, 'check');
  let row: CodeRow | undefined;
  if (short) row = a.env.sql.one<CodeRow>(Q.codeByShort, short);
  else if (/^[A-Za-z0-9_-]{43}$/.test(token)) row = a.env.sql.one<CodeRow>(Q.codeByTokenHash, await sha256(token));
  if (short && (!row || row.discover === 1) && couldBeCode(a, short)) a.lookupRate(call.ip, 'hit');
  if (row?.discover === 1) row = undefined;
  const org = a.org().name;
  if (!row || row.state !== 'active' || (row.expires_at !== null && row.expires_at <= a.env.clock.now())) {
    return page(lang, org, org, `<p class="lead">${esc(w.badLink)}</p>`, 404, true);
  }
  // What the code joins, and who asked, as the app's lookup says it (identity.ts).
  let what = org;
  let who: string | null = null;
  let onWeb = false;
  if (row.scope === 'notebook' && row.notebook_id) {
    const nb = a.env.sql.one<NotebookRow>(Q.notebookGet, row.notebook_id);
    if (nb?.title) what = nb.title;
    const owner = nb?.owner_id ? a.env.sql.one<PersonRow>(Q.personGet, nb.owner_id) : undefined;
    who = owner?.name ?? null;
    // Only when the owner has opened this notebook to browsers and the server allows it (docs/server/27).
    onWeb = nb?.web_view === 1 && webAllowed(a) && !!short;
  } else if (row.scope === 'space' && row.space_id) {
    const space = a.env.sql.one<SpaceRow>(Q.spaceGet, row.space_id);
    if (space?.name) what = space.name;
    who = a.env.sql.all<{ name: string }>(Q.spaceLeadNames, row.space_id)[0]?.name ?? null;
  }
  const shown = showShortCode(row.short);
  // What the app registers to open (Windows, Mac, Linux): the server's own address and the code.
  const webLink = `/web/#${encodeURIComponent(row.short ?? '')}`;
  const openLink = `openote://join?server=${encodeURIComponent(call.origin)}&code=${row.short}`;
  const from = [what === org ? null : org, who].filter((x): x is string => !!x).join(' · ');
  return page(
    lang,
    w.joinTitle.replace('{what}', what),
    'Openote',
    `<h1>${esc(w.joinTitle.replace('{what}', what))}</h1>${from ? `<p class="lead">${esc(from)}</p>` : ''}
${codePanel([w.step1, w.step2, w.step3], w, call.origin, shown)}
<div class="stack"><a class="button" data-k="a" href="${esc(openLink)}">${esc(w.openApp)}</a>${onWeb ? `<a class="button outlined" data-k="w" href="${esc(webLink)}">${esc(w.viewWeb)}</a>` : ''}<a class="button outlined" href="https://openote.org/download">${esc(w.getApp)}</a></div><p class="hint" style="margin-top:12px">${esc(w.opening)} ${onWeb ? esc(w.openingHint) : ''}</p><p class="hint">${esc(w.getFirst)}</p>${onWeb && row.level === 'read' ? `<p class="hint" id="nt" hidden>${esc(w.incomplete)}</p>` : ''}`,
    200,
    true,
    ` data-app="${esc(openLink)}"${onWeb ? ` data-web="${esc(webLink)}"` : ''}`,
    true,
  );
}

/** What the person's browser shows when it comes back from Google or Microsoft: only that it worked, or that it did not. Why is told to the app, never here. */
export function signinResult(a: OrgActor, req: Request, ok: boolean, back?: string): Response {
  const { w, lang } = wordsOf(a, req);
  const org = a.org().name || 'Openote';
  return page(lang, org, org, ok ? `<h1>${esc(w.signinDone)}</h1><p class="lead">${esc(w.signinDoneBody)}</p>${back ? `<p><a class="button" href="${esc(back)}">${esc(w.signinBack)}</a></p><p class="hint">${esc(w.signinBackHint)}</p><meta http-equiv="refresh" content="1;url=${esc(back)}">` : ''}` : `<p class="lead">${esc(w.signinFailed)}</p>`, ok ? 200 : 400, true);
}

/**
 * Before a device is let in, the person sees which device is asking and which account is signing it in
 * (or which account is being linked). A link sent to someone, that has them agree at Google or Microsoft
 * for a device they do not know, is stopped here by the person reading it and choosing Cancel.
 */
export function signinConfirm(a: OrgActor, req: Request, p: { state: string; purpose: 'in' | 'link'; device: string; email: string; name: string; at?: number; label?: string | null }): Response {
  const { w, lang } = wordsOf(a, req);
  const org = a.org().name || 'Openote';
  const ask = p.purpose === 'in' ? w.signinConfirmIn.replace('{device}', p.device).replace('{email}', p.email) : w.signinConfirmLink.replace('{email}', p.email).replace('{name}', p.name);
  // What the server knows (the kind of device, when it asked) comes first. The name a device gives itself is
  // anything it likes, so it is shown after, marked as the device's own, never as the one asking.
  const facts = [p.at !== undefined ? w.signinAskedAt.replace('{time}', new Date(p.at).toISOString().slice(11, 16)) : '', p.label ? w.signinLabelNote.replace('{label}', p.label) : ''].filter(Boolean).join(' ');
  return page(
    lang,
    org,
    org,
    `<h1>${esc(p.purpose === 'in' ? w.signinConfirmTitle : w.signinConfirmLinkTitle)}</h1><p class="lead">${esc(ask)}</p>${p.purpose === 'in' && facts ? `<p class="hint">${esc(facts)}</p>` : ''}<p class="hint">${esc(w.signinConfirmHint)}</p>
<form method="post" action="/auth/confirm"><input type="hidden" name="state" value="${esc(p.state)}"><div class="stack"><button type="submit" name="choice" value="allow">${esc(w.signinAllow)}</button><button type="submit" name="choice" value="cancel" class="outlined">${esc(w.signinCancel)}</button></div></form>`,
    200,
    true,
  );
}
