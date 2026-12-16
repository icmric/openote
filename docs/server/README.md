# Openote Server: design

**Status:** design draft, 4 December 2026. **Nothing is built and nothing here is code.** This folder
turns the feature plan ([server-plan.md](../planning/server-plan.md), which says *what* the server does
for schools and businesses) into a design detailed enough to build from: the stored data, the messages
between app and server, how a server is set up, run and managed, and every screen a person meets.

Where this folder and the plan disagree, this folder is newer; each such change is listed in
[§ Changes to the plan](#changes-to-the-plan) so it can be agreed or reversed. Questions still open
for the owner are in [08-open-questions.md](08-open-questions.md).

## What a server design has to cover

| Area | The question it answers | Document | State |
|---|---|---|---|
| Concepts | What the things are, in one vocabulary, and how a class in the app maps to what the server stores | [01-concepts.md](01-concepts.md) | Draft |
| Data | Every record the server stores, its fields, ids, invariants, and where it lives on each host | [02-data-model.md](02-data-model.md) | Draft |
| Protocol | Every message between app and server: signing in, syncing a notebook, files, live presence, errors, versions | [03-protocol.md](03-protocol.md) | Draft (becomes spec 15) |
| Permissions | Who may do what, as one table the server enforces | [04-permissions.md](04-permissions.md) | Draft |
| Setup, running, updates | Installing on Cloudflare and Docker, the first-run page, updates, backups, monitoring, recovery, moving, removing | [05-operations.md](05-operations.md) | Draft |
| The app's side | How the app talks to a server without changing how it stores notebooks; what it keeps locally; offline | [06-app-integration.md](06-app-integration.md) | Draft |
| Screens | Every screen, on the server and in the app, with its words and its states | [07-screens.md](07-screens.md) + [mockups](mockups/) | Draft |
| Open questions | What only the owner can decide | [08-open-questions.md](08-open-questions.md) | Answered 4 Dec |
| Implementation | Generic hosting, efficiency budgets, code layout, phases and what "done" means | [09-implementation-plan.md](09-implementation-plan.md) | Plan |
| Security | Threats, controls, checks per phase, what is left over | [10-security-plan.md](10-security-plan.md) | Plan |
| End-to-end encryption | How big a job it is, and when | [11-end-to-end-encryption.md](11-end-to-end-encryption.md) | Later (after first release) |
| Build plan | The order of the next pieces, Cloudflare first, and how work goes on while the owner is away | [12-build-plan.md](12-build-plan.md) | Building |

**Out of scope here, on purpose:** the class features (To do, hand-in, marking, groups, follow me,
scaffolds, writing history) and share links. Their data and messages are reserved in 02 and 03 so
nothing has to be reshaped later, but their screens are a separate design round once this core is
agreed. They are plan §11 steps 6 to 9; this folder is steps 1, 3 and 4.

## Reading order

1. [01-concepts.md](01-concepts.md): ten minutes, and everything else uses its words.
2. [07-screens.md](07-screens.md) with the [mockups](mockups/): what people see.
3. [05-operations.md](05-operations.md): what the person running it does.
4. [02-data-model.md](02-data-model.md), [03-protocol.md](03-protocol.md),
   [04-permissions.md](04-permissions.md), [06-app-integration.md](06-app-integration.md): for building.

## Settled inputs this design rests on

- **The op format is settled** ([ADR-0009](../adr/ADR-0009-op-format-phase-2.md), accepted 3 December
  and built in S9): no envelope bump; the device whose edit was hidden writes the repair; a late edit
  after a purge goes to the recycle bin; formats older devices cannot read are written only once
  every writing device says it reads them. The server carries batches it never opens:
  `{device, firstSeq, lastSeq, keyId, nonce, bytes}`.
- **`(device, seq)` is the sync contract** (`app/lib/sync/op_source.dart`). A server is a third
  `OpSource`, beside folders and git. It must hold back an op until every earlier seq of its device is
  there, keep two different ops under one `(device, seq)` as two records, and refuse an append that
  does not follow on from the last seq it holds (sync-core-progress.md, "Server concerns").
- **Remote changes reach an open page only through the pull pipeline** (S4, `PageWriteThrough`), never
  by rewriting the working file.
- **The notebook folder layout** (spec 10 §2): `ops/<device>.oplog`, `devices/<id>.json`,
  `blobs/<sha256>.blob`, `media/<name>`, `manifest.json`. The app keeps this layout locally for a
  server notebook too, so the rest of the app does not change (06).

## Changes to the plan

Made while designing, each for a reason given where it is made. To be agreed:

1. **The Organisation area is its own window, not a pane of Settings** (07 §3). Settings is a fixed
   620 × 380 dialog; a list of 800 people with approvals does not fit in it. It opens from Settings ▸
   Connections and from the sidebar, and is built like Notebooks (two panes, style guide §7i).
2. **A notebook-wide position number** (`pos`) is the resume point, not per-log byte offsets (02 §4,
   03 §5). One number per notebook survives sealing, erasure and imported conflict copies, and makes
   "what have I missed?" one comparison.
3. **One live connection per open server notebook** (03 §2), which is what one actor per notebook
   needs on Cloudflare. A class is four or five connections, not one.
4. **Batches are compressed by the app before sending** (`codec`, 03 §5), so compression keeps
   working once batches are encrypted (compress first, then encrypt).
5. **A person's own private notebooks can sync through the server**, with history, within limits the
   school sets, and can be switched off (agreed 4 Dec). The plan only covered shared notebooks.
6. **Everyone can use 2 devices** (agreed 4 Dec); the plan had one per student.
7. **Joining needs the server address the first time** (03 §3.0): there is no central server to look a
   code up in. Links carry it.
