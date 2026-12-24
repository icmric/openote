# 10. Security plan

**Status:** plan, 4 December 2026. Nothing is built. The owner's aim: as secure as a small open-source
project can make it, knowing it will not match Microsoft's security team. This plan says what is
protected, from whom, how, how it is checked, and what is honestly left over. Every control here is
either in the design (01 to 07), a phase in [09-implementation-plan.md](09-implementation-plan.md), or
a test.

## 1. What is protected

| Asset | Why it matters |
|---|---|
| **Notes** (logs, files, hand-ins) | Students' and staff's work; may hold personal or sensitive writing |
| **Personal details** (names, student IDs, emails, which classes someone is in) | Mostly children's. Privacy law applies (plan §7) |
| **Admin power** | An attacker with it can read every class (by adding themselves), erase people, or remove the server |
| **The server itself** | Its compute and storage, and its ability to update itself |
| **The update channel** | A forged update would run on every school's server at once. **The highest-value target in the whole project** |
| **Devices' keys** | A stolen key is that person, until revoked |

## 2. Who might attack, and what they can do

| Attacker | Starting point | The main defences |
|---|---|---|
| **A curious student** | Knows the server address, has a member device | Everything is checked on the server per person (04); the server never sends what they may not see (04 §4); management needs an admin's device |
| **A determined student** | Also a tampered app, a network proxy, time | The same: the app is not trusted. Rate limits on codes; staff codes need approval; fuzzed inputs |
| **A stolen or unlocked device** | A real device key | 2 devices max, new-device notices, revoke cuts it off at once (04 §5); admin actions need a fresh signature (§3.3) |
| **A compromised staff device** (malware) | A teacher's or admin's key | Admin step-up signatures and alerts to other admins (§3.3); audit; sign everyone out; recovery |
| **An internet attacker** | The address only | Nothing is open but four small pages (04 §6); rate limits; Cloudflare's or Caddy's TLS and DoS protection; minimal attack surface |
| **A malicious or broken server** (for the app) | Talks to the app | The app treats everything from the server as untrusted (§8): it checks `(device, seq)`, bounds sizes, never runs anything it receives |
| **The hosting provider or a school IT insider** | Reads storage | Not defended today, and the guides say so (plan §1). End-to-end encryption is kept possible (plan §3) |
| **A supply-chain attacker** | A poisoned dependency or build | Few pinned dependencies, no install scripts, signed releases from a protected environment (§7) |
| **Someone with the signing key** | Can sign an update | Key held only in a GitHub environment needing the maintainer's approval; a spare key built in to replace it; downgrade protection (§6) |

## 3. Identity and sign-in

### 3.1 No passwords

There is nothing to phish, reuse or guess. A device proves who it is with an **Ed25519 key** made on
the device and kept in the OS credential store (06 §5). Joining needs a code and (for staff, and most
classes) a person's approval.

### 3.2 Sessions

- A session comes only from signing a fresh, single-use, 60-second challenge bound to the server's
  address (03 §4), so a signature cannot be replayed or used at another server.
- Tokens last one hour, are signed with the server's session key (HMAC-SHA-256), and carry a key id so
  the key can be **rotated** without signing everyone out. A rotation is one admin action and happens
  by itself once a year.
- **Sign everyone out** (03 §13) ends every token at once.
- Each notebook also checks the device against its own access copy on every connection, so a revoked
  device is refused even while its token has minutes left.

### 3.3 Admin actions need more than a token

A stolen token (from memory, a log, a proxy) must not be enough to run the school. So:

- **Every management request is signed** by the device key over its method, path, body and a
  timestamp (the same signing as joining, 03 §3.2), and refused if the signature is missing, from
  another device, or more than 60 seconds old.
- **The serious ones also ask the person to confirm on screen**: making an admin, erasing a person,
  revoking another admin's device, sign-in codes for admins, moving or removing the server, emptying
  the bin, turning off automatic updates.
- **Every admin is told** when another admin does any of those, and when recovery is used or a new
  device signs in as an admin (07 B7).
- **Removing or moving the server needs a second admin to agree** when the school has two or more.
  It cannot be undone, and one stolen device should not be able to do it.
- The Overview warns while a school has only one admin.

### 3.4 Codes

Codes that sign a device or an administrator in are 8 characters from 31 (about 8.5 × 10¹¹). Codes for
joining a class or notebook are 6 random digits and a check digit, kept safe by the limits below rather
than by length. Link tokens are 32 random bytes and recovery codes 24 characters; both are stored only as
hashes.

**Guess limits.** The whole server takes 200 wrong codes an hour, and one network (an IPv6 /64 counts as
one) 40, because a whole school is often one network. The check digit is public and gives a guesser
nothing: a million codes are still possible. It means one wrong digit or two swapped ones, and nine in ten
of any other mistake, are caught in the app and never counted, so honest typing does not reach the limit.
Links carry a token nobody can guess, so they are not limited and still work while typed codes are blocked.

**A device that keeps guessing.** The app signs its look-ups, so the server stops that device alone after 10
wrong codes in a day, for a day from the last one, and tells the admins which device and, when it is signed in,
whose. It is known by its key and not its id, so nobody can get another device blocked. Its later tries count
for nothing, so its network is not used up. The rest of its syncing goes on. A guesser who does not use the app
signs nothing and meets the network limit instead. A device already signed in here is counted by itself
and towards the whole server's 200, never against its network, and its network's block does not stop it.

**A code goes only to the server it is for.** The app asks which server when it knows some, and never tries
a code at each. Elsewhere it would count as a wrong guess (a class of students who also have a server at
home would use up their school's limit with correct codes) and show that server's owner a working code.

**When a limit is reached**, it is written once to the log (`join.blocked`: what was tried, from which
network, until when), and every admin's app shows it (`GET /api/v1/org/limits`), for a week. A wrong code
matches nothing, so nobody can say which class it was meant for; admins are told instead which codes let
people straight in without approval, since only those are at risk. The server can also email them (25). An admin can lift the per-network blocks
(`POST /api/v1/org/limits/clear`, logged as `server.limits-cleared`), or one device's (`{"device": "<key>"}`); the server-wide count stays, so
guessing is no easier.

A guessed class code still only asks to join a class that, by default, needs a teacher's approval. Where
the approval is turned off, a guessed code gets in. Device and sign-in codes expire (15 minutes, 24
hours) and work once.

## 4. Authorisation

- **Deny unless allowed.** One policy module in `core` holds 04's tables. Every route and every
  message type declares the permission it needs; **a lint test fails the build for a route without
  one** (09 phase 1).
- **The permission tests are generated from 04**, one per row, checking both the allowed and the
  refused case (09 phase 3).
- **Object checks, not just role checks:** every request that names a notebook, space, person or file
  checks that this person may touch *that one*, so changing an id in a request gets `forbidden` or
  `not_found`, never someone else's data.
- **Privacy between students is enforced by not sending** (04 §4): names, member lists and presence
  are filtered on the server, tested from a student's device.

## 5. Input, storage and the web

- **Every message is checked against its JSON Schema** (09 §3) with limits on every string, array and
  body: a frame over 1 MB, a header over 16 KB, or an unknown field type is refused before any work.
- **The server never parses content.** Batches are opaque bytes; it cannot be attacked through a
  page, and it never decompresses anything, so there is no decompression bomb on the server.
- **Ids are checked by pattern** (UUID, 64 hex characters for file ids). Storage paths and keys are
  built only from checked ids, never from names, so no path can escape its folder.
- **SQL is never built from strings.** Every query is a prepared statement in one file per actor
  (09 §1.3); a lint test enforces it.
- **Files people upload are never served as web pages.** Downloads carry `Content-Disposition:
  attachment`, `X-Content-Type-Options: nosniff` and a `Content-Security-Policy: sandbox`, so an
  uploaded HTML or SVG file cannot run script on the server's address.
- **Server pages** (setup, status, recover, join link) send a strict Content-Security-Policy with no
  inline script, `frame-ancestors 'none'`, `Referrer-Policy: no-referrer` and HSTS. Their cookies
  (setup and recovery only) are `HttpOnly; Secure; SameSite=Strict`. The API reads no cookies and
  answers no cross-origin requests, so no CSRF.
- **WebSockets** check the `Origin` and require the token in the first exchange.
- **HTTPS only**, TLS 1.2 or newer, from Cloudflare or Caddy; the server refuses plain HTTP except a
  redirect.

## 6. Updates: the most important control

A forged update reaches every school, so the update path is held to the highest bar:

- Releases are signed with **Ed25519 over `SHA256SUMS`**, the same as app releases, in a GitHub
  environment that needs the maintainer's approval (plan §2). The public keys are **built into the
  server**; nothing else can change them, not an admin, not a setting.
- **A spare key** is built in from the start so a lost or stolen key can be retired by a release
  signed with the spare (packaging/signing/README.md).
- **No downgrades.** The server installs only a higher version than it runs, except putting back the
  version it just left after a failed start. An old, vulnerable release signed long ago cannot be
  replayed onto it.
- **"Urgent" is inside the signed file**, so nobody can make an ordinary release jump the queue, or
  hold back an urgent one, by changing what GitHub shows.
- The download is checked before it is unpacked, unpacked into a new folder, and started only after
  its own health check (05 §4).
- **The Cloudflare token kept for updates** has only the permissions setup needs (05 §2). The guide
  tells the school to turn on two-step sign-in for the Cloudflare account, because whoever controls
  that account controls the server.
- On Docker the launcher never has access to Docker itself (plan §2).

## 7. Supply chain and the build

- **Few dependencies**, each well known, pinned to an exact version at least two weeks old, and
  justified in `PROGRESS.md` (build brief). The core aims for none beyond the protocol schemas.
- **Lockfile committed; installs with `--ignore-scripts`**, so no package runs code when installed.
- CI runs **dependency scanning** (OSV / `npm audit`) and **static analysis** (CodeQL) on every push,
  and a weekly scan of the released container image. A high finding blocks a release.
- **GitHub Actions pinned by commit hash**, with workflow tokens read-only unless a job needs more.
- **Reproducible builds**: the same commit gives the same bundle, so anyone can check a release.
- **The Docker image** is minimal, runs as a non-root user with a read-only filesystem except
  `/data`, and drops every Linux capability. Its own updates come only through `docker compose pull`.
- A software bill of materials (SBOM) ships with each release.

## 8. The app's side

- **The private key never leaves the OS credential store** and is never in a notebook, a backup, an
  export or a log (06 §5).
- **Everything from the server is untrusted**: sizes bounded; `(device, seq)` checked as for folder
  sync, so a server cannot make the app fold an op whose earlier ops are missing; a `moved` answer is
  followed only to a server proving the **same organisation id** the device joined (03 §12).
- **The organisation id is remembered at first join**, and the join screen shows the address and the
  school's name, so a look-alike server is visible.
- **Nothing received runs by itself.** Code boxes from shared notebooks run only when the person
  presses Run, inside the existing sandbox (v0.14 local code), and links open only when clicked.
  AI access can be switched off per class (plan §6.9).
- **The TLS certificate is checked against the system's trust store**, so a school's own certificate
  authority works and nothing is pinned that a school cannot change.

## 9. Data protection

- **Collect little:** a name; a student ID only if the school asks; an email only if the school asks.
  `last_seen_at` only to the hour (02 §3.1).
- **At rest:** Cloudflare encrypts its storage. For Docker, the guide asks for disk encryption, and
  **backups are encrypted** with a key the admin sets at the first backup (shown once, like the
  recovery code), so a copied backup is not readable on its own. The session key is never in a
  backup.
- **Logs** carry ids and events, never names or content, and are kept 30 days (audit: 1 year).
- **Erasure, export and retention** as designed (02 §6, 03 §13), so a school can answer a request.
- **End-to-end encryption** stays possible (plan §3) for when it is worth building.

## 10. How each phase is checked

| Phase (09 §4) | Security exit check |
|---|---|
| 0 Spec | Threat model (this file) reviewed against the spec; every message has size limits in its schema |
| 1 Skeleton | Lint rules live: no host APIs in core, every route has a permission, no string-built SQL. CI scanning on |
| 2 Identity | Replay, wrong-origin, expired-challenge and brute-force tests; admin step-up tests; tokens rotate |
| 3 Spaces | The generated permission matrix passes both ways; student-privacy tests from a student device |
| 4 Notebooks | Path and id fuzzing; quota bypass attempts; a revoked device gets nothing new |
| 5 Live | Frame fuzzing; slow-reader and flood tests; presence never leaks across the 04 §4 rules |
| 6 Running it | Forged, tampered, downgraded and replayed releases all refused; backups unreadable without their key |
| 7 Hardening | A full review of the code against this plan by a fresh session on the strongest model, plus an outside review if one can be arranged (§11) |
| 8, 9 App | Key never leaves the store (test); a malicious-server test double cannot crash the app or make it apply out-of-order ops |

## 11. Before a real school uses it

1. Phase 7's review closed with nothing above low.
2. **An outside security review**, at least of identity, authorisation and updates. Options, cheapest
   first: a university security class or a volunteer reviewer; an open call on the repository; a
   paid review if the project ever has funding.
3. `SECURITY.md` in the repository: how to report a problem privately, and how fast we answer.
   `/.well-known/security.txt` on every server points to it.
4. An **incident guide** for admins: sign everyone out, revoke devices, rotate the session key, check
   the activity list, restore from a backup, and who to tell.
5. A **release path for urgent fixes** tested end to end (an urgent release reaches a test server and
   installs within the hour).

## 12. What is left over, said plainly

- **Whoever runs the server or its host can read the notes** until end-to-end encryption is built.
  The guides say so.
- **An unlocked device is its owner.** Revoke and sign-out limit the damage; they cannot undo what was
  already seen.
- **A school's own machine is the school's to secure** (updates of the OS, Docker, disk encryption,
  backups off the machine). The Docker guide gives a short checklist.
- **The Cloudflare account is the keys to the server.** Two-step sign-in on it matters more than
  anything Openote can do.
- **A small project cannot watch for attacks around the clock.** Automatic updates, urgent releases
  and a quick report path are how it makes up for that.
