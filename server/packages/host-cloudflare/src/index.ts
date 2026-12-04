// The Cloudflare host: the Worker (front) and the Durable Objects (actors). Ports only; every rule is in core.
import { DurableObject } from 'cloudflare:workers';
import {
  handleFront,
  INTERNAL_PREFIX,
  NotebookActor,
  OrgActor,
  type ActorEnv,
  type ActorHost,
  type ActorKind,
  type Blobs,
  type Log,
  type Secrets,
} from '@openote/core';
import { DurableSql } from './sql.js';
import { NoBlobs, R2Blobs } from './r2.js';

export interface Env {
  ORG: DurableObjectNamespace<OrgObject>;
  NOTEBOOK: DurableObjectNamespace<NotebookObject>;
  FILES?: R2Bucket;
  /** "r2" or "objects" (the No card store), chosen at setup. */
  FILE_STORE?: string;
  SESSION_KEY?: string;
  SETUP_TOKEN?: string;
}

const ID_HEADER = `${INTERNAL_PREFIX}actor-id`;
const clock = { now: () => Date.now() };
const log: Log = {
  event(name, fields = {}) {
    console.log(JSON.stringify({ event: name, ...fields }));
  },
};
const secretsOf = (env: Env): Secrets => ({ get: async (n) => env[n] });
const blobsOf = (env: Env): Blobs => (env.FILE_STORE === 'r2' && env.FILES ? new R2Blobs(env.FILES) : new NoBlobs());

function actorsOf(env: Env): ActorHost {
  return {
    call(kind: ActorKind, id: string, request: Request): Promise<Response> {
      const ns = kind === 'org' ? env.ORG : env.NOTEBOOK;
      const stub = ns.get(ns.idFromName(kind === 'org' ? 'org' : id));
      const headers = new Headers(request.headers);
      headers.set(ID_HEADER, id);
      return stub.fetch(new Request(request, { headers }));
    },
  };
}

/** Shared by both object classes: builds the core actor once, remembering its id for alarms. */
abstract class ActorObject<A extends { fetch(r: Request): Promise<Response> }> extends DurableObject<Env> {
  private actor: A | null = null;
  protected abstract make(env: ActorEnv): A;

  private actorFor(id: string | null): A {
    if (this.actor) return this.actor;
    const sql = new DurableSql(this.ctx.storage);
    sql.script('CREATE TABLE IF NOT EXISTS _host (k TEXT PRIMARY KEY, v TEXT NOT NULL)');
    const saved = sql.one<{ v: string }>("SELECT v FROM _host WHERE k = 'id'")?.v;
    const actorId = saved ?? id;
    if (!actorId) throw new Error('actor id unknown');
    if (!saved) sql.run("INSERT INTO _host (k, v) VALUES ('id', ?)", actorId);
    const storage = this.ctx.storage;
    this.actor = this.make({
      id: actorId,
      sql,
      clock,
      log,
      blobs: blobsOf(this.env),
      secrets: secretsOf(this.env),
      scheduler: {
        setAlarm: (at) => storage.setAlarm(at),
        getAlarm: () => storage.getAlarm(),
        deleteAlarm: () => storage.deleteAlarm(),
      },
      actors: actorsOf(this.env),
      live: null,
    });
    return this.actor;
  }

  override fetch(request: Request): Promise<Response> {
    return this.actorFor(request.headers.get(ID_HEADER)).fetch(request);
  }

  override async alarm(): Promise<void> {
    const actor = this.actorFor(null) as unknown as { alarm?: () => Promise<void> };
    await actor.alarm?.();
  }
}

export class OrgObject extends ActorObject<OrgActor> {
  protected make(env: ActorEnv) {
    return new OrgActor(env);
  }
}

export class NotebookObject extends ActorObject<NotebookActor> {
  protected make(env: ActorEnv) {
    return new NotebookActor(env);
  }
}

export default {
  fetch(request: Request, env: Env): Promise<Response> {
    const ip = request.headers.get('CF-Connecting-IP') ?? undefined;
    return handleFront({ clock, log, secrets: secretsOf(env), actors: actorsOf(env), blobs: blobsOf(env) }, request, ip ? { ip } : {});
  },
} satisfies ExportedHandler<Env>;
