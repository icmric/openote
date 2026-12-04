# 12. Build plan: the core and Cloudflare first

**Status:** plan, 4 December 2026, written before any server code. The owner said go on 4 Dec, with
three steers: have a solid plan before each piece (and plan any piece that has none before starting
it); build the core and what it needs; and **Cloudflare first**, because that is where the owner can
test. The owner is away for a few days with little access, so this plan also says how work carries on
without him.

It narrows [09](09-implementation-plan.md) to the order of the next pieces and fills in the detail 09
leaves to the build. 09's rules (generic core, ports, efficiency, the conformance suite) and
[10](10-security-plan.md)'s checks still apply, and the build brief's rules still hold: no secrets, no
deploys from here, tests first, a progress log.

## 1. What is built now, and in what order

| Step | 09 phase | What | Ends when |
|---|---|---|---|
| 1 | 1 | **Skeleton**: npm workspaces, the eight ports, `core` with a router, a test host (in memory, Node), the Cloudflare host (Worker, two Durable Object classes, R2), `wrangler` config, CI, lint rules | `GET /.well-known/openote` and `/status` answer on both the test host and Cloudflare's local runtime, in CI |
| 2 | 2 | **Identity**: setup page and recovery code, device keys, challenge and session tokens, signed requests, codes, joining with approval, two devices, *Add a device* codes, sign-in codes, recovery | Every 04 §1 and §5 row is a passing test; the signature and token vectors pass; the 10 §3 checks pass |
| 3 | 3 | **Spaces and grants**: spaces, leads, members, roster, the notebook directory, grants, access copies sent to notebooks, the fixed rules for each kind | The 04 table generated into tests, one per row, passing |
| 4 | 4 | **Notebooks**: logs, `pos`, epoch, compare-and-append, resend, import, device documents, files and quotas, `refs`, sealing | 1,000 random interleavings never lose or reorder a batch; the frame and segment vectors pass; sealing survives a stop at every step |
| 5 | 5 | **Live**: WebSockets (hibernating on Cloudflare), catch-up with segments, `pace`, back-pressure, presence, the HTTP fallback | Fake-clock and simulated bad-network tests lose nothing |
| 6 | — | **Owner test kit**: one command to deploy to the owner's own Cloudflare account, a short guide, and `openote-try`, a small command-line client that joins, writes and reads, so the server can be tried before the app can use it | The owner can deploy and sync two terminals by following the guide alone |
| 7 | 8 | **App sync** (`app/lib/sync/server_*.dart`): plan first (below), then build | The existing sync harness passes with the server as transport |

After step 7 come the rest of 09 in its order: running it (updates, backups, moves; 05 is their plan),
hardening, the app's screens (style guide first), the class sidebar (needs a design round with the
owner), every core and load tests, then guides and a pilot.

**Docker comes along, smaller.** The test host is Node with `node:sqlite`, so the core is proven on
Node from step 1. The Docker packaging, `ws`, the launcher and one process per core wait until after
step 7. That keeps Cloudflare first without letting the core lean on it.

## 2. Pieces that need a plan before they are built

| Piece | Plan | Status |
|---|---|---|
| Steps 1 to 5 | This file §3 to §6, with 02, 03, 04 and spec 15 | Ready |
| Step 6 (owner test kit) | §7 | Ready |
| Step 7 (app sync) | 06, plus a short plan written at the start of step 7 against the app as it is then (it moves often), saved as `docs/server/13-app-sync-plan.md` before any app code | Written at step 7 |
| Updates, backups, moves | 05 §4, §5, §8; spec §16 | Ready |
| App screens | 07, mockups; style guide additions first (CLAUDE.md) | Style guide part to write first |
| Class sidebar | **Needs the owner**: a design round (owner, 4 Dec) | Waits for him |

## 3. Code and tools

```
server/
├── package.json             npm workspaces; exact versions; lockfile committed
├── tsconfig.base.json       strict
├── PROGRESS.md              one line per piece, questions for the owner
├── packages/
│   ├── protocol/            schemas (done), generated TypeScript types, compiled validators
│   ├── core/                every rule; web-standard APIs only
│   │   └── src/{ports, http, auth, org, notebook, live, files, util}/
│   ├── host-cloudflare/     Worker entry, OrgObject and NotebookObject, R2, wrangler.jsonc
│   └── testkit/             in-memory test host (Node, node:sqlite), fake clock, a test client, the conformance tests
└── tools/{vectors (done), try (step 6)}
```

**Dependencies** (exact versions, each at least two weeks old, each noted in PROGRESS.md):
`typescript`, `vitest` 4.1, `@cloudflare/vitest-pool-workers` (runs the Cloudflare host's tests
locally in Cloudflare's own runtime, no account), `wrangler`, `@cloudflare/workers-types`, and `ajv`
**at build time only** to compile the schemas into plain validator code. Workers do not allow code to
be made at run time, so a validator compiled at run time would fail there; compiling at build time
also makes them fast. Nothing else in `core`.

**Lint rules** (a small script, run in CI, no lint framework needed): no `node:` or `cloudflare:`
import in `core`; every route declares who may call it; no SQL built from strings (all queries are
constants in one file per actor).

**CI:** a new workflow, `server.yml`, runs on pushes that touch `server/` or `docs/specs/vectors/`.
It runs typecheck, lint, the vector checks, the core tests on the test host and the Cloudflare
host's tests. It needs no secrets.

## 4. How the core is shaped

- **Two actors in this release's core:** the **Org** actor (one per server: people, devices, codes,
  spaces, grants, settings, audit, 02 §2) and one **Notebook** actor per notebook (02 §3). The Space
  tables in 02 are for class features, which come later.
- **An actor is a class with an `Sql`, a `Clock` and a `Log`**, and a `handle(request)` method. The
  host gives each actor its own database and runs one request at a time per actor (Durable Objects
  do this; the test host uses a queue).
- **The Worker or Node front** does only what needs no state: TLS is the host's; it parses the URL,
  checks a token's MAC and expiry (no database), checks a request's size, then sends the request to the
  right actor. Signed requests are checked by the Org actor, which knows device keys.
- **Access is copied, not asked.** When a grant or membership changes, the Org actor sends each
  affected notebook its new `access` rows (02 §3). A notebook decides every request alone, with no
  call back to the Org on the hot path. A token carries the person and device; the notebook looks
  them up in its own copy.
- **Migrations:** numbered SQL files per actor, run in order when the actor wakes; a `meta` row holds
  the version. Additive only (05 §4).
- **Errors** are the spec §13 codes, one helper, never a stack trace to a client.
- **Times** are `Clock.now()` milliseconds in `INTEGER` columns (spec §2.5); a test stores and reads
  the 2100 vector through every table that has a time.

## 5. Cloudflare specifics

| Thing | How |
|---|---|
| Worker | One Worker, `openote-server`; routes `/.well-known/*`, `/api/v1/*`, `/setup`, `/recover`, `/status`, `/j/*` |
| Durable Objects | `OrgObject` (one, named `org`) and `NotebookObject` (one per notebook id), both SQLite-backed (`new_sqlite_classes`), so they run on the free plan too |
| Files | R2 bucket bound as `FILES`, keys as 02 §5. Uploads over 8 MB use R2 multipart |
| Secrets | `SESSION_KEY` and `SETUP_TOKEN`, made at setup. In tests they are fixed test values |
| Live | Hibernating WebSockets (`acceptWebSocket`), so an idle class costs nothing; each socket's session goes in its attachment |
| Timers | DO alarms for write grouping and sealing; a daily Cron Trigger for clean-up (expired codes, pending requests after 14 days) |
| Write grouping | At most one row per log every 5 seconds or 64 KB (09 §2.3), held in the actor's memory and flushed by an alarm, with an `ack` only once written |
| Limits | Request bodies, frame sizes and connections per person as spec §2.2; Cloudflare's own limits (128 MB per object, 1 MB per WebSocket message) are under them |

The Cloudflare host's tests run in `@cloudflare/vitest-pool-workers`, which uses Cloudflare's real
runtime (`workerd`) with local Durable Objects and R2, so they test the real thing without an account.

## 6. Testing

- **Core tests** (fast, many): each rule, on the test host, with a fake clock.
- **Conformance suite** (`testkit`): the same tests run against each host through HTTP and WebSockets
  only, as a client would. A host passes when all pass (09 §1.4).
- **The vectors** in `docs/specs/vectors/15/` are read by the tests: the server must accept the valid
  ones and refuse the rest with the error named.
- **Random interleavings** for notebooks (step 4): seeded, 1,000 seeds in CI.
- **Never** a real Cloudflare account, a real notebook, or a network call in tests (CLAUDE.md, brief).

## 7. Step 6: the owner test kit

So the owner can try it on Cloudflare before the app can join a server:

- `server/packages/host-cloudflare/README.md`: install Node, `npx wrangler login` (opens Cloudflare in
  a browser), `npm run deploy`. It makes the bucket and the secrets on first run and prints the
  server's address and its setup link. All on the owner's machine and account; nothing deploys from
  here.
- `server/tools/try`: `openote-try join <address> <code>`, `write <notebook> "text"`, `watch
  <notebook>`. It keeps its test key in a file in its own folder (it is a test tool, not the app, so
  the operating system's key store is not needed), and says so.
- Free plan: Workers and SQLite Durable Objects are free within limits; R2 has a free amount but
  Cloudflare asks for a payment card before turning R2 on. The owner has a card but asked (4 Dec) that
  testing must not risk a charge, and that setting up **without a card** be possible if it can be.
  So there are two ways to store files on Cloudflare, chosen at setup:
  - **R2** (recommended for a real school): needs a card on file; free up to its free amount.
  - **No card**: files are kept in Durable Objects' own storage, in 1 MB pieces, spread over 16 file
    objects by the first hex digit of the file id (each object stays well under the free plan's
    per-object cap). Cloudflare's free plan (checked 4 Dec, limits page updated 13 Nov 2026): 5 GB
    in total, about 1 GB per object, 100,000 rows written and 100,000 requests a day; going over makes
    those calls fail, it never bills. Fine for testing and a small team; the setup says so plainly.
  The test kit uses **No card** and the Workers Free plan by default, so a test cannot cost money.
  Writing grouping (§5) matters even more here: 100,000 rows a day is the free plan's tightest limit.

## 8. Working while the owner is away

- Keep going through the steps in order. Commit and push to `claude/project-thread-cthucd` after each
  piece (the brief's `server-core` branch name is replaced by this session's branch). No PR to main.
- A question that only the owner can answer and that blocks the work: ask with a decision card, push
  a phone notification, then **carry on with the safest choice that is easiest to change later**,
  and note it in PROGRESS.md under "Waiting for the owner".
- A small choice: make it, write it in PROGRESS.md, carry on.
- Nothing that cannot be undone: no deploys, no merges into `v1.0.4`, no changes to the app's release.
