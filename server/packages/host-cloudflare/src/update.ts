// How a Cloudflare server installs its own update (docs/server/20-updates.md): it uploads the new
// build to its own Worker with the Cloudflare key it was set up with, keeping every binding and
// secret it has, and adding only the migrations the release lists after the one it is at. Going back
// is a deployment of the versions that were running before. The core does every check first: this
// is only handed a file whose signature and hash have already been checked.
import type { ReleaseManifest, Updater } from '@openote/core';

const API = 'https://api.cloudflare.com/client/v4';

export interface CloudflareUpdateEnv {
  /** The key the app set up the server with (secret). */
  CF_TOKEN?: string;
  /** Which account and Worker this is, written by the app at setup. */
  CF_ACCOUNT?: string;
  CF_SCRIPT?: string;
}

/** Point-in-time recovery: a bookmark of the org's data just before an update. */
export interface Bookmarks {
  getCurrentBookmark(): Promise<string>;
}

type Fetch = (input: string, init?: RequestInit) => Promise<Response>;

/** Updates a server on Cloudflare by uploading the new version over itself. */
export class CloudflareUpdater implements Updater {
  readonly build = 'cloudflare' as const;
  constructor(
    private readonly env: CloudflareUpdateEnv,
    private readonly storage: Bookmarks | null,
    private readonly net: Fetch = (u, i) => fetch(u, i),
  ) {}

  fetch(url: string): Promise<Response> {
    return this.net(url, { redirect: 'follow' });
  }

  private async api<T>(method: string, path: string, body?: BodyInit, contentType?: string): Promise<T> {
    const headers: Record<string, string> = { Authorization: `Bearer ${this.env.CF_TOKEN}` };
    if (contentType) headers['Content-Type'] = contentType;
    const r = await this.net(API + path, { method, headers, ...(body !== undefined ? { body } : {}) });
    const j = (await r.json().catch(() => null)) as { success?: boolean; result?: T; errors?: { code?: number }[] } | null;
    if (!r.ok || !j?.success) throw new Error(`cloudflare ${method} ${path.replace(/\/accounts\/[^/]+/, '/accounts/…')}: ${r.status} ${j?.errors?.[0]?.code ?? ''}`);
    return j.result as T;
  }

  private get script(): string {
    return `/accounts/${encodeURIComponent(this.env.CF_ACCOUNT!)}/workers/scripts/${encodeURIComponent(this.env.CF_SCRIPT!)}`;
  }

  async blocked(): Promise<string | null> {
    // A server set up before the app wrote these cannot find itself: Set up again from the app adds them.
    if (!this.env.CF_TOKEN) return 'no_key';
    if (!this.env.CF_ACCOUNT || !this.env.CF_SCRIPT) return 'set_up_again';
    return null;
  }

  async current(): Promise<string | null> {
    const r = await this.api<{ deployments?: { versions?: { version_id: string; percentage: number }[] }[] }>('GET', `${this.script}/deployments`);
    const versions = r.deployments?.[0]?.versions;
    return versions?.length ? JSON.stringify(versions.map((v) => ({ version_id: v.version_id, percentage: v.percentage }))) : null;
  }

  async backup(): Promise<string | null> {
    return this.storage ? await this.storage.getCurrentBookmark() : null;
  }

  async install(file: Uint8Array, m: ReleaseManifest): Promise<void> {
    const settings = await this.api<{ bindings?: { name: string; type: string }[] }>('GET', `${this.script}/settings`);
    const service = await this.api<{ default_environment?: { script?: { migration_tag?: string | null } } }>(
      'GET',
      `/accounts/${encodeURIComponent(this.env.CF_ACCOUNT!)}/workers/services/${encodeURIComponent(this.env.CF_SCRIPT!)}`,
    );
    const metadata = uploadMetadata(m, settings.bindings ?? [], service.default_environment?.script?.migration_tag ?? null);
    const form = new FormData();
    form.append('metadata', new Blob([JSON.stringify(metadata)], { type: 'application/json' }), 'metadata.json');
    form.append('index.js', new Blob([file as Uint8Array<ArrayBuffer>], { type: 'application/javascript+module' }), 'index.js');
    await this.api('PUT', this.script, form);
  }

  async rollback(previous: string | null): Promise<void> {
    if (!previous) return;
    const versions = JSON.parse(previous) as { version_id: string; percentage: number }[];
    await this.api('POST', `${this.script}/deployments`, JSON.stringify({ strategy: 'percentage', versions }), 'application/json');
  }
}

/**
 * The settings sent with the new build: the release's own bindings, every other binding the Worker
 * has now inherited by name (its secrets, its key, its file store), and the migrations after the one
 * it is at. A Worker at a migration the release does not list is refused: nothing is guessed.
 */
export function uploadMetadata(m: ReleaseManifest, have: readonly { name: string; type: string }[], tag: string | null): Record<string, unknown> {
  const cf = m.cloudflare;
  const own = new Set(cf.bindings.map((b) => b.name));
  // The viewer's files are not part of a release's Worker: they stay as they are, and keep their binding.
  const assets = have.some((b) => b.name === 'ASSETS' && b.type === 'assets');
  const bindings: unknown[] = [
    ...cf.bindings,
    ...have.filter((b) => !own.has(b.name)).map((b) => (b.type === 'assets' ? { type: 'assets', name: b.name } : { type: 'inherit', name: b.name })),
  ];
  const tags = cf.migrations.map((s) => s.tag);
  const at = tag === null ? -1 : tags.indexOf(tag);
  if (tag !== null && at < 0) throw new Error(`the Worker is at migration ${tag}, which this release does not list`);
  const after = cf.migrations.slice(at + 1);
  return {
    main_module: 'index.js',
    compatibility_date: cf.compatibilityDate,
    bindings,
    ...(assets ? { keep_assets: true } : {}),
    ...(after.length
      ? {
          migrations: {
            ...(tag !== null ? { old_tag: tag } : {}),
            new_tag: after[after.length - 1]!.tag,
            steps: after.map(({ tag: _t, ...step }) => step),
          },
        }
      : {}),
    observability: { enabled: true, redact_query_string: true },
  };
}
