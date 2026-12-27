// A stand-in mail server (SMTP) for the tests: what it is told goes to `heard`, and each message it takes
// to `sent`. `talk` is the conversation alone, so the same one runs in memory and over real connections.
import type { Dial } from '@openote/core';

export interface SentMail {
  from: string;
  to: string[];
  subject: string;
  body: string;
  raw: string;
}

const unb64 = (s: string) => new TextDecoder().decode(Uint8Array.from(atob(s.replace(/\s+/g, '')), (c) => c.charCodeAt(0)));

/** A mail server that keeps what it is sent. */
export class FakeMail {
  readonly sent: SentMail[] = [];
  readonly heard: string[] = [];
  user = 'me@mail.example';
  secret = 'app password';
  /** What it says it can do after EHLO. */
  auth = 'PLAIN LOGIN';
  /** Refuses connections. */
  down = false;
  /** Says more than it should along with "go ahead" for STARTTLS. */
  injects = false;
  /** An address it will not take mail for. */
  unknown = '';
  /** Every address connected to, as host:port and whether it was encrypted from the start. */
  readonly dialled: string[] = [];

  /** One conversation: give it what the client says, and it answers through `say`. */
  talk(encrypted: boolean, say: (text: string) => void): { hear: (text: string) => 'starttls' | void } {
    let held = '';
    let data: string | null = null;
    let login: string[] | null = null;
    let signedIn = false;
    let from = '';
    let to: string[] = [];
    const check = (user: string, secret: string) => {
      signedIn = user === this.user && secret === this.secret;
      say(signedIn ? '235 ok\r\n' : '535 5.7.8 no\r\n');
    };
    const line = (l: string): 'starttls' | void => {
      this.heard.push(`${encrypted ? 'tls' : 'open'} ${l}`);
      if (login) {
        login.push(unb64(l));
        if (login.length < 2) return say('334 UGFzc3dvcmQ6\r\n');
        const [u, p] = login as [string, string];
        login = null;
        return check(u, p);
      }
      if (/^EHLO /.test(l)) return say(`250-mail.example\r\n${encrypted ? `250-AUTH ${this.auth}\r\n` : '250-STARTTLS\r\n'}250 8BITMIME\r\n`);
      if (l === 'STARTTLS') {
        say(`220 go\r\n${this.injects ? '250 injected\r\n' : ''}`);
        return 'starttls';
      }
      if (l.startsWith('AUTH PLAIN ')) {
        const [, u, p] = unb64(l.slice(11)).split('\0');
        return check(u ?? '', p ?? '');
      }
      if (l === 'AUTH LOGIN') {
        login = [];
        return say('334 VXNlcm5hbWU6\r\n');
      }
      if (l === 'QUIT') return say('221 bye\r\n');
      if (!signedIn) return say('530 sign in first\r\n');
      const m = /^(MAIL FROM|RCPT TO):<([^>]*)>$/.exec(l);
      if (m?.[1] === 'MAIL FROM') {
        from = m[2]!;
        to = [];
        return say('250 ok\r\n');
      }
      if (m) {
        if (m[2] === this.unknown) return say('550 no such person\r\n');
        to.push(m[2]!);
        return say('250 ok\r\n');
      }
      if (l === 'DATA') {
        data = '';
        return say('354 go on\r\n');
      }
      say('500 what\r\n');
    };
    say('220 mail.example ESMTP\r\n');
    return {
      hear: (text) => {
        held += text;
        for (let i = held.indexOf('\r\n'); i >= 0; i = held.indexOf('\r\n')) {
          const l = held.slice(0, i);
          held = held.slice(i + 2);
          if (data !== null) {
            if (l === '.') {
              this.keep(from, to, data);
              data = null;
              say('250 kept\r\n');
            } else data += `${l}\r\n`;
          } else if (line(l) === 'starttls') return 'starttls';
        }
      },
    };
  }

  private keep(from: string, to: string[], raw: string): void {
    const at = raw.indexOf('\r\n\r\n');
    const subject = /^Subject: ((?:.*)(?:\r\n .*)*)/m.exec(raw.slice(0, at))?.[1] ?? '';
    this.sent.push({ from, to, raw, body: unb64(raw.slice(at)).replace(/\r\n/g, '\n'), subject: [...subject.matchAll(/=\?UTF-8\?B\?([^?]*)\?=/g)].map((x) => unb64(x[1]!)).join('') });
  }

  /** As a host's `dial`, in memory. */
  readonly dial: Dial = async (host, port, tls) => {
    this.dialled.push(`${host}:${port}${tls ? ' tls' : ''}`);
    if (this.down) throw new Error('down');
    const make = (encrypted: boolean, greet: boolean) => {
      const out: Uint8Array[] = [];
      let quiet = !greet;
      const t = this.talk(encrypted, (s) => {
        if (quiet) quiet = false; // no second greeting after STARTTLS
        else out.push(new TextEncoder().encode(s));
      });
      return {
        read: async () => out.shift() ?? null,
        write: async (b: Uint8Array) => void t.hear(new TextDecoder().decode(b)),
        startTls: async () => make(true, false),
        close: () => undefined,
      };
    };
    return make(tls, true);
  };
}
