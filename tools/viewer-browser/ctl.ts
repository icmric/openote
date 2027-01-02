// Drives a local Openote server for the browser test (tools/viewer-browser/run.sh): `seed` sets it up and shares a
// notebook by a view link, `stop` stops sharing it, and `panel` turns on
// managing in a browser and makes a link and a code to sign in with (docs/server/31). Prints JSON.
import { readFileSync, writeFileSync } from 'node:fs';
import { TestDevice } from '../../server/packages/testkit/src/index.ts';

const [cmd, origin, file] = [process.argv[2]!, process.argv[3]!, process.argv[4]!];
const fetchFn = ((p: string, i?: RequestInit) => fetch(origin + p, i)) as never;

if (cmd === 'seed') {
  const res = await fetch(origin + '/setup', {
    method: 'POST',
    headers: { 'Content-Type': 'application/json', Accept: 'application/json' },
    body: JSON.stringify({ code: 'e2e-setup-token-not-secret', kind: 'personal', name: 'Eric', timeZone: 'Australia/Sydney', locale: 'en-AU', updatesAuto: true, updatesTime: '00:00', adminName: 'Eric', recoveryCode: 'ABCD-EFGH-JKMN-PQRS-TUVW-XYZ2', saved: true }),
  });
  if (res.status !== 201) throw new Error(`setup ${res.status}`);
  const { code } = (await res.json()) as { code: string };
  const admin = await TestDevice.make(fetchFn, origin);
  if ((await admin.join(code, 'Eric')).status !== 200 || (await admin.signIn()).status !== 200) throw new Error('admin');
  const nb = crypto.randomUUID();
  if ((await admin.req('POST', '/api/v1/notebooks', { id: nb, title: 'Recipes', kind: 'personal' })).status !== 201) throw new Error('notebook');
  await admin.req('POST', `/api/v1/notebooks/${nb}/codes`, { level: 'read', mode: 'approve' });
  const sh = (await (await admin.req('GET', `/api/v1/notebooks/${nb}/sharing`)).json()) as { codes: { link: string }[] };
  writeFileSync(file, JSON.stringify({ link: sh.codes[0]!.link, nb, keys: await admin.saveKeys() }));
} else if (cmd === 'panel') {
  const s = JSON.parse(readFileSync(file, 'utf8'));
  const d = await TestDevice.fromKeys(fetchFn, origin, s.keys);
  if ((await d.signIn()).status !== 200) throw new Error('admin sign-in');
  const ask = async (method: string, path: string, body: unknown, want: number) => {
    const r = await d.req(method, path, body);
    if (r.status !== want) throw new Error(`${path} ${r.status}`);
    return (await r.json()) as Record<string, string>;
  };
  await ask('PATCH', '/api/v1/org/settings', { 'panel.allowed': true }, 200);
  const { link } = await ask('POST', '/api/v1/me/panel', {}, 201);
  const { code } = await ask('POST', '/api/v1/me/devices', {}, 201);
  writeFileSync(file, JSON.stringify({ ...s, panel: { link, code } }));
} else {
  const s = JSON.parse(readFileSync(file, 'utf8'));
  const d = await TestDevice.fromKeys(fetchFn, origin, s.keys);
  if ((await d.signIn()).status !== 200) throw new Error('admin sign-in');
  const r = await d.req('POST', `/api/v1/notebooks/${s.nb}/stop-sharing`, {});
  if (r.status !== 200) throw new Error(`stop ${r.status}`);
}
