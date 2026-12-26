// The Sql port on Durable Object SQLite.
import type { Row, Sql, SqlValue } from '@openote/core';

const toParam = (v: SqlValue): unknown => (v instanceof Uint8Array ? v.buffer.slice(v.byteOffset, v.byteOffset + v.byteLength) : v);
const fromRow = (r: Record<string, unknown>): Row => {
  for (const k in r) if (r[k] instanceof ArrayBuffer) r[k] = new Uint8Array(r[k] as ArrayBuffer);
  return r as Row;
};

/** The core's database, on a Durable Object's storage. */
export class DurableSql implements Sql {
  constructor(private readonly storage: DurableObjectStorage) {}
  all<T extends Row = Row>(q: string, ...p: SqlValue[]): T[] {
    return this.storage.sql.exec(q, ...p.map(toParam)).toArray().map((r) => fromRow(r as Record<string, unknown>)) as T[];
  }
  one<T extends Row = Row>(q: string, ...p: SqlValue[]): T | undefined {
    return this.all<T>(q, ...p)[0];
  }
  run(q: string, ...p: SqlValue[]): { changes: number } {
    const c = this.storage.sql.exec(q, ...p.map(toParam));
    c.toArray();
    return { changes: c.rowsWritten };
  }
  tx<T>(fn: () => T): T {
    return this.storage.transactionSync(fn);
  }
  script(sql: string): void {
    this.storage.sql.exec(sql);
  }
}
