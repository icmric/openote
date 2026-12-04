// The organisation's settings (02 §2): a fixed list in code, with a default per kind. The table
// holds only what an admin changed.
import type { Sql } from '../ports.js';
import { Q } from './queries.js';

const GB = 1_000_000_000;
type Kind = 'school' | 'business';
type Value = string | number | boolean | null;

export const SETTINGS: Record<string, { school: Value; business: Value }> = {
  'spaces.whoCreates': { school: 'leads', business: 'leads' },
  'spaces.membersSeeEachOther': { school: false, business: true },
  'spaces.cursors': { school: 'leads', business: 'everyone' },
  'spaces.submitting': { school: true, business: false },
  'join.staffApproval': { school: true, business: true },
  'join.requireMemberId': { school: false, business: false },
  'join.memberIdPattern': { school: '', business: '' },
  'join.requireEmail': { school: false, business: false },
  'devices.max': { school: 2, business: 2 },
  'personal.allowed': { school: true, business: true },
  'storage.limit.personal': { school: null, business: null },
  'personal.membersMayShare': { school: false, business: true },
  'links.allowed': { school: false, business: true },
  'ai.allowedByDefault': { school: true, business: true },
  'storage.limit.member': { school: 1 * GB, business: 5 * GB },
  'storage.limit.lead': { school: 10 * GB, business: 10 * GB },
  'storage.maxFile': { school: 200_000_000, business: 200_000_000 },
  'retention.deletedDays': { school: 7, business: 7 },
  'retention.inactiveSpaceDays': { school: null, business: null },
  keepCopiesOnDelete: { school: true, business: true },
  'updates.auto': { school: true, business: true },
  'updates.time': { school: '00:00', business: '00:00' },
  'backup.time': { school: '02:00', business: '02:00' },
  'backup.keep': { school: 14, business: 14 },
};

export function setting<T extends Value>(sql: Sql, kind: Kind, key: string): T {
  const def = SETTINGS[key];
  if (!def) throw new Error(`unknown setting ${key}`);
  const row = sql.one<{ value: string }>(Q.settingGet, key);
  return (row ? JSON.parse(row.value) : def[kind]) as T;
}

export function putSetting(sql: Sql, key: string, value: Value, by: string | null, now: number): void {
  if (!SETTINGS[key]) throw new Error(`unknown setting ${key}`);
  sql.run(Q.settingPut, key, JSON.stringify(value), by, now);
}
