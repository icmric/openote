// Emails to a server's admins when it is attacked or somebody takes control of it
// (docs/server/25-email-alerts.md). They go through a mailbox the server's owner already has: nobody runs
// a mail server, and Openote sees nothing. What happened is written down with the audit entry and sent from
// the alarm, so no request waits for a mail server; a failed send is tried again. The first alert goes at
// once and the next ones are gathered for an hour, so an attack cannot fill a mailbox.
import { fail } from '../http/errors.js';
import { json } from '../http/respond.js';
import { openCodes, personOfDevice, type Block, type OrgActor } from '../org/actor.js';
import { requireAdmin, type Call } from '../org/gate.js';
import { LANGS, type Lang } from '../org/page-words.js';
import { Q } from '../org/queries.js';
import type { PersonRow } from '../org/rows.js';
import { addressProblem } from '../offsite/target.js';
import { oneLine } from '../util/one-line.js';
import { isAddress, MAIL_PORTS, MailError, send, type Mailbox } from './smtp.js';
import { fill, MAIL_WORDS } from './words.js';

const MINUTE = 60_000;
const HOUR = 60 * MINUTE;
const DAY = 24 * HOUR;
/** After an alert goes out, how long the next ones are gathered into one email. */
export const GATHER_MS = HOUR;
const RETRY_MS = 5 * MINUTE;
const RETRY_MAX_MS = 12 * HOUR;
/** An alert that could not be sent for this long is dropped; it is still in the app and in Activity. */
const KEEP_MS = 3 * DAY;
const QUEUE_MAX = 50;
const TO_MAX = 5;
const TESTS_PER_HOUR = 20;

interface Row {
  [k: string]: string | number | null;
  host: string;
  port: number;
  user: string;
  secret: string;
  from_addr: string;
  to_addrs: string;
  lang: string;
  next_at: number;
  fails: number;
  last_at: number | null;
  last_ok: number | null;
  last_error: string | null;
}

interface Waiting {
  [k: string]: string | number | null;
  id: number;
  at: number;
  action: string;
  target: string;
  detail: string;
  actor: string | null;
}

const row = (a: OrgActor) => a.env.sql.one<Row>('SELECT * FROM mail WHERE id = 1');
const boxOf = (r: Row): Mailbox => ({ host: r.host, port: r.port, user: r.user, secret: r.secret, from: r.from_addr });

/** What an admin sees: which mailbox, to whom and how the last one went, never the password. */
function out(a: OrgActor) {
  const r = row(a);
  if (!r) return { configured: false };
  return {
    configured: true,
    address: r.from_addr,
    host: r.host,
    port: r.port,
    user: r.user,
    to: JSON.parse(r.to_addrs) as string[],
    last: r.last_at === null ? null : { at: r.last_at, ok: r.last_ok === 1, ...(r.last_ok === 1 ? {} : { error: r.last_error }) },
  };
}

/** `GET /api/v1/org/mail`. */
export function mailGet(a: OrgActor, call: Call): Response {
  requireAdmin(call.who!);
  return json(out(a));
}

/** Sends the test email, or answers with which field to look at. */
async function test(a: OrgActor, call: Call, box: Mailbox, to: string[], lang: Lang): Promise<void> {
  if (!a.env.dial) fail('bad_request', 'this server cannot send email', { field: 'host' });
  a.rate('mail-test', call.who!.person.id, 'hit', TESTS_PER_HOUR);
  const w = MAIL_WORDS[lang];
  try {
    await send(a.env.dial!, box, to, fill(w.test, { server: a.org().name }), w.testBody, a.env.clock.now());
  } catch (e) {
    const why = e instanceof MailError ? e.code : 'unreachable';
    fail('bad_request', 'the test email could not be sent', { field: why === 'refused' ? 'secret' : why === 'recipient' ? 'to' : 'host', why });
  }
}

/**
 * `PUT /api/v1/org/mail` `{address, host, port, user, secret?, to, lang}`: sends a test email and, once the
 * mailbox has taken it, keeps the settings. The password may be left out only while the mailbox stays the
 * same, so nobody can have the kept one sent to a server of their own.
 */
export async function mailPut(a: OrgActor, call: Call): Promise<Response> {
  const w = call.who!;
  requireAdmin(w);
  const b = call.json<Record<string, unknown>>();
  const text = (k: string, max: number): string => {
    const v = b[k];
    if (typeof v !== 'string' || !v.trim() || v.length > max || /[\u0000-\u001f\u007f]/.test(v)) fail('bad_request', k, { field: k });
    return (v as string).trim();
  };
  const from = text('address', 254);
  if (!isAddress(from)) fail('bad_request', 'address', { field: 'address' });
  const typed = text('host', 253).toLowerCase();
  if (!/^[a-z0-9-]+(\.[a-z0-9-]+)*$/.test(typed)) fail('bad_request', 'host', { field: 'host' });
  const why = addressProblem(`https://${typed}`, !!a.env.allowPrivateOffsite);
  if (why) fail('bad_request', why, { field: 'host' });
  const host = new URL(`https://${typed}`).hostname;
  const port = b.port;
  if (typeof port !== 'number' || !MAIL_PORTS.includes(port)) fail('bad_request', 'port', { field: 'host', why: 'port' });
  const user = text('user', 254);
  const to = Array.isArray(b.to) ? [...new Set(b.to.map((x) => (typeof x === 'string' ? x.trim() : '')))] : [];
  if (!to.length || to.length > TO_MAX || !to.every(isAddress)) fail('bad_request', 'to', { field: 'to' });
  const lang = (LANGS as readonly unknown[]).includes(b.lang) ? (b.lang as Lang) : 'en';
  const had = row(a);
  const same = had && had.host === host && had.port === port && had.user === user;
  const secret = b.secret === undefined && same ? had.secret : text('secret', 500);
  await test(a, call, { host, port: port as number, user, secret, from }, to, lang);
  const now = a.env.clock.now();
  a.env.sql.run(
    `INSERT INTO mail (id, host, port, user, secret, from_addr, to_addrs, lang, last_at, last_ok, updated_by, updated_at) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?, 1, ?, ?)
     ON CONFLICT (id) DO UPDATE SET host = excluded.host, port = excluded.port, user = excluded.user, secret = excluded.secret, from_addr = excluded.from_addr, to_addrs = excluded.to_addrs,
       lang = excluded.lang, last_at = excluded.last_at, last_ok = 1, last_error = NULL, fails = 0, next_at = 0, updated_by = excluded.updated_by, updated_at = excluded.updated_at`,
    host, port as number, user, secret, from, JSON.stringify(to), lang, now, w.person.id, now,
  );
  a.audit(w.person, w.device.id, 'mail.set', `org:${a.org().id}`, { host });
  return json(out(a), 201);
}

/** `DELETE /api/v1/org/mail`: no more emails, and the mailbox's password is forgotten. */
export function mailDelete(a: OrgActor, call: Call): Response {
  const w = call.who!;
  requireAdmin(w);
  a.env.sql.run('DELETE FROM mail');
  a.env.sql.run('DELETE FROM mail_queue');
  a.audit(w.person, w.device.id, 'mail.off', `org:${a.org().id}`);
  return json({ configured: false });
}

/** Whether an audit entry is one the admins are emailed about, and whether it may not wait for others. */
function alertOf(action: string, detail: Record<string, unknown>): 'gather' | 'now' | null {
  if (action === 'join.blocked') return 'gather';
  // Nobody outside can cause these many times over, and minutes count.
  if (action === 'org.recovery' || action === 'panel.sign-in' || action === 'passkey.add' || (action === 'person.role' && detail.to === 'admin')) return 'now';
  return null;
}

/** Called for every audit entry: keeps the ones to email about. True when there is something to send. */
export function notice(a: OrgActor, actor: string | null, action: string, target: string, detail: Record<string, unknown>): boolean {
  const kind = alertOf(action, detail);
  if (!kind || !row(a)) return false;
  const sql = a.env.sql;
  if (kind === 'now') sql.run('UPDATE mail SET next_at = 0 WHERE id = 1');
  else if (sql.one<{ n: number }>('SELECT COUNT(*) AS n FROM mail_queue')!.n >= QUEUE_MAX) return true;
  sql.run('INSERT INTO mail_queue (at, action, target, detail, actor) VALUES (?, ?, ?, ?, ?)', a.env.clock.now(), action, target, JSON.stringify(detail), actor);
  return true;
}

/** Wakes the server when the next email is due, without moving any other alarm later. */
export async function arm(a: OrgActor): Promise<void> {
  const r = row(a);
  if (!r || !a.env.sql.one('SELECT 1 FROM mail_queue LIMIT 1')) return;
  const at = Math.max(r.next_at, a.env.clock.now() + 500);
  const have = await a.env.scheduler.getAlarm();
  if (have === null || at < have) await a.env.scheduler.setAlarm(at);
}

/** Alarm hook: sends what is waiting, as one email. */
export async function onAlarm(a: OrgActor): Promise<void> {
  const r = row(a);
  const sql = a.env.sql;
  const now = a.env.clock.now();
  if (!r || !a.env.dial || r.next_at > now) return;
  sql.run('DELETE FROM mail_queue WHERE at < ?', now - KEEP_MS);
  const waiting = sql.all<Waiting>('SELECT * FROM mail_queue ORDER BY id');
  if (!waiting.length) return;
  const { subject, body } = compose(a, waiting, r.lang as Lang);
  try {
    await send(a.env.dial, boxOf(r), JSON.parse(r.to_addrs) as string[], subject, body, now);
    sql.run('DELETE FROM mail_queue WHERE id <= ?', waiting[waiting.length - 1]!.id);
    // Whatever came in while this was being sent and may not wait still goes next.
    const urgent = sql.all<Waiting>('SELECT * FROM mail_queue').some((q) => alertOf(q.action, JSON.parse(q.detail) as Record<string, unknown>) === 'now');
    sql.run('UPDATE mail SET last_at = ?, last_ok = 1, last_error = NULL, fails = 0, next_at = ? WHERE id = 1', now, urgent ? 0 : now + GATHER_MS);
  } catch (e) {
    const code = e instanceof MailError ? e.code : 'unreachable';
    sql.run('UPDATE mail SET last_at = ?, last_ok = 0, last_error = ?, fails = fails + 1, next_at = ? WHERE id = 1', now, code, now + Math.min(RETRY_MS * Math.pow(2, r.fails), RETRY_MAX_MS));
    a.env.log.event('mail.failed', { code });
  }
}

/** A name in an email: one line, and nothing a mail program would turn into a link. */
const plain = (s: string): string => oneLine(s).replace(/[./:@\\]+/g, ' ').trim();
const PLATFORM: Record<string, string> = { windows: 'Windows', macos: 'Mac', linux: 'Linux', android: 'Android', ios: 'iPhone, iPad', web: 'Web' };

function compose(a: OrgActor, waiting: Waiting[], lang: Lang): { subject: string; body: string } {
  const w = MAIL_WORDS[lang] ?? MAIL_WORDS.en;
  const org = a.org();
  let when: Intl.DateTimeFormat;
  const style = { dateStyle: 'medium', timeStyle: 'short' } as const;
  try {
    when = new Intl.DateTimeFormat(lang === 'en' ? 'en-AU' : lang, { ...style, timeZone: org.time_zone });
  } catch {
    when = new Intl.DateTimeFormat('en-AU', { ...style, timeZone: 'UTC' });
  }
  const nameOf = (id: string | null) => plain((id && a.env.sql.one<PersonRow>(Q.personGet, id)?.name) || '') || w.unnamed;
  const subjects = new Set<string>();
  const parts: string[] = [];
  let codes = false;
  for (const q of waiting) {
    const d = JSON.parse(q.detail) as Record<string, unknown>;
    let line: string;
    if (q.action === 'join.blocked') {
      const b = d as unknown as Block;
      const network = b.network ?? '';
      if (b.what === 'device') {
        const person = personOfDevice(a, b.device);
        const device = [plain(b.label ?? '') && `“${plain(b.label ?? '')}”`, PLATFORM[b.platform ?? ''], person ? fill(w.signedIn, { name: plain(person) }) : fill(w.notSignedIn, { network })].filter(Boolean).join(', ');
        line = fill(w.device, { tries: b.tries, device });
      } else line = fill(b.what === 'recovery' ? w.recovery : b.network === null ? w.all : w.network, { tries: b.tries, network });
      line += ` ${fill(w.until, { time: when.format(b.until) })}`;
      codes ||= b.what !== 'recovery';
      subjects.add(b.what === 'recovery' ? w.takeover : w.blocked);
    } else if (q.action === 'org.recovery') {
      line = fill(d.owner ? w.usedRecoveryOwner : w.usedRecovery, { network: String(d.ip ?? '') });
      subjects.add(w.recovered);
    } else if (q.action === 'passkey.add') {
      line = fill(w.savedPasskey, { name: nameOf(q.actor) });
      subjects.add(w.newPasskey);
    } else if (q.action === 'panel.sign-in') {
      line = fill(w.signedInWeb, { name: nameOf(q.actor) });
      subjects.add(w.webSignIn);
    } else {
      line = fill(w.madeAdmin, { name: nameOf(q.target.replace(/^person:/, '')), by: nameOf(q.actor) });
      subjects.add(w.newAdmin);
    }
    parts.push(`${when.format(q.at)}\n${line}`);
  }
  if (codes) {
    const open = openCodes(a).map((c) => plain(c.name) || w.staff);
    parts.push(open.length ? fill(w.open, { names: open.join(', ') }) : w.safe);
  }
  parts.push(w.end);
  return { subject: fill(subjects.size === 1 ? [...subjects][0]! : w.several, { server: org.name }), body: parts.join('\n\n') };
}
