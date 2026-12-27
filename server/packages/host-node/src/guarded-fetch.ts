// An outbound `fetch` that refuses private places by where the name really points, not by how it is
// written (docs/server/18; review of 23 Dec). The off-server copy sends data to an address an admin typed,
// and on Docker this process sits inside someone's home or school network: a name such as
// `backup.example.org` that points at 192.168.1.1, or at the cloud's 169.254.169.254, must not be reached.
// The check is made on the address the connection is really made to, at connect time, so a name that
// answers differently the second time (DNS rebinding) gains nothing. Redirects are never followed.
import dns from 'node:dns';
import https from 'node:https';
import net from 'node:net';

/** True for an address that belongs to this machine or a private network. Anything unclear counts as private. */
export function isPrivateAddress(raw: string): boolean {
  let ip = raw.toLowerCase().replace(/^\[|\]$/g, '');
  const mapped = /^::ffff:(\d+\.\d+\.\d+\.\d+)$/.exec(ip);
  if (mapped) ip = mapped[1]!;
  // ::ffff:7f00:1 and the like: the hex form of a mapped address.
  const hex = /^::ffff:([0-9a-f]{1,4}):([0-9a-f]{1,4})$/.exec(ip);
  if (hex) {
    const hi = parseInt(hex[1]!, 16);
    const lo = parseInt(hex[2]!, 16);
    ip = `${hi >> 8}.${hi & 255}.${lo >> 8}.${lo & 255}`;
  }
  const v = net.isIP(ip);
  if (v === 4) {
    const [a, b, c] = ip.split('.').map(Number) as [number, number, number];
    return (
      a === 0 ||
      a === 10 ||
      a === 127 ||
      (a === 100 && b >= 64 && b <= 127) || // carrier-grade NAT
      (a === 169 && b === 254) ||
      (a === 172 && b >= 16 && b <= 31) ||
      (a === 192 && b === 0 && c === 0) ||
      (a === 192 && b === 168) ||
      (a === 198 && (b === 18 || b === 19)) ||
      a >= 224
    );
  }
  if (v === 6) {
    return (
      ip === '::' ||
      ip === '::1' ||
      ip.startsWith('fc') ||
      ip.startsWith('fd') ||
      /^fe[89ab]/.test(ip) ||
      ip.startsWith('ff') ||
      ip.startsWith('64:ff9b:') || // translation prefixes can reach private v4
      ip.startsWith('2002:') // 6to4
    );
  }
  return true;
}

type Lookup = typeof dns.lookup;

/** A lookup that fails when any answer is private. Exported for the tests, which pass their own resolver. */
export function guardedLookup(resolve: Lookup = dns.lookup): Lookup {
  return ((host: string, options: unknown, cb: unknown) => {
    const done = (typeof options === 'function' ? options : cb) as (e: Error | null, address?: unknown, family?: number) => void;
    const opts = (typeof options === 'object' && options ? options : {}) as dns.LookupOptions;
    (resolve as (h: string, o: dns.LookupOptions, c: (e: NodeJS.ErrnoException | null, a: dns.LookupAddress[]) => void) => void)(
      host,
      { ...opts, all: true },
      (err, list) => {
        if (err) return done(err);
        if (!list.length || list.some((a) => isPrivateAddress(a.address))) return done(Object.assign(new Error('private address'), { code: 'EPRIVATE' }));
        if (opts.all) return done(null, list);
        done(null, list[0]!.address, list[0]!.family);
      },
    );
  }) as Lookup;
}

/** `fetch` that will not reach addresses inside the private network. */
export function guardedFetch(lookup: Lookup = guardedLookup()): (url: string, init?: RequestInit) => Promise<Response> {
  return (url, init = {}) =>
    new Promise<Response>((resolve, reject) => {
      let u: URL;
      try {
        u = new URL(url);
      } catch (e) {
        return reject(e);
      }
      if (u.protocol !== 'https:') return reject(new Error('https only'));
      // An address written as a number is checked here; a name is checked by the lookup as it connects.
      const bare = u.hostname.replace(/^\[|\]$/g, '');
      if (net.isIP(bare) && isPrivateAddress(bare)) return reject(new Error('private address'));
      const headers: Record<string, string> = {};
      new Headers(init.headers).forEach((v, k) => (headers[k] = v));
      const req = https.request(u, { method: init.method ?? 'GET', headers, lookup, timeout: 60_000, ...(init.signal ? { signal: init.signal } : {}) }, (res) => {
        // A redirect is an answer, not something to follow (it could lead somewhere private).
        const out = new Headers();
        for (const [k, v] of Object.entries(res.headers)) for (const x of Array.isArray(v) ? v : v === undefined ? [] : [v]) out.append(k, x);
        const status = res.statusCode ?? 502;
        const bodyless = status === 204 || status === 304 || (status >= 100 && status < 200);
        if (status >= 300 && status < 400 && init.redirect === 'error') {
          res.destroy();
          return reject(new TypeError('redirect refused'));
        }
        resolve(new Response(bodyless ? null : (new ReadableStream({
          start(c) {
            res.on('data', (b: Buffer) => c.enqueue(new Uint8Array(b)));
            res.on('end', () => c.close());
            res.on('error', (e) => c.error(e));
          },
          cancel() {
            res.destroy();
          },
        }) as unknown as BodyInit), { status, headers: out }));
      });
      req.on('timeout', () => req.destroy(new Error('timed out')));
      req.on('error', reject);
      const body = init.body;
      if (body == null) req.end();
      else if (typeof body === 'string') req.end(body);
      else if (body instanceof Uint8Array) req.end(body);
      else {
        req.destroy();
        reject(new TypeError('unsupported body'));
      }
    });
}
