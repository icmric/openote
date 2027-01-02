# 03. Protocol

> **The normative version is now [spec 15](../specs/15-server-protocol.md)** (draft, 4 Dec 2026). Where
> they differ, spec 15 wins; this page keeps the explanations.

Every message between the Openote app and an Openote Server. Once agreed, this becomes
`docs/specs/15-server-protocol.md` (plan §11 step 1), describing behaviour, not storage. Record names
refer to [02-data-model.md](02-data-model.md).

## 1. Basics

- **HTTPS only.** The server refuses plain HTTP except a redirect. WebSockets are `wss://`.
- **Everything is under `/api/v1/`.** The `v1` changes only if old apps could not be served at all;
  smaller changes use the protocol number (§11).
- **JSON**, UTF-8, `camelCase` keys. Binary only for batch bytes (§5.2) and file bytes (§7).
- **Every request** from the app carries:
  - `Openote-Protocol: 1`
  - `Openote-App: <app version> <platform>` (`1.1.0 windows`)
  - `Authorization: Bearer <session token>` except where marked *open* or *signed*.
- **Every response** carries `Openote-Server: <server version>; protocol=1-1; min-app=1.1.0`.
- **Errors** are always `{"error": "<code>", "message": "<English, for logs>", ...}` with the HTTP
  status in §9. The app shows its own translated words for each code and never shows `message`.

## 2. Finding a server

`GET /.well-known/openote` (*open*). What the app reads before anything else, and what a link
leads it to.

```json
{
  "name": "Riverside High School",
  "kind": "school",
  "server": "1.1.0",
  "protocol": {"min": 1, "max": 1},
  "minApp": "1.1.0",
  "state": "active",
  "movedTo": null,
  "features": ["spaces", "personal"]
}
```

`features` lists what this server offers beyond the core (`handin`, `links`, `follow` once built), so
an app newer than its server hides what the server cannot do (plan §2, "App and server versions").

## 3. Joining

### 3.0 Knowing which server

There is no central Openote server, so the app must be told the server's address once:

- **A link** carries it: `https://notes.riverside.example/j/<token>`. Opening it fills in
  both the address and the code.
- **Typing:** *Join with a code* asks for the **server address** and the **code** (07 A2). The
  address is needed only the first time: once a device knows a server, the field offers it, and a code
  is checked against each server the device already knows.
- **Show code** (07 C3) and **Add a device** (07 A8) always show the address with the code, so a class
  can copy both from the board.
- The address is what the school chose (`notes.riverside.example`), or the `workers.dev` one. The app
  adds `https://` and checks `/.well-known/openote` (§2) before anything else, so a mistyped address
  says *No Openote server at this address* rather than failing later.

A central directory that turned short codes into addresses was considered and rejected: it would be a
service the project must run for ever, and it would learn which schools use Openote.

### 3.1 Look up a code (*open*, rate-limited)

`POST /api/v1/join/lookup` `{"code": "KQ7M2XHP"}` or `{"token": "<link token>"}`

```json
{
  "scope": "space",
  "org": "Riverside High School",
  "space": {"name": "Year 10 Physics", "color": "teal", "leads": ["Ms Patel"]},
  "mode": "approve",
  "needs": {"memberId": {"pattern": "^[0-9]{7}$", "example": "1234567"}, "email": false},
  "open": true
}
```

`open: false` with `"reason": "paused" | "replaced" | "closed" | "full"` when the code cannot be used
now. A staff code returns `"scope": "staff"` and no space. A code from Add a device returns
`"scope": "device"` and `"as": "<the person's name>"`, because it joins as that person and the app
asks for no name. A recovery code also says `"device"`, with no `as`: it makes a new admin, who
gives a name (17 Dec 2026).

### 3.2 Ask to join (*signed*)

`POST /api/v1/join`

```json
{
  "code": "KQ7M2XHP",
  "deviceId": "0198f3c2-…",
  "publicKey": "<base64url, 32 bytes>",
  "name": "Sam Lee",
  "memberId": "1234567",
  "email": null,
  "platform": "windows",
  "appVersion": "1.1.0"
}
```

*Signed* means the request carries `Openote-Signature: <base64url Ed25519 signature>` over
`"openote-join-v1\n" + origin + "\n" + sha256(body)`, made with the private half of `publicKey`. It
proves the app holds the key it is registering, so nobody can register someone else's key.

**A device code** (`scope: 'device'`, from *Add a device* or an admin's *sign-in code*) joins the
person it was made for: no new person, no approval, and no class needed. The new device is
registered and signs in (§4). If the person is at `devices.max`, the reply says which device will be
signed out, and the app asks before going on.

Reply: `{"request": "<id>", "state": "pending"}`, or `"approved"` at once for an open code, or an error
(`member_id_invalid`, `member_id_taken`, `code_closed`, `already_member`).

**Joining again as the same person** (plan §4, "Join as Sam?"): a device that already has a session on
this server sends the same request with its `Authorization` header. No new person is made; the
membership is added (open code) or waits for approval (approve code), and the reply says
`"as": "<person name>"`.

### 3.3 Wait for approval (*signed*)

`GET /api/v1/join/<request id>?wait=25` holds up to 25 seconds and returns
`{"state": "pending" | "approved" | "declined" | "expired"}`. On `approved` the app goes straight on to
§4 to sign in. The app keeps asking, with the waits in §10, until it gets an answer or the person
withdraws (`DELETE /api/v1/join/<request id>`, *signed*).

## 4. Signing in: sessions

There are no passwords. A device signs in by proving it holds its key:

1. `POST /api/v1/session/challenge` (*open*) `{"deviceId": "…"}` → `{"nonce": "<32 bytes,
   base64url>", "expires": <ms>}` (valid 60 seconds, single use).
2. `POST /api/v1/session` (*open*) `{"deviceId": "…", "nonce": "…", "signature": "<Ed25519 over
   'openote-session-v1\n' + origin + '\n' + nonce>"}` →

```json
{
  "token": "v1.eyJkIjoi….Qm9s…",
  "expires": 1764810000000,
  "person": {"id": "…", "name": "Sam Lee", "role": "member"},
  "org": {"name": "Riverside High School", "kind": "school", "timeZone": "Australia/Sydney"},
  "spaces": [{"id": "…", "name": "Year 10 Physics", "color": "teal", "role": "member"}],
  "notebooks": [{"id": "…", "title": "Class material", "kind": "material", "space": "…", "level": "read"}]
}
```

**The token** is `v1.<payload>.<mac>`: payload is base64url JSON `{d: device, p: person, r: role, iat,
exp, g: generation}`, mac is HMAC-SHA-256 with the server's session key. Any actor checks it without
asking the Org actor. It lives **one hour**; the app gets a new one before it expires by repeating
1 and 2. Raising the organisation's `generation` (an admin's "Sign everyone out") ends every token at
once.

The session reply is also the app's **list of what it can open**: spaces and notebooks with their
level. The app refreshes it on each sign-in and when told `access` changed (§5.4).

Refused: `device_revoked`, `person_suspended`, `person_pending`, `unknown_device`, `org_moved`.

## 5. Syncing one notebook

### 5.1 The live connection

`GET /api/v1/n/<notebook id>/live` upgraded to a WebSocket, token in the `Sec-WebSocket-Protocol`
header as `openote.v1, bearer.<token>` (browsers cannot set `Authorization` on a WebSocket). One
connection per open server notebook (README, change 3). The server checks the token and that the
device is in the notebook's `access_device` copy, and closes with code 4403 if not.

Text frames are JSON messages; binary frames carry batch bytes (§5.2).

**App → server, first message:**

```json
{"t": "hello", "have": 1840, "live": true}
```

`have` is the highest position the app has applied (0 for a first download). `live` asks for
presence messages (§8) as well as changes.

**Server → app:**

```json
{"t": "welcome", "epoch": "0198…", "level": "write", "lastPos": 1912, "sendEvery": 500, "aclVersion": 14,
 "logs": [{"log": "0198…", "device": "0198…", "lastSeq": 412}],
 "people": [{"device": "0198…", "name": "Ms Patel", "role": "lead"}]}
```

- `epoch` changes only when the server was restored from a backup; an app that sees a new epoch
  below its own `have` fills the server back in from its own copy (05 §5).
- `logs` lets the app check, before anything arrives, that no device's seq has gone backwards.
- `people` names only the devices this person may see named (privacy, plan §5 and 04 §4). A device
  not listed is shown in the app as *Classmate*.
- Then everything after `have`, in position order (§5.3), then `{"t": "caughtUp", "pos": 1912}`.
- From then on, each new batch from another device as it is stored.

### 5.2 Batches on the wire

A batch frame is binary: a 4-byte big-endian length, that many bytes of JSON header, then the batch
bytes.

**App → server** (`push`):

```json
{"t": "push", "ref": 77, "log": "0198…", "firstSeq": 413, "lastSeq": 431, "size": 2087,
 "codec": "jsonl+deflate", "digest": "<sha256 of bytes, base64url>",
 "refs": ["sha256:9f2c…"], "keyId": null, "nonce": null}
```

- **Bytes** are the op lines of seqs 413 to 431 exactly as they are in the app's log, `\n` after each,
  compressed with raw deflate when `codec` says so. The server never decompresses them.
- `refs` lists the files these ops refer to for the first time from this log, which is all the server
  learns about content (it needs it for erasure, 02 §4.5).
- `keyId` and `nonce` stay `null` until end-to-end encryption (plan §3).

**Server → app:** `{"t": "ack", "ref": 77, "pos": 1913}` once stored, or
`{"t": "nack", "ref": 77, "error": "seq_conflict", "lastSeq": 431}`. The app keeps every op until it
is acknowledged, and sends unacknowledged batches again after reconnecting; a resend of a stored batch
is acknowledged with its first position (02 §4.3 rule 2).

**Server → other apps** (`batch`): the same header without `ref`, `refs` and `digest`, plus `pos` and
`device`, and the same bytes.

The app sends at most one batch per `sendEvery` milliseconds per notebook: 500 by default, so
words appear on other screens while they are typed (owner, 17 Dec 2026; servers before then said
2000). The app sends while someone types, never waiting for a pause, and never faster than 500.
The server holds each device to five pushes in any two seconds. While nobody else has the
notebook open the server asks for 5000 with `"alone": true`, which saves nine in ten writes while
typing. It asks for 500 again the moment someone opens it. An app that is closing or has a backlog
sends sooner. The server also raises
`sendEvery` (up to 5000) when a notebook is busy and lowers it again, with `{"t": "pace",
"sendEvery": 5000}` (plan §3, "Busy notebooks slow down gracefully").

### 5.3 Catching up, and sealed segments

For a large catch-up the server may send, in place of many batch frames for a sealed range,

```json
{"t": "segment", "firstPos": 1, "lastPos": 1210, "url": "/api/v1/n/<id>/seg/<segment id>", "size": 1048213}
```

The app fetches it over HTTPS (cacheable; on Cloudflare R2 reads cost nothing to send), splits it into
batches by their headers (02 §4.3), and applies them in order before the frames that follow. It still
checks every batch's `(device, seq)` run as `OpSource.opsAfter` does today.

### 5.4 Other messages on the connection

| Message | Direction | Meaning |
|---|---|---|
| `{"t":"device.put","doc":{…}}` | app → server | This device's `devices/<id>.json` changed (format gate, label). Acknowledged like a push |
| `{"t":"device","device":"…","doc":{…},"pos":1914}` | server → app | Another device's document, at a position |
| `{"t":"access","level":"read"}` | server → app | This person's level on this notebook changed. `none` is followed by closing |
| `{"t":"state","state":"paused"}` | server → app | Notebook paused (read for everyone but managers), resumed, archived or deleted |
| `{"t":"log.withdrawn","log":"…"}` | server → app | A log was erased; see 06 §4 for what the app does |
| `{"t":"pace","sendEvery":5000}` | server → app | Send less often |
| `{"t":"bye","reason":"update" \| "moved" \| "revoked" \| "idle"}` | server → app | Closing on purpose. `update`: come back after the wait it gives |
| `{"t":"ping"}` / `{"t":"pong"}` | both | Every 25 seconds of silence, so proxies keep the connection |

### 5.5 Without WebSockets

Some school networks block WebSockets. The same exchange works over plain HTTPS, more slowly:

| Request | Same as |
|---|---|
| `GET /api/v1/n/<id>/since?pos=1840&limit=500` → frames as `application/x-openote-frames` | `hello` and catch-up |
| `GET /api/v1/n/<id>/wait?pos=1912` (held up to 25 seconds) | being told of new batches |
| `POST /api/v1/n/<id>/push` (one batch frame) → `ack`/`nack` JSON | `push` |
| `PUT /api/v1/n/<id>/device` | `device.put` |

The app tries the WebSocket first, falls back after two failures, and tries the WebSocket again each
hour. Presence (§8) is not offered without WebSockets.

## 6. Making and bringing notebooks

`POST /api/v1/notebooks` `{"id": "<app notebook id>", "title": "…", "kind": "personal" | "material"
| "shared" | "group", "space": "<id>"}` → the notebook's record and the caller's level (`manage`).
`part` notebooks are made by the server when a member joins (01 §4).

**Bringing an existing notebook onto the server** has two forms:

- **Shared with others** (into a space, or a personal notebook shared later): **current pages only**,
  as plan §4 says, because history holds deleted drafts. The app makes a fresh notebook from the
  current pages (the Openote file export path), with a new notebook id, and pushes it like any new
  notebook. The original stays on the device, unchanged.
- **One person's own notebook, kept private** (question 2 in 08): **with its history**, because only
  its owner's drafts are in it and *Earlier versions* should keep working. Upload as an import:
  `POST /api/v1/n/<id>/import` opens it; each log goes up with `push` frames tagged
  `"import": true` (`origin = 'import'`; holes allowed), conflict copies as `import-copy` logs under
  their file names; `POST /api/v1/n/<id>/import/done` closes it. Until closed, nobody else can connect.
  Sharing it later then makes a fresh, history-free copy as above.

`PATCH /api/v1/notebooks/<id>` `{"title": "…"}` (manage). `DELETE` moves it to the bin (manage).

## 7. Files

| Request | Does |
|---|---|
| `POST /api/v1/n/<id>/files/missing` `{"ids": [...]}` → `{"missing": [...]}` | Which of these the server lacks, before uploading |
| `PUT /api/v1/n/<id>/files/<file id>` with `Content-Type`, `Content-Length`, `Openote-Sha256` | Upload one file up to 50 MB in one go |
| `POST /api/v1/n/<id>/files/<file id>/upload` `{"size": …, "mime": "…"}` → `{"upload": "…", "partSize": 8388608}` | Start a resumable upload for anything larger |
| `PUT …/upload/<upload>/<part number>` | One part |
| `GET …/upload/<upload>` → `{"parts": [1, 2, 4]}` | What has arrived, to resume after a drop |
| `POST …/upload/<upload>/done` | Finish; the server checks size (and hash, while files are not encrypted) |
| `GET /api/v1/n/<id>/files/<file id>` (with `Range` support) | Download, or stream a video |

**Order:** the app uploads a batch's files before pushing the batch, so another device never meets a
reference to a file that is not there yet. If it does anyway (an upload failed later), the page shows
its usual placeholder until the file arrives, as with folder sync today.

**Limits** are checked before the upload starts: `file_too_large` (over `storage.maxFile`) and
`over_limit` (the person's storage would pass their limit), each with `limit` and `used` so the app
can say exactly what is wrong before anyone waits.

## 8. Presence and following (live, never stored)

Sent only on WebSockets with `live: true`, and passed only to devices allowed to see that person's
presence (04 §4).

| Message | Direction | Meaning |
|---|---|---|
| `{"t":"here","page":"…","box":"…","x":0.42,"y":0.18,"sharing":true}` | app → server | Where this person is. At most 10 a second while moving, nothing while still, a repeat every 10 to 15 seconds |
| `{"t":"here","device":"…","page":"…","box":"…","x":…,"y":…}` | server → app | Someone else's, filtered |
| `{"t":"gone","device":"…"}` | server → app | Closed cleanly, or 30 seconds without a word |
| `{"t":"follow", …}` / `{"t":"bring", …}` | both | Reserved for Follow me and Bring everyone here (plan §6.6) |

Optional, in page units: `bx`, `by` and `h` place a caret inside `box`; `px` and `py` place a
pointer on the page when there is no box. The server passes them on with the person's `name`,
so a device that arrived after the welcome is named too (spec 15 §10, 17 Dec 2026).

`box` lets a device warn before deleting a box someone else is typing in (sync-core-progress, S4
follow-up). Presence never decides anything; the sync rules keep content safe without it.

## 9. Errors

| Code | HTTP | When | The app |
|---|---|---|---|
| `upgrade_required` | 426 | App older than `minApp` or protocol out of range | Says the app needs updating; notebooks stay usable offline |
| `server_behind` | — (from `features`) | App newer than the server | Hides what the server lacks; tells admins the server is behind |
| `unauthorised` | 401 | Token missing, expired or bad | Signs in again silently |
| `device_revoked` | 403 | Device revoked | Stops syncing; offers *Remove from this device* |
| `person_suspended` | 403 | Person suspended | Stops syncing; says so |
| `forbidden` | 403 | No right to this | Never retried |
| `not_found` | 404 | No such notebook, file, code | |
| `seq_conflict` | 409 | Append does not follow on | Forks to a new device id (`OpLogTakenOver`) |
| `code_closed`, `member_id_invalid`, `member_id_taken`, `already_member` | 409/422 | Joining | Explains, in its own words |
| `file_too_large`, `over_limit` | 413/507 | Files | Says the limit and the use |
| `rate_limited` | 429 | Too many requests; carries `retryAfter` seconds | Waits that long |
| `busy` | 503 | Shedding load; carries `retryAfter` | Waits, with spread (§10) |
| `moved` | 308 | Organisation moved; carries `to` | Updates `server.json` and every notebook, reconnects (§12) |
| `maintenance` | 503 | Updating; carries `retryAfter` | Waits |

**Rate limits** (per address unless said): code lookup 10 a minute and 100 an hour; join 5 a minute;
a sign-in challenge has none, as the server stores nothing when it gives one out, so nobody can use up
a school's or another device's tries; a session 30 an hour per device; pushes paced by `sendEvery`; file
uploads 4 at once per device.

## 10. Reconnecting

- The app says *not connected* only after 15 seconds without a connection (plan §3).
- Waits between tries: 1, 2, 4, 8, 16, 30, 60 seconds, then every 60, each with a random spread of
  ±50%, so a class (or a whole school after an update) does not return in one instant.
- `retryAfter` from the server always wins.
- After an update (`bye` with `update`), the server gives each connection its own wait over a
  60-second window.
- Reconnecting is `hello` with the app's `have`: only what was missed comes back.

## 11. Versions

- `protocol` is one integer. The server states the range it speaks; the app sends the one it speaks.
  A new message or field that old apps can ignore does not change it. A change old apps would get
  wrong raises `protocol.max`, and the server keeps speaking the old number until `protocol.min` is
  raised in a later release.
- `minApp` is raised only when a feature needs the app to enforce something (the hand-in lock, plan
  §6.3).
- Unknown JSON keys are ignored on both sides. Unknown message types `t` are ignored by the app and
  refused by the server with `unknown_message`.

## 12. Moving

When an organisation has moved (05 §8), the old server answers every request with `moved` and the
new address. The app checks `/.well-known/openote` at the new address, confirms the organisation id
matches the one it knows, signs in there with the same device key (the move carries public keys),
rewrites `server.json` for each notebook, and carries on from its `have` positions, which the move
keeps unchanged. A `moved` answer pointing at a server with a different organisation id is refused
and shown to the person: that is the one case where guessing could send notes to the wrong place.

## 13. Organisation management API

Used only by the Organisation window (07 §3) and the lead's space controls. All need a session; the
role each needs is in 04. **Every request here is also signed by the device key** over its method,
path, body and a timestamp, and the serious ones need an on-screen confirmation (10 §3.3). Lists are paged with `?after=<cursor>&limit=100`.

| Path | Methods | Does |
|---|---|---|
| `/api/v1/org` | GET, PATCH | Name, kind, time zone, state |
| `/api/v1/org/settings` | GET, PATCH | §2 settings, with defaults marked |
| `/api/v1/org/people` | GET (`?status=&role=&q=`) | People, with use and last seen |
| `/api/v1/org/people/<id>` | GET, PATCH (name, role, member ID, email, limit), POST `/suspend`, `/resume`, `/erase` | One person |
| `/api/v1/org/people/<id>/devices/<device>` | DELETE | Revoke a device |
| `/api/v1/org/people/<id>/sign-in-code` | POST | A one-time, 24-hour code for someone with no device to hand (05 §6) |
| `/api/v1/org/people/<id>/export` | POST → a file to download | A copy of their data (plan §7) |
| `/api/v1/org/requests` | GET; POST `/<id>/approve`, `/<id>/decline` | Staff and space join requests |
| `/api/v1/org/waiting` | GET (*session*, unsigned) → `{"mark": "…"}` | What an open app looks at every two minutes: empty when nobody waits for this person's answer, and changed when the requests or blocks they may see change. It writes nothing. The session's `person.answers` is false for someone who can never be asked, and their app does not look |
| `/api/v1/org/roster` | PUT (CSV), GET | Member ID list (school) |
| `/api/v1/org/codes` | GET, POST; POST `/<id>/pause`, `/resume`, `/replace` | The staff code; space codes |
| `/api/v1/spaces` | GET, POST | Spaces the caller can see; make one |
| `/api/v1/spaces/<id>` | GET, PATCH, DELETE; POST `/archive`, `/restore`, `/handover` | One space |
| `/api/v1/spaces/<id>/members` | GET, POST (add by person or member ID), PATCH, DELETE | Members, leads, nicknames |
| `/api/v1/notebooks/<id>/grants` | GET, PUT | Who may use a notebook (04 rules) |
| `/api/v1/org/usage` | GET | Storage by person, space and notebook |
| `/api/v1/org/audit` | GET | The audit list |
| `/api/v1/org/bin` | GET; POST `/<id>/restore`, `/empty` | Deleted spaces and notebooks |
| `/api/v1/org/updates` | GET; POST `/check`, `/install`; PATCH (auto, time) | Updates (05 §4) |
| `/api/v1/org/backups` | GET; POST `/run` | Docker backups (05 §5) |
| `/api/v1/org/sessions` | POST `/end-all` | Sign everyone out (raises `generation`) |
| `/api/v1/org/move` | POST `/export`, `/import`, `/finish` | Moving the organisation (05 §8) |
| `/api/v1/me/devices` | GET, POST (*Add a device* code), DELETE | A person's own devices |
| `/api/v1/me/pairings`, `/api/v1/pair` | POST, GET, DELETE | Putting a person's old and new device in touch ([28](28-your-devices.md)) |
| `/api/v1/me/grants` | POST | One key of the person's own device may join as them, once |
| `/api/v1/me/mail` | GET, POST, DELETE | Sealed messages between one person's devices |
| `/api/v1/me/export` | POST | A person's own copy of their data |

## 14. Security notes

- The only secret a device holds is its private key, in the OS key store; tokens last an hour.
- Server pages (setup, status, recovery) use a short-lived cookie only on those pages; the API never
  reads cookies, so it needs no CSRF protection.
- Signed requests include the server's origin, so a signature made for one server is useless at
  another.
- Codes, link tokens and recovery codes are stored only as hashes.
- Every permission check is on the server, on every request and on every relayed message (04).
