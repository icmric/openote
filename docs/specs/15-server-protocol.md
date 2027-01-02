# Openote Server Protocol Specification

> **Protocol version 1. Draft**, 4 December 2026. Nothing implements it yet. It becomes normative when
> the first server and app release that speak it ship; until then it may change, and each change is
> listed in the changelog at the end.
> **Licence: CC0-1.0** ([`LICENSE`](LICENSE)). Implement it freely.
> **Audience:** anyone writing an Openote Server, or a client of one. This document is the whole
> contract between the Openote app and a server. Neither side's code is the authority; this is.
> **Normativity:** MUST, SHOULD and MAY in the RFC 2119 sense. *(Informative)* marks guidance.
> **Related:** [File format](10-file-format-spec.md) (the op log a server carries) ·
> [Server design](../server/README.md) (why it is shaped like this: data model, permissions,
> operations, security) · [ADR-0009](../adr/ADR-0009-op-format-phase-2.md).

---

## 1. Model

An **Openote Server** serves exactly one **organisation**. Its **people** sign in through **devices**,
each holding an Ed25519 key pair. Notes live in **server notebooks**; each is an Openote notebook
(spec 10) whose per-device op logs the server stores and relays **without reading them**.

A server MUST NOT parse, decompress, decrypt or interpret the contents of a batch (§7) or a file (§9).
Everything it needs is in the clear fields this document defines.

**Positions.** Each server notebook numbers the batches it stores 1, 2, 3, ... (`pos`), in the order it
stores them, across all its logs. A position is never reused or changed. A client resumes by asking
for everything after the highest position it has applied.

**`(device, seq)` is still the client's contract** (spec 10 §3.2). Positions are how to ask; a client
MUST still check every received op's `(device, seq)` run as it would for a folder (§7.6).

## 2. Conventions

### 2.1 Encodings

| Item | Encoding |
|---|---|
| JSON | UTF-8, RFC 8259. Keys `camelCase`. A receiver MUST ignore keys it does not know |
| Bytes in JSON | base64url, no padding (RFC 4648 §5) |
| Times | integer milliseconds since the Unix epoch, UTC, as JSON numbers. See §2.5 |
| Ids: person, space, notebook, request, code, upload | UUID, lowercase hex with dashes, 36 characters |
| Device id | as the app makes it (spec 10 §3.2 `dev`), matching `^[0-9a-f-]{36}$` |
| File id, blob | 64 lowercase hex characters (SHA-256 of the plaintext bytes) |
| File id, media | `^[A-Za-z0-9._-]{1,128}$`, the `media/` file name (spec 10 §3.7) |
| Log id | a device id, or a device id followed by ` (n)` for an imported conflict copy, `n` 1 to 999 |
| Short code | 7 digits, shown `482 9167`: 6 random digits and a check digit (Damm's algorithm, vectors `codes.json`), so a mistyped code is caught without asking the server. A receiver MUST treat a wrong check digit as no code, and a server MUST NOT count it as a guess. Codes that sign a device or an administrator in, and codes made before 20 Dec 2026, are 8 characters from `ABCDEFGHJKMNPQRSTUVWXYZ23456789`, shown `XXXX-XXXX`; codes made from 20 to 24 Dec 2026 were 6 digits. A server still accepts them all; a receiver MUST accept any case and ignore one `-` or space |
| Origin | `https://` + host (lowercase) + `:port` only when not 443. No trailing slash |
| SHA-256 in a signed string | lowercase hex |

### 2.2 Limits

A server MUST refuse anything over these with `too_large` (§13), before doing work on it. A client
MUST NOT send more.

| Item | Limit |
|---|---|
| JSON request body | 256 KiB |
| Frame header (§6.1) | 16 KiB |
| Frame body (one batch) | 1 MiB |
| Live message (binary; one frame) / text | the frame limits above / 256 KiB; more closes with 1009 |
| Ops in one batch | 10,000 |
| A batch's bytes after decompression (checked by clients) | 64 MiB |
| Any string field not otherwise limited | 1,024 characters |
| Names (person, space, notebook title) | 1 to 120 characters, no control characters |
| `refs` in one batch | 1,000 |
| Ids in one `files/missing` | 1,000 |
| Single-request upload | 50 MiB |
| Upload part | 8 MiB (the last may be smaller) |
| Device document (§7.5) | 64 KiB |

### 2.3 HTTP

- Every endpoint is HTTPS. A server MUST answer plain HTTP only with a redirect to HTTPS, and MUST send
  `Strict-Transport-Security: max-age=31536000`.
- API paths start `/api/v1/`. The `v1` changes only if old clients could not be served at all.
- A client MUST send `Openote-Protocol: 1` and `Openote-App: <version> <platform>` on every request.
  `<platform>` is one of `windows macos linux android ios web`.
- A server MUST send `Openote-Server: <version>; protocol=<min>-<max>; min-app=<version>` on every
  response.
- The API MUST NOT read cookies and MUST NOT send CORS headers that allow other origins.

### 2.4 Authentication kinds

Each endpoint is one of:

| Kind | Needs |
|---|---|
| **open** | Nothing |
| **signed** | `Openote-Signature` made with the device key (§3.2) |
| **session** | `Authorization: Bearer <token>` (§4.3) |
| **session + signed** | Both. Every management endpoint (§12) is this kind |

### 2.5 Times, counters and the year 2038

Every time, position, seq, size and counter in this protocol, and in anything that stores it, MUST be
held as a **64-bit integer** (or a JSON number, which is exact to 2⁵³). Never as 32-bit, and never as
seconds in a 32-bit field. Millisecond times in 2⁵³ last until the year 287,396; 64-bit counters do not
run out. SQLite `INTEGER`, Dart `int` and JavaScript numbers are all this already. The test vectors
(§17) include times after 19 January 2038 and in the year 2100, and a conforming implementation MUST
handle them. The one 32-bit field, a frame's header length (§6.1), is a length, not a time.

## 3. Keys and signatures

### 3.1 Device keys

A device makes an Ed25519 key pair (RFC 8032) the first time it joins a server. The private key MUST
be kept in the operating system's credential store and MUST NOT be written to a notebook, a backup,
an export or a log. The public key (32 bytes) is the device's identity on that server.

*(Reserved for end-to-end encryption, [server design 11](../server/11-end-to-end-encryption.md).)* A
device MAY also send an X25519 public key, `boxKey`, when joining. Servers MUST store it if present and
return it where §12 says; it has no other meaning in protocol 1.

### 3.2 Signed requests

`Openote-Signature: t=<time>,d=<device id>,s=<signature>` where `<signature>` is the base64url Ed25519
signature over the UTF-8 bytes of:

```
openote-req-v1\n<origin>\n<METHOD>\n<path and query>\n<time>\n<hex sha256 of the body>
```

- `<origin>` is the server's origin as the client knows it (§2.1), so a signature made for one server
  is worthless at another.
- `<path and query>` exactly as sent, starting `/`.
- The body hash is of the exact bytes sent (the empty string's hash for no body).
- A server MUST refuse (`bad_signature`) a signature that does not verify, whose device is unknown or
  revoked, or whose `t` is more than 60 seconds from its own clock. It SHOULD refuse the same `s` seen
  twice within 120 seconds (`replayed`).
- For `POST /api/v1/join` (§5.2) the device is not yet known: the key to verify with is the
  `publicKey` in the body.

## 4. Discovery and sessions

### 4.1 `GET /.well-known/openote` (open)

```json
{
  "org": "0198f3c2-7b1e-7cc3-9f10-3d2a8c41e977",
  "name": "Riverside High School",
  "kind": "school",
  "server": "1.0.0",
  "protocol": {"min": 1, "max": 1},
  "minApp": "1.1.0",
  "state": "active",
  "movedTo": null,
  "features": ["spaces", "personal"]
}
```

| Field | Meaning |
|---|---|
| `org` | The organisation's id. A client MUST remember it at first join and MUST refuse a server (or a `moved` target) that later gives a different one |
| `kind` | `school` or `business`. Changes words only |
| `state` | `setup`, `active`, `moved` |
| `features` | What the server offers beyond the core. Defined now: `spaces`, `personal`, `deviceCodes`. Reserved: `handin`, `links`, `follow`, `e2e`. A client MUST hide what is not listed |

A server MUST also serve `/.well-known/security.txt` (RFC 9116).

### 4.2 Challenge

`POST /api/v1/session/challenge` (open) `{"device": "<device id>"}` →
`{"nonce": "<32 random bytes, base64url>", "expires": <time>}`. Valid 60 seconds, once. A server MUST
answer the same way for an unknown device (so it does not reveal which devices exist). A server SHOULD
keep nothing when it gives one out, and make the nonce prove itself (a time and a code over it and the
device), so that nobody can use up a device's or a network's tries by asking; it MUST still remember a
used one until it expires.

### 4.3 Session

`POST /api/v1/session` (open)

```json
{"device": "…", "nonce": "…", "signature": "<Ed25519 over 'openote-session-v1\n' + origin + '\n' + nonce>"}
```

Answer:

```json
{
  "token": "v1.eyJrIjoi….Qm9s…",
  "expires": 1764810000000,
  "person": {"id": "…", "name": "Sam Lee", "role": "member"},
  "org": {"id": "…", "name": "Riverside High School", "kind": "school", "timeZone": "Australia/Sydney"},
  "devices": {"max": 2, "mine": [{"id": "…", "label": "Windows device", "lastSeen": 1764800000000, "this": true}]},
  "spaces": [{"id": "…", "name": "Year 10 Physics", "color": "teal", "role": "member"}],
  "notebooks": [{"id": "…", "title": "Class material", "kind": "material", "space": "…", "level": "read", "state": "active"}]
}
```

**Token format.** `v1.<payload>.<mac>` where `<payload>` is base64url JSON
`{"k": key id, "d": device, "p": person, "r": role, "iat": time, "exp": time, "g": generation}` and
`<mac>` is base64url HMAC-SHA-256 under session key `k` over the ASCII bytes `v1.<payload>`.

- `exp` is at most one hour after `iat`. A client gets a new token before it expires.
- A server MUST refuse a token whose `g` is below the organisation's current generation, whose device
  is revoked, or whose person is not `active`.
- A server MAY hold several session keys at once so it can rotate them (`k` says which).

Errors: `bad_signature`, `unknown_device`, `device_revoked`, `person_pending`, `person_suspended`,
`org_moved`.

## 5. Joining

### 5.1 Look up a code

`POST /api/v1/join/lookup` (open, rate-limited) with `{"code": "KQ7M2XHP"}` or `{"token": "<link
token>"}`:

```json
{"scope": "space", "org": "Riverside High School", "space": {"name": "Year 10 Physics", "color": "teal", "leads": ["Ms Patel"]},
 "mode": "approve", "needs": {"memberId": {"pattern": "^[0-9]{7}$", "example": "1234567"}, "email": false},
 "open": true}
```

- `scope` is `staff`, `space` or `device`. `space` is omitted unless `scope` is `space`.
- `open: false` comes with `reason`: `paused`, `replaced`, `closed`, `full`, `expired`.
- A link is `https://<host>/j/<token>`, `<token>` 32 random bytes in base64url. Opening it in a browser
  shows a page offering to open the app; the app takes the host and token from it.
- A client SHOULD sign a look-up by code, with its `publicKey` and `platform` in the body unless it is a
  registered device. A signature that is given must be right (`bad_signature`). After 10 wrong codes in a
  day the server refuses that key's codes for a day: `rate_limited` with `reason: "device"`. Wrong
  codes from a device registered here count for that device and the whole server, not its network. A client
  MUST NOT try one code at several servers: it sends it only to the server the person says it is for.

### 5.2 Ask to join

`POST /api/v1/join` (signed with the `publicKey` in the body; also *session* when joining again as an
existing person):

```json
{"code": "KQ7M2XHP", "device": "…", "publicKey": "<32 bytes>", "boxKey": null,
 "name": "Sam Lee", "memberId": "1234567", "email": null, "platform": "windows", "appVersion": "1.1.0"}
```

`code` or `token`, not both. Answer: `{"request": "<id>", "state": "pending" | "approved", "as":
"<person name>"?, "replaces": {"device": "…", "label": "…"}?}`.

- **Staff code:** makes a `pending` person with role `lead`; an admin approves.
- **Space code:** a new person (or, with a session, the existing one) asks to join the space. `approve`
  mode → `pending`; `open` mode → `approved` at once, unless closed or full.
- **Device code:** joins the person the code was made for, `approved` at once, no space. If they are at
  their device limit, `replaces` names the device that will be signed out, and the request stays
  `pending` until the client confirms with `POST /api/v1/join/<id>/confirm` (signed).

Errors: `code_closed`, `member_id_invalid`, `member_id_taken`, `already_member`, `bad_signature`,
`rate_limited`.

### 5.3 Wait, withdraw

- `GET /api/v1/join/<id>?wait=<seconds ≤ 25>` (signed) holds until the state changes or the wait ends:
  `{"state": "pending" | "approved" | "declined" | "expired" | "withdrawn"}`.
- `DELETE /api/v1/join/<id>` (signed) withdraws.
- On `approved` the client signs in (§4.2, §4.3). Pending requests expire after 14 days.

### 5.4 Sign in with Google or Microsoft

An organisation may connect Google or Microsoft (OpenID Connect, authorisation code with PKCE and a
nonce, RS256 id_tokens). The server is the relying party; its redirect address is `/auth/callback`.
Details and what is stored: `docs/server/22-sign-in-with-google-and-microsoft.md`.

| Route | Auth | Answer |
|---|---|---|
| `GET /api/v1/signin/options` | open | `{provider: "google"\|"microsoft"\|null, required}` |
| `POST /api/v1/signin/start` | signed, by the new device's key (in the body, as for join, plus the app's loopback `port`) | `signinStart`: `{id, url, expires}`; open `url` in a browser |
| `GET /api/v1/signin/:id[?secret=]` | signed, by the same device; `done` is only answered when `secret` is the one the device's own browser was sent (loopback), else `waiting` | `signinPoll`: `waiting`, `done` (with a one-use device `code` once, and `as`), or `failed` with `reason` |
| `GET /auth/callback` | open | the browser's return from the provider; shows which device and account, with *Let it in* / *Cancel* |
| `POST /auth/confirm` | open (form) | the person's answer; only `allow` lets the device in, and the browser is sent to `http://127.0.0.1:<port>/signin?secret=…` |
| `GET /auth/done` | open | the "signed in" page the app passes the browser on to |

Management (session and signed): `GET/PUT/DELETE /api/v1/org/sign-in` (PUT and DELETE admin only; the
client secret is never returned), `POST /api/v1/me/sign-in/link` (starts linking the caller's own
account; asked about with `GET /api/v1/signin/:id`), `DELETE /api/v1/me/sign-in/:provider`.

`failed` reasons: `no_account`, `wrong_domain`, `not_verified`, `taken`, `expired`, `provider`,
`cancelled`. When sign-in is required, joining as a new person with a plain code answers `403
forbidden` with `reason: "sign_in_required"`.

## 6. The live connection

### 6.1 Frames

Over a WebSocket, a **text message** is one JSON message. A **binary message** is a **frame**:

```
uint32 big-endian H | H bytes: JSON header (UTF-8) | body bytes (header `size` of them)
```

The header's `t` says what it is. Only batch messages (`push`, `batch`) have a body, and their header
MUST give its length in bytes as `size`; any other frame has `size` 0 or no `size`, and no body. The
same frame encoding is used for HTTP fallback streams (§6.6) and sealed segments (§8), where frames
follow each other with nothing between, so `size` is what says where one ends. A receiver MUST
refuse a frame whose bytes do not match `H` and `size` (`bad_request`), and a header over 16 KiB
(`too_large`).

### 6.2 Opening

`GET /api/v1/n/<notebook>/live`, upgraded to a WebSocket with
`Sec-WebSocket-Protocol: openote.v1, bearer.<token>`. The server MUST select `openote.v1`, MUST check
the token and that the device may read the notebook, and MUST check `Origin` is absent or its own.
Refusal closes with code `4401` (token), `4403` (no access) or `4404` (no such notebook).

First message from the client:

```json
{"t": "hello", "have": 1840, "epoch": "…", "live": true}
```

`have` is the highest position applied (0 for none). `epoch` is the epoch the client last saw, or
`null`. `live` asks for presence (§10).

Server answer:

```json
{"t": "welcome", "epoch": "…", "level": "write", "state": "active", "lastPos": 1912, "sendEvery": 500,
 "logs": [{"log": "…", "device": "…", "lastSeq": 412, "retired": false}],
 "people": [{"device": "…", "name": "Ms Patel", "role": "lead"}],
 "devices": [{"device": "…", "pos": 1901}]}
```

| Field | Meaning |
|---|---|
| `epoch` | Changes only when the notebook's storage was restored or re-imported. See §7.7 |
| `level` | `read`, `write`, `manage` for this person |
| `state` | `active`, `paused`, `archived`, `deleted` |
| `logs` | Every log with its highest seq. `retired: true` for a revoked device: a client counts it as retired for the format gate (ADR-0009 §5). `imported: true` for a log made by an import (§11), whose holes are permanent (§7.6); absent means false |
| `people` | Only the devices this person may see named. A client MUST show any other device as an unnamed classmate |
| `devices` | Positions of the latest device documents (§7.5) |

Then the server sends everything after `have` in position order (batches, segments, device documents),
then `{"t": "caughtUp", "pos": 1912}`, then new items as they are stored.

### 6.3 Messages

| `t` | From | Fields | Meaning |
|---|---|---|---|
| `hello` | client | `have`, `epoch`, `live` | §6.2 |
| `welcome` | server | §6.2 | |
| `push` (frame) | client | §7.2 | A batch of this device's ops |
| `ack` | server | `ref`, `pos` | Stored at `pos` |
| `nack` | server | `ref`, `error`, `lastSeq`? | Refused (§13) |
| `batch` (frame) | server | §7.3 | Another device's batch |
| `segment` | server | `firstPos`, `lastPos`, `url`, `bytes`, `digest` | Fetch these positions as a file (§8) of `bytes` bytes |
| `caughtUp` | server | `pos` | Everything up to `pos` has been sent |
| `device.put` | client | `ref`, `doc` | This device's document changed (§7.5) |
| `device` | server | `device`, `doc`, `pos` | Another device's document |
| `access` | server | `level` | This person's level changed; `none` is followed by closing |
| `state` | server | `state` | The notebook was paused, resumed, archived or deleted |
| `log.withdrawn` | server | `log` | A log was erased (§7.8) |
| `pace` | server | `sendEvery`, `alone`? | Send at most one batch per this many ms (500 to 10,000) |
| `here` | both | §10 | Presence |
| `gone` | server | `device` | Presence ended |
| `ping` / `pong` | both | | After 25 s of silence; either side closes after 60 s without anything |
| `bye` | server | `reason`, `retryAfter`? | `update`, `moved`, `revoked`, `idle`, `busy` |
| `error` | server | `error`, `ref`? | A message was refused, connection kept |

A receiver MUST ignore message types it does not know, except that a server MAY close a client that
sends many (`4400`).

### 6.4 Pace and pressure

A client MUST NOT send more than one `push` per notebook per `sendEvery` ms. Except with
`alone`, a server MUST NOT raise `sendEvery` above 2,000 unless under measured pressure (event-loop
delay, queue length or memory over its high-water marks), and MUST lower it again when the pressure
ends. A server asks for 500 by
default while another device has the notebook open, so typing shows there while it happens, and for
5,000 with `alone: true` while none has: nobody is waiting to see it, and each save costs the server
about the same whatever its size. It sends a `pace` as soon as that changes. Told `alone`, a client
MAY send sooner, never faster than 500, when it is closing or has more than one batch waiting. An edit
is safe on the device that made it before any of this. A server still takes at most 5 pushes in any
2 seconds from one device. A client MUST NOT go faster than 500 whatever it is asked (17 Dec 2026;
the floor was 2,000 before).

### 6.5 Back-pressure

If a client is too slow to take what it is sent, a server MAY stop sending and close with `bye`
`reason: busy`; the client reconnects with its `have`. A server MUST NOT drop a message in the middle
of a stream without closing.

### 6.6 Without WebSockets

For networks that block WebSockets, the same exchange over plain HTTPS (session):

| Request | Answer | Same as |
|---|---|---|
| `GET /api/v1/n/<id>/since?have=<pos>&epoch=<epoch>&limit=<n ≤ 500>` | `application/x-openote-frames`: `welcome`, then frames, then `caughtUp`, each as a frame (JSON messages as frames with an empty body) | `hello` and catch-up |
| `GET /api/v1/n/<id>/wait?pos=<pos>&wait=<seconds ≤ 25>` | `{"pos": <lastPos>}` once there is more, or at the end of the wait | being told of new items |
| `POST /api/v1/n/<id>/push` (one `push` frame) | `ack` or `nack` JSON | `push` |
| `PUT /api/v1/n/<id>/device` `{"doc": {…}}` | `ack` JSON | `device.put` |

A client SHOULD try the WebSocket first, use this after two failures, and try the WebSocket again each
hour. Presence (§10) is not offered here.

## 7. Batches

### 7.1 What a batch is

A run of one log's op lines, exactly as the app writes them (spec 10 §3.2), each followed by `\n`,
optionally compressed:

| `codec` | Body |
|---|---|
| `jsonl` | The lines |
| `jsonl+deflate` | The lines, raw DEFLATE (RFC 1951) |
| *reserved* `jsonl+deflate+xchacha20poly1305` | Encrypted with the notebook key named by `keyId`, after compression ([server design 11](../server/11-end-to-end-encryption.md)) |

A client SHOULD use `jsonl+deflate`.

### 7.2 `push`

Header:

```json
{"t": "push", "ref": 77, "log": "…", "firstSeq": 413, "lastSeq": 431, "size": 2087, "codec": "jsonl+deflate",
 "digest": "<sha256 of the body, base64url>", "refs": ["9f2c…"], "keyId": null, "nonce": null, "import": false}
```

- `ref` is the client's own number for matching the answer, unique per connection.
- `log` MUST be the sending device's own id, except during an import (§11).
- `refs` lists the file ids the ops in this batch refer to. A file let go (§9.4) is taken back by a batch
  that lists it, so a client MUST list every one, also those its log referred to before.
- A server MUST store the batch and only then send `ack`. It MUST then relay it.

**Rules a server MUST apply to a non-import push:**

1. `lastSeq ≥ firstSeq`, and `firstSeq` = the log's stored `lastSeq` + 1. Otherwise `nack`
   `seq_conflict` with the stored `lastSeq`. *(Informative: the client then forks to a new device id,
   as for a log taken over, spec 10 and `OpLogTakenOver`.)*
2. **A resend is not a conflict.** If a batch with the same log, `firstSeq`, `lastSeq` and `digest`
   is stored, answer `ack` with its position and store nothing.
3. The person needs `write` (or `manage`), and the notebook must not be `paused` (unless `manage`),
   `archived` or `deleted`.
4. The body size, `refs` and the person's storage limit (§9.3) are checked.

### 7.3 `batch`

Header: `{"t": "batch", "pos": 1913, "log": "…", "device": "…", "firstSeq": 413, "lastSeq": 431, "size": 2087,
"codec": "jsonl+deflate", "keyId": null, "nonce": null}` and the same body as stored.

### 7.4 Grouping

A server MAY store consecutive pushes from one log as one stored batch (concatenating bodies of the
same codec, widening the seq range) if it has acknowledged none of them yet. It MUST NOT combine
batches of different logs or codecs, and positions MUST stay in storage order.

### 7.5 Device documents

The app's `devices/<id>.json` (spec 10; `format_gate.dart`). Only a device may write its own, with
`device.put` (`doc` at most 64 KiB of JSON). Each write takes the next position, so `have` catches up
on them. A server MUST NOT interpret them.

### 7.6 What a client checks

A client MUST, for every received batch: decompress within the 64 MiB limit; check every line's `dev`
matches `device`; and hold back, without applying, any op whose earlier seqs from that device are not
all present (except in logs `welcome` marks `imported`, whose holes are permanent). It MUST apply ops only through its
normal pull path (spec 10 ordering), never in arrival order.

### 7.7 Epochs

If `welcome.epoch` differs from the client's, or `lastPos < have`, the server's storage went back in
time. The client MUST then: send again every op of its own above the `lastSeq` the server lists for its
log; set `have` to 0; and read everything again, skipping ops it already holds by `(device, seq)`. A
server MUST give a notebook a new epoch whenever its storage is restored or re-imported.

### 7.8 Withdrawn logs

`log.withdrawn` means the log was erased. A client MUST delete its copy of that log and rebuild its
working file from the remaining logs before the notebook is next opened. *(Informative: boxes only that
person made disappear on every device alike, so devices still agree.)*

## 8. Segments

Older batches MAY be sealed into **segment files**. A segment is:

```
8 bytes: "OSEG" 0x00 0x00 0x00 0x01
then frames (§6.1), each a `batch` frame, in position order with no gaps in the range it covers
except positions of withdrawn logs and of device documents (which `since` sends on their own)
```

`GET /api/v1/n/<id>/seg/<segment id>` (session, read access) returns it with an `ETag` of its SHA-256
and `Cache-Control: private, max-age=31536000, immutable`; `<segment id>` is that SHA-256 in hex. A
client MUST check the digest from the `segment` message before using it, and MUST apply its batches
before any frame sent after the `segment` message. A server MUST NOT seal the newest 64 KiB of a log.

## 9. Files

### 9.1 Endpoints (session)

| Request | Needs | Does |
|---|---|---|
| `POST /api/v1/n/<id>/files/missing` `{"ids": [...]}` → `{"missing": [...]}` | write | Which ids the server lacks |
| `PUT /api/v1/n/<id>/files/<file id>` with `Content-Type`, `Content-Length` and (blobs) `Openote-Sha256: <hex>` | write | One upload up to 50 MiB |
| `POST …/files/<file id>/upload` `{"size": n, "mime": "…"}` → `{"upload": "<id>", "partSize": 8388608}` | write | Start a resumable upload |
| `PUT …/upload/<upload>/<part, from 1>` | write | One part |
| `GET …/upload/<upload>` → `{"parts": [1, 2, 4]}` | write | What has arrived |
| `POST …/upload/<upload>/done` | write | Finish |
| `GET /api/v1/n/<id>/files/<file id>` with optional `Range` | read | Download |
| `POST /api/v1/n/<id>/files/let-go` `{"ids": [...], "epoch": "…", "pos": n}` → `{"letGo": [...]}` | write | Replaced versions of a file, no longer needed (§9.4) |

A server MUST check a blob's SHA-256 against its id while blobs are not encrypted, and refuse a
mismatch (`digest_mismatch`). Uploading an id that exists is not an error and changes nothing.

### 9.2 Serving

Downloads MUST carry `Content-Disposition: attachment`, `X-Content-Type-Options: nosniff` and
`Content-Security-Policy: sandbox; default-src 'none'`, so nothing uploaded runs on the server's
origin.

### 9.3 Limits

Before an upload starts, a server MUST refuse `file_too_large` (over the organisation's largest file)
or `over_limit` (the person's storage would pass their limit), each with `limit` and `used` in bytes.

### 9.4 Letting go of replaced files

A file that is edited in place (a Word page) leaves its old version behind on every save. A client asks
the server to let go of versions replaced more than 30 days ago. It MUST first have applied everything up
to `pos` in history `epoch`, and MUST NOT name a file that anything in the notebook still uses: a page, the
recycle bin, or an edit it has not sent yet.

The server lets go of an id only if it was stored at least 30 days ago, the caller uploaded it or has
`manage`, `epoch` is the notebook's own, and no batch after `pos` lists it in `refs`. The rest are left
alone, without an error; `letGo` names those that were let go.

- It stops counting toward the person's limit at once.
- Its bytes stay for 30 days more, longer than a server can go back in time, and it can still be downloaded.
- A batch that lists it in `refs` in that time takes it back, whatever the limit is. `missing` does not name it,
  except on its last day, so that it is sent again before it could go.
- After that its bytes are removed for good and `missing` names it like any file the server never had.

An older server answers `not_found`, and the client carries on without it.

## 10. Presence

Only on WebSockets opened with `live: true`. Never stored.

- Client: `{"t": "here", "page": "<page id>", "box": "<block id>" | null, "x": 0.42, "y": 0.18,
  "sharing": true}`. `x` and `y` are 0 to 1 across the page. At most 10 a second while moving, none
  while still, a repeat every 10 to 15 seconds. Optional, in page units (17 Dec 2026): where the
  caret is in the box, `bx` and `by` from the box's top-left with the line's height `h`, or, with no
  box, where the pointer is on the page, `px` and `py`. A page's size differs a little between
  devices, so these place a caret or pointer exactly where `x` and `y` only come close.
- Server: the same with `device` added, and `name`, the person's name, when it knows it, sent only to devices whose person may see this person's
  presence ([server design 04 §4](../server/04-permissions.md)), coalesced to the latest per device.
- `gone` after a clean close, or 30 seconds without a `here` or a frame from that device.
- *Reserved:* `follow`, `bring` (Follow me, Bring everyone here).

## 11. Notebooks

| Request | Kind | Does |
|---|---|---|
| `POST /api/v1/notebooks` `{"id", "title", "kind", "space"?}` | session + signed | Make one. `kind`: `personal`, `material`, `shared`, `group`. The caller gets `manage` |
| `PATCH /api/v1/notebooks/<id>` `{"title"?, "state"?}` | session + signed, manage | Rename; pause, resume, archive |
| `DELETE /api/v1/notebooks/<id>` | session + signed, manage | To the bin |
| `POST /api/v1/n/<id>/import` | session + signed, manage | Open an import: only for an empty `personal` notebook. While open, nobody else may connect |
| `push` with `"import": true` | in an import | `log` may be any log id (§2.1); holes allowed; `firstSeq` must be above the stored `lastSeq`. The range may cover seqs the body does not have, to say they are missing for good: a client SHOULD make the ranges of a device's log meet, from 1, as only then may that device carry it on |
| `POST /api/v1/n/<id>/import/done` | session + signed, manage | Close the import; the notebook gets a new epoch |

## 12. Management API

All session + signed (§3.2). Lists are paged: `?after=<cursor>&limit=<1 to 100>`, answering
`{"items": [...], "next": "<cursor>" | null}`. The roles each needs are
[server design 04](../server/04-permissions.md). The endpoints are listed in
[server design 03 §13](../server/03-protocol.md); their request and answer bodies are the JSON Schemas
in [`server/packages/protocol/schemas/`](../../server/packages/protocol/schemas/) (`management.schema.json`), which
are normative for them. The schemas for every other message in this spec are beside it
(`common`, `http`, `live`, `archive`); where a schema and this text differ, this text wins and the
schema is fixed.

**Sharing a notebook** (docs/server/14 §3.2, §3.3), each needing `manage` of the notebook and
answering `not_found` to anyone else: `GET /api/v1/notebooks/<id>/sharing` (`sharing`: its codes,
people and waiting requests), `POST …/codes` (`shareCodeCreate`: a code for `read` or `write`,
`mode` `approve` by default; replaces that level's code), `PATCH …/people/<person>`
(`sharePersonPatch`), `DELETE …/people/<person>`, `POST …/stop-sharing`. Share codes exist only
for a `personal` notebook on a `personal` organisation; their lookup answers `scope: "notebook"`
with `notebook: {title, owner}` and `level`. Requests from a share code are listed and decided by
the notebook's managers through the usual request endpoints. The owner's own access cannot be
changed here.

**Confirmed actions.** These MUST carry `"confirm": "<the target's name as shown>"` in the body, or
are refused with `confirm_required`: role changes to or from admin, erasing a person, revoking another
admin's device, sign-in codes for an admin, emptying the bin, turning automatic updates off, moving or
removing the server, ending all sessions.

**Two admins.** Moving or removing the server, where the organisation has two or more admins, makes a
pending action another admin must approve (`POST /api/v1/org/pending/<id>/approve`) within 24 hours.

**New admins (docs/server/23).** An admin made within the last 7 days, and not trusted by an
established admin, is never blocked: a big action (`notebook.delete` of someone else's notebook,
`space.archive`, `backup.restore`, `backup.key`, `server.export`, `server.update`,
`server.updates-settings`, `signin.config`, `signin.off`, `mail.config`, `mail.off`, `limits`) answers `202 {"request": "<id>",
"state": "open"}` and waits for an established admin. `GET /api/v1/org/approvals` lists what waits
(`items[]`: `id`, `by`, `person`, `label` (the code above), `target`, `created`, `mine`, `state`;
`canApprove`), `POST /api/v1/org/approvals/<id>/approve` (`{"trust": true}` also ends the asking for
that person) and `…/decline` (the asker's own decline withdraws it) decide it, and `POST
/api/v1/org/people/<id>/trust` ends the asking early. A person row carries `askUntil` (a time, or
null). Requests expire after 3 days, and at most 20 are open. Removing or suspending a new admin
needs one established admin and no second agreement.

**The admin log.** `GET /api/v1/org/audit` lists entries newest first (id, at, actor, action,
target, detail). `GET /api/v1/org/audit/chain?after=<n>&limit=<k>` (admins) lists them oldest first
with `prev` and `hash`, and the head `{n, hash, at, key, signature}`. The hash of an entry is the
SHA-256 (hex) of `prev`, `id`, `at`, `actor` (empty if none), `device` (empty if none), `action`,
`target` and `detail` (the stored JSON text), one to a line; the first `prev` is 64 zeros. The head
signature is the organisation key's Ed25519 signature over `openote-audit-v1\n<n>\n<hash>\n<at>`.
Entries are never deleted or changed, a restore never rolls the log back (it is carried across it),
and backups hold it.

## 13. Errors

Every error answer is `{"error": "<code>", "message": "<English, for logs only>", ...}`. A client MUST
show its own words for each code and MUST NOT show `message`.

| Code | HTTP | Extra fields |
|---|---|---|
| `bad_request` | 400 | `field` |
| `too_large` | 413 | `limit` |
| `unauthorised` | 401 | |
| `bad_signature`, `replayed` | 401 | |
| `forbidden` | 403 | |
| `device_revoked`, `person_suspended`, `person_pending` | 403 | |
| `confirm_required` | 403 | |
| `not_found`, `unknown_device` | 404 | |
| `seq_conflict` | 409 | `lastSeq` |
| `code_closed` | 409 | `reason` |
| `already_member`, `member_id_taken` | 409 | |
| `member_id_invalid` | 422 | `pattern` |
| `digest_mismatch` | 422 | |
| `upgrade_required` | 426 | `minApp` |
| `rate_limited` | 429 | `retryAfter` (seconds) |
| `file_too_large`, `over_limit` | 413, 507 | `limit`, `used` |
| `busy`, `maintenance` | 503 | `retryAfter` |
| `moved`, `org_moved` | 308 | `to` |
| `unknown_message` | 400 | `t` |

## 14. Reconnecting

- A client MUST wait between attempts: 1, 2, 4, 8, 16, 30, 60 seconds, then every 60, each multiplied
  by a random factor from 0.5 to 1.5. `retryAfter` from the server overrides this.
- After `bye` with `update`, the server SHOULD give each connection a different `retryAfter` across 60
  seconds.
- A client SHOULD say it is not connected only after 15 seconds without a connection.

## 15. Versions

- The server states `protocol.min` and `protocol.max`; the client sends `Openote-Protocol`. A client
  outside the range gets `upgrade_required`.
- A change that old clients can safely ignore (a new key, a new message type, a new feature flag) does
  not change the protocol number. A change old clients would get wrong raises `max`; the old number is
  kept until a later release raises `min`.
- `minApp` is raised only when a feature needs clients to enforce something.

## 16. Moving

### 16.1 What a client does

A server whose organisation has moved answers every request except `/.well-known/openote` with
`moved` and `to` (an origin). A client MUST fetch `/.well-known/openote` at `to`, MUST continue only if
its `org` matches the remembered id, and then signs in there with the same key and keeps its positions
and epochs. A person MAY also give the client a new address by hand (the old server being gone); the
same organisation check applies.

### 16.2 Server to server

Moving copies everything from the old server to a new, empty one, while the old one keeps serving
(server design 05 §8). Both servers speak these endpoints, session-free, authorised by the one-time
move code the new server showed (`Openote-Move: <code>`, compared as a hash, valid 24 hours):

| Request (to the new server) | Does |
|---|---|
| `POST /api/v1/move/begin` `{"org": …, "fromServer": "<version>", "protocol": n}` | Checks it is empty and can accept that version. Refused otherwise |
| `PUT /api/v1/move/org` | The organisation records (people, devices, keys, spaces, grants, settings, audit), as an archive part |
| `PUT /api/v1/move/n/<id>?round=<n>` | One notebook's archive part for this round: its meta and epoch, its logs, and the frames from the position the last round reached |
| `PUT /api/v1/move/n/<id>/files/<file id>` | One file (resumable as in §9.1) |
| `POST /api/v1/move/check` `{"notebooks": {"<id>": {"lastPos": n, "digest": "…"}}}` | The new server confirms each notebook matches |
| `POST /api/v1/move/finish` | The new server becomes `active`; the old one becomes `moved` only after this succeeds |

### 16.3 The organisation archive

The same format is used for moving and for **Export everything** (server design 05 §9), so an export
can also be imported on a fresh server. It is host-neutral and versioned:

```
openote-org-archive/                (a folder, or a .tar of it)
├── archive.json                    {"format": 1, "org": "<id>", "server": "<version>", "createdAt": <time>}
├── org.json                        the organisation's records, as JSON Lines per table
├── notebooks/<id>/meta.json        kind, title, space, state, lastPos, epoch, logs
├── notebooks/<id>/batches.oseg     every batch, as a segment file (§8)
├── notebooks/<id>/devices.jsonl    device documents with their positions
├── files/<notebook>/<file id>
└── handins/…                       (reserved)
```

Positions, epochs, seqs and digests are kept exactly, so clients carry on without re-downloading. A
reader MUST refuse an archive with a higher `format` than it knows.

## 17. Conformance

A server conforms if it passes the shared conformance suite (`server/packages/testkit`) and the test
vectors in [`docs/specs/vectors/15/`](vectors/15/): signatures, tokens, batches, frames, segments, codes,
times past 2038 and in 2100, and example messages, each with its expected answer (accept, or the error
to refuse with). A client conforms if it produces and accepts the same vectors.

The vectors are made by `server/tools/vectors/generate.mjs` from fixed test keys (the Ed25519 key is
RFC 8032 test 1; nothing in them is secret) and checked by `check.mjs` (the rules, written separately
from the generator) and `check_schemas.py` (every example against its schema). Compressed bytes can
differ between DEFLATE libraries, so an implementation compares what a body inflates to, and the
digest of the bytes as given.

## Changelog

- **5 December 2026.** Share codes for a notebook and the sharing endpoints (§12); the lookup
  answer's `notebook` scope (§5.1).
- **5 December 2026.** Organisations may be `personal` ("Just me", docs/server/14 §3.1) wherever
  `kind` appears. Older clients that only know `school` and `business` should show it as `business`.
- **5 December 2026.** `welcome.logs` marks imported logs `imported: true` (§6.2), so a client knows
  whose holes are permanent (§7.6). Optional, so older clients are unaffected.
- **4 December 2026.** The `segment` message gives the file's length as `bytes`, not `size`: in a
  frame (§6.6), `size` is the length of the frame's own body.
- **4 December 2026.** Batch frame headers carry `size` (§6.1), so frames can follow each other in a
  stream or segment. JSON Schemas and test vectors written (§12, §17).
- **4 December 2026.** Times and counters are 64-bit (§2.5). Server-to-server moves and the organisation archive (§16).
- **4 December 2026.** First draft, from the server design (`docs/server/03-protocol.md`), with the
  owner's answers of 4 December: two devices per person, device codes, the server address in links.
