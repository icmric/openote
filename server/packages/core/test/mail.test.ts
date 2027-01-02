// Emails to the admins through the owner's own mailbox (docs/server/25-email-alerts.md): the conversation
// with the mail server, what is refused, that the password never comes back out or goes to another server,
// what is sent and when, and that no name can add a header, a recipient or a link.
import { describe, expect, it } from 'vitest';
import { FakeMail, TestServer, type TestDevice } from '@openote/testkit';
import { headerText, isAddress, MailError, message, send } from '../src/mail/smtp.js';
import { MAIL_WORDS } from '../src/mail/words.js';
import { LANGS } from '../src/org/page-words.js';
import { exportPage } from '../src/archive/org.js';
import type { OrgActor } from '../src/index.js';
import { j } from './fixtures.js';

const HOUR = 3_600_000;
const box = { host: 'smtp.mail.example', port: 465, user: 'me@mail.example', secret: 'app password', from: 'me@mail.example' };
const form = { address: 'me@mail.example', host: 'smtp.mail.example', port: 465, user: 'me@mail.example', secret: 'app password', to: ['me@mail.example', 'it@school.example'], lang: 'en' };

async function server(on = true) {
  const mail = new FakeMail();
  const s = new TestServer();
  s.mailDial = mail.dial;
  const { admin, recoveryCode } = await s.setUp();
  if (on) expect((await admin.req('PUT', '/api/v1/org/mail', form)).status).toBe(201);
  mail.sent.length = 0;
  const later = async (ms = 1000) => {
    s.clock.advance(ms);
    await s.runAlarms();
  };
  const guess = async (ip: string, n = 40) => {
    for (let i = 0; i < n; i++) await s.fetch('/api/v1/join/lookup', { method: 'POST', body: JSON.stringify({ code: '0000000' }), ip });
  };
  return { s, mail, admin, recoveryCode, later, guess };
}

describe('sending one email', () => {
  it('signs in over TLS on 465, and by STARTTLS on 587 before saying the password', async () => {
    const m = new FakeMail();
    await send(m.dial, box, ['a@b.example'], 'Größe 你好', 'one\ntwo', 0);
    expect(m.dialled).toEqual(['smtp.mail.example:465 tls']);
    expect(m.sent[0]).toMatchObject({ from: 'me@mail.example', to: ['a@b.example'], subject: 'Größe 你好', body: 'one\ntwo' });
    m.heard.length = 0;
    await send(m.dial, { ...box, port: 587 }, ['a@b.example'], 'x', 'y', 0);
    expect(m.sent).toHaveLength(2);
    const open = m.heard.filter((l) => l.startsWith('open '));
    expect(open).toEqual(['open EHLO [127.0.0.1]', 'open STARTTLS']);
  });
  it('uses AUTH LOGIN where that is all there is', async () => {
    const m = new FakeMail();
    m.auth = 'LOGIN';
    await send(m.dial, box, ['a@b.example'], 'x', 'y', 0);
    expect(m.sent).toHaveLength(1);
  });
  it('stops when something was said before the encryption', async () => {
    const m = new FakeMail();
    m.injects = true;
    await expect(send(m.dial, { ...box, port: 587 }, ['a@b.example'], 'x', 'y', 0)).rejects.toMatchObject({ code: 'insecure' });
    expect(m.heard.join()).not.toContain('AUTH');
  });
  it('says what went wrong', async () => {
    const m = new FakeMail();
    const go = (b = box, to = 'a@b.example') => send(m.dial, b, [to], 'x', 'y', 0).then(() => 'sent', (e: MailError) => e.code);
    expect(await go({ ...box, secret: 'wrong' })).toBe('refused');
    m.unknown = 'a@b.example';
    expect(await go()).toBe('recipient');
    m.down = true;
    expect(await go()).toBe('unreachable');
    m.down = false;
    expect(await go({ ...box, port: 25 })).toBe('bad_answer');
    expect(await go(box, 'a@b.example>\r\nRCPT TO:<c@d.example')).toBe('bad_answer');
    expect(m.sent).toHaveLength(0);
  });
  it('lets no text add a header, a recipient or an end', () => {
    const raw = message('me@mail.example', ['a@b.example'], 'x\r\nBcc: z@z.example', '.\r\n.\r\nQUIT', 0);
    expect(raw).not.toContain('Bcc');
    expect(raw.split('\r\n')).not.toContain('.');
    expect(headerText('长'.repeat(80)).split('\r\n ').every((l) => l.length <= 75)).toBe(true);
    for (const bad of ['a b@c.example', 'a@b', 'a@b.example,c@d.example', '<a@b.example>', 'a@b.example\n']) expect(isAddress(bad)).toBe(false);
  });
});

describe('the settings', () => {
  it('are kept once a test email went out, and never show the password', async () => {
    const { s, mail, admin } = await server(false);
    expect((await j(await admin.req('GET', '/api/v1/org/mail'))).body).toEqual({ configured: false });
    const r = await j(await admin.req('PUT', '/api/v1/org/mail', form));
    expect(r.status).toBe(201);
    expect(r.body).toMatchObject({ configured: true, address: form.address, host: form.host, port: 465, to: form.to, last: { ok: true } });
    expect(mail.sent[0]).toMatchObject({ to: form.to, subject: 'Email alerts are on for Riverside High School' });
    s.clock.advance(1);
    for (const path of ['/api/v1/org/mail', '/api/v1/org/audit']) expect(await (await admin.req('GET', path)).text()).not.toContain('app password');
    const page = await exportPage(s.actorOf('org', 'org') as OrgActor, 'ABCD-EFGH-JKMN-PQRS-TUVW-XYZ2', null, () => undefined);
    expect(JSON.stringify(page)).not.toContain('app password');
  });
  it('keep nothing when the test email fails, and say which field to look at', async () => {
    const { s, mail, admin } = await server(false);
    const put = async (extra: object) => {
      s.clock.advance(1);
      return j(await admin.req('PUT', '/api/v1/org/mail', { ...form, ...extra }));
    };
    expect((await put({ secret: 'wrong' })).body).toMatchObject({ error: 'bad_request', field: 'secret', why: 'refused' });
    mail.unknown = 'it@school.example';
    expect((await put({})).body).toMatchObject({ field: 'to', why: 'recipient' });
    mail.down = true;
    expect((await put({})).body).toMatchObject({ field: 'host', why: 'unreachable' });
    s.clock.advance(1);
    expect((await j(await admin.req('GET', '/api/v1/org/mail'))).body).toEqual({ configured: false });
  });
  it('refuse private places, other ports and bad addresses without connecting', async () => {
    const { s, mail, admin } = await server(false);
    for (const [extra, field] of [
      [{ host: '127.0.0.1' }, 'host'],
      [{ host: '127.1' }, 'host'],
      [{ host: '169.254.169.254' }, 'host'],
      [{ host: 'localhost' }, 'host'],
      [{ host: 'mail.internal' }, 'host'],
      [{ host: 'a.example/x' }, 'host'],
      [{ port: 25 }, 'host'],
      [{ port: 6379 }, 'host'],
      [{ address: 'x' }, 'address'],
      [{ to: [] }, 'to'],
      [{ to: ['a@b.example\r\nDATA'] }, 'to'],
      [{ to: Array.from({ length: 6 }, (_, i) => `a${i}@b.example`) }, 'to'],
      [{ secret: undefined }, 'secret'],
    ] as [object, string][]) {
      s.clock.advance(1);
      const r = await j(await admin.req('PUT', '/api/v1/org/mail', { ...form, ...extra }));
      expect([extra, r.status, r.body.field]).toEqual([extra, 400, field]);
    }
    expect(mail.dialled).toEqual([]);
  });
  it('let the password be left out for the same mailbox only, so it cannot be sent to another server', async () => {
    const { s, mail, admin } = await server();
    const { secret: _, ...rest } = form;
    expect((await admin.req('PUT', '/api/v1/org/mail', { ...rest, to: ['new@school.example'] })).status).toBe(201);
    mail.dialled.length = 0;
    for (const extra of [{ host: 'evil.example' }, { user: 'other' }, { port: 587 }]) {
      s.clock.advance(1);
      expect((await j(await admin.req('PUT', '/api/v1/org/mail', { ...rest, ...extra }))).body).toMatchObject({ field: 'secret' });
    }
    expect(mail.dialled).toEqual([]);
  });
  it('are for admins only, and turning off forgets everything', async () => {
    const { s, mail, admin, guess, later } = await server();
    const other = await s.device();
    for (const m of ['GET', 'PUT', 'DELETE']) expect((await other.req(m, '/api/v1/org/mail', m === 'PUT' ? form : undefined)).status).toBe(401);
    expect((await admin.req('DELETE', '/api/v1/org/mail')).status).toBe(200);
    expect(s.sqlOf('org', 'org').all('SELECT * FROM mail')).toEqual([]);
    await guess('198.51.100.9');
    await later();
    expect(mail.sent).toEqual([]);
  });
});

describe('what is emailed, and when', () => {
  it('a block goes out at once; the next ones are gathered for an hour into one email', async () => {
    const { s, mail, admin, guess, later } = await server();
    await admin.req('POST', '/api/v1/spaces', { name: 'Year 10 Physics', color: 'teal', layout: 'class', joinMode: 'open' });
    await guess('198.51.100.9');
    expect(mail.sent).toEqual([]); // not while someone waits for an answer
    await later();
    expect(mail.sent).toHaveLength(1);
    expect(mail.sent[0]).toMatchObject({ to: form.to, subject: 'Joining was blocked on Riverside High School' });
    expect(mail.sent[0]!.body).toContain('40 wrong join codes came from 198.51.100.9. Blocked until ');
    expect(mail.sent[0]!.body).toContain('check who joined: Year 10 Physics');
    await guess('198.51.100.10');
    await guess('198.51.100.11');
    await later(HOUR / 2);
    expect(mail.sent).toHaveLength(1);
    await later(HOUR / 2);
    expect(mail.sent).toHaveLength(2);
    expect(mail.sent[1]!.body).toContain('198.51.100.10');
    expect(mail.sent[1]!.body).toContain('198.51.100.11');
    for (let i = 0; i < 5; i++) await later(HOUR);
    expect(mail.sent).toHaveLength(2);
    expect(s.log).toBeDefined();
  });
  it('the recovery code and a new admin do not wait for the hour', async () => {
    const { s, mail, admin, recoveryCode, guess, later } = await server();
    await guess('198.51.100.9');
    await later();
    await s.fetch('/recover', { method: 'POST', headers: { 'Content-Type': 'application/json', Accept: 'application/json' }, body: JSON.stringify({ recoveryCode }), ip: '203.0.113.99' });
    await later();
    expect(mail.sent[1]).toMatchObject({ subject: 'The recovery code was used on Riverside High School' });
    expect(mail.sent[1]!.body).toContain('203.0.113.99');
    const code = (await j(await admin.req('POST', '/api/v1/org/codes', { scope: 'staff' }))).body.short as string;
    const d: TestDevice = await s.device();
    const asked = await j(await d.join(code, 'Sam https://evil.example/x'));
    await admin.req('POST', `/api/v1/org/requests/${asked.body.request}/approve`, {});
    await d.signIn();
    const made = await admin.req('PATCH', `/api/v1/org/people/${d.person!.id}`, { role: 'admin', confirm: 'Sam https://evil.example/x' });
    expect(made.status).toBe(200);
    await later();
    expect(mail.sent[2]!.subject).toBe('New admin on Riverside High School');
    expect(mail.sent[2]!.body).toContain('Sam https evil example x is now an admin. Alex Admin did this.');
  });
  it('tries again when the mailbox cannot be reached, says so to the admins, and gives up after days', async () => {
    const { s, mail, admin, guess, later } = await server();
    mail.down = true;
    await guess('198.51.100.9');
    await later();
    expect((await j(await admin.req('GET', '/api/v1/org/mail'))).body.last).toMatchObject({ ok: false, error: 'unreachable' });
    const tries = () => mail.dialled.length;
    const before = tries();
    await later(60_000);
    expect(tries()).toBe(before);
    mail.down = false;
    await later(5 * 60_000);
    expect(mail.sent).toHaveLength(1);
    mail.down = true;
    await guess('198.51.100.10');
    for (let i = 0; i < 80; i++) await later(HOUR);
    expect(tries()).toBeLessThan(before + 20);
    expect(s.sqlOf('org', 'org').all('SELECT * FROM mail_queue')).toEqual([]);
  });
  it('is written in the language it was set up in, and every language has every word and value', async () => {
    const { s, mail, admin, guess, later } = await server(false);
    await admin.req('PUT', '/api/v1/org/mail', { ...form, lang: 'de' });
    await guess('198.51.100.9');
    await later();
    expect(mail.sent[1]!.subject).toBe('Der Beitritt zu Riverside High School wurde gesperrt');
    expect(s.clock.now()).toBeGreaterThan(0);
    const holes = (t: string) => [...t.matchAll(/\{\w+\}/g)].map((m) => m[0]).sort();
    for (const l of LANGS) for (const [k, v] of Object.entries(MAIL_WORDS.en)) expect([l, k, holes(MAIL_WORDS[l][k as keyof typeof MAIL_WORDS.en])]).toEqual([l, k, holes(v)]);
  });
});

describe('a browser that manages the server (docs/server/31)', () => {
  it('every sign-in is emailed at once, with who it was', async () => {
    const { s, mail, admin, later } = await server();
    s.viewer = true;
    await later();
    mail.sent.length = 0;
    const ask = async (method: string, path: string, body: unknown) => (s.clock.advance(1), j(await admin.req(method, path, body)));
    await ask('PATCH', '/api/v1/org/settings', { 'panel.allowed': true });
    const { body } = await ask('POST', '/api/v1/me/panel', {});
    const d = await s.device();
    s.clock.advance(1);
    expect((await d.req('POST', '/api/v1/join', { token: body.link.split('#')[1], device: d.id, publicKey: d.publicKey, name: 'x', platform: 'web', appVersion: '1.1.0', panel: true })).status).toBe(200);
    await later();
    expect(mail.sent).toHaveLength(1);
    expect(mail.sent[0]!.body).toContain('signed in to manage the server in a browser.');
  });
});
