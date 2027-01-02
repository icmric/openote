// Fills a made-up organisation straight into a stopped server's data folder: people, teams, notebooks, a year of
// activity log and history. Never run on a real server: it only accepts a folder it has just made itself (`seedable`).
//   node seed.mjs <data> <out.json> [people] [auditRows] [bigBatches]
import { DatabaseSync } from 'node:sqlite';
import fs from 'node:fs';
import path from 'node:path';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { entryHash, GENESIS } from '../../packages/core/src/org/audit.js';
import { NOTEBOOK_MIGRATIONS } from '../../packages/core/src/notebook/schema.js';
import { migrate } from '../../packages/core/src/util/migrate.js';
import { NodeSql } from '../../packages/host-node/src/sql.js';
import { actorFile } from '../../packages/host-node/src/paths.js';
import type { SavedKeys } from '../../packages/testkit/src/client.js';

const [data, out, nPeople = '2000', nAudit = '50000', nBig = '200000'] = process.argv.slice(2) as [string, string, string?, string?, string?];
if (!fs.existsSync(path.join(data, 'seedable'))) throw new Error('not a folder made for this test');
const PEOPLE = Number(nPeople);
const now = Date.now();
const YEAR = 365 * 86_400_000;
const b64 = (b: Uint8Array) => Buffer.from(b).toString('base64url');

const db = new DatabaseSync(actorFile(data, 'org', 'org'));
db.exec('PRAGMA synchronous = OFF; BEGIN');
const run = (q: string) => { const s = db.prepare(q); return (...p: unknown[]) => s.run(...(p as never[])); };
const person = run('INSERT INTO person (id, name, role, status, email, created_at, approved_at, last_seen_at, updated_at) VALUES (?,?,?,?,?,?,?,?,?)');
const device = run('INSERT INTO device (id, person_id, public_key, label, platform, app_version, protocol, created_at, last_seen_at, updated_at) VALUES (?,?,?,?,?,?,1,?,?,?)');
const space = run("INSERT INTO space (id, name, color, layout, join_mode, state, created_by, created_at, updated_at) VALUES (?,?,'sky','team','approve','active',?,?,?)");
const member = run('INSERT INTO space_member (space_id, person_id, space_role, added_by, added_at) VALUES (?,?,?,?,?)');
const notebook = run("INSERT INTO notebook (id, title, kind, space_id, owner_id, state, access_version, created_by, created_at, updated_at, access_pushed) VALUES (?,?,?,?,?,'active',1,?,?,?,0)");
const grant = run('INSERT INTO access_grant (notebook_id, subject, level, granted_by, granted_at) VALUES (?,?,?,?,?)');
const usage = run('INSERT INTO usage (person_id, notebook_id, log_bytes, file_bytes) VALUES (?,?,?,?)');

interface P { id: string; role: string; keys: SavedKeys; device2: string }
const people: P[] = [];
for (let i = 0; i < PEOPLE; i++) {
  const k = (await crypto.subtle.generateKey({ name: 'Ed25519' }, true, ['sign', 'verify'])) as CryptoKeyPair;
  const pub = new Uint8Array((await crypto.subtle.exportKey('raw', k.publicKey)) as ArrayBuffer);
  const pk = new Uint8Array((await crypto.subtle.exportKey('pkcs8', k.privateKey)) as ArrayBuffer);
  const id = randomUUID(), dev = randomUUID(), dev2 = randomUUID();
  const role = i < 3 ? 'admin' : i < PEOPLE / 20 ? 'lead' : 'member';
  const t = now - YEAR + i;
  person(id, `Person ${String(i).padStart(4, '0')}`, role, 'active', `p${i}@example.org`, t, t, now - 3_600_000 * (i % 200), t);
  db.prepare('UPDATE person SET trusted = 1 WHERE id = ?').run(id);
  device(dev, id, pub, 'Laptop', 'windows', '1.1.0', t, now - 3_600_000 * (i % 200), t);
  if (i % 2) device(dev2, id, randomBytes(32), 'Tablet', 'android', '1.1.0', t, t, t);
  people.push({ id, role, keys: { id: dev, publicKey: b64(pub), privateKey: b64(pk) }, device2: dev2 });
}
const by = people[0]!.id;
const t0 = now - YEAR;
interface N { id: string; kind: string; people: number[]; what: string; count?: number }
const notebooks: N[] = [];
const addTeam = (name: string, members: number[], lead: number, what: string) => {
  const s = randomUUID();
  space(s, name, by, t0, t0);
  member(s, people[lead]!.id, 'lead', by, t0);
  for (const m of members) if (m !== lead) member(s, people[m]!.id, 'member', by, t0);
  for (const kind of ['material', 'shared']) {
    const n = randomUUID();
    notebook(n, `${name} ${kind}`, kind, s, null, by, t0, t0);
    grant(n, `space:${s}:lead`, 'manage', by, t0);
    grant(n, `space:${s}:member`, kind === 'material' ? 'read' : 'write', by, t0);
    notebooks.push({ id: n, kind, people: [lead, ...members], what });
  }
};
const leads = people.flatMap((p, i) => (p.role === 'lead' ? [i] : []));
const members = people.flatMap((p, i) => (p.role === 'member' ? [i] : []));
addTeam('Everyone', people.map((_, i) => i).filter((i) => i !== leads[0]), leads[0]!, 'everyone');
const TEAMS = Math.max(2, Math.floor(PEOPLE / 25));
for (let t = 0; t < TEAMS; t++) {
  const ms: number[] = [];
  for (let j = 0; j < 30; j++) ms.push(members[(t * 24 + j) % members.length]!);
  addTeam(`Team ${t}`, [...new Set(ms)], leads[t % leads.length]!, 'team');
}
for (let i = 0; i < Math.floor(PEOPLE * 0.07); i++) {
  const n = randomUUID(), o = members[i * 7 % members.length]!;
  notebook(n, `Notes of ${o}`, 'personal', null, people[o]!.id, people[o]!.id, t0, t0);
  grant(n, `person:${people[o]!.id}`, 'manage', people[o]!.id, t0);
  notebooks.push({ id: n, kind: 'personal', people: [o], what: 'personal' });
}
for (const n of notebooks) for (const p of n.people.slice(0, 31)) usage(people[p]!.id, n.id, 50_000, 0);

// A year of the activity log, continuing the server's own chain.
const last = db.prepare('SELECT id, hash FROM audit ORDER BY id DESC LIMIT 1').get() as { id: number; hash: string } | undefined;
let id = last?.id ?? 0, prev = last?.hash ?? GENESIS;
const audit = run('INSERT INTO audit (id, at, actor, device, action, target, detail, prev, hash) VALUES (?,?,?,?,?,?,?,?,?)');
const acts = ['space.member-add', 'notebook.create', 'person.approve', 'code.create', 'space.update'];
for (let i = 0; i < Number(nAudit); i++) {
  const p = people[i % 100]!;
  const r = { id: ++id, at: t0 + Math.floor((i * YEAR) / Number(nAudit)), actor: p.id, device: p.keys.id, action: acts[i % acts.length]!, target: `space:${notebooks[i % notebooks.length]!.id}`, detail: JSON.stringify({ person: people[i % PEOPLE]!.id, role: 'member' }) };
  const hash = entryHash(prev, r);
  audit(r.id, r.at, r.actor, r.device, r.action, r.target, r.detail, prev, hash);
  prev = hash;
}
db.exec('COMMIT');
db.close();

// History: what 30 people leave in a shared notebook in a year, and a little everywhere else.
const teams = notebooks.filter((n) => n.what === 'team' && n.kind === 'shared');
const big = teams[0]!, mid = teams[1]!;
for (const n of notebooks) {
  const count = n === big ? Number(nBig) : n === mid ? Math.floor(Number(nBig) / 10) : n.kind === 'material' ? 300 : 1000;
  n.count = count;
  const file = actorFile(data, 'notebook', n.id);
  fs.mkdirSync(path.dirname(file), { recursive: true });
  const sql = new NodeSql(file);
  sql.script('PRAGMA synchronous = OFF');
  migrate(sql, NOTEBOOK_MIGRATIONS);
  sql.tx(() => {
    sql.run("INSERT INTO meta (notebook_id, kind, epoch, acl_version, state, created_at, last_pos) VALUES (?, ?, ?, 0, 'active', ?, ?)", n.id, n.kind, randomUUID(), t0, count);
    const writers = (n.kind === 'material' ? n.people.slice(0, 1) : n.people.slice(0, 31)).map((p) => people[p]!);
    const seq = new Map<string, number>(), size = new Map<string, number>();
    for (const w of writers) sql.run("INSERT INTO log (log_id, device_id, person_id, origin, created_at) VALUES (?, ?, ?, 'live', ?)", w.keys.id, w.keys.id, w.id, t0);
    for (let i = 0; i < count; i++) {
      const w = writers[i % writers.length]!;
      const body = randomBytes(200 + (i * 37) % 400); // deflated lines look random
      const s = (seq.get(w.keys.id) ?? 0) + 1;
      seq.set(w.keys.id, s);
      size.set(w.keys.id, (size.get(w.keys.id) ?? 0) + body.length);
      sql.run('INSERT INTO batch (pos, log_id, first_seq, last_seq, codec, size, digest, received_at, bytes) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)', i + 1, w.keys.id, s, s, 'jsonl+deflate', body.length, createHash('sha256').update(body).digest(), t0 + i, body);
    }
    for (const w of writers) sql.run('UPDATE log SET last_seq = ?, bytes = ? WHERE log_id = ?', seq.get(w.keys.id) ?? 0, size.get(w.keys.id) ?? 0, w.keys.id);
  });
  sql.close();
}
fs.writeFileSync(out, JSON.stringify({ people, notebooks, big: big.id, mid: mid.id, everyone: notebooks[1]!.id }));
console.log(`${PEOPLE} people, ${notebooks.length} notebooks, ${nAudit} log entries`);
