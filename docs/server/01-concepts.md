# 01. Concepts

One vocabulary for the server, its records and its screens. The words people see follow the style
guide's word list (§11.2) and the plan's School and Business table (plan §1); the words underneath are
neutral and are what the code and the protocol use.

## 1. The things

| Underneath (code, protocol) | What it is | School shows | Business shows |
|---|---|---|---|
| **Server** | One running copy of the Openote Server, at one web address | Server | Server |
| **Organisation** (`org`) | The single organisation a server belongs to. One per server, always | School | Organisation |
| **Person** (`person`) | Someone with an account on the server | Person; Teacher, Student | Person; Owner, Member |
| **Device** (`device`) | One install of Openote that a person has signed in with. Has its own key pair and its own logs | Device | Device |
| **Role** | What a person is across the organisation: `admin`, `lead`, `member` (§3) | Admin, Teacher, Student | Admin, Owner, Member |
| **Space** (`space`) | A class or a team: people and the notebooks they share | Class | Team |
| **Space role** | What a person is inside one space: `lead` or `member` | Teacher, Student | Owner, Member |
| **Server notebook** (`notebook`) | One notebook kept on the server: logs, files, and who may use it. The unit of permission | Notebook | Notebook |
| **Grant** | A person's (or a space role's) right on one server notebook: `read`, `write`, `manage` | Can view, Can edit, Can manage | the same |
| **Log** (`log`) | One device's append-only history in one notebook (the app's `ops/<device>.oplog`) | not shown | not shown |
| **Batch** | A run of a device's ops, sent and stored as one unit, opaque to the server | not shown | not shown |
| **Position** (`pos`) | A notebook's own counter, one up per stored batch; what an app has seen up to | not shown | not shown |
| **File** (`file`) | Bytes a notebook refers to: a picture, a PDF, ink (a blob), or a video (media) | Picture, File, Video | the same |
| **Code** | A short code (and the longer link and QR code made from it) that lets someone ask to join | Class code, Staff code | Team code, Staff code |
| **Join request** | Someone asking to join with a code, waiting for approval | Request to join | Request to join |
| **Session** | A short-lived signed token a device gets by proving it holds its key | not shown | not shown |

## 2. The shape of it

```
Server ─ one Organisation
           ├─ People ─ each has Devices (key pair, logs)
           ├─ Spaces (classes / teams)
           │    ├─ leads and members
           │    ├─ codes and join requests
           │    └─ Server notebooks (material, shared, each member's part, groups)
           ├─ Personal server notebooks (one person's own, optionally shared)
           └─ Settings, storage limits, retention, updates
```

**Permissions attach to whole server notebooks** (plan §3). A server never sends a notebook to someone
who may not read it, so anything one student must not see is in a notebook of its own. That is why a
class is several server notebooks.

## 3. Roles

| Role | Can, across the organisation |
|---|---|
| **Admin** | Everything a lead can, plus: approve staff, change roles, make and hand over spaces, organisation settings, storage limits, updates, backups, erasure, moving the server. Sees every space's settings and member list; sees its pages only if also a member of that space |
| **Lead** | Make spaces (if allowed), run their own spaces' codes, members and settings, add other leads to their spaces |
| **Member** | Join spaces with a code; use the notebooks they are given; keep personal notebooks (if allowed) |

A person has exactly one organisation role. Inside each space they are a lead or a member of that
space. An admin who teaches is an admin and a lead of their classes. The full table of who may do
what is [04-permissions.md](04-permissions.md).

## 4. How a class looks in the app, and what it is underneath

A class is a **heading in the sidebar** that holds a few notebooks. The sidebar already shows several
notebooks as folding rows (style guide §7b-2); a space adds one level above them. Each notebook under
it is an ordinary Openote notebook to the rest of the app, kept in step by the server instead of a
cloud folder (06).

What a **student** sees, and the server notebooks behind it:

```
▾ Year 10 Physics                 (space heading: class colour, a small server mark)
    Class material    🔒          → notebook kind `material`   grant: read
    My work                       → notebook kind `part`, theirs   grant: write
    Shared                        → notebook kind `shared`     grant: write (read while paused)
    Group 3, lesson 12            → notebook kind `group`      grant: write (only while in it)
```

What a **teacher** sees:

```
▾ Year 10 Physics
    Class material                → `material`   grant: manage
    Shared                        → `shared`     grant: manage
  ▸ Students (28)                 → one `part` per student, grant: manage. Opened one at a time;
                                     nothing downloads until a student's work is opened
  ▸ Groups                        → one `group` each
```

A **team** in a business server is usually one `shared` notebook (everyone edits), plus a `part` per
member only when the team turns private pages on.

**Agreed 4 December**: a heading with several notebooks. How it looks and is managed in the sidebar
gets its own design round before it is built.

**Why not one notebook drawn from several underneath?** It would look neater, but the app's canvas,
search, planner and study all read "the current notebook" (several-notebooks.md: about 620 places).
Showing several notebooks under a heading uses what the sidebar already does. This is question 1 in
[08-open-questions.md](08-open-questions.md).

### Notebook kinds

| Kind | In a space | Who writes | Who reads | Made when |
|---|---|---|---|---|
| `material` | One per space | Leads | Everyone in the space | The space is made |
| `shared` | One per space (more allowed) | Everyone, unless paused | Everyone in the space | The space is made, if its layout has one |
| `part` | One per member | That member and the leads | That member and the leads | The member joins (made by the server, empty, so a member who never opens the class still has one for the teacher to look at) |
| `group` | Any number | Its members and the leads | The same | A lead makes a group |
| `personal` | Not in a space | Its owner, and anyone they share it with | The same | A person puts a notebook on the server |

Kinds change only the defaults the server writes into the grants; a `manage` holder can change the
grants after (within 04's rules). The server never reads a kind to decide anything about content.

## 5. Devices and keys

- When a device first joins, it makes an **Ed25519 key pair** (the app already carries `pinenacl` for
  release signatures). The private half never leaves the device (OS key store where there is one;
  06 §5). The public half is registered with the server as the device's identity.
- A device belongs to one person, for ever. Signing a different person in on a shared lab device makes
  a new device.
- The device id is the same id the app already uses for its log (`device_identity.dart`), so a log on
  the server and `ops/<device>.oplog` in the app are one thing under one name.
- **Revoking** a device stops it at once: its session is refused, its live connections close, and it
  gets nothing new. What it already wrote stays (nothing reaches back, plan §12).

## 6. Positions, and why sync is one number

Every batch a notebook stores gets the next **position** in that notebook (1, 2, 3, ...), whichever
device sent it. An app keeps one number per server notebook: the highest position it has. To catch up
it asks for everything after that number. Positions are never reused and never change, so:

- a reconnect, a restart and a brand-new device are the same question ("after 0" is a full download);
- sealing old batches into files (Cloudflare) does not move anything;
- erasing a person's logs leaves gaps in the numbers, which mean nothing (an app asks "after N" and
  gets whatever exists);
- conflict copies brought in from an imported notebook are just more batches.

The app still checks `(device, seq)` on everything it receives, exactly as it does for folder sync, so
a server that lost or reordered a batch can never make the app fold an op whose earlier ops are
missing. Positions are how to ask; `(device, seq)` is what is trusted.

## 7. Files

A notebook's pictures, PDFs and ink (`blobs/`) are files on the server **named by the id the app
gives**, which today is the SHA-256 the app already names them by. The server checks the hash on
upload while files are unencrypted, and stops checking once they are (plan §3). Videos (`media/`)
are files under their own names. Files belong to a notebook; a file is downloaded only when a page
that shows it is opened (as `FolderBridge` does today).

## 8. What the server never does

- Read an op, a page, a file's contents, or a hand-in. It handles bytes, ids, sizes and counts.
- Write an op. Repairs, merges and starting pages are written by apps (ADR-0009, plan §6.2).
- Delete history to save space. Sealing moves bytes; it never drops them. Only erasure and the end of
  a bin's 7 days delete, and both are whole logs or whole notebooks.
- Guess. A request it cannot place (an unknown notebook, a gap, a version it does not speak) is
  refused with a reason the app can show.
