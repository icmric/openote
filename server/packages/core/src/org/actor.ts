// The Org actor: one per server (02 §1). Step 1: it exists, migrates, and answers discovery and status.
import type { ActorEnv } from '../ports.js';
import { Router, type Route } from '../http/router.js';
import { json } from '../http/respond.js';
import { migrate } from '../util/migrate.js';
import { ORG_MIGRATIONS } from './schema.js';
import { Q } from './queries.js';
import { FEATURES, MIN_APP, PROTOCOL_MAX, PROTOCOL_MIN, SERVER_VERSION } from '../version.js';

export interface OrgRow {
  [k: string]: string | number | null;
  id: string;
  name: string;
  kind: 'school' | 'business';
  time_zone: string;
  locale: string;
  state: 'setup' | 'active' | 'moving' | 'moved';
  moved_to: string | null;
  generation: number;
}

const routes: Route<OrgActor>[] = [
  { method: 'GET', path: '/.well-known/openote', auth: 'open', handle: (a) => json(a.wellKnown()) },
  { method: 'GET', path: '/status', auth: 'open', handle: (a) => a.statusPage() },
];
const router = new Router(routes);

export class OrgActor {
  constructor(readonly env: ActorEnv) {
    migrate(env.sql, ORG_MIGRATIONS);
    this.ensureOrg();
  }

  /** The first time the server starts, it is an organisation in `setup` until the setup page is finished (05 §3). */
  private ensureOrg(): void {
    if (this.env.sql.one(Q.orgGet)) return;
    const now = this.env.clock.now();
    this.env.sql.run(Q.orgInsertSetup, crypto.randomUUID(), 'New Openote server', 'school', 'UTC', 'en-AU', now, now);
    this.env.log.event('org.created', {});
  }

  org(): OrgRow {
    return this.env.sql.one<OrgRow>(Q.orgGet)!;
  }

  fetch(req: Request): Promise<Response> {
    return router.handle(this, req, (e) => this.env.log.event('org.error', { error: String(e) }));
  }

  wellKnown() {
    const o = this.org();
    return {
      org: o.id,
      name: o.name,
      kind: o.kind,
      server: SERVER_VERSION,
      protocol: { min: PROTOCOL_MIN, max: PROTOCOL_MAX },
      minApp: MIN_APP,
      state: o.state === 'moving' ? 'active' : o.state,
      movedTo: o.state === 'moved' ? o.moved_to : null,
      features: [...FEATURES],
    };
  }

  /** 07 S3: working or not, version. Nothing else. */
  statusPage(): Response {
    const o = this.org();
    const working = o.state === 'active' || o.state === 'moving';
    const body = `<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Openote server</title>
<p>${working ? 'Working' : o.state === 'setup' ? 'Waiting to be set up' : 'Moved'}</p><p>Version ${SERVER_VERSION}</p>`;
    return new Response(body, { headers: { 'Content-Type': 'text/html; charset=utf-8' } });
  }
}
