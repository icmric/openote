// What going back in time must not bring back. The earlier state knows nothing of what was taken away since:
// a device signed out, a person suspended, a passkey removed, a link or code ended, someone taken off a notebook
// or a team, a role lowered. Put back as it was, each would be access that someone deliberately ended (and what
// is often ended in a hurry is exactly what an attacker had). So before the organisation goes back, what is
// off now is written down (`keep`), and after it has gone back that is switched off again (`hold`).
//
// The other way round is never done: nothing that was added after the time chosen is carried across (a new
// person, device, passkey, code or admin is in the later state only, so it is simply not there). Nor is anyone
// who asked for the rollback locked out by it: their own device and person are left as they are, and if what is
// carried would leave no admin who can sign in, the admins are left as the earlier state had them. Everything
// that is held is listed in the activity log, which an admin can read and put right.
import { append as appendAudit, carryIn, carryOut } from './audit.js';
import { SETTLE_MS } from '../util/history.js';
import { b64url, fromB64url } from '../auth/bytes.js';
import { touch } from './access.js';
import { holdRules, keepRules, type Rules } from './kept-rules.js';
import * as panel from './panel.js';
import { Q } from './queries.js';
import type { OrgActor } from './actor.js';

/** Only ids and states: no secret, no name. */
export interface Kept {
  /** Whose state it is: nothing is held on a server that is not this one. */
  org: string;
  /** `notebook|subject` to level, of everyone who may open a notebook. */
  /** When it was written down. */
  at: number;
  /** Going forward again (undoing a rollback): the state coming back is the newer one, so nothing in it was "taken away" from the one going. */
  forward: boolean;
  generation: number;
  /** Devices signed out. */
  devices: string[];
  /** People suspended. */
  suspended: string[];
  /** Everyone's role (admin, lead, member). */
  roles: Record<string, string>;
  /** `person|role` of the custom roles people hold. */
  roleRows: string[];
  passkeys: string[];
  /** Codes and links that are not open any more, with how they ended. */
  codes: Record<string, string>;
  grants: Record<string, string>;
  /** Notebooks whose web viewing is off. */
  webOff: string[];
  /** `provider|subject` of the Google or Microsoft accounts linked to people. */
  links: string[];
  /** The place for copies elsewhere that is set, by its tag (never its keys). */
  place: string | null;
  /** The recovery code's hash now. */
  recovery: string | null;
  /** `space|person|added_at` of the people who left a team, with when. */
  left: Record<string, number>;
  /** Settings and sign-in that decide who gets in (kept-rules.ts). A state written before this was there has none. */
  rules?: Rules;
}

const GRANT_RANK: Record<string, number> = { read: 0, write: 1, manage: 2 };
/**
 * Whether a time is from a stretch of history that went back on itself: after a going back (or a restore of a backup) to
 * a time T at R, the times between T and R belong to what was put aside. Going back to one of those would judge what was
 * ended by what the first going back dropped, and cannot be done right, so it is refused; undo the first one, then go
 * back to the time wanted. Read from the log, which is never cut, so it survives every going back and restore.
 */
export function abandoned(a: OrgActor, t: number): boolean {
  interface Span {
    from: number;
    end: number;
    key: number;
    /** The span an undo took away, put back when that undo is itself undone. */
    was?: Span;
  }
  let spans: Span[] = [];
  let pending: { from: number; backup: unknown } | null = null;
  for (const r of a.env.sql.all<{ at: number; action: string; detail: string }>("SELECT at, action, detail FROM audit WHERE action IN ('server.rollback', 'server.restore', 'server.restore-failed', 'audit.carried') ORDER BY id")) {
    let d: { to?: number; at?: number; undo?: boolean; backupAt?: number; backup?: unknown; from?: number };
    try {
      d = JSON.parse(r.detail) as typeof d;
    } catch {
      continue;
    }
    if (r.action === 'server.restore') {
      // Asked for: it took place only when the start after it carried the log across.
      pending = typeof d.backupAt === 'number' ? { from: d.backupAt, backup: d.backup } : null;
    } else if (r.action === 'server.restore-failed') {
      if (pending && pending.backup === d.backup) pending = null;
    } else if (r.action === 'audit.carried') {
      // A start that carried nothing across (the restore was stopped while opening) is not a restore that took place.
      if (pending && typeof d.from === 'number' && typeof d.to === 'number' && d.from < d.to) spans.push({ from: pending.from, end: r.at, key: r.at });
      pending = null;
    } else if (typeof d.to === 'number' && typeof d.at === 'number') {
      // The history of a host is a little late, so a time just after a going back can still land before it: the stretch runs on by as long as that.
      const span: Span = { from: d.to, end: r.at + SETTLE_MS, key: d.at };
      if (d.undo) {
        // Going forward again: what it undoes is not put aside any more, what came between is.
        const undone = spans.find((x) => x.key === d.to);
        spans = spans.filter((x) => x !== undone);
        if (undone?.was) spans.push(undone.was);
        if (undone) span.was = undone;
      }
      spans.push(span);
    }
  }
  return spans.some((x) => t > x.from && t < x.end);
}

const RANK: Record<string, number> = { member: 0, lead: 1, admin: 2 };
/** How many ids the log line names; the count is always complete. */
const NAMED = 40;

/** The state that is about to be replaced, as far as it says who has lost access. */
export function keep(a: OrgActor, forward = false): Kept {
  const sql = a.env.sql;
  const roles: Record<string, string> = {};
  for (const p of sql.all<{ id: string; role: string }>('SELECT id, role FROM person')) roles[p.id] = p.role;
  const codes: Record<string, string> = {};
  for (const c of sql.all<{ id: string; state: string }>("SELECT id, state FROM code WHERE state <> 'active'")) codes[c.id] = c.state;
  const left: Record<string, number> = {};
  for (const m of a.env.sql.all<{ space_id: string; person_id: string; added_at: number; ended_at: number }>('SELECT space_id, person_id, added_at, ended_at FROM space_member WHERE ended_at IS NOT NULL')) left[`${m.space_id}|${m.person_id}|${m.added_at}`] = m.ended_at;
  const devices = sql.all<{ id: string }>('SELECT id FROM device WHERE revoked_at IS NOT NULL').map((r) => r.id);
  const suspended = sql.all<{ id: string }>("SELECT id FROM person WHERE status = 'suspended'").map((r) => r.id);
  return {
    org: a.org().id,
    at: a.env.clock.now(),
    forward,
    generation: a.org().generation,
    devices,
    suspended,
    roles,
    roleRows: sql.all<{ person_id: string; role_id: string }>('SELECT person_id, role_id FROM role_person').map((r) => `${r.person_id}|${r.role_id}`),
    passkeys: sql.all<{ id: string }>('SELECT id FROM passkey').map((r) => r.id),
    codes,
    grants: Object.fromEntries(sql.all<{ notebook_id: string; subject: string; level: string }>('SELECT notebook_id, subject, level FROM access_grant').map((r) => [`${r.notebook_id}|${r.subject}`, r.level])),
    webOff: sql.all<{ id: string }>('SELECT id FROM notebook WHERE web_view = 0').map((r) => r.id),
    links: sql.all<{ provider: string; subject: string }>('SELECT provider, subject FROM identity').map((r) => `${r.provider}|${r.subject}`),
    place: sql.one<{ tag: string }>('SELECT tag FROM copy_place')?.tag ?? null,
    recovery: ((h) => (h ? b64url(h.hash) : null))(sql.one<{ hash: Uint8Array }>(Q.secretHashGet, 'recovery')),
    left,
    rules: keepRules(sql, a.org().kind),
  };
}

export class NobodyStands extends Error {
  constructor() {
    super('no admin could sign in after this');
  }
}

interface Who {
  /** The person who asked for it, when there is one, and the device they asked from: neither is ever cut off. */
  person: string | null;
  device: string | null;
  /** A going back (which can be given up), not a restore of a backup. */
  strict?: boolean;
}

/** Everyone signs in again: a browser, or a token that was made before, does not carry over. Every notebook learns the new number. */
function signOutAll(a: OrgActor, k: Kept, at: number): void {
  const sql = a.env.sql;
  sql.run('UPDATE org SET generation = ?, updated_at = ?', Math.max(sql.one<{ g: number }>('SELECT generation AS g FROM org')!.g, k.generation) + 1, at);
  panel.endAll(a);
  touch(a, sql.all<{ id: string }>(Q.notebooksAll).map((r) => r.id));
}

/** Undoing a going back: what it goes forward to is newer, so nothing is held. Those suspended since are written down, as they are let in again. */
function undone(a: OrgActor, k: Kept, who: Who, at: number): void {
  const back = k.suspended.filter((id) => a.env.sql.one("SELECT 1 FROM person WHERE id = ? AND status = 'active'", id));
  signOutAll(a, k, at);
  if (back.length) appendAudit(a, who.person, who.device, 'server.rollback-kept', `org:${a.org().id}`, JSON.stringify({ undone: true, people: back.length, named: { people: back.slice(0, NAMED) } }));
}

/** The state that has just come back, with what was taken away since put out again. Returns what was held. */
export function hold(a: OrgActor, k: Kept, who: Who, at: number): void {
  const sql = a.env.sql;
  if (k.org !== a.org().id) return;
  if (k.forward) return undone(a, k, who, at);
  const inGap = (t: number): boolean => t > k.at; // made after this was written down: not something that was taken away
  const held = { devices: [] as string[], people: [] as string[], roles: [] as string[], passkeys: [] as string[], codes: [] as string[], grants: 0, left: 0 };
  const skipped = { devices: [] as string[], people: [] as string[] };

  const admins = new Set(sql.all<{ id: string }>("SELECT id FROM person WHERE role = 'admin' AND status = 'active'").map((r) => r.id));
  const off = new Set(k.devices);
  const suspended = new Set(k.suspended);
  const lowered = (id: string, role: string): boolean => id in k.roles && (RANK[k.roles[id]!] ?? 0) < (RANK[role] ?? 0);
  // Would an admin who can still sign in be left if every admin's loss were carried across?
  const stands = (id: string): boolean => {
    if (id === who.person) return true;
    if (suspended.has(id) || lowered(id, 'admin')) return false;
    return sql.all<{ id: string }>('SELECT id FROM device WHERE person_id = ? AND revoked_at IS NULL', id).some((d) => d.id === who.device || !off.has(d.id));
  };
  const carryAdmins = [...admins].some(stands);
  // A going back that would leave no admin who can sign in is not done at all. A restored backup has nothing to go forward to, so the admins are spared and the rest is held.
  if (!carryAdmins && who.strict) throw new NobodyStands();

  // The one who asked is never left with no device to sign in with: if every one of theirs was signed out, none is.
  const theirs = who.person ? sql.all<{ id: string }>('SELECT id FROM device WHERE person_id = ? AND revoked_at IS NULL', who.person).map((r) => r.id) : [];
  const spared = new Set(theirs.length && theirs.every((id) => off.has(id)) ? theirs : []);
  // Devices signed out.
  for (const d of sql.all<{ id: string; person_id: string }>('SELECT id, person_id FROM device WHERE revoked_at IS NULL')) {
    if (!off.has(d.id) || d.id === who.device || spared.has(d.id)) continue;
    if (admins.has(d.person_id) && !carryAdmins) {
      skipped.devices.push(d.id);
      continue;
    }
    sql.run('UPDATE device SET revoked_at = ?, updated_at = ? WHERE id = ? AND revoked_at IS NULL', at, at, d.id);
    held.devices.push(d.id);
  }
  // People suspended, and roles lowered.
  for (const p of sql.all<{ id: string; status: string; role: string; updated_at: number }>('SELECT id, status, role, updated_at FROM person')) {
    if (p.id === who.person) continue;
    const mine = admins.has(p.id) && !carryAdmins;
    if (suspended.has(p.id) && p.status === 'active') {
      if (mine) skipped.people.push(p.id);
      else {
        sql.run("UPDATE person SET status = 'suspended', updated_at = ? WHERE id = ?", at, p.id);
        held.people.push(p.id);
      }
    }
    if (lowered(p.id, p.role) && !inGap(p.updated_at)) {
      if (mine) skipped.people.push(p.id);
      else {
        sql.run('UPDATE person SET role = ?, updated_at = ? WHERE id = ?', k.roles[p.id]!, at, p.id);
        held.people.push(p.id);
      }
    }
  }
  // Custom roles taken from people.
  const roleRows = new Set(k.roleRows);
  for (const r of sql.all<{ person_id: string; role_id: string; given_at: number }>('SELECT person_id, role_id, given_at FROM role_person')) {
    if (inGap(r.given_at) || r.person_id === who.person || roleRows.has(`${r.person_id}|${r.role_id}`) || !(r.person_id in k.roles)) continue;
    if (admins.has(r.person_id) && !carryAdmins) continue;
    sql.run('DELETE FROM role_person WHERE person_id = ? AND role_id = ?', r.person_id, r.role_id);
    held.roles.push(r.person_id);
  }
  // Passkeys removed.
  const keys = new Set(k.passkeys);
  for (const p of sql.all<{ id: string; created_at: number }>('SELECT id, created_at FROM passkey')) {
    if (keys.has(p.id) || inGap(p.created_at)) continue;
    sql.run(Q.passkeyDelete, p.id);
    held.passkeys.push(p.id);
  }
  // Codes and links that had ended.
  for (const c of sql.all<{ id: string; state: string }>("SELECT id, state FROM code WHERE state = 'active'")) {
    const was = k.codes[c.id];
    if (!was) continue;
    sql.run('UPDATE code SET state = ? WHERE id = ?', was, c.id);
    held.codes.push(c.id);
  }
  // Taken off a notebook, or given less.
  const moved = new Set<string>();
  const namedGrants: string[] = [];
  for (const g of sql.all<{ notebook_id: string; subject: string; level: string; granted_at: number }>('SELECT notebook_id, subject, level, granted_at FROM access_grant')) {
    const key = `${g.notebook_id}|${g.subject}`;
    if (g.subject === who.person) continue;
    const now = k.grants[key];
    if (now === undefined) {
      if (inGap(g.granted_at)) continue;
      sql.run('DELETE FROM access_grant WHERE notebook_id = ? AND subject = ?', g.notebook_id, g.subject);
      namedGrants.push(key);
    } else if ((GRANT_RANK[now] ?? 0) < (GRANT_RANK[g.level] ?? 0) && !inGap(g.granted_at)) {
      sql.run('UPDATE access_grant SET level = ? WHERE notebook_id = ? AND subject = ?', now, g.notebook_id, g.subject);
      namedGrants.push(key);
    } else continue;
    moved.add(g.notebook_id);
    held.grants++;
  }
  // Web viewing turned off, Google or Microsoft accounts unlinked, a place for copies removed, the recovery code replaced.
  for (const id of k.webOff) if (sql.one('SELECT 1 FROM notebook WHERE id = ? AND web_view = 1', id)) sql.run('UPDATE notebook SET web_view = 0 WHERE id = ?', id);
  const links = new Set(k.links);
  for (const l of sql.all<{ provider: string; subject: string; created_at: number }>('SELECT provider, subject, created_at FROM identity')) if (!links.has(`${l.provider}|${l.subject}`) && !inGap(l.created_at)) sql.run('DELETE FROM identity WHERE provider = ? AND subject = ?', l.provider, l.subject);
  const place = sql.one<{ tag: string; updated_at: number }>('SELECT tag, updated_at FROM copy_place');
  if (place && place.tag !== k.place && !inGap(place.updated_at)) sql.run('DELETE FROM copy_place');
  const code = k.recovery ? fromB64url(k.recovery) : null;
  if (code) sql.run(Q.secretHashPut, 'recovery', code, at);
  for (const m of sql.all<{ space_id: string; person_id: string; added_at: number }>('SELECT space_id, person_id, added_at FROM space_member WHERE ended_at IS NULL')) {
    const ended = k.left[`${m.space_id}|${m.person_id}|${m.added_at}`];
    if (ended === undefined || m.person_id === who.person) continue;
    sql.run('UPDATE space_member SET ended_at = ? WHERE space_id = ? AND person_id = ? AND added_at = ?', ended, m.space_id, m.person_id, m.added_at);
    held.left++;
  }
  const rules = k.rules ? holdRules(sql, a.org().kind, k.rules, who.person, at) : { held: 0, named: [] as string[], notCarried: [] as string[] };
  // Nobody who can sign in would be left (only a suspended admin came back, say): not done, and the caller goes forward again.
  if (who.strict && !sql.one("SELECT 1 FROM person p WHERE p.role = 'admin' AND p.status = 'active' AND EXISTS (SELECT 1 FROM device d WHERE d.person_id = p.id AND d.revoked_at IS NULL)")) throw new NobodyStands();
  signOutAll(a, k, at);
  if (moved.size) touch(a, moved);

  const total = held.devices.length + held.people.length + held.roles.length + held.passkeys.length + held.codes.length + held.grants + held.left + rules.held;
  if (total + skipped.devices.length + skipped.people.length + rules.notCarried.length === 0) return;
  const named = (l: string[]) => [...new Set(l)].slice(0, NAMED);
  appendAudit(
    a,
    who.person,
    who.device,
    'server.rollback-kept',
    `org:${a.org().id}`,
    JSON.stringify({
      devices: held.devices.length,
      people: new Set(held.people).size,
      roles: new Set(held.roles).size,
      passkeys: held.passkeys.length,
      codes: held.codes.length,
      grants: held.grants,
      namedGrants: namedGrants.slice(0, NAMED),
      left: held.left,
      rules: rules.held,
      namedRules: rules.named,
      named: { devices: named(held.devices), people: named(held.people), passkeys: named(held.passkeys), codes: named(held.codes) },
      ...(rules.notCarried.length ? { notCarriedRules: rules.notCarried } : {}),
      ...(skipped.devices.length + skipped.people.length ? { notCarried: { devices: named(skipped.devices), people: named(skipped.people) } } : {}),
    }),
  );
}

/** What a restore of an older backup on this same server carries across: the log, and what is off now. */
export function carryWithKept(a: OrgActor, who: Who): string {
  return JSON.stringify({ audit: carryOut(a), kept: keep(a), who });
}

/** At start-up after such a restore. A plain log (from before) is carried as it was. */
export function carryBack(a: OrgActor, carried: string): void {
  let got: { audit?: unknown; kept?: Kept; who?: Who };
  try {
    got = JSON.parse(carried) as typeof got;
  } catch {
    return;
  }
  if (Array.isArray(got) || typeof got.audit !== 'string') return carryIn(a, carried);
  try {
    a.env.sql.tx(() => {
      carryIn(a, got.audit as string);
      if (got.kept && got.who) hold(a, got.kept, got.who, a.env.clock.now());
    });
  } catch (e) {
    if (!(e instanceof NobodyStands)) throw e;
    // Holding would leave nobody who can sign in: the backup is taken as it is, and the log says so.
    carryIn(a, got.audit as string);
    a.audit(null, null, 'server.rollback-kept', `org:${a.org().id}`, { refused: true });
  }
}
