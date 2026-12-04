# 09. Implementation plan

**Status:** plan, 4 December 2026. Nothing is built. It turns the design (01 to 08) into the order of
work, the code layout, and what "done" means for each piece. It replaces the order in
[server-build-brief.md](../planning/server-build-brief.md), whose rules still apply (branch, no
deploys, tests first, progress log). Security is planned in [10-security-plan.md](10-security-plan.md),
and every phase here has a security exit check from it.

The owner's three aims for the build (4 December):

1. **As generic as possible**, so it can be hosted on more platforms later.
2. **Efficient**, so a school with an underpowered server or a slow network is not hammered.
3. **As secure as we can make it.**

## 1. Generic: one core, thin hosts

### 1.1 The core uses only web-standard APIs

All rules (permissions, logs, positions, sealing, joining, sessions, updates) live in one package,
`core`, written in strict TypeScript that uses **only APIs every modern JavaScript host has**:
`Request`/`Response`, `URL`, Web Crypto (`crypto.subtle`, Ed25519, HMAC, SHA-256),
`CompressionStream`, `ReadableStream`, `TextEncoder`. No `node:` imports, no Cloudflare imports. A
lint rule fails the build if one appears. That alone makes the core run unchanged on Cloudflare
Workers, Node, Deno and Bun.

### 1.2 Everything host-specific is behind small ports

The plan's five interfaces (plan §3) become eight, so nothing else ever needs a host's own API:

| Port | Does | Cloudflare | Node (Docker) | Later hosts |
|---|---|---|---|---|
| `ActorHost` | Find an actor by id, run its work one at a time | Durable Objects | A map of actors with a queue each | Any single process; a router for several |
| `Sql` | A small SQL interface: `exec`, `query`, `transaction`, prepared statements | DO SQLite | `node:sqlite` (or `better-sqlite3`, chosen in phase 1) | Postgres, via the same queries kept to a common dialect (§1.3) |
| `Blobs` | `put`, `get` (with range), `head`, `delete`, `list`, multipart | R2 | A folder | S3-compatible (AWS, MinIO, Backblaze, Wasabi), Azure Blob, Google Cloud Storage |
| `Live` | Accept WebSockets, send, close, hibernate | Hibernatable WebSockets | `ws` | Any WebSocket server |
| `Scheduler` | Timers and a daily job | DO alarms, Cron Triggers | `setTimeout`, a clock | Any |
| `Secrets` | Read the session key, the host token | Worker secrets | `secrets.json` (0600) | A cloud secret store |
| `Clock` | Now, and monotonic time | `Date.now` | `Date.now` | Faked in tests |
| `Log` | One-line structured events | Workers logs | stdout | Any |

Each host is a few hundred lines that implement these and nothing else. **If an adapter starts
holding a rule, the rule moves into `core`** (build brief).

### 1.3 Keeping SQL portable

The tables in 02 use SQLite. To keep Postgres possible without a rewrite: plain types only (`TEXT`,
`INTEGER`, `BLOB`), no SQLite-only functions in queries, every query in one file per actor (not built
up from strings), and the schema migrations written once in that common dialect. A Postgres adapter is
not built now; a test runs the query files through a SQL parser for both dialects so drift is caught.

### 1.4 The conformance suite is the definition of a host

`testkit` holds the shared tests. **A host is supported when it passes all of them**, and a release
ships only if every supported host passes. A new host (AWS, Azure, a Windows Server build with no
Docker) is "write the eight ports, run the suite", with no change to `core`.

Planned hosts:

| When | Host |
|---|---|
| First release | Cloudflare (Workers, Durable Objects, R2); Docker (Node 22, SQLite, a folder) |
| Docker variant, first release if cheap | Files in S3-compatible storage instead of a folder (MinIO on the school's NAS, or any cloud) |
| Later | A single `.exe` for Windows Server without Docker (Node's single executable apps, same code); Postgres; several Node processes behind a router (plan §3, "Ready for several processes") |

## 2. Efficient: budgets, not hopes

### 2.1 Budgets every build is measured against

| | Budget | Why |
|---|---|---|
| Small Docker machine | **2 cores, 2 GB, a hard disk or NAS**: 300 students working, server delay under 100 ms for 99 messages in 100 | The underpowered case. The plan's 4 GB SSD figure is the comfortable one |
| Idle notebook | 0 CPU; closed after 10 minutes; nothing in memory but its entry in a map | Most notebooks are idle most of the time |
| Open notebook | Under 2 MB of memory | 1,000 open in 2 GB |
| One connection | Under 64 KB, its send buffer capped | Slow clients must not grow memory |
| A first sync on a slow line (1 Mbit/s, 300 ms) | A typical class notebook usable in under 30 seconds; pictures after | School Wi-Fi at the start of a lesson |
| Steady writing | About 1 to 2 KB a second per writer on the wire | 30 students on one access point |

The load tests (plan §3) gain two profiles for these: **"old NAS"** (2 cores, 2 GB, 5 ms disk
latency) and **"bad Wi-Fi"** (1 Mbit/s, 300 ms, 2% loss, drops every few minutes).

### 2.2 How the design meets them

- **The server never decompresses or parses a batch.** It copies bytes. That is most of the work it
  would otherwise do.
- **Batches are deflated by the app** (03 §5.2): logs are text and shrink 5 to 10 times.
- **Write grouping:** at most one row per log every 5 seconds or 64 KB on Cloudflare; on Docker SQLite
  in WAL mode with `synchronous=NORMAL`, one transaction per batch, prepared statements.
- **Catching up is bulk, cacheable files**, not thousands of messages: sealed segments are fetched over
  HTTPS with `ETag` and never change, so a proxy or the app's own cache keeps them (03 §5.3).
- **Pictures and videos only when shown**, a few at a time, with range requests; uploads resumable in
  8 MB parts so a drop on bad Wi-Fi loses at most one part (03 §7).
- **The server sets the pace** (`sendEvery`, `retryAfter`), and reconnects are spread (03 §10), so a
  whole class returning after a drop does not arrive in one instant.
- **Back-pressure:** a connection whose send buffer is full is told to catch up by position later
  instead of being queued without end.
- **Presence is coalesced:** at most 10 updates a second sent, only to those who may see it, and only
  the latest position kept per person.
- **Only open notebooks connect** (plan §3), and a teacher's 28 students' notebooks are opened one at
  a time.

### 2.3 Later, if measurements ask for it

Not built until the load tests show a need: a **current-state snapshot** for joining very old
notebooks (would need the server to hold app-made snapshots, which ADR-0009's corpus makes possible);
HTTP range reads on segments (plan §3); a second process.

## 3. Code layout

```
server/
├── packages/
│   ├── core/          every rule; web-standard APIs only
│   ├── protocol/      message types and JSON Schemas (one source for the spec and both sides)
│   ├── host-cloudflare/
│   ├── host-node/
│   ├── launcher/      Docker's self-updating launcher (05 §4)
│   └── testkit/       the conformance suite, fake clock, simulated network, fault injection
├── tools/
│   ├── loadgen/       the load tests
│   └── release/       building and signing server releases
├── PROGRESS.md
└── package.json       npm workspaces, exact versions, lockfile committed
docs/specs/15-server-protocol.md     from 03, with the schemas
app/lib/sync/server_*.dart           the app's side (06 §7)
app/test/server/                     app tests, including against a real local server
```

**One description of the protocol for both languages.** Every message is a JSON Schema in
`packages/protocol`; the TypeScript types are generated from it, and the Dart side has a test that
checks its own messages against the same files. A **test-vector folder** (message bytes, batch frames,
segment files, token and signature examples) is read by both test suites, like the sync conformance
corpus (ADR-0009 §9).

## 4. Phases

Each phase ends with its tests passing on both hosts, its security exit check (10 §10) done, a commit,
a push to `server-core`, and a line in `server/PROGRESS.md`. Sizes are rough, for one focused session
each unless said.

| # | Phase | Builds | Done when |
|---|---|---|---|
| 0 | **Spec** | `docs/specs/15-server-protocol.md` from 03, JSON Schemas, test vectors | Every message has a schema, a vector and a named test |
| 1 | **Skeleton** | Workspaces, the eight ports, both hosts, `testkit`, the lint rules (no host APIs in core; every route has a permission; no string-built SQL), CI | One request round-trips on both hosts in CI |
| 2 | **Identity** | Setup page, keys, challenge and session tokens, codes, joining, approval, 2 devices, Add a device, sign-in codes, recovery | The 04 §1 and §5 tests pass; the 10 §3 checks pass |
| 3 | **Spaces and grants** | Spaces, leads, members, notebook directory, grants, access copies pushed to notebooks, kinds' fixed rules, names and presence rules | The whole 04 table is generated into tests, one per row, and passes |
| 4 | **Notebooks** | Logs, positions, epoch, compare-and-append, resend, import, device documents, files with quotas, `refs`, sealing with its stop-at-every-step tests | Random interleavings (1,000 seeds) never lose or reorder a batch; restore and epoch tests pass |
| 5 | **Live** | WebSocket channel, catch-up with segments, pacing, back-pressure, presence, the HTTP fallback | Fake-clock and simulated-network tests; bad-Wi-Fi profile loses nothing |
| 6 | **Running it** | Signed updates with rollback, migrations, Docker backups, restore, status and health, Moved, move, remove | A bad signature is never installed; a failed start rolls back; a restored backup gets a new epoch |
| 7 | **Hardening** | The 10 §9 checks: fuzzing, the security review, the dependency and container scans | No open finding above low |
| 8 | **App: sync** | `server_client`, `server_account` (key store), `server_bridge`, `server_op_source`; read-only, names, sync dot | Two real `AppState`s and a real local server: the existing sync harness passes with the server as transport, 1,000 seeds |
| 9 | **App: screens** | Style guide first, then join, Add a device, Organisation window, Manage class, Set up a server (Cloudflare from the app); seven languages | Guard tests and goldens pass; screens match the board |
| 10 | **Sidebar for a class** | Its own design round first (owner, 4 Dec), then building it | Owner has agreed the design |
| 11 | **Load tests** | Both hosts, all profiles in §2.1 and plan §3 | Budgets met, or the design is changed before a school uses it |
| 12 | **Guides and a pilot** | The guides (05 §12), then one real school | A person who has never done it sets up both paths from the guides alone |

Phases 0 to 7 are the server alone and can run in a cloud session (the build brief's way of
working). Phases 8 to 10 touch the app and follow the app's rules: list the `app_state.dart` functions
first, never two sessions in one function, every string in seven languages. Classes, hand-in,
scaffolds and share links come after phase 12, each after its own design round.

## 5. Testing

| Kind | What it proves |
|---|---|
| Conformance suite (both hosts) | The host is correct |
| Permission matrix, generated from 04 | Nobody can do what they shouldn't, for every row, both ways |
| Property tests (random seeds) | Any interleaving of devices, drops, resends and restarts loses nothing |
| Stop-at-every-step tests | Sealing, erasure, migrations, updates and moves are safe to interrupt |
| Fuzzing (protocol frames, JSON, uploads) | Nothing a client sends crashes or confuses the server |
| App against a real server | The Dart side and the TypeScript side agree, on the real sync engine |
| Load tests | The budgets in §2.1 |

Tests run only on test data the test makes. Nothing touches a real notebook, a real Cloudflare
account or the real release channel (build brief, CLAUDE.md).

## 6. Choices left to the first phases

Made by the session that builds them, written in `PROGRESS.md`, safest and easiest to change chosen:
the SQLite package on Node; the WebSocket library; how JSON Schemas generate types; the container base
image (a minimal, non-root one, 10 §7); and whether files-in-S3 makes the first Docker release.
