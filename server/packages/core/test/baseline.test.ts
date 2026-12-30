// The schema's shape that other code relies on. The steps were folded into one baseline before the first
// public server (docs/server/29-adding-to-the-server.md); these keep it from drifting by accident.
import { describe, expect, it } from 'vitest';
import { NodeSql } from '@openote/testkit';
import { migrate } from '../src/util/migrate.js';
import { tablesOf } from '../src/archive/pages.js';
import { NOTEBOOK_MIGRATIONS } from '../src/notebook/schema.js';
import { ORG_MIGRATIONS } from '../src/org/schema.js';

const made = (steps: readonly string[]) => {
  const sql = new NodeSql();
  migrate(sql, steps);
  return sql;
};

describe('the baseline', () => {
  it('is the only step so far, and a later step is added after it, never inside it', () => {
    expect(ORG_MIGRATIONS.length).toBeGreaterThanOrEqual(1);
    expect(NOTEBOOK_MIGRATIONS.length).toBeGreaterThanOrEqual(1);
    expect(ORG_MIGRATIONS[0]).toContain('CREATE TABLE org (');
    expect(NOTEBOOK_MIGRATIONS[0]).toContain('CREATE TABLE batch (');
  });

  it('creates a database that every foreign key in it can be checked on', () => {
    for (const sql of [made(ORG_MIGRATIONS), made(NOTEBOOK_MIGRATIONS)]) expect(sql.all('PRAGMA foreign_key_check')).toEqual([]);
  });

  it('keeps the order an archive depends on: a table is dumped after the tables it points at, and batch before segment', () => {
    const org = tablesOf(made(ORG_MIGRATIONS), 'org');
    const nb = tablesOf(made(NOTEBOOK_MIGRATIONS), 'notebook');
    // A seal while an archive is taken adds a segment and points batches at it. The batches are read first,
    // so every segment they name is read after, and found.
    expect(nb.indexOf('batch')).toBeGreaterThanOrEqual(0);
    expect(nb.indexOf('batch')).toBeLessThan(nb.indexOf('segment'));
    const sql = made(ORG_MIGRATIONS);
    for (const t of org) {
      for (const fk of sql.all<{ table: string }>(`PRAGMA foreign_key_list(${t})`)) {
        if (org.includes(fk.table)) expect(org.indexOf(fk.table), `${t} points at ${fk.table}`).toBeLessThan(org.indexOf(t));
      }
    }
  });
});

describe('step 2: a link can need a passcode', () => {
  it('is additive, and a database at the baseline keeps every code when it is run', () => {
    expect(ORG_MIGRATIONS[1]).toMatch(/^\s*(\/\*.*?\*\/)?\s*\n?-- additive/s);
    const sql = made(ORG_MIGRATIONS.slice(0, 1));
    sql.run(`INSERT INTO code (id, scope, short, token_hash, state, created_by, created_at) VALUES ('c1', 'staff', '4829167', x'01', 'active', 'x', 1)`);
    migrate(sql, ORG_MIGRATIONS);
    expect(sql.one<{ passcode: number | null }>(`SELECT passcode FROM code WHERE id = 'c1'`)!.passcode).toBeNull();
  });
});
