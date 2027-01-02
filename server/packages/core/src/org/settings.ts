// The organisation's settings (02 §2): a fixed list in code, with a default per kind. The table
// holds only what an admin changed.
import type { Sql } from '../ports.js';
import { Q } from './queries.js';

const GB = 1_000_000_000;
// 'school' and 'business' are what a server was called before the two became 'organisation'
// (Eric, 24 Dec 2026). Migration 15 moved every server over and wrote down what each one had.
type Kind = 'organisation' | 'personal';
type Value = string | number | boolean | null;

// `personal` is a personal server: one person's own notebooks, shared with whom they choose
// (docs/server/14 §3.1).
/** Whether browsers may be offered at all: the server's setting allows it AND this host really carries the viewer (a link must never lead to a page that is not there). */
export const webAllowed = (a: { env: { viewer?: boolean }; setting(k: string): unknown }): boolean => a.env.viewer === true && a.setting('web.allowed') === true;

/** Whether this server can be managed in a browser: an admin turned it on, and this host carries the pages. */
export const panelAllowed = (a: { env: { viewer?: boolean }; setting(k: string): unknown }): boolean => a.env.viewer === true && a.setting('panel.allowed') === true;

export const SETTINGS: Record<string, { school: Value; business: Value; personal: Value; organisation?: Value }> = {
  'spaces.whoCreates': { school: 'leads', business: 'leads', personal: 'admins' },
  'spaces.membersSeeEachOther': { school: false, business: true, personal: false },
  'spaces.cursors': { school: 'leads', business: 'everyone', personal: 'everyone' },
  'spaces.submitting': { school: true, business: false, personal: false },
  'join.staffApproval': { school: true, business: true, personal: true },
  'join.requireMemberId': { school: false, business: false, personal: false },
  'join.memberIdPattern': { school: '', business: '', personal: '' },
  'join.requireEmail': { school: false, business: false, personal: false },
  // Personal: 10 (owner, 19 Dec 2026, plan item 4: all of one person's own devices). An admin can change it.
  'devices.max': { school: 2, business: 2, personal: 10 },
  // Whether people may add their own devices with an Add device code (owner, 25 Dec 2026). Off, only an
  // admin can make a sign-in code for them. Admins can always add their own.
  'devices.selfAdd': { school: true, business: true, personal: true },
  // Whether a team lead may edit a member's own pages directly (Eric, 25 Dec 2026). Off: leads can read them and
  // give feedback, which lives in its own notebook, but cannot change them. A permission a role can be given; until
  // roles can be edited it is this one switch, for the lead role.
  'permissions.lead.editMemberPages': { school: false, business: false, personal: false },
  'personal.allowed': { school: true, business: true, personal: true },
  // On a personal server, whether people the owner shared with may also add notebooks of their own
  // there. Off unless the owner turns it on (owner, 19 Dec 2026). School and business keep
  // `personal.allowed` alone.
  'personal.othersMayAdd': { school: true, business: true, personal: false },
  'storage.limit.personal': { school: null, business: null, personal: null },
  // Whether a notebook's manager may open it to web browsers (docs/server/27). Off on a server shared by
  // several people until an admin allows it; on for "Personal", where the owner is the admin. Each notebook
  // is still off until its manager turns it on (Eric, 24 Dec 2026).
  'web.allowed': { school: false, business: false, personal: true },
  // Whether the server can be managed in a browser (docs/server/31). Off everywhere until an admin turns it on in the app.
  'panel.allowed': { school: false, business: false, personal: false },
  'personal.membersMayShare': { school: false, business: true, personal: true },
  'links.allowed': { school: false, business: true, personal: true },
  // The role someone gets when they join (docs/server/30-roles.md); it has a route of its own. An id, never `admin`.
  'roles.default': { school: 'member', business: 'member', personal: 'member' },
  'ai.allowedByDefault': { school: true, business: true, personal: true },
  // Personal: 5 GB for each person the owner shares with (owner, 22 Dec 2026). The owner is a lead, so unlimited.
  'storage.limit.member': { school: 1 * GB, business: 5 * GB, personal: 5 * GB, organisation: 5 * GB },
  'storage.limit.lead': { school: 10 * GB, business: 10 * GB, personal: null },
  'storage.maxFile': { school: 200_000_000, business: 200_000_000, personal: 200_000_000 },
  'retention.deletedDays': { school: 7, business: 7, personal: 7 },
  'retention.inactiveSpaceDays': { school: null, business: null, personal: null },
  keepCopiesOnDelete: { school: true, business: true, personal: true },
  'updates.auto': { school: true, business: true, personal: true },
  'updates.time': { school: '00:00', business: '00:00', personal: '00:00' },
  'backup.time': { school: '02:00', business: '02:00', personal: '02:00' },
  'backup.keep': { school: 14, business: 14, personal: 14 },
};

/** What [key] is when nobody changed it. An organisation starts with the careful answers (what a
 * school server had): members apart, links off. Only a difference is written in `organisation`. */
export function defaultFor(key: string, kind: Kind): Value {
  const def = SETTINGS[key];
  if (!def) throw new Error(`unknown setting ${key}`);
  if (kind === 'personal') return def.personal;
  return def.organisation !== undefined ? def.organisation : def.school;
}

/** A setting's value: what an admin chose, or the default for this kind of server. */
export function setting<T extends Value>(sql: Sql, kind: Kind, key: string): T {
  const row = sql.one<{ value: string }>(Q.settingGet, key);
  return (row ? JSON.parse(row.value) : defaultFor(key, kind)) as T;
}

/** The answers behind "Together" in setup (members see each other, share links, everyone's cursors). */
export const TOGETHER: Record<string, Value> = {
  'spaces.membersSeeEachOther': true,
  'spaces.cursors': 'everyone',
  'personal.membersMayShare': true,
  'links.allowed': true,
};

/** Stores a setting. An unknown name throws. */
export function putSetting(sql: Sql, key: string, value: Value, by: string | null, now: number): void {
  if (!SETTINGS[key]) throw new Error(`unknown setting ${key}`);
  sql.run(Q.settingPut, key, JSON.stringify(value), by, now);
}

/** The settings an admin can change through `/api/v1/org/settings`, with what each value must be.
 * Others have their own routes and rules (updates: `/api/v1/org/updates`, which confirms turning
 * them off), or are not offered yet. */
export const EDITABLE: Record<string, (v: unknown) => boolean> = {
  // Bytes, at least 1 MB. A person already over a lower limit loses nothing: only new writing is refused.
  'storage.limit.member': (v) => typeof v === 'number' && Number.isSafeInteger(v) && v >= 1_000_000,
  'personal.othersMayAdd': (v) => typeof v === 'boolean',
  'web.allowed': (v) => typeof v === 'boolean',
  'panel.allowed': (v) => typeof v === 'boolean',
  // Lowering it signs nobody out: it applies from the next device that joins.
  'devices.max': (v) => typeof v === 'number' && Number.isInteger(v) && v >= 1 && v <= 20,
  'devices.selfAdd': (v) => typeof v === 'boolean',
  'permissions.lead.editMemberPages': (v) => typeof v === 'boolean',
  // Docker's nightly backup (05 §5): when, and how many nights are kept.
  'backup.time': (v) => typeof v === 'string' && /^([01][0-9]|2[0-3]):[0-5][0-9]$/.test(v),
  'backup.keep': (v) => typeof v === 'number' && Number.isInteger(v) && v >= 1 && v <= 365,
};
