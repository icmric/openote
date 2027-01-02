# Openote Server: design

**Status:** built, on Cloudflare and Docker. Documents 01 to 12 are the design from before the build, and
13 onwards are the plans and notes for each piece as it was added. For what the server does today, read
the [protocol spec](../specs/15-server-protocol.md), then the later documents. The words changed on
24 December 2026: older documents say *Just me*, *class*, *teacher* and *student* where the app now says
*Personal*, *Team*, *Team lead* and *Member* ([style guide](../05-style-guide.md) §11.2).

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
| Build plan | The order the pieces were built in | [12-build-plan.md](12-build-plan.md) | Built |
| App sync | How the app sends and receives through a server | [13-app-sync-plan.md](13-app-sync-plan.md) | Built |
| Sharing | Personal servers, and sharing one notebook with a code | [14-sharing-plan.md](14-sharing-plan.md) | Built |
| Polish | Bringing the screens up to the designs | [15-polish-plan.md](15-polish-plan.md) | Built |
| Cloudflare from the app | Setting up a server on the owner's Cloudflare account (now by signing in, not by a pasted token) | [16-cloudflare-from-the-app-plan.md](16-cloudflare-from-the-app-plan.md) | Built |
| Website guides | The help pages for servers and sharing | [17-website-guides-plan.md](17-website-guides-plan.md) | Written, not published |
| Docker | The host that runs on a person's own machine | [18-docker-plan.md](18-docker-plan.md) | Built |
| Teams in the sidebar | How a team shows in the notebooks column | [19-class-sidebar.md](19-class-sidebar.md) | Built |
| Updates | How a server moves to a newer version by itself | [20-updates.md](20-updates.md) | Built |
| Setup, joining and admin | The simpler flows of 20 December, with user stories | [21-setup-joining-admin-plan.md](21-setup-joining-admin-plan.md) | Built |
| Google and Microsoft | Signing in with an account instead of a code | [22-sign-in-with-google-and-microsoft.md](22-sign-in-with-google-and-microsoft.md) | Built |
| New admins and the log | What a new admin has to ask for, and the log nobody can change | [23-new-admin-probation.md](23-new-admin-probation.md) | Built |
| Docker from the app | Setting up a Docker server without a terminal | [24-docker-from-the-app.md](24-docker-from-the-app.md) | Built |
| Email alerts | Emails to admins through their own mailbox | [25-email-alerts.md](25-email-alerts.md) | Built |
| Web sharing links | Reading a shared notebook in a browser | [27-web-sharing-links.md](27-web-sharing-links.md) | Built |
| Your devices | How a person's devices know each other | [28-your-devices.md](28-your-devices.md) | Built; other servers off in releases |
| Adding to the server | The baseline, the rules for steps, and the order to add a feature in | [29-adding-to-the-server.md](29-adding-to-the-server.md) | Written 30 Dec |
| Roles | What a role can do and open, who gets one, and what the server refuses | [30-roles.md](30-roles.md) | Built 2 Jan |
| Managing in a browser | Signing in on the web, what needs a passkey, and what stays in the app | [31-managing-in-a-browser.md](31-managing-in-a-browser.md) | Built 2 Jan |

**Out of scope in documents 01 to 12, on purpose:** the class features (To do, hand-in, marking, groups, follow me,
scaffolds, writing history) and share links. Their data and messages were reserved in 02 and 03 so nothing had to
be reshaped later. Share links and hand-outs have been built since.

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
