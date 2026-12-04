# Openote Server: plan

**Status:** draft for discussion, 2 December 2026. Nothing is built. Background research (OneNote
Class Notebook, other shared-notebook products, share links) is in
[server-research.md](server-research.md). This builds on benschi11's design (ADR-0009 to 0011 and
protocol spec 15, on [their fork](https://github.com/benschi11/openote/blob/feature/server-docu/docs/planning/school-server.md));
§12 lists what it keeps and what it changes.

**The detailed design** (data, protocol, permissions, setup and running, the app's side, screens) is in
[docs/server/](../server/README.md), draft of 4 December 2026. Where they differ, that folder is newer.

## 1. What it is

An optional server that lets an organisation share Openote notebooks between its people: one server
per school or business, set up once, that people join with a code. It is built first for schools,
sharing between teachers and students, and works for a business as well. Openote without it stays
exactly as it is today.

Principles:

- **The app stays local-first.** Every change is saved on the device first; the server is another way
  for changes to travel, like a shared folder. Nobody waits on the server to type, and work continues
  offline.
- **The server passes notes along without reading them.** It stores each device's change log as
  opaque bytes and enforces who may read and write each notebook. It never opens a page. This is not
  end-to-end encryption: data is encrypted on the way (HTTPS) and at rest by the host, but whoever runs
  the server could read it with effort, as with any shared drive. The guides say so. End-to-end
  encryption is not built now, but nothing may rule it out later (§3, "Ready for end-to-end
  encryption").
- **Permissions are enforced by the server**, by never sending data to someone who may not see it and
  refusing writes they may not make. What the app shows is convenience, not protection.
- **Nothing is ever lost.** Content in a notebook is never silently dropped, by a conflict, a
  deletion, a move between storage, or a failed upload.
- **Simple enough for a non-technical person to set up**, with clear guides; realistically used by
  school IT teams and confident teachers.
- **One codebase** for both ways of hosting it.

### Schools and businesses

One product with one set of features. The setup page asks what kind of organisation it is, and the
choice sets the **words** people see and the **defaults**; it changes nothing underneath, and an admin
can change any default later. Schools stay the lead case: the guides, the screenshots and the rest of
this plan are written for them, so a school reading it sees itself first.

Underneath, everything has a neutral name: an **organisation** with **members**; a **space** (a class,
or a team) that some members **lead**; **shared notebooks** in it; **requests** with due dates;
**submitting** work for feedback; **templates**. The app shows these words:

| Underneath | School | Business |
|---|---|---|
| Space | Class | Team |
| Leads a space | Teacher | Owner |
| Member of a space | Student | Member |
| Space notebook | Class notebook | Team notebook |
| Submit | Hand in | Submit for review |
| Template | Scaffold | Template |

The defaults that differ:

| | School | Business |
|---|---|---|
| Who makes spaces | Teachers | Owners; an admin can let any member make a team |
| Who leads a space | One teacher, who can add co-teachers | Several owners from the start, and an admin can hand a space to someone else when its owner leaves |
| Suggested layout for a new space | Class: teacher's material, each student's own part, shared and group pages, To do | Team: shared pages everyone edits, with optional private pages per member |
| Members see each other's work | No (§5) | Yes; a space can be made private |
| Seeing others' cursors | The teacher's only | Everyone's |
| Moving between spaces | People belong to the classes they joined | Members can be in many teams, and pages and notebooks move or link between teams |
| Submitting | On: requests, hand-in, marking | Off by default; comments and feedback stay, and a space can switch it on (reports, onboarding work) |
| Student IDs, CSV checks | Available | Hidden |
| Follow me | On | On, for presenting in meetings |
| Writing history for the lead | On (§6.9) | Off; the page's own history is enough |

Clubs, tutoring groups and the like choose whichever of the two fits; there is no third kind.

None of this needs a second design. Seeing everyone's cursors and members seeing each other's work
were already planned as switches (§6.6, §5); a business server just starts with them on. The one
real addition is **several owners per space with a hand-over**, which the people model below builds
in from the start.

## 2. Hosting and setup

Two ways, one program:

| | Cloudflare | Docker |
|---|---|---|
| Best for | Someone on their own who wants it working today | An IT team that runs servers, or data that must stay on the school's own equipment |
| Needs | A Cloudflare account just for this, made with an organisation email address rather than a person's, so it outlives whoever set it up | An always-on machine with an SSD, a domain name, and ports 80/443 open or a Cloudflare Tunnel |
| HTTPS | Automatic | Caddy, included in the Compose file |

**Cloudflare setup, from the Openote app** (no GitHub account, no command line):

1. Make a Cloudflare account.
2. In Openote: **Set up a server**, then **Cloudflare**. The app opens Cloudflare's page for a new
   access key with the right permissions already ticked
   ([token template links](https://developers.cloudflare.com/fundamentals/api/how-to/account-owned-token-template));
   the person creates it and pastes it into Openote.
3. Openote downloads the signed server release, checks its signature, and uploads it with its storage
   through Cloudflare's API.
4. The setup page opens: name the organisation, choose **School** or **Business**, make the admin
   account, save the recovery code, the **Update automatically** tick box (ticked by default), and
   the time updates install (midnight by default, in the organisation's time zone).

(Cloudflare's own "Deploy" button was ruled out: it needs a GitHub account and leaves updates to be
done by hand.)

**Docker setup:** `docker compose up -d` with our Compose file, then the same setup page.

**Guides:** one per path, with screenshots, a time estimate, what you need before you start, and how
to check it worked; tested on a fresh account and a fresh machine by someone who has never done it.

**Known limits to state in the guides:**

- On Cloudflare, data is subject to Cloudflare's privacy policy and terms; Openote is not affiliated
  with Cloudflare and makes no guarantees about it. Cloudflare can be asked to keep data in a region,
  but there is no Australia-only guarantee. Anyone who must keep data in a given country uses Docker.
- Cloudflare's file storage (R2) may need a payment method on the account even within its free
  allowance (to confirm). If so, small setups can keep files in the notebook's own storage instead.
- Some school web filters block `workers.dev` addresses; the guide shows how to use the school's own
  domain.
- **Docker backups are the school's.** Copying the data folder while the server runs can catch a
  database mid-write, so the server writes a consistent backup itself each night (SQLite's backup
  call) into a folder the school's backup picks up, and the Organisation area shows when it last did.

### Updates install themselves

Updates will be rare and mostly security fixes, so they must arrive without anyone acting:

1. Once a day the server checks the project's GitHub releases, and installs what it finds at the time
   chosen at setup, when a restart disturbs nobody.
2. It downloads the new version and checks its **signature** against public keys built into it. A file
   that fails is never installed.
3. It installs, checks the new version starts and answers, and **rolls back** if not.
4. The Organisation area in the app, and the status page, show what happened. Unticking **Update automatically** means updating only when
   the admin chooses.

**Urgent security fixes do not wait.** A release can be marked urgent when it closes a serious
security hole. With automatic updates on, an urgent release installs as soon as it has been checked,
whatever the time; everything else waits for the chosen time. The Organisation area says when a fix
was installed early and why. Urgent releases are kept for real emergencies, so the chosen time holds
almost always.

- **Cloudflare:** the server uploads the new version through Cloudflare's API with the access key from
  setup, kept as a secret; Cloudflare keeps earlier versions for rollback.
- **Docker:** the container runs a small launcher, which runs the newest verified server program kept
  in the data folder. No access to Docker itself is needed (that would be a large security risk). The
  container's base image still needs an occasional `docker compose pull`, which the Organisation area
  reminds about.

**App and server versions.** Each side states the protocol version it speaks. The server names a
minimum app version (older apps are asked to update); an app newer than its server keeps working with
what that server offers and tells an admin the server is behind, which only happens when automatic
updates are off.

**Signing** is already in place: releases carry `SHA256SUMS` and an Ed25519 signature over it, made in
a GitHub environment that needs the maintainer's approval. A spare key's public half is built in from
the start so a compromised key can be replaced. Details and the key-loss procedure:
[packaging/signing/README.md](../../packaging/signing/README.md).

## 3. Architecture

### One TypeScript server, built two ways

The server is written once, in **TypeScript**, and runs natively on Cloudflare Workers and on Node in
Docker. Only storage differs. Why TypeScript:

- It is the only language native to both Cloudflare and Docker hosting. .NET does not run on
  Cloudflare at all; Rust runs there as WebAssembly, larger and slower to start than JavaScript; Dart
  support is experimental.
- At the sizes that matter (tens to a few hundred people working at once) the server mostly waits on
  storage and the network, so the language makes no difference anyone would notice. Real-time feel is
  decided by network delay (20 to 100 ms), not the server's fraction of a millisecond.
- It runs on AWS, Azure and Google Cloud (containers or VMs), and can be built into a single `.exe` for
  Windows Server without Docker later.
- If the server ever needs to read pages (it does not now), `onote_core` (Rust) can be compiled to
  WebAssembly and called from TypeScript.

### One actor per notebook

The server is organised as **one actor per server notebook**: a single process that owns that
notebook's logs and handles its requests in order.

- **Cloudflare:** each notebook is a Durable Object with its own SQLite; files in R2; the school's
  people, classes and hand-in records in separate objects.
- **Docker:** each notebook is a task inside one Node process, with its own SQLite file; files in a
  folder. The first version is one process, which the capacity estimates below put at about 1,000
  students writing at once. Nothing assumes one process holds everything, so several processes (each
  owning some notebooks, with a small router in front) can come later if a school needs them.

One shared test suite runs against both builds; a release cannot ship unless both pass.

**Not tied to Durable Objects.** All the logic (permissions, logs, sealing, the live channel, joining,
requests) is written once as plain TypeScript against five small interfaces, and each host supplies
them:

| Interface | Cloudflare | Node (Docker) |
|---|---|---|
| Find a notebook's actor, and run its requests one at a time | A Durable Object per notebook | An object per notebook in a map, with a queue |
| Its database | The Durable Object's SQLite | A SQLite file per notebook |
| Files | R2 | A folder |
| Live connections (WebSockets) | Hibernatable WebSockets, so idle notebooks cost nothing | Held by the Node process (`ws`) |
| Timers | Durable Object alarms | `setTimeout` |

On Docker the live channel is simpler than on Cloudflare: every connection to a notebook is held by
the one process that owns it, so a pointer update goes straight from one socket to the others in
memory, with nothing in between. If several processes come later, the router sends each connection
to the process that owns its notebook, so that stays true.

Another host is one of two things. Anything that runs a container (AWS, Azure, Google Cloud, Fly.io,
a school's own server) runs the Docker build unchanged. A host with its own actor service is a third
set of the same five pieces, a few hundred lines, with the shared tests saying whether it is right.
Only a host with neither (serverless functions alone, such as AWS Lambda) would need a different
design, and it is not worth one.

**Ready for several processes.** The first Docker version is one process, which is far more than a
school needs (OneNote's class notebooks stop at a few hundred people); a slow disk or the network would
limit a server before the process did. Growing to several later is a contained job, perhaps a week or
two, as long as these hold from the start:

- Notebooks share nothing in memory. Anything one notebook needs from another, or from the
  organisation's records, goes through the five interfaces, never a shared variable.
- The organisation's own records (people, spaces, class statuses) live in their own actors, the way
  they already do on Cloudflare, so they can sit in one process while notebooks spread over others.
- Sessions are signed tokens any process can check, so no process keeps a list of who is signed in.

The later work is then a small router that sends each notebook's connections to the process that
owns it, and a way to move a notebook between processes. The shared test suite runs against a
two-process build at that point.

**Ready for end-to-end encryption.** Not built now. To keep it possible without converting stored data
later:

- Every batch of changes travels and is stored in an envelope with room for a key id and a nonce,
  empty for now. The server never looks inside a batch, so it needs no change when batches are
  encrypted.
- Files are stored and fetched by an id the app gives, not by the server hashing their contents, so
  encrypted files work the same way.
- Each device already has its own key pair from joining. That is what a notebook key would later be
  locked to, one copy per member's device, stored by the server without it being able to open them.
- Nothing on the server (search, previews, checks) may come to depend on reading content.

The hard part, left for its own design, is recovery: if every device holding a notebook's key is lost,
nobody can read it, so the organisation would keep a recovery key. Removing someone means a new key
for what is written afterwards.

**What a "class notebook" is underneath.** Teachers and students see one class notebook. On the
server it is several notebooks (the teacher's material, one per student, shared and group pages),
because permissions attach to whole notebooks and students must not receive each other's work. This
also spreads the load: a class of 30 working at once is about 30 separate actors.

### Storing logs efficiently

- **One row per batch, not per change.** The app sends a batch of changes every couple of seconds
  while someone writes; the server relays it to others at once and writes to its database at most
  every 5 seconds or 64 KB. The app keeps every change until the server confirms it is written and
  resends anything unconfirmed after reconnecting, so grouping loses nothing.
- **Sealing old bytes into files (Cloudflare).** Once a device's log has grown by about 1 MB, the
  Durable Object writes those bytes, unchanged and compressed, to a file in R2 and deletes the rows.
  Joining reads the sealed files from R2 and the recent part from the database. Cheaper storage, free
  downloads, and no notebook nears the per-object size limit. Offsets stay valid because the log is
  unchanged byte for byte. Safe-move rules, each proven by a test that stops the move at every step:
  1. Write the file under its content hash, read it back, check the hash.
  2. Only then, in one database transaction, record where those bytes now live and delete the rows.
  3. A crash between the two leaves a spare file and the rows intact; a cleaner removes unreferenced
     files after a day.
  4. A reader mid-move gets either the rows or the file, never a gap.
  5. The newest part of each log is never sealed.
- **Range requests (to consider, probably not needed).** R2 supports HTTP range requests, so a reader
  could fetch only the part of a sealed log it is missing (from its last known offset) instead of the
  whole file. Because sealed bytes are unchanged and offsets stay valid, this fits the design without
  changes, and it could help with joining late, resuming, and updates. Not planned for the first
  build: sealed files are about 1 MB, so whole-file reads are cheap. To investigate: whether range
  requests are also worth using outside R2 (the Docker folder, update downloads, large files and
  pictures, resuming an interrupted download).
- **Sealing is not compaction.** Compaction (dropping old detail from history) is a separate, later
  decision; see §6.10.
- **Docker** keeps each log as a file on disk; none of the above is needed there.

### Capacity

Estimates from the parts, to be proven by the load tests below:

- **Docker, one Node process:** 800 students writing at once is roughly 300 writes and 300 to 600 reads
  a second, about half of one core. Noticeable slowing (server delay past ~50 ms) is estimated at
  **1,500 to 2,000 students actively writing at once** on one fast core with an SSD, or about **1,000
  with headroom on a 2-core, 4 GB machine**. Beyond that, several processes. The weak spot is a slow
  disk (an old NAS), not the language.
- **Cloudflare:** notebooks spread over Cloudflare's machines by themselves; there is no single server
  to fill. One server notebook slows at around 1,000 messages a second, which is roughly **300 to 400
  people actively writing in the same server notebook**. The hardest case is one page a whole lecture
  types into at once.
- **Busy notebooks slow down gracefully:** the server tells apps how often to send, every couple of
  seconds normally and every 5 seconds or so when busy, so the edge is a slope, not a cliff.

### Not wasting resources

- **Notebooks sleep when quiet.** On Cloudflare a Durable Object that can sleep is not billed for time,
  and its connections stay open. So timers in a notebook are used sparingly, only for syncing and
  critical work and only while work is pending, and no outgoing connection is held open.
- **Docker** opens a notebook on first use, closes it after about 10 minutes idle, caps how many are
  open at once, and gives each a small memory budget.
- **Storage limits per person.** An admin sets how much each person may store and the largest file,
  for everyone, for a role, or for one person (defaults: 1 GB a student, 10 GB a teacher, 200 MB a
  file; an admin can raise, lower or remove any of them). The app says so before uploading
  something too large, and the Organisation area shows who uses what. Without a limit, one student's
  videos could fill a free Cloudflare account or a school's disk.
- **Apps connect only to notebooks they have open.**
- **Changes travel over the live connection**, not as separate web requests (on Cloudflare that is
  about one fortieth of the cost).
- **No central bottleneck:** sessions are signed tokens a notebook checks itself, and each notebook
  keeps its own copy of who may use it.
- **Things that span a class** (statuses for the class view) live in one place per class, not gathered
  from 30 notebooks each time.
- **Location:** the setup records the school's region and the server asks Cloudflare to create objects
  there.

### Reconnecting and the optimistic app

- **Optimistic by default:** the app lets people keep working and assumes the connection will return.
  It says "not connected" only after about 15 seconds without one.
- **Resume, do not start again:** on reconnecting the app sends "I have up to here in each log" and
  receives only what is missing.
- **Reconnect fast, then back off,** with a random spread so a class (or a whole school after a server
  update) does not reconnect in the same instant.
- **The server sets the pace when busy:** "try again in N seconds"; resumes go before first
  downloads; limits per person and per address.
- **Small on the wire:** compressed messages, files fetched only when shown and a few at a time,
  newest changes first.
- **Conflicts with defined answers:** two people typing in the same text box show both versions where
  they clash, rather than one silently winning; an edit to a box someone else deleted brings the box
  back, marked, so the edit is not lost. Both have tests with one device offline.

### Load tests

Before classes are built, against both builds:

| Scenario | Shape |
|---|---|
| Start of year | 1,000 students joining across 20 to 50 classes within minutes |
| Busy | 1,000 connections across about 50 class notebooks, most writing |
| Quiet | 1,000 connected, few writing; idle should cost almost nothing |
| One huge class | 400 students, each in their own part, then all on one shared page |
| Bad networks | Slow, lossy, dropping connections |
| Restart | Server stopped mid-test; on Cloudflare, a new version deployed |

Pass mark: server delay under 50 ms for 99 messages in 100 on a 2-core, 4 GB Docker machine; nothing
lost; reconnecting unnoticeable. Measured Cloudflare cost per scenario goes into the cost guide (§9).

### To review before building

Every optimisation above is to be reviewed and refined with measurements before building: sleeping
and timers, write grouping, changes over the live connection, sealing and compression, notification
rates and the busy-notebook send rate, presence messages, file storage, history size, Docker's idle
handling and multi-process, and a cost calculator for the docs.

## 4. People and joining

**Roles:**

- **Admin.** The first is made on the setup page, usually someone in IT; they can make others.
  Admins approve staff, make spaces and hand them over, set organisation-wide options, handle
  erasure, and see every space's settings (not its pages, unless they are also in it).
- **Lead** (teacher, or team owner). Joins with the organisation's staff code and is approved by an
  admin. Makes spaces, runs their codes and settings, and can add other leads to a space. In a school,
  teachers can share material between their classes and with each other.
- **Member** (student, or team member). Joins a space with its code, or is added by a lead or admin.

A relief teacher is added to a class as a co-teacher and removed afterwards. There are no parent or
outside guest accounts in the first version; share links (§8) cover read-only showing.

**Run from inside Openote.** All of it is done in the app: an **Organisation** area appears in
Settings for admins only, and a lead's controls sit in the space itself. There is no separate admin
website to learn. That is the norm for self-hosted single products (Mattermost's System Console,
Nextcloud's and Discourse's admin pages all live in the app people already use); a separate console
is what suites like Google Workspace or Microsoft 365 need, because they run many products. The server
itself has only the setup page, a status page (version, health, last update) for IT, and:

- **Recovery** for the one case the app cannot handle, every admin's device lost: the recovery code
  from setup, entered on the server's own page, makes a new admin. Docker also has a command for it.
- **Moving the organisation** between Cloudflare and Docker, or to a new address. The export holds
  everything: people, devices' public keys, spaces, settings, every log, file and hand-in. The new
  server imports it, and the old one is switched to **Moved**, answering every app with the new
  address; each app moves over by itself and its devices stay signed in. The old server is kept
  running in that state until the Organisation area shows every device has moved.

**No passwords and no single sign-on.** When someone joins, their device makes a secret key; once
approved, the device proves who it is by itself, like an app that stays signed in. Single sign-on is
left out because it needs each school to approve an app registration on their side.

**Joining a class:**

1. The teacher shows the class's **code, link and QR code**.
2. The student opens the link or types the code. Without Openote installed, the page offers the
   download and keeps the code.
3. The student enters their name (and anything the admin requires, below) and asks to join.
4. Depending on the class's setting: **Ask me to approve** (default), or **Anyone with the code**
   (for large classes; optionally closing after a date or a number of people).

Teachers can pause the code, make a new one, switch the setting, rename, remove and merge students,
and give a student a **class nickname** (their own name stays one click away).

Codes are 8 characters from letters and digits that cannot be confused (no O and 0, no I and 1),
so they cannot be guessed within the rate limits; links and QR codes carry a longer token.

**One person across the school.** A device already known to the server, opening another class's
code, asks "Join as Sam?".

**School identifiers.** An admin can require a **student ID** with a pattern (numbers only, exactly 7
digits, and so on) and optionally an **email**. An ID belongs to one account only. With an imported
CSV of IDs and names, mismatches are flagged beside the closest match, and the admin can accept
suggested matches in bulk. Teachers can then **add students to a class by ID**, with no code. IDs and
emails are seen by teachers and admins only.

**Devices.** One device per student in the first version. The back end is built for more: a person
has a list of devices, each with its own key, log and session, revocable one at a time. Later, **Add
a device** (a one-time code from a device already in, no new approval) and **New sign-in code** from
the teacher if every device is lost. On shared lab devices, signing out removes that person's server
notebooks from the device.

**Notebooks on the server.** A personal notebook goes onto the server with **Share with the
organisation**, choosing where it goes. It is uploaded as **current pages only**, like a hand-in,
because its history holds deleted drafts that others would otherwise receive. History on the server
starts at that moment. The owner's own device keeps the older history locally, and nothing older is
needed anywhere else: others have no need to see how the pages looked before they were shared. The same applies when a page or notebook moves from one space to
another (a business moving work between teams): the destination gets the current pages, the source
keeps its history, and the original goes to the source's 7-day bin. **Linking** a page into another
team is an ordinary page link, which opens it for anyone who can already read it.

## 5. Privacy between students

**A student's device never receives another student's name or work**, unless the teacher put them
together on purpose. Even though they share a room, not sending it means less to attack and less to
leak. In practice:

- The class list is never sent to students; their app knows the teachers and, in a group, the group.
- Starting pages, returns and feedback carry only the teacher's content.
- The class view, hand-ins, review and writing history are for teachers only.
- In a group, members see each other's names. On a page the whole class edits, the names of its
  editors are shown.
- The server enforces it by never sending the data.

On a business server this is off by default (§1): team members see each other's work, as colleagues
expect. A team can be made private, which turns it back on.

## 6. Classes

### 6.1 What a class has

| Part | Who writes | Notes |
|---|---|---|
| Class material | Teachers | Students read it |
| Shared pages | Everyone in the class | A teacher can pause them (read-only) and resume; nothing deleted is lost, and a teacher can bring any page back |
| Each student's own part | The student and the class's teachers | |
| Group pages | A group and the teachers | Usually per lesson |
| To do | Teachers make requests | Due dates and each student's status |
| Handed in | Students hand in | Frozen copies, with feedback |

### 6.2 Asking for work and starting pages

A teacher makes a **request**: a title, a due date, who it is for, and optionally a **starting page**.
It appears in each student's **To do**.

**Times are the organisation's.** Setup records the organisation's time zone; a due date means the
end of that day there, and "late" compares the server's clock with it. A student in another time zone
sees the due time converted to their own.

**Notices.** The first version has no push notifications: a new request, a return or a comment shows
in the app (a count on To do, and a notice when the app opens or reconnects). Phone and desktop
notifications can follow once the Android app ships.

**Requests reach the planner.** A request's due date shows in each student's planner beside their own
plans, and a teacher can also set dates with no work attached (a test, an excursion). The planner is
reworked as part of this: it gets a choice of which day the week starts on (Monday or Sunday), taken
from the device's region until someone changes it.

**Each student's own app copies the starting page** into their part, the next time it opens the class,
with no tap. Giving work to a class is instant, the teacher's device does no extra work, and a student
who joins later still gets it. If the teacher improves the starting page, students who have not got it
yet get the new one, and others are offered the change. Details:

- The class view shows **not opened yet** for students whose app has not opened the class, which is
  useful in itself.
- The copied page's ids are derived from the request and the student, so two devices of one student
  make the same page, never two.
- The copy is marked **from the teacher**, so the writing history does not show it as pasted in by the
  student.

### 6.3 Handing in

A student chooses **Hand in** on a page (with its subpages) or a section, from the page's menu or from
To do. The confirmation says the teacher gets **a copy of the page as it is now**, and that the page
is locked until it comes back.

- **The hand-in is a frozen copy**, made by the student's app like the Openote file export (current
  pages only, no history), keeping the pages' block ids so feedback lands in the right place later.
  The server stores it whole, records its own clock time, the student and the request, and never
  reads it. Teachers reach hand-ins whether or not the student is online.
- **The student's page then locks**, so there is one version of the work for feedback to land on.
- **Take back:** the student can unlock and withdraw it if handed in too early. If the teacher has not
  opened it, it returns to "started"; if they have started feedback, they are told, and their draft
  feedback is kept with that version.
- **Late is marked, never refused**, by the server's clock; the app also records when the student
  pressed Hand in, and the teacher sees both. A teacher can close a request to further hand-ins.
- Handing in again makes a new version; the teacher sees each one.
- The lock is kept by the app, so class features need a **minimum app version**, which the server
  states; older apps are asked to update. A tampered app could edit a locked page, but the teacher
  marks the frozen copy, so it changes nothing that matters.

### 6.4 Marking, comments and returning

- **Class view:** students down the side, requests across the top, a status in each cell (not opened,
  started, handed in, late, returned, excused).
- **Review:** step through every student's hand-in for one request.
- **Comments:** highlight text or drop a pin on a point, and write a note. A text comment keeps the
  quoted words so it can find them again if the text moves; if its text is deleted, the comment stays
  at the nearest remaining spot, never dropped. Replies and resolving; a student can reply on their
  own page even while it is locked. Comments are ordinary notebook changes, so they sync and work in
  any notebook, not only on the server.
- **Return** writes the teacher's comments and ink onto the student's own locked page and unlocks it.
  The frozen copy with feedback stays with the teacher as the record.
- No marks or grades in the first version.

### 6.5 Groups

Usually per lesson. The teacher splits the class (by hand, or at random and then adjusted) and gives
each group a page to work on together, from a starting page or blank. Members see each other's names
and who wrote what; nobody else in the class sees the group. Afterwards each member can be offered a
copy in their own part. Underneath, each group page is a small server notebook, shown in the app as a
page under the lesson.

### 6.6 Seeing the teacher, and following

- **The teacher's pointer and typing position**, shown to students when the teacher switches it on.
- **Follow me:** each student sees a 10-second countdown with **Go now** and **Don't follow**; then
  they move with the teacher from page to page until they stop following or the teacher ends it.
- **Bring everyone here:** a one-off move with a short countdown and no option to refuse; students may
  go back afterwards.
- **Make everyone follow:** a forced mode, not the default, tucked in a menu.
- Students are never moved to a page they cannot see; they are told instead.

**How it works:** a live channel per notebook, beside the logs. Its messages are passed on and
forgotten, never stored, and only reach people who can read that notebook.

- A still pointer sends nothing; a moving one sends at most ten updates a second, and students' apps
  glide between them.
- While still, a "still here" every 10 to 15 seconds. After 30 seconds still, the pointer greys
  slightly but stays visible, and returns to full colour when it moves.
- It disappears when the teacher stops sharing or closes the app (at once on a clean close). Brief
  freezes and Wi-Fi blips do not hide it: the server allows about 30 seconds without hearing anything
  before deciding the teacher has gone, and a reconnect within that time just carries on.
- Who may see whose pointer is a rule on the server: everyone sees teachers, teachers see everyone,
  students see no students. Students seeing each other (say within a group) can be enabled later by
  changing that rule. On a business server the rule starts as "everyone sees everyone in the team".

### 6.7 Scaffolds

A **scaffold** is the lasting base of a class: the teacher's material and slides, and the layout and
starting pages of the students' parts. A teacher builds it once, makes **several classes** from it,
uses each class all year, can **fix the scaffold mid-year**, and **resets** a class to it at the end of
the year.

**Two layers**, like a slide master: a class shows the scaffold with the **year** on top. Everything
added during the year (notes, ink, annotations, new pages) goes into the year layer. **Edit scaffold**
is a deliberate mode, with a coloured frame and the banner "Editing the scaffold. Changes reach every
class made from it."; only what is done in that mode goes into the scaffold. **Reset** discards the
year layer; the scaffold, with its mid-year fixes, is untouched. **New class from scaffold** is a new
year layer on the same scaffold.

Built as **the scaffold being its own notebook, read beneath each class's year notebook**: one source
of truth, trivial reset, and year notes anchored to scaffold blocks the same way comments anchor. This
is the largest new piece of app work in the plan (one page drawn from two notebooks) and needs its own
design round; it could follow in a later release.

**Reset safeguards:** only the class's owning teacher; a list of what will be removed, with numbers;
typing the class name to confirm; students offered a copy first; and the removed year layer and
student parts go to a **7-day bin**. A teacher can also make a scaffold from an existing notebook,
choosing pages with ticks.

### 6.8 View as student

A teacher can switch to **View as student** and see the class exactly as a student would, and type
and draw where a student could, with **nothing saved**. The app builds the view from the server's
answer to "what would a student in this class receive?", so it cannot drift from the real thing.

### 6.9 Writing history and AI

For teachers who want to see how a page was written (written over two weeks, or pasted in at once),
without a keystroke-level record:

- A timeline of when the page was worked on and roughly how much was added each time, from when the
  student received the page.
- **Pastes marked** with their size and time.
- Teacher content shown as the teacher's; the teacher's own edits to a student's page shown too.
- **The student sees exactly what the teacher sees** on their own pages.
- The screen says it is a signal, not proof.

**Paste sources (not in the first version):** browsers put the page's address on the clipboard with
copied text, so a paste's source could be recorded, and a "Pasted from" link added as OneNote can. Not
committed to, off by default if built. The change log keeps an optional source field so it can be
added later.

**AI access:** a teacher can switch off the AI connector (MCP) for a class's notebooks. The setting
says what it does not do: copying text into an AI and back, or screenshots, are not stopped.

### 6.10 History size

Exact history is kept for now. If old detail is ever dropped (compaction), a coarse timeline per page
must survive it, so the writing history still works. Compaction is a separate design, with the
lessons of [the v0.13 review](v0.13-op-log-compaction-review.md).

### 6.11 Deleting, leaving and the end of the year

- **Deleting a notebook or class:** everything on the server, to a **7-day bin**, then gone. An admin
  can empty the bin at once.
- **Students keep their copy.** When a teacher deletes a class, a student's app keeps it **exactly as
  it was** on that device, no longer synced: their own part with its history, the class material
  without history, and shared and group pages with classmates' names replaced by "Classmate". A
  school can switch this off.
- **Remove from this device** (the student's one action) leaves the class and removes it from the
  device. Nothing changes on the server: their work stays, still theirs, and the teacher can add them
  back with nothing lost. The confirmation says so.
- **End of year:** most teachers will delete or reset to the scaffold. Also offered: archive
  (read-only, hidden), and **Delete student names** (names replaced by "Former student", work kept,
  and the screen says the work itself may still identify them).

## 7. Erasure and privacy law

Not legal advice. The school runs the server, so it is responsible for the data (the controller); the
project's job is to give it the tools. Summary of what the law asks:

- **EU and UK (GDPR):** erasure on request, with exceptions for some school records; data kept no
  longer than needed (retention periods); a copy of a person's data on request; backups may be put
  "beyond use" until they expire
  ([ICO](https://ico.org.uk/for-organisations/guide-to-dp/guide-to-the-uk-gdpr/individual-rights/right-to-erasure)).
- **Australia:** organisations under the Privacy Act must destroy or de-identify information no longer
  needed; state schools fall mostly under state law. The OAIC's Children's Online Privacy Code, due by
  10 December 2026, includes deletion on request
  ([OAIC](https://www.oaic.gov.au/privacy/privacy-registers/privacy-codes/childrens-online-privacy-code)).
- **United States:** FERPA requires the school's direct control over student data, including deletion;
  the amended COPPA rule limits retention.

**What the server provides:** erase a person; delete a class or notebook; automatic deletion after a
retention period the school sets; a copy of one person's data; an honest statement of what stays on
devices and in backups.

**Erasing without rewriting logs.** Every log belongs to one device and every device to one person, so
erasing a person deletes their account, name, IDs, devices, own notebooks and hand-ins, and **their
devices' whole log files** in every shared notebook. Deleting whole files avoids the danger of
shortening a log in place. Files only they used are deleted too, so the server records which notebook
and device use each file. Devices holding a copy are told the log was withdrawn (a courtesy, stated as
such). Cloudflare keeps 30 days of object history for restores, and Docker backups are the school's;
the docs give the "beyond use until it expires" wording. Removing one item from a page's history (a
pasted photo, a name) waits for compaction. The app must learn to treat a withdrawn log correctly and
skip changes to blocks that no longer exist; to be checked in the sync code.

## 8. Share links (lower priority)

Read-only links that open a notebook on the web or in the app, without signing in. Live, always
read-only. Links never serve the logs (they hold deleted drafts): the owner's app keeps a current
history-free copy uploaded, in the same format as a hand-in, so the server still reads nothing; with
all the owner's devices off, a link shows the last copy. A link is a long random token stored only as
a hash, revocable, with optional expiry; pages are not indexed; attempts are rate-limited; an admin
switch controls links, and students cannot make them unless the admin allows it.

## 9. Cloudflare limits and cost

From Cloudflare's docs, 2 December 2026. **Always check Cloudflare's own pages for current prices and
limits:** [Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/),
[Durable Objects pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/) and
[limits](https://developers.cloudflare.com/durable-objects/platform/limits/),
[R2 pricing](https://developers.cloudflare.com/r2/pricing/).

| | Free | Paid (US$5 a month minimum) | What it means |
|---|---|---|---|
| Durable Object requests | 100,000 a day | 1 million a month, then US$0.15 per million | Messages over a live connection count one per 20 |
| Durable Object time | 13,000 GB-s a day | 400,000 GB-s a month, then US$12.50 per million | Only while a notebook is working; sleeping is free |
| Rows written | 100,000 a day | 50 million a month, then US$1 per million | The free plan's real limit; why writes are grouped |
| Storage | 5 GB total, 1 GB per object | 5 GB-month, then US$0.20 per GB-month; 10 GB per object | Change logs; sealed parts move to R2 |
| R2 files | 10 GB, 1M writes, 10M reads a month | then US$0.015 per GB-month | Pictures, PDFs, video |
| Largest upload | 100 MB per request | same | Large files go up in pieces |

A free-plan limit, once reached, fails until **00:00 UTC**, which is 10 or 11 am in eastern Australia;
the app keeps working offline and retries, and the Organisation area warns before the limit.

**Rough cost (estimate, to be checked against a real bill in the load tests):** about 150 students busy
on a day fit the free plan; a school of 1,000 on the paid plan is roughly US$5 to US$15 a month
including files.

## 10. Devices

- **The installed app first.** A fuller web version is later; it would need to load page by page,
  because school laptops have little memory.
- **Chromebooks** run Android apps, which is how a Flutter app reaches them; Microsoft withdrew
  OneNote's Android app from Chromebooks in 2021, so an offline-capable notes app there is a real
  opening. Openote's Android build is under way but not tied to the server release. On managed school
  Chromebooks the route is Google Play, pushed by the school's admin; testing can use Android Studio's
  Desktop emulator.

## 11. Build order

Each step is usable on its own.

1. **The spec and the shared test suite.** Rewrite protocol spec 15 to describe behaviour rather than
   a folder layout, and add joining, requests, hand-ins, updates and erasure.
2. **Comments** in the app (no server needed; ships with the rest).
3. **Server core, both builds:** setup page (with School or Business), status and recovery pages,
   people and spaces with several leads, devices, codes and approval,
   notebooks with Read, Write and Manage (not "Owner", which is a business word for a lead),
   logs and files with sealing, the live channel, signed
   self-updates, and setting up a Cloudflare server from the app.
4. **The app:** the Organisation area for admins; joining by link, code or QR; the server as a sync
   transport (the existing
   `FolderBridge` pattern); read-only notebooks; names on who wrote what; the minimum version check.
5. **Load tests** (§3).
6. **Classes:** class material, students' parts, shared and group pages, To do and starting pages,
   hand-in with lock and take back, class view, review, return; pointer and follow; writing history;
   switching off AI access; view as student.
7. **Erasure, retention, data copy, end of year, keeping copies on students' devices, the 7-day
   bin.** Before any school uses it for real.
8. **Scaffolds**, after their design round.
9. **Share links.**
10. **Setup guides**, tested by someone who has never done it.

## 12. Relation to benschi11's design

**Kept:** the server as a transport that never parses changes; per-device logs as opaque bytes;
permissions per notebook, enforced on the server; a device bound to one person; offsets recorded by
the server; revocation stops the flow without reaching back; offline edits never dropped; one instance
per school; AGPL; the protocol specified in this repository so neither side's code is the authority.

**Changed:**

| Theirs | This plan | Why |
|---|---|---|
| .NET server | TypeScript, one codebase for Cloudflare and Docker | .NET cannot run on Cloudflare |
| Microsoft Entra sign-in from the start | Codes, approval and device keys; no single sign-on for now | Simpler setup, nothing for the school's Microsoft admin to approve |
| Submit grant pinned to a byte offset | Hand-in as a frozen copy, plus an app-side lock | Frozen by nature, no history shared, same format as share links |
| Teacher's app copies work into each student notebook | Each student's app copies its own | Scales, and late joiners still get it |
| Storage as a `.onotebook` folder layout | Behaviour specified; layout informative | Durable Objects and R2 are not a folder |

## 13. Open questions

1. Agreement with benschi11 on TypeScript and the changes in §12.
2. The design round for scaffold layers (§6.7).
3. The optimisation review (§3), before building.
4. Whether R2 needs a payment method on a free Cloudflare account (§2).
5. Whether range requests are worth using, for sealed logs in R2 or elsewhere (§3, Storing logs efficiently).
6. Whether the sync logic is safe for several live editors, found by the sync review (docs/reviews/).

Ideas deliberately left for later (a web version, students seeing each other's pointers, linked
scaffolds, paste sources, compaction, a Windows Server build, more devices per student) are listed in
the [backlog](backlog.md) under "The Openote Server and what it brought up".
