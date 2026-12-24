// The email alerts' connections (docs/server/25) over real sockets and real TLS: encrypted from the start,
// upgraded by STARTTLS, and refused when the certificate is not trusted or the place is private.
import { execFileSync } from 'node:child_process';
import fs from 'node:fs';
import net from 'node:net';
import os from 'node:os';
import path from 'node:path';
import tls from 'node:tls';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { FakeMail } from '@openote/testkit';
import { send } from '../../core/src/mail/smtp.js';
import { nodeDial } from '../src/dial.js';

const hasOpenssl = (() => {
  try {
    execFileSync('openssl', ['version']);
    return true;
  } catch {
    return false;
  }
})();

describe.skipIf(!hasOpenssl)('a mail server over real connections', () => {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'openote-mail-'));
  const servers: net.Server[] = [];
  const mail = new FakeMail();
  let key = '';
  let cert = '';
  const ports = { tls: 0, starttls: 0 };

  beforeAll(async () => {
    execFileSync('openssl', ['req', '-x509', '-newkey', 'ec', '-pkeyopt', 'ec_paramgen_curve:prime256v1', '-nodes', '-days', '2', '-subj', '/CN=localhost', '-addext', 'subjectAltName=DNS:localhost', '-keyout', path.join(dir, 'key.pem'), '-out', path.join(dir, 'cert.pem')], { stdio: 'ignore' });
    key = fs.readFileSync(path.join(dir, 'key.pem'), 'utf8');
    cert = fs.readFileSync(path.join(dir, 'cert.pem'), 'utf8');
    const listen = (s: net.Server) =>
      new Promise<number>((r) => {
        servers.push(s);
        s.listen(0, 'localhost', () => r((s.address() as net.AddressInfo).port));
      });
    ports.tls = await listen(
      tls.createServer({ key, cert }, (c) => {
        c.on('error', () => undefined);
        const t = mail.talk(true, (x) => c.write(x));
        c.on('data', (b) => void t.hear(b.toString('utf8')));
      }),
    );
    ports.starttls = await listen(
      net.createServer((c) => {
        c.on('error', () => undefined);
        const t = mail.talk(false, (x) => c.write(x));
        const first = (b: Buffer) => {
          if (t.hear(b.toString('utf8')) !== 'starttls') return;
          c.off('data', first);
          const s = new tls.TLSSocket(c, { isServer: true, key, cert });
          s.on('error', () => undefined);
          let greeted = false;
          const u = mail.talk(true, (x) => (greeted ? s.write(x) : (greeted = true)));
          s.on('data', (d: Buffer) => void u.hear(d.toString('utf8')));
        };
        c.on('data', first);
      }),
    );
  });
  afterAll(() => {
    for (const s of servers) s.close();
    fs.rmSync(dir, { recursive: true, force: true });
  });

  // The port says how to begin, so these connect to the test server's own port instead of 465 or 587.
  const go = (port: 465 | 587, to: number, o: Parameters<typeof nodeDial>[0]) =>
    send((h, _p, enc) => nodeDial(o)(h, to, enc), { host: 'localhost', port, user: mail.user, secret: mail.secret, from: mail.user }, ['a@b.example'], 'Größe', 'x'.repeat(20_000), 0);

  it('sends encrypted from the start', async () => {
    await go(465, ports.tls, { allowPrivate: true, ca: cert });
    expect(mail.sent.at(-1)).toMatchObject({ subject: 'Größe', body: 'x'.repeat(20_000) });
  });
  it('sends after STARTTLS, with no password before it', async () => {
    mail.heard.length = 0;
    await go(587, ports.starttls, { allowPrivate: true, ca: cert });
    expect(mail.sent).toHaveLength(2);
    expect(mail.heard.filter((l) => l.startsWith('open '))).toEqual(['open EHLO [127.0.0.1]', 'open STARTTLS']);
  });
  it('refuses a certificate it does not trust, before the password', async () => {
    mail.heard.length = 0;
    await expect(go(465, ports.tls, { allowPrivate: true })).rejects.toMatchObject({ code: 'unreachable' });
    await expect(go(587, ports.starttls, { allowPrivate: true })).rejects.toMatchObject({ code: 'unreachable' });
    expect(mail.heard.join()).not.toContain('AUTH');
  });
  it('refuses a private place, by name or number', async () => {
    mail.heard.length = 0;
    await expect(go(465, ports.tls, { ca: cert })).rejects.toMatchObject({ code: 'unreachable' });
    await expect(nodeDial()('127.0.0.1', ports.tls, false)).rejects.toThrow('private address');
    expect(mail.heard).toEqual([]);
  });
});
