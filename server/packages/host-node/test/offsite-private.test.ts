// A public-looking name that points at this machine, given to a real running server as the place for its
// copies: nothing may connect to it. The name is made up here, so no real lookup happens.
import fs from 'node:fs';
import net from 'node:net';
import { afterEach, expect, it, vi } from 'vitest';
import { TestDevice } from '../../testkit/src/client.js';
import { socketOf, startHost } from './support.js';

const asked = vi.hoisted(() => [] as string[]);
vi.mock('node:dns', async (real) => {
  const dns = (await real<{ default: typeof import('node:dns') }>()).default;
  const lookup = (host: string, options: unknown, cb: (e: null, a: { address: string; family: number }[]) => void) => {
    if (host !== 'backup.example.org') return (dns.lookup as (...a: unknown[]) => void)(host, options, cb);
    asked.push(host);
    cb(null, [{ address: '127.0.0.1', family: 4 }]);
  };
  return { default: { ...dns, lookup }, lookup };
});

const cleanup: (() => unknown)[] = [];
afterEach(async () => {
  for (const c of cleanup.splice(0).reverse()) await c();
});

it('a copy is never sent to a name that points at this machine, and an open port looks like a closed one', async () => {
  let connections = 0;
  // Another test that runs at the same time may have been given this port before us and still be asking
  // it over plain HTTP. A copy goes over https, so anything else that connects, even silently, counts.
  const listener = net.createServer((s) => {
    let stray = false;
    s.once('data', (d) => {
      stray = /^(GET|POST|PUT|HEAD) \//.test(d.toString('latin1'));
      if (!stray) connections++;
      s.destroy();
    });
    s.once('end', () => void (stray || connections++));
    s.on('error', () => undefined);
  });
  await new Promise<void>((r) => listener.listen(0, '127.0.0.1', r));
  cleanup.push(() => new Promise((r) => listener.close(r)));
  const open = (listener.address() as net.AddressInfo).port;

  const h = await startHost();
  cleanup.push(() => fs.rmSync(h.data, { recursive: true, force: true }), () => h.stop());
  const setup = await h.fetch('/setup', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: JSON.stringify({ code: h.setupToken, kind: 'personal', name: 'Test notebooks', timeZone: 'Australia/Sydney', updatesTime: '03:00', adminName: 'Ada', recoveryCode: 'ABCDEFGHJKMNPQRSTUVWXYZ2', saved: true }),
  });
  const admin = await TestDevice.make(h.fetch, h.origin, { socketOf });
  await admin.join(((await setup.json()) as { code: string }).code, 'Ada');
  await admin.signIn();
  const tryPort = async (port: number) => {
    const r = await admin.req('PUT', '/api/v1/org/offsite', { kind: 'webdav', url: `https://backup.example.org:${port}`, path: '', user: 'u', secret: 's', confirm: 'Test notebooks' });
    return { status: r.status, body: await r.json() };
  };
  const a = await tryPort(open);
  expect(a).toMatchObject({ status: 400, body: { field: 'url', why: 'unreachable' } });
  expect(await tryPort(1)).toEqual(a);
  expect(asked.length).toBe(2); // the name really was looked up, and refused for where it points
  expect(connections).toBe(0);
});
