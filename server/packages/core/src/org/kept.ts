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
import { touch } from './access.js';
import * as panel from './panel.js';
import { Q } from './queries.js';
import type { OrgActor } from './actor.js';

/** Only ids and states: no secret, no name. */
export interface Kept {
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
  /** `notebook|subject` of everyone who may open a notebook. */
  grants: string[];
  /** `space|person|added_at` of the people who left a team, with when. */
  left: Record<string, number>;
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
  return {
    at: a.env.clock.now(),
    forward,
    generation: a.org().generation,
    devices: sql.all<{ id: string }>('SELECT id FROM device WHERE revoked_at IS NOT NULL').map((r) => r.id),
    suspended: sql.all<{ id: string }>("SELECT id FROM person WHERE status = 'suspended'").map((r) => r.id),
    roles,
    roleRows: sql.all<{ person_id: string; role_id: string }>('SELECT person_id, role_id FROM role_person').map((r) => `${r.person_id}|${r.role_id}`),
    passkeys: sql.all<{ id: string }>('SELECT id FROM passkey').map((r) => r.id),
    codes,
    grants: sql.all<{ notebook_id: string; subject: string }>('SELECT notebook_id, subject FROM access_grant').map((r) => `${r.notebook_id}|${r.subject}`),
    left,
  };
}

interface Who {
  /** The person who asked for it, when there is one, and the device they asked from: neither is ever cut off. */
  person: string | null;
  device: string | null;
}

/** Everyone signs in again: a browser, or a token that was made before, does not carry over. Every notebook learns the new number. */
function signOutAll(a: OrgActor, k: Kept, at: number): void {
  const sql = a.env.sql;
  sql.run('UPDATE org SET generation = ?, updated_at = ?', Math.max(sql.one<{ g: number }>('SELECT generation AS g FROM org')!.g, k.generation) + 1, at);
  panel.endAll(a);
  touch(a, sql.all<{ id: string }>(Q.notebooksAll).map((r) => r.id));
}

/** The state that has just come back, with what was taken away since put out again. Returns what was held. */
export function hold(a: OrgActor, k: Kept, who: Who, at: number): void {
  const sql = a.env.sql;
  if (k.forward) return signOutAll(a, k, at);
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
  for (const p of sql.all<{ id: string; status: string; role: string }>('SELECT id, status, role FROM person')) {
    if (p.id === who.person) continue;
    const mine = admins.has(p.id) && !carryAdmins;
    if (suspended.has(p.id) && p.status === 'active') {
      if (mine) skipped.people.push(p.id);
      else {
        sql.run("UPDATE person SET status = 'suspended', updated_at = ? WHERE id = ?", at, p.id);
        held.people.push(p.id);
      }
    }
    if (lowered(p.id, p.role)) {
      if (mine) skipped.people.push(p.id);
      else {
        sql.run('UPDATE person SET role = ?, updated_at = ? WHERE id = ?', k.roles[p.id]!, at, p.id);
        held.people.push(p.id);
      }
    }
  }
  // Custom roles taken from people.
  const roleRows = new Set(k.roleRows);
  for (const r of sql.all<{ person_id: string; role_id: string }>('SELECT person_id, role_id FROM role_person WHERE given_at <= ?', k.at)) {
    if (r.person_id === who.person || roleRows.has(`${r.person_id}|${r.role_id}`) || !(r.person_id in k.roles)) continue;
    if (admins.has(r.person_id) && !carryAdmins) continue;
    sql.run('DELETE FROM role_person WHERE person_id = ? AND role_id = ?', r.person_id, r.role_id);
    held.roles.push(r.person_id);
  }
  // Passkeys removed.
  const keys = new Set(k.passkeys);
  for (const p of sql.all<{ id: string }>('SELECT id FROM passkey WHERE created_at <= ?', k.at)) {
    if (keys.has(p.id)) continue;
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
  // Taken off a notebook or a team.
  const grants = new Set(k.grants);
  const moved = new Set<string>();
  for (const g of sql.all<{ notebook_id: string; subject: string }>('SELECT notebook_id, subject FROM access_grant WHERE granted_at <= ?', k.at)) {
    if (grants.has(`${g.notebook_id}|${g.subject}`) || g.subject === who.person) continue;
    sql.run('DELETE FROM access_grant WHERE notebook_id = ? AND subject = ?', g.notebook_id, g.subject);
    moved.add(g.notebook_id);
    held.grants++;
  }
  for (const m of sql.all<{ space_id: string; person_id: string; added_at: number }>('SELECT space_id, person_id, added_at FROM space_member WHERE ended_at IS NULL')) {
    const ended = k.left[`${m.space_id}|${m.person_id}|${m.added_at}`];
    if (ended === undefined || m.person_id === who.person) continue;
    sql.run('UPDATE space_member SET ended_at = ? WHERE space_id = ? AND person_id = ? AND added_at = ?', ended, m.space_id, m.person_id, m.added_at);
    held.left++;
  }
  signOutAll(a, k, at);
  if (moved.size) touch(a, moved);

  const total = held.devices.length + held.people.length + held.roles.length + held.passkeys.length + held.codes.length + held.grants + held.left;
  if (total + skipped.devices.length + skipped.people.length === 0) return;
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
      left: held.left,
      named: { devices: named(held.devices), people: named(held.people), passkeys: named(held.passkeys), codes: named(held.codes) },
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
  a.env.sql.tx(() => {
    carryIn(a, got.audit as string);
    if (got.kept && got.who) hold(a, got.kept, got.who, a.env.clock.now());
  });
}
