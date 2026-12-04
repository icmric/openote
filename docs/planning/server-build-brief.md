# Openote Server: build brief for a cloud session

**Status:** superseded for the order of work by [docs/server/09-implementation-plan.md](../server/09-implementation-plan.md) (4 Dec 2026); its rules below still apply. **Not started**. The owner starts it once benschi11 has replied on the plan;
anything that changes because of that reply is changed here and in the plan first.

This is the brief for building the first parts of the Openote Server in a cloud session, working on
its own for hours at a time. It says what to build, in what order, how to know each piece is done,
and the rules. The design itself is [server-plan.md](server-plan.md); where this brief and the plan
disagree, the plan wins and the disagreement goes in the progress log as a question.

## Read first

1. [`CLAUDE.md`](../../CLAUDE.md) at the repository root. Its safety and process rules apply here
   too; its design rules are for the app and apply only to the server's setup and status pages.
2. [server-plan.md](server-plan.md), all of it. §3 (architecture), §4 (people and joining) and §11
   (build order) are the parts this brief builds.
3. [server-research.md](server-research.md), for background.
4. How the app's change logs are laid out, which the server must carry byte for byte without
   reading: [10-file-format-spec.md](../specs/10-file-format-spec.md) and
   [11-data-model-spec.md](../specs/11-data-model-spec.md). The app's existing sync transport,
   which the server becomes another kind of: `app/lib/sync/folder_bridge.dart`.
5. benschi11's protocol spec 15 and ADRs 0009 to 0011, on
   [their fork](https://github.com/benschi11/openote/blob/feature/server-docu/docs/planning/school-server.md).
   §12 of the plan says what is kept and what changes.

## Scope

Build steps 1 and 3 of the plan's §11, and nothing else:

- **Step 1: the spec and the shared test suite.** Rewrite protocol spec 15 as
  `docs/specs/15-server-protocol.md`, describing behaviour, not a folder layout. Add joining,
  devices, requests, hand-ins, updates and erasure as the plan describes them (requests and hand-ins
  are specified now and built later). Then the shared test suite that any server build must pass.
- **Step 3: the server core, both builds.** Setup, status and recovery pages; people and spaces with
  several leads; devices, codes and approval; notebooks with Read, Write and Manage; logs and files,
  with sealing on Cloudflare; the live channel; signed self-updates (the check and the install, tested
  against a local fake release, never the real GitHub releases); storage limits.

**Not in scope:** anything in `app/` (the Openote app's side is step 4, done on the owner's machines);
deploying to a real Cloudflare account; load tests at scale (step 5); classes, scaffolds, share links.
Setting up a Cloudflare server from the app is step 3 in the plan but needs the app, so it waits too.

## How it is built

- **Folder:** `server/` at the repository root. Nothing outside it changes except
  `docs/specs/15-server-protocol.md`, the progress log, and the plan when a question is settled.
- **Language and tools:** TypeScript, strict. Node 22 LTS. npm. Vitest for tests. Wrangler, with
  `@cloudflare/vitest-pool-workers` so the Cloudflare build's tests run locally on Miniflare with no
  Cloudflare account. `ws` for WebSockets on Node; `node:sqlite` or `better-sqlite3` on Node, chosen
  in the first piece and written down. Exact versions pinned, each at least two weeks old.
- **Shape:** the plan's §3 "Not tied to Durable Objects". One `core` package holds every rule and
  knows nothing of either host. It talks only to the five interfaces: actor and queue, database,
  files, live connections, timers. `cloudflare/` and `node/` each implement those five and nothing
  more. If an adapter starts holding a rule, move the rule into `core`.
- **Keep the later options open** (plan §3): notebooks share nothing in memory, the organisation's
  records live in their own actors, and sessions are signed tokens, so the Node build can grow to
  several processes; every batch sits in an envelope with an empty key id and nonce, and files are
  addressed by the id the app gives, so end-to-end encryption can come later without converting
  stored data. Neither is built now. A test pins each of these.
- **One test suite for both.** The shared suite runs against the Node build and against the
  Cloudflare build on Miniflare. A piece is not done until it passes on both.
- **Tests first** for every rule in the plan that can be tested: permissions, sealing's safe-move
  steps (stop the move at every step and check nothing is lost), resuming from offsets, write
  grouping, revocation, codes and their rate limits, erasure of whole logs, update signature checks
  and rollback.

## Order of work, and what "done" means

Each piece ends with its tests passing on both builds, a commit, a push, and a line in the progress
log.

1. **Skeleton.** `server/` with `core`, `node` and `cloudflare`, the five interfaces, a trivial
   request round-tripping through both builds, and the shared test runner. Done: one test passes on
   both.
2. **The protocol spec** (`docs/specs/15-server-protocol.md`): messages, the log offsets, resume,
   errors and "try again in N seconds", versions both ways (plan §2), sessions as signed tokens.
   Done: every message has a section and at least one test name it will be checked by.
3. **People:** organisation setup (name, School or Business, time zone, the first admin, the
   recovery code), devices with their own keys, the staff code and approval, roles. Done: the
   shared tests for setup, joining, approval, revocation and recovery pass.
4. **Spaces:** spaces with several leads, hand-over, member codes (8 characters, no lookalikes),
   Ask me to approve and Anyone with the code, adding by ID. The School and Business defaults from
   the plan's §1, all changeable by an admin. Done: tests for each default and each change.
5. **Notebooks and logs:** per-device logs as opaque bytes, Read, Write and Manage, write grouping,
   resume from offsets, the server never sending a notebook to someone who may not read it. Done:
   the permission tests, including a revoked device getting nothing new.
6. **Files and sealing:** files by the id the app gives, storage limits per person (admin-set), and on
   Cloudflare the sealing of old log bytes into R2 with the five safe-move rules. Done: the
   stop-at-every-step tests pass and no byte is ever missing to a reader.
7. **The live channel:** per-notebook messages passed on and never stored, pointer rules (who sees
   whom), the 30-second grace before someone counts as gone. Done: tests with fake clocks.
8. **Pages and updates:** the setup, status and recovery pages; the daily update check, signature
   check, install at the time chosen at setup, health check and rollback, against a local fake
   release signed with a test key made in the test. Done: a bad signature is never installed, a
   version that fails its health check is rolled back, an ordinary release waits for the chosen time
   and a release marked urgent does not.
9. **Moving the organisation:** export and import of everything, and the Moved state that tells apps
   the new address. Done: an organisation exported from one build imports into the other and every
   test still passes against it.

## Rules

- **Branch:** create `server-core` from `v1.0.4` and work only there. Push that branch after each
  piece. Never push to `master` or `v1.0.4`, and never open a pull request.
- **Nothing ever lost.** Every rule in the plan about not losing content is a test, not a comment.
  When something is unknown, the server refuses or waits; it never guesses.
- **No secrets and no deploys.** No Cloudflare token, no signing key, no real accounts. Signing in
  tests uses keys the test makes and throws away. Never fetch or run the real release.
- **Progress log:** `server/PROGRESS.md`. After each piece: what was built, what the tests cover,
  anything left rough. A new session reads it first and carries on from there.
- **Questions:** there is nobody to ask while this runs. Write the question under "Questions for the
  owner" in the progress log, take the choice that is safest and easiest to change later, say which,
  and carry on. Stop only if every way forward risks losing content or breaks a rule here.
- **Small, clear code.** One helper for each job; no second copy of a rule. Comments say why, not
  what. Australian English in documents.
- **Dependencies:** only well-known packages, pinned. Each one added is noted in the progress log
  with why.

## Starting it

The owner starts a cloud session on this repository at branch `v1.0.4` and gives it this prompt:

> Read `docs/planning/server-build-brief.md` and follow it. Start by reading everything it lists
> under "Read first", then create the branch it names and begin with piece 1. Keep going through the
> pieces in order, committing and pushing after each, and keep `server/PROGRESS.md` up to date so
> another session can carry on from it.

To carry on after a stop, the same prompt with "Read `server/PROGRESS.md` first" added.
