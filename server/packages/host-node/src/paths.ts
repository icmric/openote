// Where the Node host keeps things in its data folder (docs/server/18 §1). An id or key reaches the
// file system only through these functions, which accept the shapes the core makes and nothing else.
import { createHash } from 'node:crypto';
import path from 'node:path';
import type { ActorKind } from '@openote/core';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;

/** Thrown before the file system is touched when an id is not one the core makes. */
export class BadId extends Error {}

/** Where an actor's database is. */
export function actorFile(data: string, kind: ActorKind, id: string): string {
  if (kind === 'org') {
    if (id !== 'org') throw new BadId(`org id ${JSON.stringify(id)}`);
    return path.join(data, 'org', 'org.sqlite');
  }
  if (!UUID.test(id)) throw new BadId('notebook id is not a UUID');
  return path.join(data, 'notebooks', id.slice(0, 2), `${id}.sqlite`);
}

/** A file's place: its key is hashed, so no key (whatever it holds) is ever part of a path. */
export function blobFile(data: string, key: string): string {
  const h = createHash('sha256').update(key).digest('hex');
  return path.join(data, 'files', h.slice(0, 2), h);
}

export const filesDir = (data: string) => path.join(data, 'files');
export const alarmsFile = (data: string) => path.join(data, 'alarms.sqlite');
export const secretsFile = (data: string) => path.join(data, 'secrets.json');
export const runDir = (data: string) => path.join(data, 'run');
/** Held by the server that uses this folder (lock.ts). */
export const lockFile = (data: string) => path.join(data, 'in-use.sqlite');
