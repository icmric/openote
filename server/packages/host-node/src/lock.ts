// One server to a data folder. A second one on the same folder takes over the first one's local sockets, so
// notebooks stop answering there, and a restore under a running server swaps the databases it has open.
import fs from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import type { Log } from '@openote/core';
import { lockFile } from './paths.js';

/** Kept here so the lock lasts as long as the process. */
const held = new Set<DatabaseSync>();

/**
 * Holds the data folder for this process, or returns null when another one holds it. The lock is SQLite's own on a
 * small file of its own, so the system lets go of it however the process ends, and two containers that share a
 * volume see it too.
 */
export function holdData(data: string): (() => void) | null {
  let db: DatabaseSync | null = null;
  try {
    fs.mkdirSync(data, { recursive: true });
    db = new DatabaseSync(lockFile(data));
    db.exec('PRAGMA busy_timeout = 0; BEGIN EXCLUSIVE');
  } catch (e) {
    db?.close();
    if ((e as { errcode?: number }).errcode === 5 /* SQLITE_BUSY */) return null;
    return () => {}; // no lock to be had here (a file it may not write): never what keeps a server from starting
  }
  const own = db;
  held.add(own);
  return () => {
    if (held.delete(own)) own.close();
  };
}

/** The same, waiting a moment for a server that is just stopping. */
export async function waitForData(data: string, log: Log, ms = 10_000): Promise<void> {
  if (holdData(data)) return;
  log.event('host.data-in-use', { data });
  for (const end = Date.now() + ms; !holdData(data); ) {
    if (Date.now() > end) throw new Error(`another Openote server is using the data folder ${data}. Stop that one first.`);
    await new Promise((r) => setTimeout(r, 200));
  }
}
