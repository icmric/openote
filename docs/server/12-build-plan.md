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
| Steps 1 to 5 | This file §3 to §6 and §9 to §13, with 02, 03, 04 and spec 15 | Ready |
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
| Limits | Request bodies, frame sizes and connections per person as spec §2.2; Cloudflare's own limits are above them (32 MiB per WebSocket message since October 2025, Cloudflare changelog 2025-10-31) |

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

## 9. Step 2 in detail: identity

Written before step 2's code, from spec 15 §3 to §5, 03 §13, 04 §1 and §5, 05 §3.1, §6, §7 and 10 §3.

**Pieces, in order (each with its tests first):**

1. `auth/bytes.ts`: base64url, hex, SHA-256, constant-time compare (Web Crypto only).
2. `auth/sign.ts`: the signed-request text of spec §3.2 and its check (60 seconds either way; a
   replayed `s` within 120 seconds refused, remembered in a small table); the session challenge text.
   Proven against `signatures.json`.
3. `auth/token.ts`: `v1.<payload>.<mac>`; `SESSION_KEY` holds one or more keys as
   `k1:<base64url 32 bytes>,k0:<…>` (the first signs, all verify, so a key can be rotated). Proven
   against `tokens.json`.
4. `auth/codes.ts`: making and normalising short codes (31-letter alphabet, rejection sampling so
   every letter is equally likely), link tokens, the 24-character recovery code. Proven against
   `codes.json`.
5. **Setup** (`/setup`, 05 §3.1): GET shows the one form, only in `setup` state and only with the
   setup token (`?code=`, compared in constant time; no token configured means setup is impossible).
   POST (form or JSON, same fields) makes the organisation, the first admin (active), stores the
   recovery code's hash, applies the update settings, and answers with a one-time admin **device
   code** (24 hours) and its link, which is how the admin's first device joins. Then `state = active`
   and `/setup` is gone for good.
6. **Sessions**: `POST /api/v1/session/challenge` (same answer for unknown devices) and
   `POST /api/v1/session` (the session answer of spec §4.3, validated against its schema).
7. **The auth gate** for `session` and `session+signed` routes: token MAC, expiry, key, `g` against
   the organisation's generation, device not revoked, person `active`; then the signature for
   `+signed`. One function; a route says its kind and gets a checked `who`.
8. **Joining**: lookup (rate-limited), join (staff, space and device codes; the 2-device limit with
   `replaces` and confirm), wait (long-poll up to 25 s, woken by the decision), withdraw, 14-day expiry
   (cleaned on the daily run and checked on read).
9. **Management for identity**: requests list, approve, decline; the staff code (make, pause, resume,
   replace); people list, one person, role change (not their own, never the last admin; to or from
   admin needs `confirm`), suspend, resume; revoke a device (own, or any for an admin; another
   admin's needs `confirm`); *Add a device* (`POST /api/v1/me/devices`, 15 minutes); **sign-in code**
   (`POST /api/v1/org/people/<id>/sign-in-code`, 24 hours; an admin for anyone, a lead for members
   of their spaces once step 3 has spaces; for an admin needs `confirm`); sign everyone out
   (`generation` + 1, needs `confirm`). Every one of these writes an audit row.
10. **Recovery** (`/recover`, 05 §7): the recovery code gives a one-time admin device code (1 hour)
    and a new recovery code, shown once; rate-limited like code lookups; audited.

**Rate limits** (10 §3.4): a `rate_limit` table in the Org actor keyed by purpose and client address:
code lookups and recovery tries, 10 wrong an hour per address, and 200 across the server, then refused for the hour. The host
gives the client address (Cloudflare: `CF-Connecting-IP`; Docker: the proxy header when
`OPENOTE_TRUST_PROXY`).

**Concurrency**: an actor runs one piece of synchronous work at a time, but a request that waits (the
25-second join wait) must not hold up the others, as on Durable Objects. So the test host does not
queue a whole request; it relies on the same rule as Cloudflare: no `await` inside a rule between
reading and writing.

**Done when**: every row of 04 §1 that step 2 covers and all of 04 §5 are tests; the signature, token
and code vectors pass; a whole join (setup → admin device → staff code → teacher asks → admin approves
→ teacher signs in) runs on the test host and on Cloudflare's runtime.

## 10. Step 3 in detail: spaces and who may use what

Written before step 3's code, from 01 §4, 02 §3.3, §3.6, §4.2, 03 §13, 04 §2 to §5 and spec 15 §11.

1. **The notebook directory and grants** (Org actor): `POST /api/v1/notebooks` (personal, or
   material/shared/group in a space by its leads); `PATCH` (title; pause, resume, archive) and
   `DELETE` (to the bin) for `manage`; `GET` and `PUT /api/v1/notebooks/<id>/grants` within the
   kind's fixed rules (04 §3), which the server enforces whatever is asked.
2. **Resolving access**: one function turns a notebook's grants into `{person: level}`: `person:`
   subjects directly; `space:<id>:lead|member` through current memberships; `group:` subjects give
   nothing yet (groups are a class feature, their own design round; failing closed is safe). Then
   the state: `paused` caps everyone but `manage` at `read`; `archived` (or an archived space) is
   `read` for all; `deleted` is nobody. Only `active` people, and only their unrevoked devices.
3. **The access copy** (02 §4.2): after any change that can alter a notebook's access (grants, a
   membership, a role, suspend or resume, a device added or revoked, a notebook's or space's state),
   the Org actor raises that notebook's `access_version` and sends the whole copy to the Notebook
   actor through an internal route, **before the request that changed it answers** (04 §5). A copy
   that could not be sent is retried by the Org actor's alarm (`access_pushed` lags
   `access_version`), and the notebook keeps its last copy meanwhile, never more open than the truth
   was. The notebook applies only a higher version.
4. **Spaces**: make (who may: `spaces.whoCreates`), list (admins all; others their own), one space,
   rename, colour, options, join mode, archive, restore, delete (to the bin), hand over. Making a
   space makes its lead membership, its `material` notebook and, for the `class` and `team` layouts,
   one `shared` notebook, with the default grants of 01 §4, and its join code.
5. **Members**: list (leads and admins; members only when `spaces.membersSeeEachOther`), add by
   person or member ID, change role (never removing the last lead), nickname, remove, leave. A
   member joining a `class` space gets their own `part` notebook at once (01 §4), its owner `write`
   and the space's leads `manage` (fixed by 04 §3).
6. **Session answer**: `spaces` and `notebooks` (each with the caller's level and state) from the
   same resolution, so the app's sidebar and the server agree.
7. **Notebook actor, first part**: its full schema (02 §4) and the internal access route; a notebook
   is made on the first access copy it receives. The rest of it is step 4.

**Done when**: 04 §2 and §3 are tests, row by row; a revoke, suspend or removal changes the
notebook's copy before the answer; a lost push is retried; the session answer lists exactly what the
copies allow.

## 11. Step 4 in detail: notebooks, and a change of order

Written before step 4's code, from 02 §4, spec 15 §6 to §9 and §11.

**Order changed (4 Dec), so the owner can try syncing sooner:** step 4 is split. **4a** (the core of
syncing over HTTP) comes first, then step 5 (live WebSockets) and step 6 (the test kit), and then
**4b to 4e**. Nothing in 4b to 4e changes what 4a, 5 and 6 build; they add to it.

| Part | Builds |
|---|---|
| **4a** | The notebook's session gate; push (compare-and-append, resends, levels and state); positions and epochs; `since` (welcome, frames, `caughtUp`) and `wait`; device documents |
| **4b** | Sealing into segment files, and segments in `since` |
| **4c** | Files: missing, single upload, resumable upload, download with ranges, the serving headers; the **No card** store on Cloudflare (12 §7) |
| **4d** | Storage limits: largest file, each person's limit, usage reported to the Org actor |
| **4e** | Import of an existing notebook (spec §11), with a new epoch when done |

**4a detail:**

- **Gate.** A notebook checks a token itself (the MAC and expiry, with `SESSION_KEY`), then the device
  in its access copy, then the level. The copy now also carries the organisation's `generation`, so
  "sign everyone out" reaches every notebook (it touches all of them).
- **Push** (`POST /api/v1/n/<id>/push`, one `push` frame): the frame and header checked against the
  spec (sizes, `size` matches, digest matches the body); `log` must be the device's own id; spec §7.2
  rules 1 to 4; stored with the next position in one transaction (batch row, log row, `last_pos`);
  `ack` only after. `refs` go to `file_ref`.
- **Since** (`GET …/since?have&epoch&limit`): `welcome` (logs, people this person may see, device
  document positions), then batches and device documents after `have` in position order, then
  `caughtUp` at the last position sent. At most `limit` (≤ 500) items and about 8 MB per answer; the
  client asks again from there. An `epoch` that differs from the notebook's is answered from 0, as
  spec §7.7 says.
- **Wait** (`GET …/wait?pos&wait`): held until the notebook has a position above `pos`, or 25 s.
- **Device documents** (`PUT …/device`): only the device's own, at most 64 KiB, each write the next
  position.
- **People in `welcome`** follow 04 §4: a lead sees everyone; a member sees the leads, and in a
  `shared` or `group` notebook those who wrote in it. Names come in the access copy.

**A correction found while planning:** 02 §4.3 put a `log_id` on each segment, but spec 15 §8 says a
segment covers a range of positions with no gaps, which means a segment holds every log's batches in
that range. The spec is right (one file per range is what makes catching up a single download); 02 is
corrected: a segment is notebook-wide, and positions taken by device documents are the other
allowed gap.

## 12. Step 5 in detail: live connections

Written before step 5's code, from spec 15 §6, §10 and §14, and 02 §4.

**The port.** `Live.accept(request, attachment)` upgrades and hands back a `LiveSocket`; the actor gets
three entry points the host calls: `liveMessage(socket, data)`, `liveClose(socket)` and the usual
`fetch` for the upgrade (`GET …/live`). Everything a socket needs to survive the actor sleeping
(device, person, level, the generation of its token, whether it has said `hello`, whether it asked for
presence) is in its **attachment**, never in actor memory. On Cloudflare this is `acceptWebSocket`
with `serializeAttachment`, so an idle class costs nothing; `ping` is answered by
`setWebSocketAutoResponse` without waking the object. The test host has an in-memory socket pair.

**Opening.** The token comes in `Sec-WebSocket-Protocol: openote.v1, bearer.<token>`, and `Origin`
must be absent or the server's own. The socket is accepted and then closed with `4401`, `4403` or
`4404` when the check fails, as the spec says (a refusal before the upgrade cannot carry a code).

**`hello`.** Answered in one synchronous turn, with no await, so nothing can be stored between the
catch-up and going live: `welcome`, then every item after `have` (batches as binary frames, device
documents as text), then `caughtUp`, and the socket is marked live. Large catch-ups move to segment
files in 4b; until then a catch-up over 32 MB closes with `bye busy` and the client uses `since`
(spec §6.5 allows closing; it never drops in the middle).

**`push` and `device.put`.** The same code as HTTP (4a). After an `ack` that stored something new, the
`batch` (or `device`) goes to every other live socket. A resend relays nothing.

**Pace.** `sendEvery` is 500, or 5,000 while nobody else has the notebook open (spec §6.4; 2,000 until 17 Dec 2026, when typing had to show while it happens). A client that sends more than 5 pushes in 2 seconds gets
`nack rate_limited` with `retryAfter`, without closing.

**Access.** When a new access copy arrives, every socket is checked against it: a device no longer
listed gets `access none` and is closed `4403`; a changed level gets `access`; a changed state gets
`state`; a token from before "sign everyone out" gets `bye revoked` and `4401`.

**Presence** (spec §10). Only on sockets that asked with `live: true`. A `here` goes to the sockets
whose person may see this person named (the same rule as `welcome.people`), at most 10 a second from
each device (extra ones are dropped, the latest wins on the next). `gone` on close, or after 30
seconds without anything, found by an alarm that runs only while someone is present.

**Write grouping is left out** (spec §7.4 makes it optional). Each push writes about four rows, and the
free plan allows 100,000 a day. The app saves every 5 seconds while nobody else has the notebook open
(Pace, above), which takes nine in ten of them away with nothing held back. Passing an edit on before it
is stored would save the rest, but a position is given out as an edit is stored, so a server that
stopped in between would leave others with an edit it never had.

**Telling other admins** (10 §3.3) needs a socket on the Org actor too. It is not in spec 15 yet and no
app screen uses it, so it waits for the app's admin screens; audit rows are already written.

**Tests:** hello and catch-up; two devices see each other's pushes live; resends relay nothing; a
revoked device is closed at once; sign everyone out closes sockets; level and state changes are told;
presence goes only to those allowed; pace; a socket survives the actor being rebuilt (the test host
can drop an actor's memory, like a Durable Object waking from hibernation); the same main case on
Cloudflare's runtime.

## 13. Steps 4b to 4e in detail

Written before their code, from 02 §3.7, §4.3, §4.5, §7, spec 15 §8, §9, §11 and the safe-move rules of
plan §3.

**4b Sealing.**

- *When.* Once in 64 pushes (sooner after big ones), if the notebook holds more than 1 MB of unsealed
  batch bytes, an alarm is set 30 seconds later (one alarm, shared with presence). The alarm seals until under the mark.
- *What.* From the oldest unsealed position upward, rows in order, stopping before a row that
  is within the newest 64 KiB of its own log (spec §8) and going on after it, with no file under 256 KB, and at 8 MB per segment so a segment is one
  quick download and fits in an actor's memory easily. Device documents are never in a segment.
- *How, safely* (each step can stop and the next run is still right): build the file (magic, then
  `batch` frames) and its SHA-256, which is its id; write it to `seg/<notebook>/<id>`; read back its
  size; then in one transaction add the `segment` row and set those rows' `segment_id` and `bytes` to
  null, only if every one of them is still unsealed. A run that stopped before the transaction is
  simply repeated: the same rows always make the same file, so it lands on the same key and nothing
  is left over. Rows are never emptied before their segment is known to be stored.
- *Reading.* `since` and `hello` send a `segment` message (`firstPos`, `lastPos`, `url`, `size`,
  `digest`) for a sealed range instead of its batches; a `have` inside a segment gets the whole
  segment (the client skips what it has). `GET …/seg/<id>` serves it with read access, an `ETag`
  and `Cache-Control: private, max-age=31536000, immutable`.

**4c Files, and the No card store.**

- *Endpoints* as spec §9.1, with keys `file/<notebook>/<file id>` and upload parts at
  `upload/<notebook>/<upload>/<n>`. A blob (sent with `Openote-Sha256`) must have that hash as its id
  and its bytes must match, or `digest_mismatch`. An existing id answers success and changes nothing.
  `done` checks every part arrived, joins them into the file, then deletes the parts.
- *Downloads* carry `Content-Disposition: attachment`, `nosniff` and `sandbox` (spec §9.2), and one
  `Range` (`206`, or `416` when outside the file).
- *The No card store* is a third Durable Object class, `FileObject`, 16 of them named `files-0` to
  `files-f` by the first hex digit of the key's SHA-256. Each keeps a file as 1 MB rows in its SQLite
  (the per-value limit is 2 MB), so a 50 MB file is 50 rows written. It speaks the Blobs port over
  its own `fetch`. It is the default; R2 stays the choice for a real school.

**4d Limits.**

- *Before an upload* (and for pushes), the notebook needs the person's limit and use. It asks the Org
  actor (internal `GET /api/v1/org/_quota?person=`) and keeps the answer for a minute. An upload is
  refused (`file_too_large`, `over_limit` with `limit` and `used`) when the answer says so, and also
  when the Org actor cannot be asked (`busy`), because nothing is lost: the app keeps the file and
  tries later. A push is refused only on a known answer, since pushes are small and refusing them on
  a passing failure would stop everyone writing.
- *Use* is reported by each notebook to the Org actor (internal `PUT /api/v1/org/_usage`) at most once
  a minute after a change, per person: log bytes and the bytes of files they uploaded first.

**4e Import** (spec §11).

- `POST …/import` and `…/import/done` are session + signed with `manage`, so the notebook needs the
  devices' public keys: the access copy now carries each device's key. The notebook keeps its own
  replay table.
- Only an empty `personal` notebook can be opened for import. While open, other devices get `busy`
  (HTTP) or are not let in (live, `bye busy`).
- An import push may name any log, may leave holes, and its `firstSeq` must be above the stored
  `lastSeq`. Its logs are `origin = 'import'`.
- `done` gives the notebook a new epoch, so every device starts again from 0.

**Tests:** sealing at every stopping point (before the file, after the file, after the transaction)
never loses or repeats a position; 1,000 random interleavings of pushes, resends and seals read back
exactly; files and ranges; the No card store on Cloudflare's runtime; limits; import with holes.
