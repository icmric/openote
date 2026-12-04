// The bindings the tests see, as wrangler.jsonc and vitest.config.ts give them.
declare namespace Cloudflare {
  interface Env {
    ORG: DurableObjectNamespace<import('../src/index.js').OrgObject>;
    NOTEBOOK: DurableObjectNamespace<import('../src/index.js').NotebookObject>;
    FILESTORE: DurableObjectNamespace<import('../src/objects.js').FileObject>;
    FILES: R2Bucket;
  }
}
