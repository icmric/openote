// Sending one email through somebody's own mailbox (docs/server/25-email-alerts.md): just enough SMTP for a
// short plain-text message, over a connection the host opens. It is always encrypted before the password
// is sent: from the start on port 465, by STARTTLS on 587 and 2525. Port 25 is never used.
import { b64url, concat, fromUtf8, randomBytes, utf8 } from '../auth/bytes.js';

export interface MailSocket {
  /** The next bytes, or null once the other end has closed. */
  read(): Promise<Uint8Array | null>;
  write(bytes: Uint8Array): Promise<void>;
  /** The same connection, encrypted from here on and checked against the host's certificate. */
  startTls(): Promise<MailSocket>;
  close(): void;
}

/** Opens a connection; with `tls` it is encrypted from the start. */
export type Dial = (host: string, port: number, tls: boolean) => Promise<MailSocket>;

export interface Mailbox {
  host: string;
  port: number;
  user: string;
  secret: string;
  from: string;
}

export type MailProblem = 'refused' | 'unreachable' | 'insecure' | 'recipient' | 'bad_answer';
/** Why an email could not be sent. */
export class MailError extends Error {
  constructor(readonly code: MailProblem, message: string) {
    super(message);
  }
}

/** Ports a mailbox takes mail on. 25 is for servers talking to each other, and most hosts block it. */
export const MAIL_PORTS = [465, 587, 2525];
const STEP_MS = 20_000;
const REPLY_MAX = 16_384;

/** A plain address: nothing that could end a header line or an SMTP command early. */
export const isAddress = (s: string): boolean => s.length <= 254 && /^[A-Za-z0-9.!#$%&'*+/=?^_`{|}~-]{1,64}@[A-Za-z0-9-]+(\.[A-Za-z0-9-]+)+$/.test(s);

const b64 = (b: Uint8Array): string => {
  let s = '';
  for (const x of b) s += String.fromCharCode(x);
  return btoa(s);
};
const lines76 = (s: string): string => s.replace(/.{76}(?=.)/g, '$&\r\n');

/** A header's text as encoded words (RFC 2047), so any language fits and no text can add a header. */
export function headerText(text: string): string {
  const words: string[] = [];
  let part = '';
  for (const ch of text) {
    if (utf8(part + ch).length > 42) {
      words.push(part);
      part = '';
    }
    part += ch;
  }
  words.push(part);
  return words.map((w) => `=?UTF-8?B?${b64(utf8(w))}?=`).join('\r\n ');
}

/** The whole message. The body is base64, so no line of it can end the message early. */
export function message(from: string, to: string[], subject: string, body: string, now: number): string {
  return [
    `From: Openote <${from}>`,
    `To: ${to.join(',\r\n ')}`,
    `Subject: ${headerText(subject)}`,
    `Date: ${new Date(now).toUTCString().replace('GMT', '+0000')}`,
    `Message-ID: <${b64url(randomBytes(18))}@${from.split('@')[1]}>`,
    'Auto-Submitted: auto-generated',
    'MIME-Version: 1.0',
    'Content-Type: text/plain; charset=utf-8',
    'Content-Transfer-Encoding: base64',
    '',
    lines76(b64(utf8(body.replace(/\r?\n/g, '\r\n')))),
    '',
  ].join('\r\n');
}

class Talk {
  private held: Uint8Array = new Uint8Array(0);
  constructor(private sock: MailSocket) {}

  private async timed<T>(p: Promise<T>): Promise<T> {
    let timer: ReturnType<typeof setTimeout> | null = null;
    try {
      return await Promise.race([p, new Promise<never>((_, no) => (timer = setTimeout(() => no(new MailError('unreachable', 'no answer')), STEP_MS)))]);
    } catch (e) {
      throw e instanceof MailError ? e : new MailError('unreachable', String(e));
    } finally {
      if (timer !== null) clearTimeout(timer);
    }
  }

  /** One reply: its code, and its lines without the code. */
  async reply(): Promise<{ code: number; lines: string[] }> {
    const lines: string[] = [];
    for (;;) {
      const end = this.held.indexOf(10);
      if (end < 0) {
        if (this.held.length > REPLY_MAX) throw new MailError('bad_answer', 'reply too long');
        const more = await this.timed(this.sock.read());
        if (!more) throw new MailError('unreachable', 'closed');
        this.held = concat(this.held, more);
        continue;
      }
      let line: string;
      try {
        line = fromUtf8(this.held.slice(0, end)).replace(/\r$/, '');
      } catch {
        throw new MailError('bad_answer', 'not text');
      }
      this.held = this.held.slice(end + 1);
      const m = /^([2-5]\d\d)([ -]?)(.*)$/.exec(line);
      if (!m || lines.length > 100) throw new MailError('bad_answer', 'not a mail server');
      lines.push(m[3]!);
      if (m[2] !== '-') return { code: Number(m[1]), lines };
    }
  }

  async say(line: string): Promise<{ code: number; lines: string[] }> {
    await this.timed(this.sock.write(utf8(`${line}\r\n`)));
    return this.reply();
  }

  async expect(line: string, ok: number, problem: MailProblem = 'bad_answer'): Promise<string[]> {
    const r = await this.say(line);
    if (r.code !== ok) throw new MailError(problem, `${r.code}`);
    return r.lines;
  }

  async startTls(): Promise<void> {
    await this.expect('STARTTLS', 220, 'insecure');
    // Anything that came with the answer was sent before encryption, so by anyone: it must not be read
    // as if the mail server had said it.
    if (this.held.length) throw new MailError('insecure', 'data before encryption');
    this.sock = await this.timed(this.sock.startTls());
  }

  close(): void {
    this.sock.close();
  }
}

/** Sends one message, or throws a `MailError`. */
export async function send(dial: Dial, box: Mailbox, to: string[], subject: string, body: string, now: number): Promise<void> {
  if (!MAIL_PORTS.includes(box.port) || ![box.from, ...to].every(isAddress) || to.length === 0) throw new MailError('bad_answer', 'address');
  let sock: MailSocket;
  let late = false;
  let timer: ReturnType<typeof setTimeout> | null = null;
  const opening = dial(box.host, box.port, box.port === 465);
  // One that opens after we stopped waiting is closed, not left open.
  opening.then((s) => late && s.close(), () => undefined);
  try {
    sock = await Promise.race([opening, new Promise<never>((_, no) => (timer = setTimeout(() => ((late = true), no(new Error('timed out'))), STEP_MS)))]);
  } catch (e) {
    throw new MailError('unreachable', String(e));
  } finally {
    if (timer !== null) clearTimeout(timer);
  }
  const t = new Talk(sock);
  try {
    if ((await t.reply()).code !== 220) throw new MailError('bad_answer', 'greeting');
    let can = await t.expect('EHLO [127.0.0.1]', 250);
    if (box.port !== 465) {
      await t.startTls();
      can = await t.expect('EHLO [127.0.0.1]', 250);
    }
    const ways = can.map((l) => l.toUpperCase()).find((l) => /^AUTH[ =]/.test(l)) ?? '';
    if (/\bPLAIN\b/.test(ways) || !/\bLOGIN\b/.test(ways)) {
      await t.expect(`AUTH PLAIN ${b64(utf8(`\0${box.user}\0${box.secret}`))}`, 235, 'refused');
    } else {
      await t.expect('AUTH LOGIN', 334, 'refused');
      await t.expect(b64(utf8(box.user)), 334, 'refused');
      await t.expect(b64(utf8(box.secret)), 235, 'refused');
    }
    await t.expect(`MAIL FROM:<${box.from}>`, 250, 'refused');
    for (const x of to) await t.expect(`RCPT TO:<${x}>`, 250, 'recipient');
    await t.expect('DATA', 354);
    await t.expect(`${message(box.from, to, subject, body, now)}\r\n.`, 250);
    await t.say('QUIT').catch(() => undefined);
  } finally {
    t.close();
  }
}
