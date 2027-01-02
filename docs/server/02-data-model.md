# 02. Data model

Every record the server keeps: its fields, ids, rules, and which actor owns it. The same tables exist
on both hosts; only where the bytes sit differs (§7). SQL here is SQLite, the database both hosts give
each actor (plan §3, "Not tied to Durable Objects").

Conventions:

- **Ids** are UUID v7, lowercase, as the app already makes (`core/ids.dart`), except device ids, which
  are the app's own device ids (01 §5), and file ids, which the app gives (01 §7).
- **Times** are integer Unix milliseconds, UTC, from the server's clock, always held in 64 bits (spec 15
  §2.5: safe past 2038). The organisation's time zone
  is used only to show them and to place due dates (plan §6.2).
- **Sizes** are bytes. **Booleans** are `0`/`1`.
- Every table that people change has `updated_at`, and every change an admin or lead makes is also an
  **audit** row (§3.9), so "who did this?" always has an answer.
- **Nothing is deleted in place except by the rules in §6**. Rows that end get `ended_at` or a
  `status`, so a history of membership and approvals survives.

## 1. Where records live: the actors

| Actor | How many | Owns | Why separate |
|---|---|---|---|
| **Org** | One per server | The organisation, settings, people, devices, codes, join requests, the space and notebook directories, grants, usage, audit, update and backup state | The one place that knows who everyone is. Small and rarely written |
| **Space** | One per space | Class-wide records that change often: requests, statuses, hand-in index, class presence (all reserved, §5) | 30 students' statuses in one place, not gathered from 30 notebooks (plan §3) |
| **Notebook** | One per server notebook | Its logs, batches, sealed segments, files, device records, and a cached copy of who may use it | All sync traffic. Shares nothing in memory with other notebooks (plan §3) |

The Org actor is the authority for people and grants. Each Notebook actor keeps a **copy** of its own
access list (§4.2), pushed to it by the Org actor with a version number whenever it changes, so a
notebook can check a request without asking anyone (plan §3, "No central bottleneck").

## 2. The organisation

```sql
CREATE TABLE org (                -- exactly one row
  id              TEXT PRIMARY KEY,
  name            TEXT NOT NULL,          -- "Riverside High School"
  kind            TEXT NOT NULL CHECK (kind IN ('school','business','personal')), -- 'personal': "Just me" (14 §3.1)
  time_zone       TEXT NOT NULL,          -- IANA, "Australia/Sydney"
  locale          TEXT NOT NULL,          -- default language for server pages, "en-AU"
  region          TEXT,                   -- Cloudflare location hint, null on Docker
  state           TEXT NOT NULL DEFAULT 'active'
                  CHECK (state IN ('setup','active','moving','moved')),
  moved_to        TEXT,                   -- the new address once state = 'moved'
  generation      INTEGER NOT NULL DEFAULT 1, -- raised by "Sign everyone out"; tokens below it are refused (spec 15 §4.3)
  created_at      INTEGER NOT NULL,
  updated_at      INTEGER NOT NULL
);

CREATE TABLE setting (            -- one row per setting that differs from its default
  key             TEXT PRIMARY KEY,
  value           TEXT NOT NULL,          -- JSON
  updated_by      TEXT,                   -- person id
  updated_at      INTEGER NOT NULL
);
```

**Settings** are a fixed list, each with a type and a default that depends on `org.kind` (plan §1).
Code holds the list; the table holds only what an admin changed, so a default can be improved in a
later release for everyone who never touched it.

| Key | Type | School default | Business default |
|---|---|---|---|
| `spaces.whoCreates` | `leads` \| `anyone` \| `admins` | `leads` | `leads` |
| `spaces.membersSeeEachOther` | bool | false | true |
| `spaces.cursors` | `leads` \| `everyone` | `leads` | `everyone` |
| `spaces.submitting` | bool | true | false |
| `join.staffApproval` | bool | true | true |
| `join.requireMemberId` | bool | false | false |
| `join.memberIdPattern` | regex text | `""` | `""` |
| `join.requireEmail` | bool | false | false |
| `devices.max` | int | 2 | 2 |
| `devices.selfAdd` | bool, whether people may add their own devices | true | true |
| `permissions.lead.editMemberPages` | bool, whether a team lead may edit a member's own pages | false | false |
| `personal.allowed` | bool, an admin can switch personal notebooks off entirely | true | true |
| `storage.limit.personal` | bytes \| null, a cap on personal notebooks within the person's limit | null | null |
| `personal.othersMayAdd` | bool, whether people other than the owner may add notebooks (off on a personal server) | true | true |
| `personal.membersMayShare` | bool | false | true |
| `web.allowed` | bool, whether a notebook may be opened in a browser (on for a personal server) | false | false |
| `panel.allowed` | bool, whether the server can be managed in a browser ([31](31-managing-in-a-browser.md)) | false | false |
| `roles.default` | a role's id, what new people get ([30](30-roles.md)) | `member` | `member` |
| `links.allowed` (reserved) | bool | false | true |
| `ai.allowedByDefault` | bool | true | true |
| `storage.limit.member` | bytes \| null | 1 GB | 5 GB |
| `storage.limit.lead` | bytes \| null | 10 GB | 10 GB |
| `storage.maxFile` | bytes | 200 MB | 200 MB |
| `retention.deletedDays` | int | 7 | 7 |
| `retention.inactiveSpaceDays` | int \| null | null | null |
| `keepCopiesOnDelete` | bool | true | true |
| `updates.auto` | bool | true | true |
| `updates.time` | `HH:MM` local | `00:00` | `00:00` |
| `backup.time` (Docker) | `HH:MM` local | `02:00` | `02:00` |
| `backup.keep` (Docker) | int | 14 | 14 |

## 3. People, devices and joining (Org actor)

### 3.1 Person

```sql
CREATE TABLE person (
  id              TEXT PRIMARY KEY,
  name            TEXT NOT NULL,          -- as the person typed it, editable by admins
  role            TEXT NOT NULL CHECK (role IN ('admin','lead','member')),
  status          TEXT NOT NULL CHECK (status IN ('pending','active','suspended','erased')),
  member_id       TEXT UNIQUE,            -- student ID or staff number; null if none
  email           TEXT,
  storage_limit   INTEGER,                -- null: the role's setting
  created_at      INTEGER NOT NULL,
  approved_by     TEXT,
  approved_at     INTEGER,
  last_seen_at    INTEGER,                -- any device, rounded to the hour (no tracking)
  updated_at      INTEGER NOT NULL
);
```

- `pending`: asked to join with the staff code; can do nothing until approved.
- `suspended`: an admin paused them. Sessions refused, nothing deleted.
- `erased`: name, ids and email are blanked, devices and logs gone (§6.2); the row stays, with only
  `id`, `status` and dates, so audit rows still point somewhere ("Former person").
- `last_seen_at` is kept to the hour on purpose: enough to answer "has this device been used this
  term?", not a log of when someone worked.

### 3.2 Device

```sql
CREATE TABLE device (
  id              TEXT PRIMARY KEY,       -- the app's device id
  person_id       TEXT NOT NULL REFERENCES person(id),
  public_key      BLOB NOT NULL,          -- Ed25519, 32 bytes
  box_key         BLOB,                   -- X25519, reserved for end-to-end encryption (spec 15 §3.1)
  label           TEXT NOT NULL,          -- "Windows device", editable by its person
  platform        TEXT NOT NULL,          -- windows | macos | linux | android | ios | web
  app_version     TEXT NOT NULL,          -- as last reported in hello
  protocol        INTEGER NOT NULL,       -- as last reported in hello
  created_at      INTEGER NOT NULL,
  last_seen_at    INTEGER,
  revoked_at      INTEGER,
  revoked_by      TEXT,
  updated_at      INTEGER NOT NULL
);
CREATE INDEX device_person ON device(person_id);
```

A revoked device is never un-revoked; signing in again makes a new device. Each person may have
`devices.max` (2) devices at once, for everyone (owner, 4 Dec), enforced as a setting so it can grow
when phones are supported. Adding one past the limit signs out the one used least recently, and says
so first.

### 3.3 Space and membership

```sql
CREATE TABLE space (
  id              TEXT PRIMARY KEY,
  name            TEXT NOT NULL,          -- "Year 10 Physics"
  color           TEXT NOT NULL,          -- a section palette token, "teal"
  layout          TEXT NOT NULL,          -- 'class' | 'team' | 'team-private' (what is made at start)
  join_mode       TEXT NOT NULL CHECK (join_mode IN ('approve','open')),
  join_closes_at  INTEGER,                -- open mode only: stop after this time
  join_limit      INTEGER,                -- open mode only: stop after this many members
  options         TEXT NOT NULL DEFAULT '{}', -- JSON: per-space overrides of spaces.* settings
  state           TEXT NOT NULL CHECK (state IN ('active','archived','deleted')),
  deleted_at      INTEGER,                -- in the bin since
  created_by      TEXT NOT NULL,
  created_at      INTEGER NOT NULL,
  updated_at      INTEGER NOT NULL
);

CREATE TABLE space_member (
  space_id        TEXT NOT NULL REFERENCES space(id),
  person_id       TEXT NOT NULL REFERENCES person(id),
  space_role      TEXT NOT NULL CHECK (space_role IN ('lead','member')),
  nickname        TEXT,                   -- class nickname (plan §4)
  added_by        TEXT NOT NULL,          -- person id, or 'code:<code id>'
  added_at        INTEGER NOT NULL,
  ended_at        INTEGER,                -- removed or left; the row stays
  PRIMARY KEY (space_id, person_id, added_at)
);
```

A space always has at least one lead; the last lead cannot be removed, only replaced (hand-over).

### 3.4 Codes

```sql
CREATE TABLE code (
  id              TEXT PRIMARY KEY,
  scope           TEXT NOT NULL CHECK (scope IN ('staff','space','device','admin','notebook')), -- 'admin': one-time, from recovery (05 §7)
  space_id        TEXT,                   -- scope 'space'
  notebook_id     TEXT,                   -- scope 'notebook': a share code (14 §3.2)
  level           TEXT,                   -- scope 'notebook': 'read' | 'write'
  mode            TEXT,                   -- scope 'notebook': 'approve' | 'open'
  person_id       TEXT,                   -- scope 'device': a new device for this person (Add a device, or a sign-in code)
  replaces_device TEXT,                   -- scope 'device': the device signed out when this one joins, if at the limit
  short           TEXT NOT NULL UNIQUE,   -- 8 characters, alphabet below
  token_hash      BLOB NOT NULL UNIQUE,   -- SHA-256 of the 32-byte link token
  state           TEXT NOT NULL CHECK (state IN ('active','paused','replaced','used')),
  expires_at      INTEGER,                -- device codes: 15 minutes from Add a device, 24 hours as a sign-in code
  created_by      TEXT NOT NULL,
  created_at      INTEGER NOT NULL
);
```

- **Short code alphabet:** `ABCDEFGHJKMNPQRSTUVWXYZ23456789` (31 characters, no O/0, I/1/L). 8 of them
  is 31⁸ ≈ 8.5 × 10¹¹; with the rate limits in 03 §9 a guess succeeds about once in 10⁸ years.
  Shown as `KQ7M-2XHP`; typed with or without the dash, any case.
- **Link token:** 32 random bytes, base64url, in `https://<server>/j/<token>`; only its hash is stored.
  A QR code of the link comes with mobile support; not in the first release.
- **Replacing** a code makes a new row and sets the old one `replaced`; old links then say "This code
  has been replaced. Ask for the new one."

### 3.5 Join requests

```sql
CREATE TABLE join_request (
  id              TEXT PRIMARY KEY,
  code_id         TEXT NOT NULL REFERENCES code(id),
  device_id       TEXT NOT NULL,          -- the asking app's device id
  public_key      BLOB NOT NULL,
  box_key         BLOB,                   -- reserved, as device.box_key
  name            TEXT NOT NULL,
  member_id       TEXT,
  email           TEXT,
  as_person       TEXT,                   -- "Join as Sam?": an existing person this device proved it is
  replaces_device TEXT,                   -- device code at the limit: signed out when the client confirms
  platform        TEXT NOT NULL,
  app_version     TEXT NOT NULL,
  state           TEXT NOT NULL CHECK (state IN ('pending','approved','declined','expired','withdrawn')),
  decided_by      TEXT,
  decided_at      INTEGER,
  created_at      INTEGER NOT NULL        -- pending requests expire after 14 days
);
```

Approving makes (or finds) the person, registers the device with its public key, adds the space
membership and writes the grants (§3.6). The waiting app learns of it on its next poll (03 §3).

**Member ID matching** (plan §4): when `join.requireMemberId` is on and an admin has imported a list,
the list is a table of its own, `roster(member_id, name, imported_at)`, and a request whose ID or name
is not on it is shown beside the closest match. Matching is by the ID first, then by name similarity.

### 3.6 Directory of notebooks, and grants

```sql
CREATE TABLE notebook (
  id              TEXT PRIMARY KEY,       -- the app's notebook id (manifest.notebookId)
  title           TEXT NOT NULL,          -- shown in admin lists and the sidebar heading
  kind            TEXT NOT NULL CHECK (kind IN ('material','shared','part','group','personal')),
  space_id        TEXT,                   -- null for personal
  owner_id        TEXT,                   -- part: the member; personal: its owner
  state           TEXT NOT NULL CHECK (state IN ('active','paused','archived','deleted')),
  deleted_at      INTEGER,
  bytes           INTEGER NOT NULL DEFAULT 0, -- logs + files, from the notebook actor's report
  access_version  INTEGER NOT NULL DEFAULT 0, -- raised on every change to who may use it; sent with the access copy (§4.2)
  created_by      TEXT NOT NULL,
  created_at      INTEGER NOT NULL,
  updated_at      INTEGER NOT NULL
);

CREATE TABLE access_grant (
  notebook_id     TEXT NOT NULL REFERENCES notebook(id),
  subject         TEXT NOT NULL,          -- 'person:<id>' | 'space:<id>:lead' | 'space:<id>:member' | 'group:<id>'
  level           TEXT NOT NULL CHECK (level IN ('read','write','manage')),
  granted_by      TEXT NOT NULL,
  granted_at      INTEGER NOT NULL,
  PRIMARY KEY (notebook_id, subject)
);
```

- `paused` is the shared notebook a teacher has made read-only (plan §6.1): every grant reads as
  `read` until resumed, without the grants changing.
- A title is metadata the server shows. If notebooks are ever end-to-end encrypted, titles in this
  table become a name the lead types for the server, separate from the encrypted one inside.
- **What the default grants are, per kind:** 01 §4 table. **Who may change them:** 04.

### 3.7 Usage

```sql
CREATE TABLE usage (              -- updated by notebook actors' reports, at most once a minute
  person_id       TEXT NOT NULL,
  notebook_id     TEXT NOT NULL,
  log_bytes       INTEGER NOT NULL,       -- what their devices' logs hold in this notebook
  file_bytes      INTEGER NOT NULL,       -- files their devices uploaded first
  PRIMARY KEY (person_id, notebook_id)
);
```

A person's use is the sum of their rows. A file is counted against whoever uploaded it first, once,
however many notebooks show it.

### 3.8 Update and backup state

```sql
CREATE TABLE release_event (
  id              INTEGER PRIMARY KEY,
  at              INTEGER NOT NULL,
  kind            TEXT NOT NULL,          -- checked | downloaded | verified | installed | rolled-back | failed | skipped
  version         TEXT,
  urgent          INTEGER NOT NULL DEFAULT 0,
  detail          TEXT                    -- one line, shown in the Organisation window
);

CREATE TABLE backup_event (       -- Docker only
  id              INTEGER PRIMARY KEY,
  at              INTEGER NOT NULL,
  ok              INTEGER NOT NULL,
  path            TEXT,                   -- the folder written
  bytes           INTEGER,
  detail          TEXT
);
```

### 3.9 Audit

```sql
CREATE TABLE audit (
  id              INTEGER PRIMARY KEY,
  at              INTEGER NOT NULL,
  actor           TEXT,                   -- person id; null for the server itself
  device          TEXT,
  action          TEXT NOT NULL,          -- 'person.approve', 'space.handover', 'device.revoke', ...
  target          TEXT NOT NULL,          -- 'person:<id>', 'space:<id>', ...
  detail          TEXT NOT NULL DEFAULT '{}'
);
```

Kept for 1 year, then deleted. Never holds note content. Erasing a person blanks their name from
`detail` but keeps the row, since a school may need to show what was done and when.

## 4. A notebook's own records (Notebook actor)

### 4.1 Meta and logs

```sql
CREATE TABLE meta (               -- exactly one row
  notebook_id     TEXT PRIMARY KEY,
  last_pos        INTEGER NOT NULL DEFAULT 0,
  epoch           TEXT NOT NULL,          -- new id after a restore or import (05 §5)
  acl_version     INTEGER NOT NULL DEFAULT 0,
  state           TEXT NOT NULL,          -- mirrors notebook.state
  created_at      INTEGER NOT NULL
);

CREATE TABLE log (
  log_id          TEXT PRIMARY KEY,       -- device id, or '<device id> (1)' for an imported conflict copy
  device_id       TEXT NOT NULL,
  person_id       TEXT NOT NULL,
  origin          TEXT NOT NULL CHECK (origin IN ('live','import','import-copy')),
  last_seq        INTEGER NOT NULL DEFAULT 0,
  bytes           INTEGER NOT NULL DEFAULT 0,
  created_at      INTEGER NOT NULL,
  withdrawn_at    INTEGER                 -- erased (§6.2); its batches are gone
);
```

### 4.2 Access copy

```sql
CREATE TABLE access (             -- resolved from grants by the Org actor; replaced whole on each version
  person_id       TEXT PRIMARY KEY,
  level           TEXT NOT NULL CHECK (level IN ('read','write','manage'))
);
CREATE TABLE access_device (      -- devices allowed, so a session check is one lookup
  device_id       TEXT PRIMARY KEY,
  person_id       TEXT NOT NULL,
  public_key      TEXT                    -- base64url Ed25519, so the notebook checks signed requests itself
);
```

While an import is open (spec 15 §11), `meta.importing` is 1 and `meta.import_device` names the one
device that may use the notebook; closing it sets a new `epoch`. The notebook keeps its own
`seen_signature` table for its signed requests, like the Org actor's.

The Org actor sends `{aclVersion, people: [{id, level}], devices: [{id, person}]}` whenever a grant,
membership, role, suspension or revocation changes anything about this notebook. The notebook applies
it only if `aclVersion` is higher than its own, closes live connections of devices no longer listed,
and from then on refuses them. If a notebook has not heard from the Org actor (a restart), it still has
its last copy, which is never more open than the truth was at that version.

### 4.3 Batches and sealed segments

```sql
CREATE TABLE batch (
  pos             INTEGER PRIMARY KEY,    -- this notebook's position, from 1, never reused
  log_id          TEXT NOT NULL REFERENCES log(log_id),
  first_seq       INTEGER NOT NULL,
  last_seq        INTEGER NOT NULL,
  codec           TEXT NOT NULL,          -- 'jsonl' | 'jsonl+deflate'
  key_id          TEXT,                   -- null until end-to-end encryption
  nonce           BLOB,                   -- null until end-to-end encryption
  size            INTEGER NOT NULL,       -- of bytes as stored
  digest          BLOB NOT NULL,          -- SHA-256 of bytes, for duplicate resends and sealing checks
  refs            TEXT NOT NULL DEFAULT '[]', -- file ids this batch newly refers to (03 §5)
  received_at     INTEGER NOT NULL,
  bytes           BLOB,                   -- null once sealed
  segment_id      TEXT                    -- set once sealed
);
CREATE INDEX batch_log ON batch(log_id, first_seq);

CREATE TABLE segment (            -- notebook-wide: every log's batches in a range of positions (spec 15 §8)
  id              TEXT PRIMARY KEY,       -- SHA-256 of the segment file, hex
  first_pos       INTEGER NOT NULL,
  last_pos        INTEGER NOT NULL,
  size            INTEGER NOT NULL,
  created_at      INTEGER NOT NULL
);
```

**Rules the server enforces on every batch** (from `op_source.dart` and sync-core-progress "Server
concerns"):

1. A `live` log accepts a batch only if `first_seq = last_seq + 1` and `last_seq ≥ first_seq`
   (compare-and-append). Anything else is refused with `seq_conflict` and the server's `last_seq`;
   the app then treats it as `OpLogTakenOver` and forks to a new device id, as it does today.
2. **A resend is not an error.** A batch whose `(log, first_seq, last_seq, digest)` is already stored
   is acknowledged with its existing `pos` and not stored twice, so an app that lost an
   acknowledgement can always send again.
3. `import` and `import-copy` logs accept holes (1.0.x logs have permanent seq holes) and are written
   only while the notebook is being brought onto the server (03 §6).
4. A batch is stored and acknowledged before it is relayed, so nothing is relayed that a restart
   could lose.

**Write grouping (plan §3).** The app sends a batch about every 2 seconds while someone writes. The
server writes each to the database as it arrives on Docker (cheap). On Cloudflare, where rows written
cost money, consecutive batches from one log arriving within 5 seconds are **merged into one row**
(their bytes concatenated, the seq range widened) before being written, and acknowledged only once
written. Positions are assigned at write, so they stay gapless in a row's lifetime.

**Sealing.** Once a notebook has more than 1 MB in unsealed rows, its oldest rows, up to the first
row that is within the newest 64 KB of its own log, are written as one segment file in the format of spec 15 §8 (a magic header, then the batches as frames;
the bodies are already compressed by the app). Then, in one transaction, the rows are marked with `segment_id` and their
`bytes` set to null. The five safe-move rules of plan §3 apply as written; a reader asking for a
position range gets rows, a segment, or both, never a gap. Rows that are still protected are passed over, so someone who
wrote a little a year ago never stops the rest from being sealed, and each file covers one unbroken
range of at least 256 KB. How much is unsealed is added up once in 64 pushes, not on each. Sealing runs on both hosts (one code path,
one test), with files in R2 on Cloudflare and on disk on Docker.

### 4.4 Device records

```sql
CREATE TABLE device_doc (         -- the app's devices/<id>.json, one writer each
  device_id       TEXT PRIMARY KEY,
  doc             TEXT NOT NULL,          -- JSON as the device wrote it ("reads", "retired", label)
  pos             INTEGER NOT NULL,       -- notebook position when last written, so apps catch up on it
  updated_at      INTEGER NOT NULL
);
```

Only the device itself may write its own document. The server passes it on unread, so the format gate
(`format_gate.dart`) works over a server exactly as over a folder. Writing one takes a position, so
"everything after N" includes changed device documents.

### 4.5 Files

```sql
CREATE TABLE file (
  id              TEXT PRIMARY KEY,       -- the app's id: SHA-256 hex for blobs, the file name for media
  kind            TEXT NOT NULL CHECK (kind IN ('blob','media')),
  mime            TEXT NOT NULL,
  size            INTEGER NOT NULL,
  state           TEXT NOT NULL CHECK (state IN ('uploading','ready')),
  uploaded_by     TEXT NOT NULL,          -- person id (first uploader)
  upload_id       TEXT,                   -- resumable upload in progress
  parts           INTEGER NOT NULL DEFAULT 0,
  created_at      INTEGER NOT NULL
);

CREATE TABLE file_let_go (        -- replaced versions let go (spec 15 §9.4): the file's row, moved here;
  id TEXT PRIMARY KEY,             -- kind, mime, size, uploaded_by and created_at as in `file`
  let_go_at INTEGER NOT NULL       -- the bytes are removed 30 days after this
);

CREATE TABLE file_ref (           -- which logs refer to which files (from batch.refs)
  file_id         TEXT NOT NULL,
  log_id          TEXT NOT NULL,
  PRIMARY KEY (file_id, log_id)
);
```

`file_ref` exists for erasure (§6.2): the server cannot read ops, so it learns which files a log uses
from the `refs` list the app sends beside each batch. A file is deleted only when **no remaining log
refers to it**; if in doubt it is kept (fail safe). The app's own reference counting (ADR-0007) is
untouched.

## 5. Reserved for the class features (Space actor)

Specified now so the protocol has room; built in plan §11 step 6, after its own design round.

| Table | Holds |
|---|---|
| `request` | A teacher's request: id, title, due (local date and time), for whom (all, some, a group), starting page reference (a notebook id and page id in `material`), state (open, closed) |
| `status` | One row per (request, member): not opened, started, handed in, late, returned, excused, with times |
| `handin` | One row per hand-in version: request, member, the frozen copy's file id (an Openote file, as Export makes), server time, the app's own pressed-at time, state (in, taken back, returned) |
| `class_group` | Group id, name, lesson date, members; its `group` notebook id |
| `notice` | Short notices for members (a new request, a return), until read |

## 6. Deleting, erasing and retention

### 6.1 Bins

Deleting a space or notebook sets `state = 'deleted'` and `deleted_at`. For `retention.deletedDays`
(7) everything is kept and an admin or lead can bring it back. After that, a daily job deletes it:
the Notebook actor's database, its segments and its files, then the directory row. An admin can
empty the bin early, which asks first and is audited.

### 6.2 Erasing a person (plan §7)

The admin chooses **Everything** (below) or **Name only** (owner, 4 Dec). *Name only* is steps 1, 5
and 6: the person and devices go, name, member ID and email are blanked, and their logs and notebooks
stay, shown to others as *Former student* (or *Former member*).

**Everything** is one job, in this order, each step safe to repeat after a crash:

1. Mark the person `erased` so every session is refused at once.
2. For each notebook where they have a log: delete those logs' batches and segments; set
   `withdrawn_at`. Apps holding a copy are told `log.withdrawn` (03 §5) as a courtesy.
3. Delete files no remaining log refers to (`file_ref`, §4.5).
4. Delete their `part` and `personal` notebooks outright (no bin), and their hand-ins.
5. Delete devices and join requests; blank name, member ID and email; blank their name in audit
   details.
6. Write one audit row: "Erased a person", by whom, when. Nothing that identifies them.

### 6.3 Retention

`retention.inactiveSpaceDays`, if set, moves a space nobody has opened for that long to the bin, with
a notice to its leads 14 days before. Off by default; the guides explain how schools use it.

## 7. Where the bytes sit

### 7.1 Cloudflare

| What | Where |
|---|---|
| Org, Space, Notebook actors | Durable Object classes `Org` (one, named `org`), `Space` (one per id), `Notebook` (one per id), each with its own SQLite |
| Segments | R2 `seg/<notebook>/<segment id>` |
| Files | R2 `file/<notebook>/<file id>` |
| Hand-ins (reserved) | R2 `handin/<space>/<handin id>` |
| Exports for moving | R2 `export/<date>/...` |
| Session signing key | Worker secret `SESSION_KEY`, made at setup |
| Cloudflare access key (for updates) | Worker secret `CF_TOKEN`, given at setup |

### 7.2 Docker

Everything under one data folder, mounted as a volume:

```
/data/
├── org.sqlite
├── spaces/<space id>.sqlite
├── notebooks/<notebook id>/
│   ├── notebook.sqlite
│   ├── seg/<segment id>
│   └── files/<file id>
├── handins/<space id>/<handin id>        (reserved)
├── backups/<YYYY-MM-DD>/                 nightly, consistent (05 §5)
├── releases/<version>/                   verified server programs; current one named in releases/current
└── secrets.json                          session key, 0600, never in a backup's plain copy
```

## 8. What the app keeps, for comparison

Unchanged layout (06 §2): the notebook folder with `ops/`, `devices/`, `blobs/`, `media/`,
`manifest.json`, plus one small file beside it, `server.json`, holding the server address, notebook
id, space id, the highest position applied, and the grant level last seen. The device's private key
and session token are not in the notebook folder; they live in the OS key store (06 §5).
