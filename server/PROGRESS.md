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
- **Approval makes the person.** A join request holds the name, ID and key until it is approved; only
  then are the person and device made (02 §3.5). Spec §5.2's "pending person" for staff is the request.
- **Recovery makes an `admin` code** (a fourth code scope): one time, one hour, joining makes a new
  admin with the name typed (05 §7). Lookups show it as `device`.
- **The short code is kept in the clear** (teachers are shown it again on Show code); the link token
  and the recovery code are kept only as hashes. 10 §3.4 said "all stored only as hashes"; the short
  code cannot be, since it is shown again.
- **Identical signed requests in the same millisecond are a replay** (the signature is the same).
  Real clients never do this; tests advance the clock.
- **Server pages are English only** for now; their words are in one table in `org/pages.ts` to be
  translated into the seven languages before release (CLAUDE.md).
- **Telling other admins** (10 §3.3) when an admin action happens needs the live channel; it comes
  with step 5. The audit rows are written now.
- **A student removed from a class keeps read of their own `part` notebook**, nothing more. Their
  work is never lost to them, and nobody else gains anything. Easy to change (one line in
  `org/access.ts`).
- **Groups give no access yet**: `group:` grants resolve to nobody until groups are designed with the
  class features (failing closed).
- **The session answer resolves every notebook a person can use** on each sign-in. Fine for a class
  or a school; for a university-sized teacher list this may need a cached index (load tests, phase 11).
- **Notebook routes take the session token only, not a signature** (spec §6.6 lists them under the
  token). A device missing from the notebook's copy is told `not_found`, so ids reveal nothing.
- **Any level may write its own device document**, readers too: the format gate must count every
  device that reads (ADR-0009 §5).
- **The HTTP `wait` keeps the Durable Object awake** while it waits (up to 25 s). On the free plan that
  counts toward the daily duration allowance, so the app should use it only as a fallback; the live
  WebSocket (step 5) hibernates and costs nothing while idle.
- **Who a notebook names** (welcome `people`): a lead sees everyone; anyone sees themselves and the
  leads; in Shared or a group notebook, also those who have written there; everyone if
  `spaces.membersSeeEachOther` is on, and in a personal notebook (04 §4).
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

### 4 Dec: step 2, identity

- `auth/`: base64url, SHA-256, constant-time compare; signed requests (spec §3.2) with the 60-second
  window and replay memory; tokens with key rotation (`SESSION_KEY` = `k1:…,k0:…`); codes (uniform
  over the 31-letter alphabet), link tokens, recovery codes.
- Org actor: one auth gate for `open`, `signed`, `session`, `session+signed`; setup page (HTML form
  and JSON), recovery page, join-link page, status; challenge and session; join lookup, join (staff,
  space, device and admin codes), long-poll wait, withdraw, confirm; the 2-device limit with
  `replaces`; requests, approve, decline; staff and space codes with pause, resume, replace; people,
  role changes (confirm for admin, never own, never the last admin), suspend, resume; revoke devices;
  Add a device (15 min) and sign-in codes (24 h); sign everyone out; audit list; rate limits (lookups
  20 an hour, recovery 10 an hour, per address); the daily clean-up alarm.
- Tests: 67 on the test host (vectors for signatures, tokens and codes; every step-2 row of 04 §1 and
  04 §5); the whole staff join on Cloudflare's runtime with a real long-poll across Durable Objects.

### 4 Dec: step 3, spaces and access

- Notebook directory: make (personal; material, shared, group in a space by its leads), rename, pause,
  resume, archive, to the bin; grants read and replaced within each kind's fixed rules (04 §3), which
  are also applied again when resolving, so a bad row can never open more.
- Resolution of grants into levels (people active only; paused, archived, deleted; members who left
  keep read of their own work), and the access copy sent to each Notebook actor **before the answer**
  of any change (grants, membership, role, suspend, resume, device added or revoked, space or notebook
  state); a copy that could not be sent is retried in 10 seconds by the alarm; a notebook applies only
  a newer version; the internal route cannot be reached by a client.
- Spaces: make (with lead, Class material, Shared, and a join code), list, get, update (join mode,
  limit, closing time), archive, restore, delete, hand over (confirm with the name); members: list
  (privacy between students, 04 §4), add by person or member ID, role, nickname, remove, leave (never
  the last lead). A student joining a class gets their own `part` notebook at once.
- The session answer now lists each notebook with the caller's level and state.
- Notebook actor: its whole schema (02 §4) and the access copy.
- Tests: 87 on the test host (20 new, row by row from 04 §2, §3, §5).

### 4 Dec: step 4a, notebooks store and send changes

- Notebook actor: session gate (token, sign-out generation, device in the copy, level), `push` over
  HTTP with the four rules of spec §7.2 (compare-and-append, resend is not a conflict, level and state,
  size), `since` (welcome, batches and device documents in position order, caughtUp; limit and an
  8 MB cap; another epoch starts at 0), `wait` (woken by a push), and device documents.
- The access copy now carries the sign-out generation, `membersSeeEachOther` and each person's name
  and role, so the notebook decides everything alone. Ending all sessions reaches every notebook.
- Frames (spec §6.1) encoded and decoded with the limits; checked against `frames.json`.
- Segments are notebook-wide (02 updated), so sealing (4b) needs no per-log files.
- Tests: 109 on the test host (22 new), 5 on Cloudflare (push, wait across Durable Objects, catch-up).

### 4 Dec: step 5, live connections

- Plan written first (12 §12). The Live port is used: the actor keeps nothing about a socket in
  memory that it cannot lose, so it can sleep with sockets open. On Cloudflare: hibernating
  WebSockets with attachments, and `ping` answered by Cloudflare without waking the object.
- `GET …/live`: token in the WebSocket protocol header, `Origin` checked, refusals as close codes
  4401, 4403, 4404. `hello` gives welcome, catch-up and caughtUp in one turn with no await, so nothing
  can slip between catching up and going live.
- Pushes and device documents (live or over HTTP) go to every other caught-up socket; resends relay
  nothing. Pace: more than 5 pushes in 2 seconds gets `nack rate_limited`, without closing.
- A new access copy tells every socket its new level or state, and closes revoked devices (`access
  none`, 4403) and tokens from before "sign everyone out" (`bye revoked`, 4401).
- Presence: only to those allowed to see the person named (04 §4), at most 10 a second, `gone` on
  close or after 30 seconds of silence (an alarm that runs only while someone is present); a newcomer
  is told who is already here.
- Left out on purpose (12 §12): write grouping (measure first with the test kit), a socket on the Org
  actor for telling other admins (waits for the app's admin screens), and catch-ups over 32 MB (they
  get `bye busy` until segments in 4b).
- Found: on Cloudflare a client socket gets binary messages as Blobs unless `binaryType` is set to
  `arraybuffer`; the app's client must set it (noted for step 7).
- Tests: 123 on the test host (14 new; the test host can now drop an actor's memory like a Durable
  Object waking), 6 on Cloudflare's runtime (a push relayed live between two devices, ping).

### 4 Dec: step 6, the owner test kit

- `npm run local`: the server on your own computer in Cloudflare's runtime, no account; makes its own
  keys in `.dev.vars` (ignored by git) and prints the setup link.
- `npm run deploy`: says what it uses and that the Free plan never bills, checks `wrangler login`,
  deploys, makes `SESSION_KEY` once (never again, which would sign everyone out) and `SETUP_TOKEN`,
  and prints the address and setup link. `--new-setup-code` replaces a lost link. No R2 binding is in
  `wrangler.jsonc`, so a deploy cannot turn on anything that needs a card. **Not run from here**: no
  account, and no deploys by Claude. Its first real run will be the owner's.
- `npm run try -- …` (`tools/try`): join (waits for approval), status, requests, approve, decline,
  code staff, space, write, read, watch (live, reconnects with back-off). Bundled with the esbuild that
  comes with wrangler. Keys in `tools/try/.state/` (ignored by git, mode 600).
- Tried end to end on the local runtime: setup, admin joins, a class made, a student joins and is
  approved, the student writes, the admin's `watch` shows it live, `read` shows both people's lines
  with names.
- Guide: `packages/host-cloudflare/README.md`.
- 4 Dec, owner asked: `npm run local -- --lan` lets other computers on the network join the local
  test server. Plain http is allowed only for private network addresses, only when the local script
  sets `LAN_TEST` (a deployed server never has it); tested with front tests and on the local runtime.

### 4 Dec: step 4b, sealing

- Plan in 12 §13. Sealing runs from the actor's alarm 30 seconds after a push takes a notebook over
  1 MB unsealed; oldest rows first, never the newest 64 KiB of a log, at most 8 MB a segment. The file
  is stored and read back before the rows are emptied in one checked transaction; a run that stops
  anywhere is repeated and makes the same file. A file store that cannot be reached is tried again in
  10 minutes; serving a segment then answers `busy`, never a gap.
- `since` and live catch-up send `segment` messages; `GET …/seg/<id>` serves them immutable. The
  test client's `readAll` (and `openote-try read`) fetches segments and checks their digest.
- **Spec fix:** the `segment` message's file length is now `bytes`, not `size`, because in a frame
  (the HTTP fallback) `size` is the frame's own body length. Schemas, vectors and changelog updated.
- Tests: 133 on the test host (8 new), including stopping before and after the file, an unreachable
  store, and **1,000 random interleavings** of pushes, resends and seals from three devices, read back
  exactly in order four times along the way (step 4's "ends when" test).

### 4 Dec: step 4c, files and the No card store

- File routes as spec §9.1: missing, single upload (50 MiB), resumable upload (8 MiB parts, any
  order, resumable, joined at `done`), download with one `Range` and the serving headers of §9.2.
  A blob's bytes must hash to its id or it is deleted again and refused (`digest_mismatch`).
- Uploads are hashed as they stream (a small SHA-256 in `util/sha256.ts`, checked against the
  standard), so a 200 MB file is never held in an actor's memory.
- **The No card store** (`host-cloudflare/src/objects.ts`): sixteen `FileObject` Durable Objects keep
  files as 1 MiB rows; a file is written under a new version and switched to only when complete;
  rows left by a write that stopped are removed an hour later. It is the default
  (`FILE_STORE = "objects"`); R2 is used only when set to `"r2"` and bound. Wrangler migration `v2`
  adds the class. R2 now wraps streams in `FixedLengthStream`, which it needs.
- Cloudflare tests now run on the No card store, as the kit does; R2 is tested through its binding.
- `checkUpload` is the hook 4d fills in.
- Tests: 143 on the test host (10 new), 10 on Cloudflare's runtime (files over several rows, ranges
  across rows, a resumable 8 MB+ upload, sealing into the No card store, R2 with a stream).

### 4 Dec: step 4d, limits and use

- Notebooks report use per person (log bytes, and files they uploaded first) to the Org actor within a
  minute of a change (internal `PUT /api/v1/org/_usage`), retried if it cannot be sent.
- Before an upload, the notebook asks the Org actor (internal `GET /api/v1/org/_quota`, kept a
  minute): `file_too_large` over `storage.maxFile`, `over_limit` over the person's limit (their own,
  or their role's) or, in a personal notebook, `storage.limit.personal`; `busy` when it cannot ask.
  Pushes are refused `over_limit` only on a known answer, and a resend is always acknowledged first.
- **Found while checking the Free plan (4 Dec):** Cloudflare's Workers Free plan allows about 10 ms
  of CPU per request, and its Durable Objects FAQ says they share the Workers per-request limits.
  A SHA-256 in JavaScript would use that up on a 1 MB upload, so on Cloudflare uploads are hashed by
  its native `crypto.DigestStream` (feature-tested; the JavaScript one stays for other hosts), and
  parts are only counted. Everything else a request does is small (a few SQLite queries, native
  Ed25519 and WebCrypto hashing), but the owner's first deploy is where this is really measured:
  watch for "Exceeded CPU" (error 1102) in the Cloudflare logs.
- Tests: 149 on the test host (6 new), 10 on Cloudflare's runtime.

### 4 Dec: step 4e, import

- `POST …/import` and `…/import/done` (session + signed, manage): only an empty personal notebook.
  The access copy now carries each device's public key, so a notebook checks signed requests itself,
  with its own replay table. While open, only the importing device may use the notebook (others get
  `busy`, live sockets `bye busy`). Import pushes may name any log (a device id, or one with " (n)"
  for a conflict copy), may leave holes and never go back; their logs are `origin = 'import'` and take
  no live pushes. Closing gives a new epoch and closes sockets, so every device starts from 0.
- Tests: 153 on the test host (4 new).
- **Step 4 is complete** (4a to 4e). Next is step 7, connecting the app, as the owner chose (files
  first, then the app).

### 5 Dec: step 7a to 7e, the app talks to the server

Plan first: `docs/server/13-app-sync-plan.md`. In the app (`app/lib/sync/`), no new packages:

- `server_wire.dart`: frames, batches (raw deflate, 64 MiB inflate cap), segments, keys and signed
  requests. Tested against the same spec 15 vectors the server passes.
- `server_client.dart` and `server_account.dart`: discovery, joining, waiting for approval, signing
  in, files, segments, the live socket. The device key lives only in the operating system's
  credential store; `account.json` holds no secrets. Plain http only for this device or a private
  network, the same rule as the server's LAN test.
- `server_inbox.dart`: other devices' batches go into the notebook's log folder byte for byte, never
  with a hole, never into this device's own log, every line checked, `have` only after the lines
  are on disk. Server change for it: `welcome.logs` marks `imported` logs (whose holes are
  permanent); spec changelog updated.
- `server_bridge.dart`: one live connection per open notebook, reconnect waits, pictures uploaded
  before the batch that goes with them, pictures fetched on demand and checked against their hash.
  Stops sending with a reason (another install under this id, over a limit, access gone) and
  never deletes anything. `FolderBridge` and `ServerBridge` now share one interface and one picture
  queue.
- `app_state.dart`: `_bridgeFor`, `scheduleFolderPush`, `notebookIsReadOnly`, `notebookIsShared`,
  `selectNotebook`, `dispose` gained a server branch; new `joinServer`, `addServerNotebooks`,
  `serverAccounts`, `serverLinkState`, `serverProblem`. Folder and git notebooks unchanged.
- Tests: wire 17, account 9, inbox 9, bridge 10; the sync harness runs 1,300 more seeds through the
  server path; `server_e2e_test.dart` runs two app devices against a real local server (Cloudflare's
  runtime): setup, join, approval, a page with words and a picture live from A to B, and an edit
  back. Found and fixed by it: server notebooks must count as shared (or pictures never reach
  `blobs/`), pictures are named by blocks and not always by a `blob.put`, and a fresh sign-in is
  how new notebooks are found.

### 5 Dec: step 7f, the screens

Style guide §7j first, then the app: **Add notebook ▸ Server ▸ Join with a code**, a three-step
dialog (`app/lib/ui/join_server_dialog.dart`). The code is looked up before anything that names the
device is sent, so the person sees the class's name, teacher and colour before giving theirs.
Closing while waiting keeps the request alive (`AppState.watchServerJoin`, resumed at start) and a
toast says joined, declined or ran out. The sync dot, the status bar chip and Notebook details know
server notebooks (connecting ring, warning with the reason; *On “Org”*, *Can view* or *Can edit*;
no folder move or git). 50 strings in seven languages. Tests: lookup 2, dialog words 2, screenshots
of the three steps checked by eye; guard tests and the 59 UI test files that build these screens
pass; the end-to-end test still passes.

Not yet: an *imported* log's withdrawal (`log.withdrawn` is only logged), video and audio files,
HTTP polling when the socket is blocked. Next: "Just me" and sharing (owner, 4 Dec), plan first.

### 5 Dec: steps 8a to 8c, "Just me" and moving a notebook (plan: docs/server/14)

- **8a** (fe006fb): a third organisation kind, `personal`, with its own settings column and a
  "Just me" choice on the setup page. Migration 4 rebuilds `org` and `code` for the new CHECKs and
  keeps join requests (set aside first: SQLite will not drop a parent table with children, even
  with deferred keys).
- **8b** (89f6de0): a notebook share code (Can view or Can edit; the owner approves each person
  unless the code lets people straight in), the notebook's people with their level, Remove, and
  Stop sharing. Only the notebook's manager sees any of it; to anyone else it does not exist.
- **8c**: **Move to my server** in the app (`AppState.moveNotebookToServer`,
  `app/lib/sync/server_import.dart`). A new server notebook, filled by an import: pictures first,
  this device's log live from seq 1, every other log imported, copies and second versions as
  `<device> (n)`. `server.json` goes into the notebook's own folder only after the import closed,
  so nothing is read again; on any failure nothing here changes and the half-made one is binned.
  Offered only for a notebook kept on this device (no folder, cloud folder or git). Picture
  sending and batch grouping are now shared with the bridge (`sendPictures`, `groupOps`).
  Tests: 4 on a fake server, and the end-to-end test moves a notebook, shares it with an open code
  and has the other person's change come back.
- **8d**: the **Share** dialog (`app/lib/ui/share_dialog.dart`, style guide §7k): the two codes
  with Copy, New code and Let people in without asking; who is waiting (Let in, Decline); the
  people with Can view or Can edit and Remove; Stop sharing behind a confirm. Only the owner on a
  "Just me" server sees Share (`AppState.sharingFor`). **Move to my server** is a button on the
  *Only on this device* card with its own confirm and progress bar. Join with a code now reads a
  notebook code (the notebook, its owner, Can view or Can edit). Someone already on the server who
  asks for one more notebook waits on that request alone (`ServerAccount.moreRequest`), and their
  membership stands whatever the answer. 32 strings in seven languages. Tests: dialog 3, the
  end-to-end test gains Lou, shared Can view through a code the owner answers, who cannot write
  and is removed; three new screenshots checked by eye.
- **8e**: **Set up a server** from the app (Add notebook ▸ Server; `app/lib/ui/setup_server_dialog.dart`,
  `app/lib/sync/server_setup.dart`, style guide §7j). The address and the setup code are checked
  first; then Just me, School or Business, the server's name and the person's; then the recovery
  code, made on the device and shown before anything is sent, with *I've saved it*. The device then
  joins as the first admin with the sign-in code the server answers with. 19 strings in seven
  languages. *Choice made without the owner:* the server's time zone is what the system says
  outright (`TZ`, or where `/etc/localtime` points), else the current whole-hour offset as
  `Etc/GMT±n`, else `UTC`; never a name guessed from an abbreviation (Windows gets the offset).
  Tests: recovery code and time zone (2); the end-to-end test now sets its server up the app's way,
  with no hand-made calls, including a wrong setup code and a second setup refused.

## Polish (docs/server/15-polish-plan.md), from Eric's first Cloudflare test, 4 Dec

- **List fix** (575fc33): a notebook moved to a server no longer says *This device only* in the
  notebook list; it names its server.
- **Part A, the server's own pages** (`core/src/org/pages.ts`, words in `page-words.ts`): one
  Openote frame (the mark, the server's name, paper and ink in light and dark, 8 px rounded
  rectangles, one filled button). Setup follows mockup S1 in numbered sections with choice cards,
  **Just me first and ticked** (Eric's first web setup made a School server by default), a line
  pointing to the easier route in the app, and the update time 03:00 like the app's. The time zone
  is filled in only from what the host knows (`request.cf.timezone` on Cloudflare, passed as the
  front fact `timeZone`); otherwise empty, never guessed. Done, status, recover and join-link pages
  follow S2 and S3. Every word in seven languages: the organisation's once set up, before that the
  browser's (Accept-Language), else English. The join link page names what the code joins and who
  asked. No "Open in Openote" button: the app has no link handler yet (noted for later).
- **Part B, the app**: **Servers** in Settings ▸ Connections (`app/lib/ui/servers_dialog.dart`):
  each joined server with **Add a device** (mockup A8; `ServerAccount.addDeviceCode`, the
  15-minute code from `POST /api/v1/me/devices`) and **Forget** (`AppState.forgetServer`: signs
  this device out when the server answers, turns its notebooks into ordinary notebooks in the
  folders they are in, moves `account.json` aside and drops the key; deletes nothing). The
  *another organisation* error in Join and Set up offers **Forget the old server**, and Set up
  checks it before the setup code is spent. The server card in Details says *Connected to
  “Org”* (or *Syncs with “Org” when open*, *Connecting*, *Not connected*) beside the sync dot.
  Set up a server ends on a **ready** step saying what to do next. 18 strings in seven
  languages. Tests: the end-to-end test gains Eric's second device by Add a device, and Lou
  forgetting the server with her notebook kept; screenshots servers, add-device,
  server-setup-ready.

## Set up on Cloudflare from the app (docs/server/16), 5 Dec

- **Step 1** (1db9e9d): `app/lib/sync/cloudflare_setup.dart`, the Cloudflare API calls and a
  resumable step runner; 7 tests against a fake Cloudflare on this machine (new account, wrong key,
  a name taken by something else, a failure half way carried on, a re-run keeping the session key,
  a server that never answers).
- **Step 2** (4bceba5): `npm run bundle` builds the Worker into `app/assets/server/` with its
  SHA-256; CI fails when the copy is stale; the app refuses a bundle whose hash is wrong.
- **Step 3**: Set up a server opens on **where** (Cloudflare or A server I already have), then
  **Connect your Cloudflare account** (Open Cloudflare with the permissions ticked; the key checked
  as it is pasted; *Works with the account "…"*), then **Setting up your server** (five steps with
  ticks, Try again from where it stopped), then the existing About, Recovery and Ready steps with
  the address and setup code filled in by the app. The key link uses Cloudflare's documented
  account-token template URL with `workers_scripts`/`edit` and `account_settings`/`read`; the
  dashboard names any key it does not know, so a wrong name shows there on Eric's first try.
  30 strings in seven languages; screenshots server-setup-where, -cf-key, -cf-working; style guide
  §7j and the word list (*Access key*).
- **Step 4**: the end-to-end test *the server built into the app* runs the bundle in
  `app/assets/server` itself (`wrangler dev` with that file as main and no bundling, a setup code
  made the app's way), runs the ready step against it for real, sets it up as Just me, joins, and
  moves a notebook to it; a second run finds it set up and makes no new code. Passed locally.
  `cloudflare_setup_test` now also checks that what the app uploads (compatibility date, Durable
  Objects, last migration) matches `wrangler.jsonc`, so the two cannot drift apart.

## Website guides (docs/server/17), 5 Dec

- Plan 17; nine short guides in `site/guides/` (index, Cloudflare, sync, add a device, share,
  join, recovery code, stop using a server, cost and privacy), one stylesheet, pictures cut from
  the app's own dialog screenshots. **Not live**: `site/.assetsignore` keeps `guides` out of any
  upload until the server release removes it. `app/test/site_guides_test.dart` checks each page
  (title, description, canonical, one h1, picture sizes and words, nothing from another site,
  links that resolve, every bold app word really in `app_en.arb`). Style guide §7l; board
  artboard WebsiteGuides.dc.html. Still to do: dark pictures and sharper (2x) pictures, the
  Share and Servers pictures (need a joined server in the screenshot test), the home page link
  and sitemap at release. English only for now (question to Eric).

## Docker host (docs/server/18), 5 Dec

- `packages/host-node`: the core on Node 22 (`node:http`, `ws`, `node:sqlite`) with a data folder:
  one SQLite file per actor, files written whole or not at all, alarms that survive a restart, idle
  notebooks closed. Several processes: the router owns the organisation, notebooks spread over the
  rest by a hash of their id, local sockets between them, a stopped process started again.
- The conformance scenarios moved to `testkit/src/conformance.ts` and run on Cloudflare (one file
  per scenario), on Node, and on Node with three processes. `notebookOf` is now exported by the
  core, so the router and the front share the one rule.
- `Dockerfile` (Node pinned by digest, one bundled file, user `node`, read-only) and `compose.yaml`
  (Caddy in front). New CI job `docker` in server.yml builds and checks it; nothing is published.
- The app's `server_e2e_test` (*set up, join*, *moves to*) passes against it. README, guide
  `site/guides/docker.html`, style guide §7l (command blocks).

