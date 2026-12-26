// Numbered migrations per actor (05 §4, build plan 12 §4). Each runs once, in order, in one
// transaction with its version bump, when the actor wakes.
//
// A step that only adds (a new table, index or nullable column) starts with the line `-- additive`.
// The database records which steps were additive, so an older build that a failed update goes back
// to (docs/server/20-updates.md) can still open a database a newer build moved on, as long as every
// step it does not know only added things. Any other step makes the database too new for it.
import type { Sql } from '../ports.js';

export const ADDITIVE = '-- additive';

/** Runs the steps this database has not had yet, and says which version it is at. */
export function migrate(sql: Sql, steps: readonly string[]): number {
  sql.script('CREATE TABLE IF NOT EXISTS schema_version (id INTEGER PRIMARY KEY CHECK (id = 1), version INTEGER NOT NULL)');
  sql.script('CREATE TABLE IF NOT EXISTS schema_step (version INTEGER PRIMARY KEY, additive INTEGER NOT NULL)');
  const row = sql.one<{ version: number }>('SELECT version FROM schema_version WHERE id = 1');
  let version = row ? Number(row.version) : 0;
  if (version > steps.length) {
    // A newer build wrote this database. Carry on only if everything it added is additive (05 §4).
    const unknown = sql.all<{ version: number; additive: number }>('SELECT version, additive FROM schema_step WHERE version > ?', steps.length);
    const allAdditive = unknown.length === version - steps.length && unknown.every((s) => Number(s.additive) === 1);
    if (!allAdditive) throw new Error(`database is at version ${version}, this build knows ${steps.length}`);
    return version;
  }
  while (version < steps.length) {
    const next = version + 1;
    const additive = steps[version]!.trimStart().startsWith(ADDITIVE) ? 1 : 0;
    sql.tx(() => {
      sql.script(steps[next - 1]!);
      sql.run('INSERT INTO schema_version (id, version) VALUES (1, ?) ON CONFLICT (id) DO UPDATE SET version = excluded.version', next);
      sql.run('INSERT OR REPLACE INTO schema_step (version, additive) VALUES (?, ?)', next, additive);
    });
    version = next;
  }
  return version;
}
