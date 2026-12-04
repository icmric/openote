# 14. "Just me" servers and sharing a notebook: the plan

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
  `devices.max` 5, and no classes or teams (the app shows no space screens for this kind).
- The person who sets it up is its admin, as now. Everyone they share with joins as a **member**
  with no space: they see only what was shared with them (04 §3 already holds for this).
- **Schema:** the `org.kind` CHECK widens. The org database is created from `schema.ts` and has no
  migrations yet; a server set up before this change (only the owner's local test so far) is
  started fresh. A schema version and a migration step are added now anyway (`PRAGMA user_version`),
  because the next change will need them and a real server must never be started fresh.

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

For a notebook that is only on this device (or in a cloud folder), with a "Just me" account here:

1. Create an empty `personal` notebook with the **same notebook id** (manifest.notebookId).
2. Import every log as it is (step 4e: holes allowed, `imported` marks), files first.
3. Close the import; the server notebook is now the notebook's sync.
4. **The local copy is not moved or deleted.** The notebook's setting `serverSync` is set, so the
   app follows the server from then on, with the same folder on disk (the inbox already writes into
   any log folder). A notebook that was also in a cloud folder keeps that folder as a backup copy
   only: two syncs at once are not offered.

Fail safe: if any step fails, the notebook stays as it was (no setting written until import is done),
and the half-made server notebook is moved to the server's bin.

### 3.5 Setting up a "Just me" server from the app

The test kit already deploys and prints the setup code. The app gains **Set up a server** under
*Server* in Add notebook (style guide §7j said it joins later): address, the one-time setup code,
your name, and the kind (Just me, School, Business). The recovery code is shown once with *I've saved
it*, as the setup page does now. Then the app joins as admin, as step 7 does in its end-to-end test.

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
