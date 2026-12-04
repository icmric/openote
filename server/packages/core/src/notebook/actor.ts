// The Notebook actor: one per server notebook (02 §1, §4). Step 3: it keeps its access copy (02 §4.2).
// Logs, batches, files and live connections are step 4 and 5.
import type { ActorEnv } from '../ports.js';
import { Router, type Route } from '../http/router.js';
import { fail } from '../http/errors.js';
import { json, readJson } from '../http/respond.js';
import { INTERNAL_PREFIX } from '../internal.js';
import { migrate } from '../util/migrate.js';
import { NOTEBOOK_MIGRATIONS } from './schema.js';
import { Q } from './queries.js';

export interface AccessCopy {
  aclVersion: number;
  kind: string;
  state: 'active' | 'paused' | 'archived' | 'deleted';
  people: { id: string; level: 'read' | 'write' | 'manage' }[];
  devices: { id: string; person: string }[];
}

export interface MetaRow {
  [k: string]: string | number | null;
  notebook_id: string;
  kind: string;
  last_pos: number;
  epoch: string;
  acl_version: number;
  state: string;
  importing: number;
}

type R = Route<NotebookActor, null>;
const routes: R[] = [
  { method: 'PUT', path: '/api/v1/n/:id/_access', auth: 'internal', handle: (a, req) => a.putAccess(req) },
];

const router = new Router<NotebookActor, null>(routes, (_a, req, auth) => {
  if (auth === 'internal' && req.headers.get(`${INTERNAL_PREFIX}caller`) === null) fail('forbidden', 'internal only');
  if (auth !== 'internal') fail('unauthorised'); // the session gate for notebooks comes in step 4
  return null;
});

export class NotebookActor {
  constructor(readonly env: ActorEnv) {
    migrate(env.sql, NOTEBOOK_MIGRATIONS);
  }

  meta(): MetaRow | undefined {
    return this.env.sql.one<MetaRow>(Q.metaGet);
  }

  fetch(req: Request): Promise<Response> {
    return router.handle(this, req, (e) => this.env.log.event('notebook.error', { error: String(e) }));
  }

  /** Applies an access copy from the Org actor, only if newer (02 §4.2). Makes the notebook on the first one. */
  async putAccess(req: Request): Promise<Response> {
    const copy = (await readJson(req, 4 * 1024 * 1024)) as AccessCopy;
    const sql = this.env.sql;
    const applied = sql.tx(() => {
      let m = this.meta();
      if (!m) {
        sql.run(Q.metaInsert, this.env.id, copy.kind, crypto.randomUUID(), copy.state, this.env.clock.now());
        m = this.meta()!;
      }
      if (copy.aclVersion <= m.acl_version) return false;
      sql.run(Q.accessClear);
      sql.run(Q.accessDeviceClear);
      for (const p of copy.people) sql.run(Q.accessInsert, p.id, p.level);
      for (const d of copy.devices) sql.run(Q.accessDeviceInsert, d.id, d.person);
      sql.run(Q.metaSetAccess, copy.aclVersion, copy.state);
      return true;
    });
    // Step 5: close live connections of devices no longer listed.
    return json({ applied, aclVersion: this.meta()!.acl_version });
  }

  /** The level a device has here, or null (04 §5). */
  levelOf(deviceId: string): { level: 'read' | 'write' | 'manage'; person: string } | null {
    const r = this.env.sql.one<{ level: 'read' | 'write' | 'manage'; person_id: string }>(Q.accessOfDevice, deviceId);
    return r ? { level: r.level, person: r.person_id } : null;
  }
}
