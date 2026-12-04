# Server progress

The build log for the Openote server. Plan: [docs/server/12-build-plan.md](../docs/server/12-build-plan.md)
(order of work) and [09](../docs/server/09-implementation-plan.md) (the whole plan). One entry per
piece: what was built, what the tests cover, choices made, and anything for the owner.

## Waiting for the owner

Nothing.

## Choices made without the owner (easy to change)

- **Sql port is synchronous.** DO SQLite and node:sqlite are both synchronous, and a sync port means a
  rule cannot be interleaved with another request between its read and its write. A future Postgres
  host (09 §1.3) would need its own actor storage; noted as the cost.
- **`node:sqlite`** for the test host (and later Docker), not `better-sqlite3`: built into Node 22, no
  native build. It prints an "experimental" warning on Node 22; it is stable in Node 24.
- **TypeScript types are written by hand** next to the schemas, not generated: the schemas are checked
  at run time by compiled validators, and a test checks the examples against both. Saves a dependency.
- **Validators compiled at build time** with Ajv (`packages/protocol/build.mjs`), output committed;
  Ajv's ESM output still `require()`d one helper, which the build inlines.
- **`@cloudflare/vitest-plugin`** (the renamed `vitest-pool-workers`), 1.8.5.
- **npm `legacy-peer-deps`** (`server/.npmrc`): npm 10 crashed resolving Vitest's optional peers.
- **Columns added to 02's tables** (02 updated): `org.generation` (sign everyone out), `device.box_key`
  and `join_request.box_key` (reserved for E2E, spec §3.1), `code.replaces_device` (spec §5 device codes),
  `notebook.access_version` (02 §4.2 versioned access copies); `code.token_hash` is unique.
- **Branch**: this work is on `claude/project-thread-cthucd`, not the brief's `server-core`.

## Dependencies

Exact versions, each at least two weeks old on 4 Dec 2026: typescript 5.9.3, vitest 4.1.12,
@cloudflare/vitest-plugin 1.8.5, wrangler 4.165.0, @cloudflare/workers-types 5.20261119.1,
ajv 8.20.0 (build time only), @types/node 22.19.1. Nothing at run time in `core`.

## Log

### 4 Dec: step 1, skeleton

- npm workspaces: `protocol` (schemas, compiled validators), `core`, `testkit` (in-memory test host on
  node:sqlite with a fake clock), `host-cloudflare` (Worker + `OrgObject` + `NotebookObject`, SQLite
  Durable Objects, R2 binding optional).
- Core: the eight ports, a router where every route declares its `auth`, the error answers of spec §13,
  the headers of spec §2.3 on every answer (no CORS), body size limits, numbered migrations
  (refuses a database from a newer build), the Org actor's full schema (02 §2, §3), discovery
  (`/.well-known/openote`), `security.txt`, `/status`.
- Lint (`tools/lint.mjs`): no host imports in core; every route has `auth`; queries are constants.
- CI: `.github/workflows/server.yml`; the app's `ci.yml` now skips `server/**`.
- Tests: 7 core tests on the test host; 3 on Cloudflare's runtime (workerd, local, no account);
  `wrangler deploy --dry-run` bundles (18 KB).
