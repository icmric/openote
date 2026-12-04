// The Sql port on node:sqlite (Node 22.5+). Used by the Node (Docker) host, and in memory by the test host.
import { DatabaseSync, type StatementSync } from 'node:sqlite';
import type { Row, Sql, SqlValue } from '@openote/core';

export class NodeSql implements Sql {
  private readonly db: DatabaseSync;
  private readonly cache = new Map<string, StatementSync>();
  private depth = 0;

  constructor(path = ':memory:') {
    this.db = new DatabaseSync(path);
    // WAL with synchronous=NORMAL (09 §2.3); a short wait rather than an error if another process
    // holds the shared alarms index for a moment.
    this.db.exec('PRAGMA foreign_keys = ON; PRAGMA journal_mode = WAL; PRAGMA synchronous = NORMAL; PRAGMA busy_timeout = 5000;');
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
