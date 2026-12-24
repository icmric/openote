// Connections to a mail server, for the admins' email alerts (docs/server/25). Cloudflare itself refuses
// port 25 and private addresses, and checks the certificate.
import { connect } from 'cloudflare:sockets';
import type { Dial, MailSocket } from '@openote/core';

export const cloudflareDial: Dial = async (host, port, tls) => {
  const s = connect({ hostname: host, port }, { secureTransport: tls ? 'on' : 'starttls', allowHalfOpen: false });
  s.closed.catch(() => undefined); // the reads and writes say what went wrong
  await s.opened;
  return wrap(s);
};

function wrap(s: Socket): MailSocket {
  const reader = s.readable.getReader() as ReadableStreamDefaultReader<Uint8Array>;
  const writer = s.writable.getWriter() as WritableStreamDefaultWriter<Uint8Array>;
  return {
    async read() {
      const r = await reader.read();
      return r.done ? null : r.value;
    },
    write: (b) => writer.write(b),
    async startTls() {
      reader.releaseLock();
      writer.releaseLock();
      const secure = s.startTls();
      secure.closed.catch(() => undefined);
      await secure.opened;
      return wrap(secure);
    },
    close: () => void s.close().catch(() => undefined),
  };
}
