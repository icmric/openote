// Numbered, additive migrations per actor (05 §4, build plan 12 §4). Each runs once, in order, in
// one transaction with its version bump, when the actor wakes.
import type { Sql } from '../ports.js';

export function migrate(sql: Sql, steps: readonly string[]): number {
  sql.script('CREATE TABLE IF NOT EXISTS schema_version (id INTEGER PRIMARY KEY CHECK (id = 1), version INTEGER NOT NULL)');
  const row = sql.one<{ version: number }>('SELECT version FROM schema_version WHERE id = 1');
  let version = row ? Number(row.version) : 0;
  if (version > steps.length) {
    // A newer build wrote this database; an older one must not touch it (05 §4, no downgrades).
    throw new Error(`database is at version ${version}, this build knows ${steps.length}`);
  }
  while (version < steps.length) {
    const next = version + 1;
    sql.tx(() => {
      sql.script(steps[version]!);
      sql.run('INSERT INTO schema_version (id, version) VALUES (1, ?) ON CONFLICT (id) DO UPDATE SET version = excluded.version', next);
    });
    version = next;
  }
  return version;
}
