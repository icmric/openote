// A Cloudflare server's own update (docs/server/20-updates.md), against a fake Cloudflare API:
// it keeps every binding and secret it has, adds only the migrations after the one it is at, and
// goes back by deploying the versions that ran before. No Cloudflare account, no network.
import { describe, expect, it } from 'vitest';
import type { ReleaseManifest } from '@openote/core';
import { CloudflareUpdater, uploadMetadata } from '../src/update.js';

const manifest: ReleaseManifest = {
  server: '0.3.0',
  minServer: '0.2.0',
  cloudflare: {
    file: 'update-server-cloudflare.js',
    compatibilityDate: '2026-12-01',
    migrations: [
      { tag: 'v1', new_sqlite_classes: ['OrgObject', 'NotebookObject'] },
      { tag: 'v2', new_sqlite_classes: ['FileObject'] },
      { tag: 'v3', new_sqlite_classes: ['SearchObject'] },
    ],
    bindings: [
      { type: 'durable_object_namespace', name: 'ORG', class_name: 'OrgObject' },
      { type: 'durable_object_namespace', name: 'SEARCH', class_name: 'SearchObject' },
    ],
  },
  docker: { file: 'update-server-docker.mjs' },
};

const have = [
  { name: 'ORG', type: 'durable_object_namespace' },
  { name: 'FILE_STORE', type: 'plain_text' },
  { name: 'SESSION_KEY', type: 'secret_text' },
  { name: 'CF_TOKEN', type: 'secret_text' },
];

describe('what a Cloudflare server uploads to update itself', () => {
  it('keeps every binding it has by name, adds the new ones, and only the migrations after its own', () => {
    const md = uploadMetadata(manifest, have, 'v2');
    expect(md.compatibility_date).toBe('2026-12-01');
    expect(md.bindings).toEqual([
      { type: 'durable_object_namespace', name: 'ORG', class_name: 'OrgObject' },
      { type: 'durable_object_namespace', name: 'SEARCH', class_name: 'SearchObject' },
      { type: 'inherit', name: 'FILE_STORE' },
      { type: 'inherit', name: 'SESSION_KEY' },
      { type: 'inherit', name: 'CF_TOKEN' },
    ]);
    expect(md.migrations).toEqual({ old_tag: 'v2', new_tag: 'v3', steps: [{ new_sqlite_classes: ['SearchObject'] }] });
  });

  it('keeps the web viewer\'s files: the assets binding stays and no files are sent', () => {
    const md = uploadMetadata(manifest, [...have, { name: 'ASSETS', type: 'assets' }], 'v3');
    expect(md.keep_assets).toBe(true);
    expect(md.bindings).toContainEqual({ type: 'assets', name: 'ASSETS' });
    expect(uploadMetadata(manifest, have, 'v3').keep_assets).toBeUndefined();
  });

  it('sends no migrations when it is at the last one, and refuses a migration it does not know', () => {
    expect(uploadMetadata(manifest, have, 'v3').migrations).toBeUndefined();
    expect(() => uploadMetadata(manifest, have, 'v9')).toThrow(/v9/);
  });
});

describe('the Cloudflare updater', () => {
  const env = { CF_TOKEN: 'key', CF_ACCOUNT: 'acc', CF_SCRIPT: 'openote' };

  it('cannot update without its key or without knowing which Worker it is', async () => {
    expect(await new CloudflareUpdater({}, null).blocked()).toBe('no_key');
    expect(await new CloudflareUpdater({ CF_TOKEN: 'key' }, null).blocked()).toBe('set_up_again');
    expect(await new CloudflareUpdater(env, null).blocked()).toBeNull();
  });

  it('uploads the checked file with the key, and goes back to the versions that ran before', async () => {
    const calls: { method: string; url: string; auth: string | null; body: unknown }[] = [];
    const ok = (result: unknown) => new Response(JSON.stringify({ success: true, result }), { headers: { 'Content-Type': 'application/json' } });
    const net = async (url: string, init?: RequestInit) => {
      const method = init?.method ?? 'GET';
      const auth = new Headers(init?.headers).get('Authorization');
      let body: unknown = init?.body ?? null;
      if (body instanceof FormData) {
        body = {
          metadata: JSON.parse(await (body.get('metadata') as Blob).text()),
          module: await (body.get('index.js') as Blob).text(),
        };
      } else if (typeof body === 'string') body = JSON.parse(body);
      calls.push({ method, url, auth, body });
      if (url.endsWith('/settings')) return ok({ bindings: have });
      if (url.includes('/workers/services/')) return ok({ default_environment: { script: { migration_tag: 'v2' } } });
      if (url.endsWith('/deployments') && method === 'GET') return ok({ deployments: [{ versions: [{ version_id: 'old-1', percentage: 100 }] }] });
      return ok({});
    };
    const u = new CloudflareUpdater(env, { getCurrentBookmark: async () => 'bookmark-1' }, net);
    expect(await u.backup()).toBe('bookmark-1');
    const previous = await u.current();
    expect(JSON.parse(previous!)).toEqual([{ version_id: 'old-1', percentage: 100 }]);

    await u.install(new TextEncoder().encode('export default {}'), manifest);
    const put = calls.find((c) => c.method === 'PUT')!;
    expect(put.url).toBe('https://api.cloudflare.com/client/v4/accounts/acc/workers/scripts/openote');
    expect(put.auth).toBe('Bearer key');
    expect(put.body).toMatchObject({ module: 'export default {}', metadata: { main_module: 'index.js', migrations: { old_tag: 'v2', new_tag: 'v3' } } });

    await u.rollback(previous);
    const back = calls.at(-1)!;
    expect(back).toMatchObject({ method: 'POST', body: { strategy: 'percentage', versions: [{ version_id: 'old-1', percentage: 100 }] } });
  });

  it('fails the install when Cloudflare refuses, and says nothing of the key', async () => {
    const net = async () => new Response(JSON.stringify({ success: false, errors: [{ code: 10000 }] }), { status: 403 });
    const u = new CloudflareUpdater(env, null, net);
    const e = await u.install(new Uint8Array(), manifest).catch((x: Error) => x);
    expect(e).toBeInstanceOf(Error);
    expect(String(e)).toMatch(/403 10000/);
    expect(String(e)).not.toMatch(/key|acc\//);
  });
});
