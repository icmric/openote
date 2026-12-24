# 07. Screens

Every screen the server brings, on the server and in the app. Drawn in
[mockups/server-screens.html](mockups/server-screens.html) in the app's own tokens; a picture of each
is beside it in [mockups/](mockups/) (`A1.png` and so on), and the whole board in light and dark is
`all-screens-light.png` / `all-screens-dark.png`.

**Before any of these is built**, the style guide gets the new looks first (CLAUDE.md): the
Organisation window (§3), space headings in the sidebar (§2), and the join flow. New words go into
the word list (§11.2) with their seven translations at build time: *Server*, *Organisation*, *Class*,
*Team*, *Join with a code*, *Request*, *Approve*, *Erase*, *Revoke*, *Recovery code*.

## 1. Joining (everyone)

| Id | Screen | What it is for | Notes |
|---|---|---|---|
| A1 | **Add notebook** menu | Two new items under a *Server* heading: **Join with a code**, **Set up a server** | Notebooks ▸ Add notebook (style guide §7i). Joining is adding notebooks, so it lives where notebooks are added |
| A2 | **Join with a code** | Type the server address and the 8-character code | The address only the first time; after that the servers this device is on are offered, and the code goes only to the one chosen. A link fills in both. Accepts any case, with or without the dash |
| A3 | **Join “class”** | The server says what the code joins; the person gives their name (and student ID if the school asks) | Shows the school, the class and its teacher, so nobody joins the wrong thing. Says where the notes are kept |
| A4 | **Waiting for teacher** | After *Ask to join*, when approval is needed | Can be closed; the app keeps asking and tells them when they're in. *Withdraw request* is Quiet |
| A5 | **Join as the same person?** | A device already signed in to this server joins another class | *Someone else* is for shared lab devices |
| — | Joined | Not a screen: the dialog closes, the class appears in the sidebar, a notice says *Joined “Year 10 Physics”* | As Merge does (style guide §7a.3): done is not a screen |
| — | Declined | A notice: *Ms Patel didn't let you in to “Year 10 Physics”.* | Nothing else changes |

## 2. In the notebook

| Id | Screen | What it is for |
|---|---|---|
| A6 | **Sidebar** | Notebooks under a space use the app's own notebook mark (`NotebookIconPainter`) and sections the open ring (`SectionRingPainter`), as everywhere else (owner, 4 Dec). A space is a heading (its colour, the class mark, a small server mark) above its notebooks. Students see *Class material* (locked), *My work*, *Shared*, their groups. Teachers see *Class material*, *Shared*, *Students* (folded, one row each), *Groups*. 01 §4 |
| A7 | **Status bar** | The sync dot's server states, and why a notebook is read-only |
| — | Heading ⋮ menu | Teachers: *Manage class*, *Show code*, *New group*, *Archive class*, *Move class to recycle bin* (red, last). Students: *Remove from this device* (plan §6.11) |
| — | Notebook details | *Where it lives* says *On “Riverside High School”* and the person's level (*Can edit*, *Can view*) |
| — | Settings ▸ Connections | One row per server account: name, server, role. *Organisation* (admins), *Devices*, *Sign out* |
| A8 | **Add a device** | On a device already signed in: the address and a one-time code (15 minutes) to type on the new device. No approval. Says how many of the 2 devices are used |
| A9 | **Sign-in code** | Made by an admin (or a student's teacher) for someone with no device to hand: one time, 24 hours. Warns which device will be signed out if they are at 2 |

## 3. The Organisation window (admins)

Its own window, like Notebooks (README change 1). A rail on the left; the work on the right; *Close*
at the foot. Width 880, height up to 60% of the window, with the content scrolling (§7a.3).

| Id | Pane | Holds |
|---|---|---|
| B1 | **Overview** | Working or not; anything waiting (requests, warnings, B7); people, classes, devices connected, version; storage as one bar with a legend (§3.8: pages ink, files fern, videos brass, the track grey); last backup; update state |
| B2 | **People** | Search and filter by role; a list and a details pane: role (segmented), student ID, classes, storage, devices with *Revoke*, then *Suspend*, *Sign-in code*, *Export data*, and *Erase person* (Standard red, right). *Import student IDs* |
| B3 | **Requests** | Staff requests and class requests, each with *Approve* (Secondary) and *Decline* (Quiet). A request not on the student list is flagged with the closest match. *Approve all students on the list* |
| — | **Classes** | Every space: name, teachers, members, last used, state. Details: *Hand over*, *Add teacher*, *Archive*, *Move to recycle bin*. An admin sees settings and members, not pages (04 §2) |
| — | **Storage** | Use by person, class and notebook, sorted largest first, against limits |
| B4 | **Settings** | Name, time zone, kind; joining; privacy; storage limits. Switch rows (§7a.2) |
| B5 | **Updates** | Automatic updates and the time; the version and its history; backups (Docker); *Move server*, *Sign everyone out*, *Remove this server* (red) |
| — | **Activity** | The audit list: who did what, when. No content |
| B6 | Erase a person | Two choices (owner, 4 Dec): **Everything** (chosen first, what most requests need) or **Name only** (the account and name go, their work stays as *Former student*). Says what others lose under Everything (boxes only that person made) and what stays in backups; type the name to confirm |
| — | **Move server** (from B5) | Steps as 05 §8.2: the new address and its move code; copying, with progress, while everyone keeps working; *Switch* when caught up (a second admin agrees, 10 §3.3); then a list of devices not yet moved. Not drawn yet |
| — | **Change address** (Settings ▸ Connections) | For a server that is gone and was rebuilt at a new address (05 §8.3): type the new address; the app checks it is the same organisation |
| B7 | Warnings | At the top of Overview when they apply: free-plan limit, a failed backup, a waiting update, recovery used |

A **business** server shows the same window with its words (*Teams*, *Owners*, *Members*) and no
student ID controls (plan §1).

## 4. A class (its teachers)

| Id | Screen | Holds |
|---|---|---|
| C1 | **Manage class: Students** | Members with ID and when they last opened the class (*not opened yet* is useful itself, plan §6.2); requests waiting; ⋮ per student: *Nickname*, *Remove from class*; *Add by student ID* |
| — | Manage class: Teachers | Co-teachers, *Add teacher*, *Hand over* |
| C2 | **Manage class: Joining** | The code with *Show code* and *Copy link*; *Ask me to approve* or *Anyone with the code* (choice cards); the code on or paused; *Make a new code* |
| — | Manage class: Class | Name, colour, *Students see each other's work* (if the school allows), archive |
| C3 | **Show code** | The server address and the code, large enough to read across a classroom, and *Copy link* for sending the link in a message. **No QR code in this release** (owner, 4 Dec): most devices can't scan one, and it would suggest a phone version. It comes back with mobile support. *Pause code*, *Copy link*, *Done* |

## 5. Setting up a server

| Id | Screen | Holds |
|---|---|---|
| D1 | **Set up a server** | Cloudflare (easiest) or your own machine (Docker, opens the guide). One honest line on who can read stored notes |
| D2 | **Connect your Cloudflare account** | Open Cloudflare with the permissions ticked; paste the key; the app checks it at once and names the account |
| D3 | **Setting up your server** | Each step as it happens; a failed step says which and offers *Try again*, carrying on from there (05 §2) |
| S1 | **Setup page** (server) | Organisation kind, name, time zone, updates, the first admin's name, the recovery code (must be saved), *Finish*. Then *Open in Openote* |

## 6. The server's own pages

Plain pages served by the server, in the organisation's language, in Openote's tokens. No sign-in
except where said.

| Id | Page | Holds |
|---|---|---|
| S1 | `/setup` | Above. Only during setup, only with the setup token or code |
| S2 | `/j/<token>` | A join link opened in a browser: *Open in Openote*, *Get Openote*, and the code to type |
| S3 | `/status` | Working or not, version, last update. Nothing else |
| S3 | `/recover` | The recovery code, then a one-time admin join code (05 §7) |
| — | Moved | Any page of a moved server: *This server has moved to …* with the link |

## 7. Not drawn yet

Class features (To do, requests, hand-in, class view, review, comments, groups, follow me, view as
student, writing history), scaffolds and share links: their own design round, after this one is
agreed (README, "Out of scope").
