// Connections to a mail server, for the admins' email alerts (docs/server/25). Like the guarded fetch,
// a name that points at a private place is refused as it connects, however it is written.
import net from 'node:net';
import tls from 'node:tls';
import type { Dial, MailSocket } from '@openote/core';
import { guardedLookup, isPrivateAddress } from './guarded-fetch.js';

/** `ca` is for the tests, which have a certificate of their own; hosts leave it out. */
export function nodeDial(o: { allowPrivate?: boolean; ca?: string } = {}): Dial {
  const secure = (host: string, socket: net.Socket): Promise<tls.TLSSocket> =>
    new Promise((resolve, reject) => {
      const s = tls.connect({ socket, ...(net.isIP(host) ? {} : { servername: host }), ...(o.ca ? { ca: o.ca } : {}) });
      s.once('error', reject);
      s.once('secureConnect', () => {
        s.off('error', reject);
        resolve(s);
      });
    });
  return async (host, port, encrypted) => {
    if (net.isIP(host) && !o.allowPrivate && isPrivateAddress(host)) throw new Error('private address');
    const socket = await new Promise<net.Socket>((resolve, reject) => {
      const s = net.connect({ host, port, ...(o.allowPrivate ? {} : { lookup: guardedLookup() }) });
      s.once('error', reject);
      s.once('connect', () => {
        s.off('error', reject);
        resolve(s);
      });
    });
    const quit = (e: unknown) => {
      socket.destroy();
      throw e;
    };
    return wrap(host, encrypted ? await secure(host, socket).catch(quit) : socket, (h, s) => secure(h, s).catch(quit));
  };
}

function wrap(host: string, s: net.Socket, secure: (host: string, s: net.Socket) => Promise<net.Socket>): MailSocket {
  // Read only when asked, so nothing said before STARTTLS is lost or mixed with what comes after it.
  const once = () =>
    new Promise<Uint8Array | null>((resolve, reject) => {
      const have = s.read() as Buffer | null;
      if (have) return resolve(new Uint8Array(have));
      if (s.readableEnded || s.destroyed) return resolve(null);
      const done = (f: () => void) => () => {
        s.off('readable', ready);
        s.off('end', end);
        s.off('close', end);
        s.off('error', bad);
        f();
      };
      const ready = done(() => resolve(once()));
      const end = done(() => resolve(null));
      const bad = (e: Error) => done(() => reject(e))();
      s.once('readable', ready);
      s.once('end', end);
      s.once('close', end);
      s.once('error', bad);
    });
  // An error between two reads is heard by the next one (the socket is then destroyed).
  s.on('error', () => undefined);
  return {
    read: once,
    write: (b) => new Promise((resolve, reject) => s.write(b, (e) => (e ? reject(e) : resolve()))),
    startTls: async () => {
      s.removeAllListeners('readable');
      return wrap(host, await secure(host, s), secure);
    },
    close: () => s.destroy(),
  };
}
