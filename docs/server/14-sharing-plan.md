# 14. "Just me" servers and sharing a notebook: the plan

> "Just me" is called **Personal** in the app since 25 December, and School and
> Business are one kind, **Organisation**. The rest of this plan keeps the words
> of its day.

Status: **plan, 5 December 2026.** Written before any code, as the owner asked ("ensure you have a
solid plan before you start working on anything"). Follows step 7 (docs/server/13). Comes before the
school management screens (owner, 4 December).

## 1. What the owner asked for

1. **Personal sync** (4 Dec): "people (myself included) who would like the ability to be able to sync
   notebooks with cloudflare and alike just for their personal notebooks, not in a school".
2. **Sharing with access control** (4 Dec): "it would be good to set it up in a way that lets people
   share it with others and control their access (at the start if its easier we can just do broad
   view only or edit for the whole notebook), but it is the one major feature that openote is
   missing compared to onenote".
3. **Later, not in this plan** (4 Dec): a link that shows a notebook on the web.

So the first round is: **one person runs their own server ("Just me"), moves their own notebooks onto
it, and shares a whole notebook with other people as Can view or Can edit, and can take it back.**
Sharing on a school or business server reuses the same pieces, but is left for the school round.

## 2. What already exists (no new design needed)

The server was designed with this in mind, and most of it is already built and tested:

| Need | Already there |
|---|---|
| A notebook that belongs to one person | `notebook.kind = 'personal'`, `owner_id` (02 §3.6); create with `POST /api/v1/notebooks` |
| Its owner always manages it | `access.ts`: manage is the owner's alone; others capped at `write` |
| Giving other people view or edit | `access_grant` rows `person:<id>` with `read` or `write`; `PUT …/grants` (spaces.ts) |
| Turning sharing on | setting `personal.membersMayShare` |
| Putting an existing notebook's history on the server | import (step 4e): only into an empty personal notebook, logs marked `imported` |
| A device losing access live | `access_version`, the socket closes, the app's bridge stops with *no access* |
| Read-only in the app | `ServerBridge.readOnly`, `notebookIsReadOnly` |
| Joining with a code, approval, waiting | step 7 (spec 15 §5; app `join_server_dialog.dart`) |

## 3. What is new

### 3.1 A third kind of organisation: `personal` ("Just me")

- `org.kind` gains `personal`. Shown as **Just me** when setting up; the organisation's name defaults
  to the person's name ("Eric's notebooks").
- Its defaults (settings.ts gains a third column, `personal`): `personal.allowed` true,
  `personal.membersMayShare` true, no per-person storage limit (the host's own limits still hold),
  `devices.max` 10 (the owner can choose 1 to 20 in the server window; lowering it signs nobody
  out, it only stops new devices), and no classes or teams (the app shows no space screens for this
  kind).
- The person who sets it up is its admin, as now. Everyone they share with joins as a **member**
  with no space: they see only what was shared with them (04 §3 already holds for this).
- **Schema:** migration 4 rebuilds `org` (the kind CHECK) and `code` (§3.2), keeping every row.
  `code` is a parent of `join_request`, and SQLite counts a dropped parent's children as broken
  even when the table comes straight back, so `join_request` is set aside and put back in the same
  step. Tested on a database at version 3 with rows in all three tables.

### 3.2 A notebook code

- `code.scope` gains `notebook`, with `notebook_id` and `level` (`read` | `write`). One live code per
  notebook and level, made on demand, replaceable, pausable, like a class code.
- **Lookup** answers `{"scope":"notebook","org":"Eric's notebooks","notebook":{"title":"Recipes",
  "owner":"Eric"},"level":"read","mode":"approve",...}` (spec 15 §5.1 gains this shape).
- **Joining** with it: someone new becomes a member with no space and, once approved, a
  `person:<id>` grant at the code's level. Someone already on the server joins with their session
  (as with a second class) and only gains the grant.
- **Approval:** the owner approves each person (`mode: approve`, the default), because a code can be
  passed on. The owner may switch a code to `open` (anyone with it is let in). See §6, question 1.
- Rate limits and code checks are the class code's, unchanged.

### 3.3 Who has access

- `GET /api/v1/notebooks/<id>/people`: name, level, last seen, for `manage` only. Members do not see
  each other (04 §4 already).
- Changing a level or removing someone is the existing grants call. Removing someone raises
  `access_version`; their device's socket closes and their copy stops at what it had (fail safe:
  nothing on their device is deleted, and the app says *You no longer have access to this notebook.
  What is on this device stays here.*, already built in step 7f).
- **Stop sharing** pauses every code of the notebook and removes every grant but the owner's.

### 3.4 Moving a notebook onto the server ("Move to my server")

For a notebook that is **only on this device**, with a "Just me" account here. In this round a
notebook that syncs through a folder, a cloud folder or git is not offered the move: other devices
write to it there, and their work would not reach the server. (Built in step 8c.)

*Since 18 December 2026, a notebook in a cloud folder is offered it too* (owner: "Still allow it,
but have a confirmation popup and say they will need to manually share access again"). After the
import closes, the notebook's folder is copied (checked by hash) to the account's own folder,
`<account>/<server notebook id>.onotebook`, and this device follows the copy. The cloud folder is
left exactly as it was, so nothing others use there changes, and the cloud client and the server
never write the same logs. The question says that others need access shared again. A Drive folder
notebook and a git notebook are still not offered the move.

1. Create an empty `personal` notebook on the server with a **new id**. A local notebook's id need
   not be a UUID, and a new one cannot clash with a copy of this notebook moved from somewhere else.
2. Open the import. Send every picture first. This device's own log goes up as a **live** log from
   seq 1 (it must be whole, because this device goes on writing it); every other log goes up as an
   **imported** log (step 4e: holes allowed). A cloud client's conflict copy, a second version of a
   seq, and a line in another device's file each go up as `<device> (n)` (spec 15 §2.1), so nothing
   this device can read is left behind.
3. Close the import. `server.json` is written into the notebook's **existing folder** with the new
   epoch, `have` = the server's last position and `sent` = the own log's last seq, so the next
   connection reads nothing again.
4. **The local copy is not moved or deleted.** Only then is the `serverSync` setting written, and the
   app follows the server from then on, with the same folder on disk.

Fail safe: if any step fails, the notebook stays as it was (nothing is written on this device until
the import is closed), and the half-made server notebook goes to the server's bin.

Known edge: a device whose id is already an imported log there (one that wrote to this notebook
before it moved) is told its log was taken over when it joins, and sends nothing. Forking to a new
device id on that answer (spec 15 §7.2) is a follow-up.

### 3.5 Setting up a "Just me" server from the app

The test kit already deploys and prints the setup code. The app gains **Set up a server** under
*Server* in Add notebook (style guide §7j said it joins later): address, the one-time setup code,
your name, and the kind (Just me, School, Business). The recovery code is shown once with *I've saved
it*, as the setup page does now. Then the app joins as admin, as step 7 does in its end-to-end test.

### 3.6 The server window, and private or discoverable notebooks (owner, 19 Dec 2026)

Owner's words: *"They shouldn't automatically be added. There should be a way that once I've joined a
server (via a notebook) I am on it and can see a list of 'discoverable' notebooks, so I can create a
notebook and set it to either be private, where someone needs the code to join and it doesn't appear,
and discoverable, where anyone already on the server can join it, although the settings for request to
join still apply if set."*

- **Nothing comes onto a device by itself.** A notebook arrives on a device when that device joins it
  (a share code, a discoverable notebook) or when it is added from the server window. A device that
  joins with Add a device gets none: the server window opens so they can be picked. A class's
  notebooks still come with the class (school). The app keeps a list of the notebooks it has been told
  about (`seen` in the account file), so a notebook joined on another device waits in the window.
- **The server window** (Servers ▸ **Open**): *Your notebooks on this server*, each **On this device**
  or **Add to this device**; *Notebooks you can join*, with **Join** (anyone gets in) or **Ask to join**
  (the owner lets each person in), then *Waiting for …*. On a Just me server its owner also has **Let
  others add their own notebooks** (`personal.othersMayAdd`, off by default). **Add a device** and, for
  admins, **Updates** and **People** are its actions. The subtitle says what the person is there
  (Admin, Teacher, Student, Owner, Member, or *Shared with you* on someone's Just me server).
- **Your devices**, in the server window: each device this person is signed in with, named by the
  device itself when it joined (Settings' device name, sent as `label` with the join request,
  migration 7), with when it was last seen and **Sign out** (confirmed). *2 of 10 devices* shows the
  limit; an admin can change it there.
- **People** (admins): requests waiting to be let in (staff and class; a notebook's own requests stay
  with that notebook), the staff code on a school or business server (**Copy**, **New code**), and
  everyone on the server with their role. Making or unmaking an admin, and **Suspend**, are
  confirmed; an admin cannot change their own role here.
- **Remove from this device** (Notebook details) works for a server notebook: it waits until
  everything written on this device has reached the server, then takes the notebook off this device
  only. It stays on the server and in the server window, where **Add to this device** brings it back.
  The device's own log folder is kept. If something has not reached the server it says so and
  removes nothing.
- **Private or Discoverable**, in a notebook's Share (*Who can find it*). **Private**, the default for
  every new notebook on every kind of server, is listed nowhere and joined only with its code.
  **Discoverable** is listed to everyone already on the server, at Can view or Can edit, and asks the
  owner first unless they choose *Let people in without asking*. Back to Private stops new joins and
  keeps the people already in; Stop sharing ends it too.
- **Server:** `PUT /api/v1/notebooks/:id/discover` (the notebook's manager), `GET /api/v1/discover`
  (everyone on the server), `POST /api/v1/notebooks/:id/join` (makes the same join request a share code
  does, approved the same way). Underneath is a notebook code marked `discover` (migration 6, additive)
  that is never shown and cannot be typed or linked. On a school or business server a member may list
  a notebook only where members may share (`personal.membersMayShare`); teachers, leads and admins may.

## 4. The screens (style guide first: a new §7k before building)

- **Share** (a button in Notebook details for a notebook on a server the person manages; Secondary
  weight, `Icons.person_add_alt`, never brass):
  - two choices, **Can view** and **Can edit**, each with its code shown large in `mono` and the
    address beneath (QR left out until phones, owner 4 Dec), **Copy**;
  - **People** below: each person's name, *Can view* or *Can edit* (a dropdown), last seen, and
    **Remove** (Standard, not red: it is reversible, they can be asked again);
  - requests waiting: name and **Let in** / **Decline**;
  - **Stop sharing** (Quiet, red text only, with a confirm, because everyone loses access at once).
- **Move to my server** in Notebook details for a notebook not on a server, when a "Just me" account
  exists here. One confirm that says the notebook stays on this device too.
- **Set up a server**: a dialog like Join with a code (440 px, steps).
- **Join with a code** already handles a notebook code: the summary row shows the notebook mark in
  the notebook's colour and *Eric · Can view*.
- Word list additions (§11.2): Just me, Share, People, Can view, Can edit, Let in, Stop sharing,
  Move to my server, Set up a server, Setup code, Recovery code. All in seven languages.

## 5. Build steps and tests

| Step | What | Tests |
|---|---|---|
| 8a | Server: `personal` org kind, settings column, schema version + migration step | settings defaults per kind; an old database refuses to start rather than guessing |
| 8b | Server: notebook codes (make, lookup, join, approve), `people` list, stop sharing | permission table rows from 04 §3 for each level; a removed person's socket closes; vectors for the new lookup shape |
| 8c | App: move a notebook to my server (create, import, switch) | on copies of notebooks only: a local notebook moved, opened on a second device, identical; a failure halfway leaves it as it was |
| 8d | App: Share dialog and people list; join handles a notebook code | widget tests; the end-to-end test gains a second person who is shared Can view, cannot write, is removed |
| 8e | App: Set up a server | end-to-end from a fresh local server with no curl calls |
| 8f | Style guide §7k, word list, screenshots, design board | guard tests, goldens looked at |

The full app suite and the server suite run before each push. Nothing is deployed by Claude.

## 6. Questions for the owner (with what is built meanwhile)

1. **Does the owner approve each person who uses a share code, or does the code let them straight
   in?** Built meanwhile: approve each person, with a switch per code to let anyone with it in.
   Reason: a code passed on to someone else should not quietly give them the notebook.
2. **Can people with Can edit share it further?** Built meanwhile: no, only the owner shares
   (`manage` stays the owner's alone, as the server already enforces).

## 7. Not in this round

The web view from a link (owner: after servers work); sharing a single section or page; sharing on
school and business servers; email invitations (no mail is sent by the server); end-to-end
encryption (after the first release, agreed 4 Dec).
