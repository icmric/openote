// What going back must not loosen, beyond people and devices (kept.ts): the settings and tables that decide who
// may get in and what they may do. Each is on ONE list with the side it falls on, so that someone adding a
// setting or a table has to decide, and a test fails until they do. The rule is always the same: of the value
// from before the going back and the one now, the stricter is kept. Nothing is ever loosened, and only a
// change a person made is touched: a row or value that is the same both times is left alone.
import type { Sql } from '../ports.js';
import { putSetting, setting, SETTINGS } from './settings.js';

/** How a setting's two values are judged. `order` lists the strictest first. */
export type Side = { is: 'on' } | { is: 'off' } | { is: 'lower' } | { is: 'order'; order: readonly string[] } | { is: 'set' } | { is: 'role' } | { is: 'none'; why: string };

const OFF: Side = { is: 'off' }; // stricter when false: a permission that can be switched on
const ON: Side = { is: 'on' }; // stricter when true: a requirement
const NONE = (why: string): Side => ({ is: 'none', why });

export const SIDES: Record<string, Side> = {
  'spaces.whoCreates': { is: 'order', order: ['admins', 'leads'] },
  'spaces.membersSeeEachOther': OFF,
  'spaces.cursors': { is: 'order', order: ['leads', 'everyone'] },
  'spaces.submitting': NONE('a class feature, not who gets in'),
  'join.staffApproval': ON,
  'join.requireMemberId': ON,
  'join.memberIdPattern': { is: 'set' },
  'join.requireEmail': ON,
  'devices.max': { is: 'lower' },
  'devices.selfAdd': OFF,
  'permissions.lead.editMemberPages': OFF,
  'personal.allowed': OFF,
  'personal.othersMayAdd': OFF,
  'storage.limit.personal': { is: 'lower' },
  'web.allowed': OFF,
  'panel.allowed': OFF,
  'personal.membersMayShare': OFF,
  'links.allowed': OFF,
  'roles.default': { is: 'role' },
  'ai.allowedByDefault': OFF,
  'storage.limit.member': { is: 'lower' },
  'storage.limit.lead': { is: 'lower' },
  'storage.maxFile': { is: 'lower' },
  'retention.deletedDays': NONE('how long deleted things stay, not who may reach them'),
  'retention.inactiveSpaceDays': NONE('how long deleted things stay, not who may reach them'),
  keepCopiesOnDelete: NONE('keeps more, never gives access'),
  'updates.auto': NONE('when the server updates'),
  'updates.time': NONE('when the server updates'),
  'backup.time': NONE('when the server is copied'),
  'backup.keep': NONE('how many copies stay'),
};

/** Every table, and whether going back holds it (and where) or why it has nothing to hold. */
export const TABLES: Record<string, string> = {
  // Held in kept.ts.
  access_grant: 'kept.ts: shares removed or lowered',
  code: 'kept.ts: codes and links that ended; kept-rules.ts: a passcode or end date put on since',
  device: 'kept.ts: devices signed out',
  identity: 'kept.ts: unlinked accounts',
  passkey: 'kept.ts: passkeys removed',
  person: 'kept.ts: suspended and lowered people',
  role_person: 'kept.ts: roles taken off people',
  secret_hash: 'kept.ts: a recovery code replaced',
  space_member: 'kept.ts: people who left a team',
  copy_place: 'kept.ts: a place for copies removed',
  notebook: 'kept.ts: web viewing turned off; kept-rules.ts: moved out of a shared folder',
  panel: 'kept.ts: browser sessions end when everyone signs in again',
  // Held here.
  setting: 'kept-rules.ts SIDES',
  signin_config: 'kept-rules.ts: Google or Microsoft sign-in',
  signin_custom: 'kept-rules.ts: the organisation\'s own sign-in',
  signin_org: 'kept-rules.ts: allowed Microsoft tenants',
  role_domain: 'kept-rules.ts: which email ending gets which role',
  role: 'kept-rules.ts: ticks taken off a role',
  role_collection: 'kept-rules.ts: what a role opens',
  role_agreed: 'kept-rules.ts: what the owner agreed a role opens',
  // Nothing in them decides who gets in or what they may do.
  admin_proposal: 'a request waiting for an answer',
  admin_request: 'a request waiting for an answer',
  audit: 'the log, carried across whole',
  backup_event: 'a record of copies made',
  challenge: 'short-lived sign-in questions',
  collection: 'a folder; who opens it is role_collection',
  copy_signin: 'the sign-in for the place for copies, which goes with copy_place',
  device_mail: 'messages between a person\'s own devices',
  handout: 'class work',
  handout_copy: 'class work',
  handout_submission: 'class work',
  held_work: 'class work',
  join_request: 'a request waiting for an answer',
  layout_preset: 'page layouts',
  mail: 'kept-rules.ts: who alerts go to',
  mail_queue: 'alerts waiting to go',
  offsite: 'where copies are kept',
  org: 'the server itself',
  pairing: 'short-lived pairing of a person\'s own devices',
  pairing_message: 'short-lived pairing of a person\'s own devices',
  pairing_try: 'short-lived pairing of a person\'s own devices',
  passkey_ask: 'short-lived passkey questions',
  rate_limit: 'counters',
  release_event: 'a record of releases',
  roster: 'a class list',
  schema_step: 'how the database was built',
  schema_version: 'how the database was built',
  seen_signature: 'replay guard',
  server_update: 'a record of updates',
  signin_attempt: 'short-lived sign-in questions',
  space: 'kept-rules.ts: how a team is joined; its people are space_member',
  usage: 'counters',
};

const orderOf = (side: Extract<Side, { is: 'order' }>, v: unknown): number => {
  const i = side.order.indexOf(String(v));
  return i < 0 ? Infinity : i;
};

/** The stricter of two values, `now` being the one that was in force and `earlier` the one coming back. */
export function stricter(side: Side, now: unknown, earlier: unknown): unknown {
  if (now === earlier) return earlier;
  switch (side.is) {
    case 'on':
      return now === true || earlier === true;
    case 'off':
      return now === false || earlier === false ? false : earlier;
    case 'lower': {
      // null is no limit.
      if (now === null || now === undefined) return earlier;
      if (earlier === null || earlier === undefined) return now;
      return Math.min(Number(now), Number(earlier));
    }
    case 'order':
      // A value that is not on the list is not known: the one now stays.
      return orderOf(side, now) <= orderOf(side, earlier) ? now : earlier;
    case 'set':
      // A rule that is set is stricter than none.
      return earlier === '' || earlier === null ? now : earlier;
    case 'role':
    case 'none':
      return earlier;
  }
}

/** What is written down before going back. */
export interface Rules {
  settings: Record<string, unknown>;
  config: { provider: string; tenant: string; client_id: string; domains: string[]; required: boolean } | null;
  custom: { issuer: string; client_id: string; domains: string[] } | null;
  tenants: string[];
  roleDomains: Record<string, string>;
  roles: Record<string, string[] | null>;
  roleOpens: Record<string, string>;
  roleAgreed: Record<string, string>;
  /** Passcode number and end of every link. */
  codes?: Record<string, { p: number | null; e: number | null }>;
  /** How each team is joined. */
  spaces?: Record<string, { mode: string; closes: number | null; limit: number | null; folder: string | null }>;
  /** The folder each notebook is in, and the folder each folder is in. */
  folders?: Record<string, string | null>;
  parents?: Record<string, string | null>;
  /** Where alerts go, or null when there are none. */
  mail?: string[] | null;
}

const list = (s: string): string[] => {
  try {
    const v = JSON.parse(s) as unknown;
    return Array.isArray(v) ? v.filter((x): x is string => typeof x === 'string') : [];
  } catch {
    return [];
  }
};
const ticksOf = (can: string | null): string[] | null => (can === null ? null : list(can));

/** The settings and tables of `SIDES` and `TABLES`, as they are now. */
export function keepRules(sql: Sql, kind: 'organisation' | 'personal'): Rules {
  const settings: Record<string, unknown> = {};
  for (const [k, side] of Object.entries(SIDES)) if (side.is !== 'none') settings[k] = setting(sql, kind, k);
  const cfg = sql.one<{ provider: string; tenant: string; client_id: string; domains: string; required: number }>('SELECT provider, tenant, client_id, domains, required FROM signin_config');
  const cus = sql.one<{ issuer: string; client_id: string; domains: string }>('SELECT issuer, client_id, domains FROM signin_custom');
  return {
    settings,
    config: cfg ? { provider: cfg.provider, tenant: cfg.tenant, client_id: cfg.client_id, domains: list(cfg.domains), required: cfg.required === 1 } : null,
    custom: cus ? { issuer: cus.issuer, client_id: cus.client_id, domains: list(cus.domains) } : null,
    tenants: sql.all<{ provider: string; tenant: string }>('SELECT provider, tenant FROM signin_org').map((r) => `${r.provider}|${r.tenant}`),
    roleDomains: Object.fromEntries(sql.all<{ domain: string; role_id: string }>('SELECT domain, role_id FROM role_domain').map((r) => [r.domain, r.role_id])),
    roles: Object.fromEntries(sql.all<{ id: string; can: string | null }>('SELECT id, can FROM role').map((r) => [r.id, ticksOf(r.can)])),
    roleOpens: Object.fromEntries(sql.all<{ collection_id: string; role_id: string; level: string }>('SELECT collection_id, role_id, level FROM role_collection').map((r) => [`${r.collection_id}|${r.role_id}`, r.level])),
    codes: Object.fromEntries(sql.all<{ id: string; passcode: number | null; expires_at: number | null }>('SELECT id, passcode, expires_at FROM code').map((c) => [c.id, { p: c.passcode, e: c.expires_at }])),
    spaces: Object.fromEntries(sql.all<{ id: string; join_mode: string; join_closes_at: number | null; join_limit: number | null; collection_id: string | null }>('SELECT id, join_mode, join_closes_at, join_limit, collection_id FROM space').map((c) => [c.id, { mode: c.join_mode, closes: c.join_closes_at, limit: c.join_limit, folder: c.collection_id }])),
    folders: Object.fromEntries(sql.all<{ id: string; collection_id: string | null }>('SELECT id, collection_id FROM notebook').map((n) => [n.id, n.collection_id])),
    parents: Object.fromEntries(sql.all<{ id: string; parent_id: string | null }>('SELECT id, parent_id FROM collection').map((n) => [n.id, n.parent_id])),
    mail: ((m) => (m ? list(m.to_addrs) : null))(sql.one<{ to_addrs: string }>('SELECT to_addrs FROM mail')),
    roleAgreed: Object.fromEntries(sql.all<{ notebook_id: string; role_id: string; level: string }>('SELECT notebook_id, role_id, level FROM role_agreed').map((r) => [`${r.notebook_id}|${r.role_id}`, r.level])),
  };
}

const LEVEL: Record<string, number> = { read: 0, write: 1 };

/** Puts back what was turned off or tightened. Returns how many things it held, and what it could not. */
export function holdRules(sql: Sql, kind: 'organisation' | 'personal', r: Rules, by: string | null, now: number): { held: number; named: string[]; notCarried: string[] } {
  let held = 0;
  const named: string[] = [];
  const notCarried: string[] = [];
  const did = (what: string): void => {
    held++;
    named.push(what);
  };

  // Settings. A setting the earlier state did not know is the default; `setting` says that.
  const roleKnown = (id: unknown): boolean => id === 'member' || id === 'lead' || (typeof id === 'string' && !!sql.one('SELECT 1 FROM role WHERE id = ?', id));
  for (const [k, side] of Object.entries(SIDES)) {
    if (side.is === 'none' || !(k in r.settings)) continue;
    const earlier = setting(sql, kind, k);
    const was = r.settings[k];
    let pick = stricter(side, was, earlier);
    if (side.is === 'role') pick = earlier === was ? earlier : earlier === 'member' || was === 'member' ? 'member' : roleKnown(was) ? was : 'member';
    if (pick === earlier || JSON.stringify(pick) === JSON.stringify(earlier)) continue;
    putSetting(sql, k, pick as never, by, now);
    did(`setting:${k}`);
  }

  // Signing in with Google or Microsoft, and with the organisation's own: gone or changed since means off or tightened.
  // An empty list of email endings means only accounts already linked sign in, so it is the strictest there is.
  const endings = (earlier: string[], was: string[]): string[] => (earlier.length === 0 || was.length === 0 ? [] : earlier.filter((d) => was.includes(d)));
  const cfg = sql.one<{ provider: string; tenant: string; client_id: string; domains: string; required: number }>('SELECT provider, tenant, client_id, domains, required FROM signin_config');
  if (cfg) {
    const w = r.config;
    const sameKind = !!w && w.provider === cfg.provider && w.tenant === cfg.tenant;
    // Required sign-in is a requirement on new people: it is never dropped because the client id or provider changed.
    if (!w || (!sameKind && cfg.required !== 1 && !w.required)) {
      sql.run('DELETE FROM signin_config');
      did('signin_config');
    } else if (!sameKind) {
      // Another provider or directory since: nobody new joins by the earlier one, and the requirement stays until an admin sets it up again.
      sql.run("UPDATE signin_config SET domains = '[]', required = 1, updated_at = ?", now);
      did('signin_config');
    } else {
      let domains = endings(list(cfg.domains), w.domains);
      const required = cfg.required === 1 || (w.required && domains.length > 0) ? 1 : 0;
      if (required === 1 && domains.length === 0) domains = w.domains;
      if (JSON.stringify(domains) !== cfg.domains || required !== cfg.required) {
        sql.run('UPDATE signin_config SET domains = ?, required = ?, updated_at = ?', JSON.stringify(domains), required, now);
        did('signin_config');
      }
    }
  }
  const cus = sql.one<{ issuer: string; client_id: string; domains: string }>('SELECT issuer, client_id, domains FROM signin_custom');
  if (cus) {
    const w = r.custom;
    if (!w || w.issuer !== cus.issuer || w.client_id !== cus.client_id) {
      sql.run('DELETE FROM signin_custom');
      did('signin_custom');
    } else {
      const domains = endings(list(cus.domains), w.domains);
      if (JSON.stringify(domains) !== cus.domains) {
        sql.run('UPDATE signin_custom SET domains = ?, updated_at = ?', JSON.stringify(domains), now);
        did('signin_custom');
      }
    }
  }
  for (const t of sql.all<{ provider: string; tenant: string }>('SELECT provider, tenant FROM signin_org')) {
    if (r.tenants.includes(`${t.provider}|${t.tenant}`)) continue;
    sql.run('DELETE FROM signin_org WHERE provider = ? AND tenant = ?', t.provider, t.tenant);
    did('signin_org');
  }

  // Which email ending gets which role: a rule taken away, or pointed at a lesser role, stays that way.
  for (const d of sql.all<{ domain: string; role_id: string }>('SELECT domain, role_id FROM role_domain')) {
    if (r.roleDomains[d.domain] === d.role_id) continue;
    sql.run('DELETE FROM role_domain WHERE domain = ?', d.domain);
    did('role_domain');
  }

  // Ticks taken off a role stay off. A role whose definition was a preset stays as it is.
  for (const x of sql.all<{ id: string; can: string | null }>('SELECT id, can FROM role')) {
    const was = r.roles[x.id];
    const earlier = ticksOf(x.can);
    if (!was || !earlier) continue;
    const both = earlier.filter((t) => was.includes(t));
    if (both.length === earlier.length) continue;
    sql.run('UPDATE role SET can = ?, updated_at = ? WHERE id = ?', JSON.stringify(both), now, x.id);
    did('role');
  }
  for (const c of sql.all<{ collection_id: string; role_id: string; level: string }>('SELECT collection_id, role_id, level FROM role_collection')) {
    const key = `${c.collection_id}|${c.role_id}`;
    const nowLevel = r.roleOpens[key];
    if (nowLevel === c.level) continue;
    if (nowLevel === undefined) sql.run('DELETE FROM role_collection WHERE collection_id = ? AND role_id = ?', c.collection_id, c.role_id);
    else if ((LEVEL[nowLevel] ?? 0) < (LEVEL[c.level] ?? 0)) sql.run('UPDATE role_collection SET level = ? WHERE collection_id = ? AND role_id = ?', nowLevel, c.collection_id, c.role_id);
    else continue;
    did('role_collection');
  }
  for (const c of sql.all<{ notebook_id: string; role_id: string; level: string }>('SELECT notebook_id, role_id, level FROM role_agreed')) {
    const key = `${c.notebook_id}|${c.role_id}`;
    const nowLevel = r.roleAgreed[key];
    if (nowLevel === c.level) continue;
    if (nowLevel === undefined) sql.run('DELETE FROM role_agreed WHERE notebook_id = ? AND role_id = ?', c.notebook_id, c.role_id);
    else if ((LEVEL[nowLevel] ?? 0) < (LEVEL[c.level] ?? 0)) sql.run('UPDATE role_agreed SET level = ? WHERE notebook_id = ? AND role_id = ?', nowLevel, c.notebook_id, c.role_id);
    else continue;
    did('role_agreed');
  }

  // A link that was given a passcode or an end since keeps them: the higher passcode number, the earlier end.
  for (const c of sql.all<{ id: string; passcode: number | null; expires_at: number | null }>('SELECT id, passcode, expires_at FROM code')) {
    const w = r.codes?.[c.id];
    if (!w) continue;
    const p = Math.max(c.passcode ?? 0, w.p ?? 0) || null;
    const e = c.expires_at === null ? w.e : w.e === null ? c.expires_at : Math.min(c.expires_at, w.e);
    if (p === c.passcode && e === c.expires_at) continue;
    sql.run('UPDATE code SET passcode = ?, expires_at = ? WHERE id = ?', p, e, c.id);
    did('code');
  }
  /** Whether a folder, or the one it is in, opens what is in it to a role. */
  const opens = (folder: string): boolean => !!sql.one('SELECT 1 FROM role_collection WHERE collection_id = ? OR collection_id = (SELECT parent_id FROM collection WHERE id = ?)', folder, folder);
  // How a team is joined: approval asked for, a closing time, a limit, a shared folder left.
  for (const t of sql.all<{ id: string; join_mode: string; join_closes_at: number | null; join_limit: number | null; collection_id: string | null }>('SELECT id, join_mode, join_closes_at, join_limit, collection_id FROM space')) {
    const w = r.spaces?.[t.id];
    if (!w) continue;
    const mode = w.mode === 'approve' ? 'approve' : t.join_mode;
    const closes = t.join_closes_at === null ? w.closes : w.closes === null ? t.join_closes_at : Math.min(t.join_closes_at, w.closes);
    const limit = t.join_limit === null ? w.limit : w.limit === null ? t.join_limit : Math.min(t.join_limit, w.limit);
    const folder = t.collection_id !== null && w.folder !== t.collection_id && opens(t.collection_id) ? null : t.collection_id;
    if (mode === t.join_mode && closes === t.join_closes_at && limit === t.join_limit && folder === t.collection_id) continue;
    sql.run('UPDATE space SET join_mode = ?, join_closes_at = ?, join_limit = ?, collection_id = ? WHERE id = ?', mode, closes, limit, folder, t.id);
    did('space');
  }
  // Moved to another folder since: an earlier folder that opens it to a role is not gone back to. It is then in no folder,
  // which opens it to nobody: the folder it is in now may be wider, so that is not carried either.
  const moved = (w: string | null | undefined, earlier: string | null): boolean => w !== undefined && earlier !== null && w !== earlier && opens(earlier);
  for (const n of sql.all<{ id: string; collection_id: string | null }>('SELECT id, collection_id FROM notebook WHERE collection_id IS NOT NULL')) {
    if (!moved(r.folders?.[n.id], n.collection_id)) continue;
    sql.run('UPDATE notebook SET collection_id = NULL WHERE id = ?', n.id);
    did('notebook');
  }
  for (const c of sql.all<{ id: string; parent_id: string | null }>('SELECT id, parent_id FROM collection WHERE parent_id IS NOT NULL')) {
    if (!moved(r.parents?.[c.id], c.parent_id)) continue;
    sql.run('UPDATE collection SET parent_id = NULL WHERE id = ?', c.id);
    did('collection');
  }
  // Alerts go only to addresses that are on the list both times. None left: alerts are off.
  const mail = sql.one<{ to_addrs: string }>('SELECT to_addrs FROM mail');
  if (mail && r.mail !== undefined) {
    const to = r.mail === null ? [] : list(mail.to_addrs).filter((x) => r.mail!.includes(x));
    // None shared (or turned off since): the earlier ones stay, so that alerts never go quiet after a break-in.
    if (to.length > 0 && JSON.stringify(to) !== mail.to_addrs) {
      sql.run('UPDATE mail SET to_addrs = ?, updated_at = ?', JSON.stringify(to), now);
      did('mail');
    }
  }
  return { held, named: [...new Set(named)], notCarried };
}

/** For the test: every setting name on the list, and every one the list has that is not a setting. */
export const undecidedSettings = (): string[] => Object.keys(SETTINGS).filter((k) => !(k in SIDES));
