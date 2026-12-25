// The Sql port on node:sqlite (Node 22.5+). Used by the Node (Docker) host, and in memory by the test host.
import { DatabaseSync, type StatementSync } from 'node:sqlite';
import type { Row, Sql, SqlValue } from '@openote/core';

/**
 * How hard a commit is pushed to the disk before the server tells a device its edit is safe.
 * FULL (the default) waits for the disk on every commit, so a power cut loses nothing that was
 * confirmed; NORMAL leaves the last moments to the operating system, which is faster on a slow
 * disk and loses only what was confirmed in the last moments before a power cut (the files stay
 * whole either way). One commit is one batch of a device's edits, a few a second at most.
 */
let synchronous: 'FULL' | 'NORMAL' = 'FULL';
export const setDurability = (v: string | undefined): void => {
  synchronous = v?.toLowerCase() === 'normal' ? 'NORMAL' : 'FULL';
};

/** The core's database, on Node's own SQLite. */
export class NodeSql implements Sql {
  private readonly db: DatabaseSync;
  private readonly cache = new Map<string, StatementSync>();
  private depth = 0;

  constructor(path = ':memory:') {
    this.db = new DatabaseSync(path);
    // WAL with synchronous=FULL, or NORMAL when asked for (09 §2.3, owner 22 Dec 2026); a short wait rather than an error if another process
    // holds the shared alarms index for a moment.
    this.db.exec(`PRAGMA foreign_keys = ON; PRAGMA journal_mode = WAL; PRAGMA synchronous = ${synchronous}; PRAGMA busy_timeout = 5000;`);
  }
  private stmt(q: string): StatementSync {
    let s = this.cache.get(q);
    if (!s) {
      s = this.db.prepare(q);
      this.cache.set(q, s);
    }
    return s;
  }
  all<T extends Row = Row>(q: string, ...p: SqlValue[]): T[] {
    return this.stmt(q).all(...(p as never[])) as T[];
  }
  one<T extends Row = Row>(q: string, ...p: SqlValue[]): T | undefined {
    return this.stmt(q).get(...(p as never[])) as T | undefined;
  }
  run(q: string, ...p: SqlValue[]): { changes: number } {
    return { changes: Number(this.stmt(q).run(...(p as never[])).changes) };
  }
  tx<T>(fn: () => T): T {
    // Nested calls join the outer transaction, as Durable Objects' transactionSync does.
    if (this.depth > 0) return fn();
    this.db.exec('BEGIN IMMEDIATE');
    this.depth++;
    try {
      const out = fn();
      this.db.exec('COMMIT');
      return out;
    } catch (e) {
      this.db.exec('ROLLBACK');
      throw e;
    } finally {
      this.depth--;
    }
  }
  script(sql: string): void {
    this.db.exec(sql);
  }
  close(): void {
    this.db.close();
  }
}
