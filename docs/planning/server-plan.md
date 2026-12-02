# Openote Server: plan after the first grilling round

Written 2 December 2026. **Nothing is built.** This follows [server-research.md](server-research.md)
and records the owner's answers to its §6 questions, the research those answers called for, and a
proposed design. Points marked **Proposed** are not decisions yet. They are for the next round, and
some of them change benschi11's ADR-0009 to 0011 and need a conversation with them.

## 1. What the owner decided (2 December)

| Question | Answer |
|---|---|
| Who sets it up | **Anyone.** In practice mostly school IT teams and confident teachers like benschi11. The process must still be very simple, with documentation clear enough for a non-technical person. Review which of Cloudflare and Docker is really easier. |
| First version | **Includes the school layer** (classes, handing work in, teacher review), not only notebook sharing. |
| Sign-in | **No single sign-on for now**, because a school would have to approve it on its side. Instead, a **code and a link**: the person follows it, sets a name and **asks to join**, and the teacher **approves**. A leaked link is harmless because nobody gets in without approval. Teachers can **pause** the link, **make a new one**, and **remove and rename** students. |
| Class layout | **Our own design.** Learn from OneNote Class Notebook, do not copy it. |
| Handing in | A student marks a **page (with its subpages) or a section** to hand in. A teacher can also **ask for a page** to be handed in. (The owner asked what "page locking" meant. See §5.4.) |
| Share links | **Lower priority in this release.** Live rather than frozen. Always read-only, because they are open to anyone on the internet without signing in. |
| Erasure | Find out what EU and other law needs. Probably a way to wipe or at least anonymise a person. Avoid rewriting the logs except for compaction, but some partial wipe may be needed. |
| Docker and Cloudflare | Open to building both. **Share as much logic as possible**, and split only if that works better. |
| Limits | The docs should give Cloudflare's limits and what they mean for Openote, and send people to Cloudflare's own pages for current prices and limits. |

**Second round, the same day:**

| Question | Answer |
|---|---|
| Cloudflare setup | No GitHub account, and no updates by hand: a missed security fix is not acceptable. (§2, §2a) |
| Scale | Aim for about 1,000 people working at once in a large organisation, if realistic; not at any cost at the start. (§3a) |
| Codebases | One codebase, shared as far as realistic, for the same reason the app is Flutter. (§3) |
| Joining | Teacher approval by default, or "anyone with the code" for big classes. (§4) |
| Comments | Teachers highlight text or drop a pin, and write a note for the student. (§5.5a) |
| Handing in | A frozen copy, and the app says so. The student's page then locks; the student can take it back. (§5.3) |
| Old devices | A minimum app version for class features is fine. |
| End of year | Most teachers will just delete; "delete student names" is a good extra. (§5.6) |
| Data in Australia | Not needed now. A stated limitation of Cloudflare, with a disclaimer; Docker for anyone who must. (§2) |

**Third round, the same day:**

| Question | Answer |
|---|---|
| Real use | Mostly 20 to 30 people in a notebook at once, some 50 to 80, rarely over 100. 1,000 is a stretch goal. (§3a) |
| Language | Asked for the real difference; TypeScript now proposed. (§3) |
| Updates | Automatic by default; "update only when I choose" offered at setup. Docker too if possible (it is). (§2a) |
| Second device | Nice to have; a code is fine; no second approval, since the account is already approved. (§4) |
| Identity | One person across the school, with a class nickname that teachers can see past. (§4) |
| Comments | Can wait for the server release; everything ships together. (§9) |
| Erasure, share links | The proposals are enough for now. (§6, §7) |
| New ideas | The teacher's cursor and caret, "bring everyone here" and "follow me" (§5.8); templates, and deleting a notebook with a 7-day bin (§5.9); logs sealed into files (§3b); the web and Chromebooks (§10). |

## 2. Which is easier to set up: Cloudflare or Docker

**Short answer: Cloudflare is easier for a person on their own. Docker is easier for a school IT team
that already runs servers, and is the only choice where data must stay on the school's premises or in
a particular country.** Both lead to the same first-run setup page, so the guide splits only for the
first few steps.

### Cloudflare, step by step (revised 2 December, second round)

Cloudflare's **Deploy to Cloudflare** button needs a GitHub or GitLab account as well, because it
copies the code into that account and builds from the copy
([deploy button](https://developers.cloudflare.com/workers/configuration/deploy-button/)). Updates
then mean updating that copy by hand, so a security fix would not reach servers whose owners never
do it. The owner rejected both. **Proposed instead: the Openote app sets the server up, and the server
updates itself.**

1. Make a Cloudflare account (email, verify it). Ideally a new account just for this server.2. In Openote, choose **Set up a server**, then **Cloudflare**. The app opens Cloudflare's page for
   making an access key with the right permissions already ticked: Cloudflare supports links that
   pre-fill the key's permissions
   ([token template links](https://developers.cloudflare.com/fundamentals/api/how-to/account-owned-token-template)).
   The person clicks **Create** and pastes the key into Openote.
3. Openote downloads the server from our signed release, checks the signature, and uploads it to the
   person's account through Cloudflare's API, with its storage. No GitHub, no command line.
4. Openote opens the new address: the setup page (name the school, make the admin, save the recovery
   code).

The access key is kept by the server as a secret, which is what lets it update itself (§2a). The
app never sends the key anywhere except Cloudflare. A key that can change Workers can change every
Worker on that Cloudflare account, which is why the guide recommends a separate account.

What still makes it harder than it looks:

- **A card may be needed.** R2, Cloudflare's file store, is free up to 10 GB, but enabling it may ask
  for a payment method. I could not confirm this from the docs. Check it on a fresh account before
  deciding. If it does, the server could keep files inside the notebook's own database on small setups
  (rows up to 8 MB, so files are stored in pieces) and use R2 only when it is switched on.
- **School web filters** sometimes block `workers.dev` addresses. The guide should show how to use the
  school's own domain name.
- **Where the data lives.** Cloudflare can keep Durable Objects and R2 inside the EU (its
  "jurisdiction" settings, to be verified), but I found no Australian option. **Decided (owner, 2
  December):** list it as a limitation of the Cloudflare path. The guide says data on Cloudflare is
  subject to Cloudflare's own privacy policy and terms, that Openote is not affiliated with Cloudflare
  and makes no guarantees about it, and that anyone who must keep data in Australia should use Docker
  on equipment or a host they choose. For comparison, Microsoft does not promise Australian storage
  to every school either: its terms say an Education tenant outside the EU without its Advanced Data
  Residency add-on may have data stored in the EU or North America
  ([Microsoft product terms](https://learn.microsoft.com/microsoft-365/enterprise/m365-dr-product-terms-dr),
  [ASD blueprint](https://blueprint.asd.gov.au/design/shared-services/microsoft-365/residency)).

### Docker, step by step

1. A machine that is always on: a school server, a NAS with a Docker app store, or a rented server.
2. A domain name pointed at it, and ports 80 and 443 open to the internet, **or** a Cloudflare Tunnel
   (which needs no open ports but needs a Cloudflare account and a token pasted into the Compose file;
   [cloudflared image](https://hub.docker.com/r/cloudflare/cloudflared)).
3. `docker compose up -d` with our Compose file, which includes Caddy for the certificate.
4. Open the address: the same setup page.
5. Afterwards: backups of one data folder, and updates by pulling the new image.

For an IT team this is a normal afternoon. For a teacher alone, steps 1, 2 and 5 are the hard part,
and no amount of polish removes them.

### 2a. Updates that happen on their own (Proposed)

The owner's concern: a server that waits for someone to update it by hand will miss security fixes.
So both servers update themselves by default, the same way:

1. Once a day the server checks our releases on GitHub (the same place the app's updater looks).
2. It downloads the new version and **checks its signature** against a public key built into the
   server. A file that fails the check is never installed.
3. It installs the new version, checks that it starts and answers, and **goes back to the old
   version** if not.
4. The admin page shows what happened.

**Decided (third round):** automatic updates are the default. The setup page offers **update only
when I choose** as the one alternative, and it can be changed later on the admin page. Updates will
be rare and mostly security fixes, so they should go out quickly. Docker updates itself too, by the
launcher below.

- **On Cloudflare** the server uploads the new version through Cloudflare's API with the access key
  from setup, on a daily timer. Cloudflare keeps earlier versions, so going back is one call.
- **On Docker** the container starts a small launcher, which runs the newest verified server program
  kept in the data folder. Updating is downloading the next program and restarting it. This needs no
  access to Docker itself (giving a container control of Docker is a large security risk). The
  container's own system files still need an occasional `docker compose pull`, which the admin page
  reminds about; a minimal base image keeps those rare.

**Signing needs no certificate authority.** A certificate authority is only needed for an operating
system to trust a program (Windows' SmartScreen, Apple's notarisation), which is a separate matter.
Here the server trusts one key we choose, so the owner makes the key pair themselves, for free, with a
small tool such as `minisign` (Ed25519 signatures, a public key of one line;
[minisign](https://github.com/jedisct1/minisign)). The public key is built into the server and the
app. The release workflow signs each release with the private key, kept as a GitHub Actions secret
([an existing action](https://github.com/thomasdesr/minisign-action)). If the key is ever lost or
leaked, a new one has to reach every server through one last update signed with the old one, so a
spare key should be made now and its public half built in from the start.

**The risk this adds:** whoever holds our signing key could push code to every server. The key must
live only in the release workflow's secrets, never on a developer's device, and the app's updater
should move to the same signature (today it checks a SHA-256 file from the same release, which
proves the download is whole but not who made it).

### What the guide should look like

One page per path, each with screenshots, a time estimate, a "what you need before you start" list
and a "how to check it worked" step. A short chooser at the top:

- **"I'm on my own and want it working today"**: Cloudflare.
- **"Our IT team runs servers" or "data must stay on our own equipment"**: Docker.

## 3. One codebase for both, and which language

The owner wants **one codebase**, for the same reason the app is Flutter: one thing to maintain.
Running a .NET server for Docker beside a separate Worker for Cloudflare means every rule written
twice, so it is out. Running the Cloudflare code in Docker through Cloudflare's open-source runtime
(`workerd`) shares everything, but that runtime keeps Durable Objects on one machine's disk and
Cloudflare describes it as fit for testing and small services
([Deno joins Cloudflare](https://blog.cloudflare.com/deno-joins-cloudflare/)); the projects that make
it production-ready are young. Too risky for a school's only copy of its data.

So: **one server program, built two ways**, with only storage differing. The language decides how
well that works.

| Language | Cloudflare | Docker | Shared with the app | Notes |
|---|---|---|---|---|
| Rust | Official `worker` crate: SQLite Durable Objects, sleeping WebSocket connections and R2 uploads in pieces are all there (crate 0.9; its README warns of "rough edges") ([workers-rs](https://github.com/cloudflare/workers-rs), [docs](https://docs.rs/worker/latest/worker/)) | One small native program, very fast, little memory | **Already a project language.** `onote_core` (page model, merge, content hashing) is Rust, so the server can use the same hashing and, later, the same page model | Slower to write than TypeScript. The Cloudflare layer must stay thin, so a missing API can be filled with a few lines of JavaScript |
| **TypeScript** (Proposed) | First-class, every example is in it | Node or Bun, fine | Nothing directly (the site's Worker is already JavaScript); `onote_core` can be called as WebAssembly | Fast to write, most contributors |
| Dart | Only through an experimental package compiled to JavaScript ([cloudflare_workers](https://pub.dev/packages/cloudflare_workers)) | Native, good | Some model classes | Too experimental on Workers |
| .NET | No | Good | Nothing | Docker only, so it cannot be the one codebase |

**Revised (third round): TypeScript.** The owner asked what the difference would really be. At the
sizes that matter (20 to 30 people in a notebook at once, sometimes 50 to 80, rarely over 100):

- **None you would notice.** The server's work is waiting on storage and the network, not
  computing. Any of the three handles a few hundred connections on one small machine.
- **TypeScript and JavaScript are the same thing when running.** TypeScript is JavaScript with type
  checks that catch mistakes before it runs. There is no reason to write plain JavaScript.
- **On Cloudflare, Rust can even be slower.** Rust runs there compiled to WebAssembly, which is
  bigger than the JavaScript equivalent and takes longer to start
  ([Cloudflare on WebAssembly](https://developers.cloudflare.com/workers/runtime-apis/webassembly/)).
  JavaScript is what Workers are built for.
- **Rust would only show** with thousands of people on one cheap Docker machine (less memory), or if
  the server ever had to read pages itself (§10).
- **The real differences are people and time.** TypeScript is quicker to write, every Cloudflare
  example and guide uses it, and far more people can contribute to it.

The one thing Rust offered, sharing `onote_core`, is not lost: `onote_core` can be compiled to
WebAssembly and called from TypeScript if the server ever needs to read pages.

benschi11 planned .NET and would need to agree. Their protocol work (logs as opaque bytes, offsets the
server records, every device bound to a person) carries over unchanged.

### How the two builds differ

The server is organised as **one actor per notebook**: a single owner of that notebook's logs that
handles its requests in order.

- **On Cloudflare** each notebook actor is a Durable Object with its own SQLite; files go to R2 (or into
  the object's own database on small setups, see §2); the school's people, classes and hand-in records
  live in one more Durable Object.
- **In Docker** each notebook actor is a task inside the one program, with its own SQLite file in the
  data folder; files go in a folder.

Everything else (permissions, joining, classes, hand-in, erasure) is the same code. One test suite runs
against both builds, and a release cannot ship unless both pass.

### 3b. Storing logs on Cloudflare without running up row reads

The owner's father asked whether reading a long history from a Durable Object, which charges per row
read, would burn through limits when a student joins, and suggested keeping the bulk in a file and
only recent changes in the Durable Object.

**Row reads are not the problem, if a row holds a batch.** The plan already stores each upload (a
batch of changes) as one row, not each change. A notebook with 10 MB of history in rows of about
64 KB is roughly 160 rows, so a student joining reads about 160 rows. The free plan allows 5 million
row reads a day and the paid plan 25 billion a month
([pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/)). It would only become
a problem with one row per change.

**The idea is still right, for other reasons**, and it works without the server reading anything:

- **Sealing.** When a device's log in a notebook has grown by about 1 MB since it was last sealed, the
  Durable Object writes those bytes, exactly as they are, to a file in R2 and deletes the rows. The log
  is unchanged byte for byte, so every offset stays valid. This is not compaction: nothing is
  shortened or rewritten.
- **Joining** downloads the sealed files from R2 and only the recent part from the Durable Object.
- **Why it helps:** R2 storage costs about a thirteenth of Durable Object storage, R2 downloads are
  free, big downloads do not use the Durable Object's time, and a notebook never nears the per-object
  size limit (1 GB on the free plan).
- **Without R2** (if it needs a card, §2) the sealed parts stay in the Durable Object as larger rows,
  which still works for small setups.
- **In Docker** the log is simply a file on disk, so none of this is needed there.

### 3a. A thousand people at once

The owner's aim: comfortably more than OneNote's practical limit, ideally 1,000 people working at
the same time in a large organisation. **Realistic, because the server only passes logs along.** It
never opens a page, so a change costs it about one database row and a few notifications. What makes
it hold:

- **Tell, do not send.** When a log grows, the server tells the people who have that notebook open
  "there is more", at most about once a second per notebook, and each app fetches what it lacks. One
  student typing does not mean 400 copies of every keystroke.
- **Connections that sleep.** On Cloudflare a notebook's open connections cost nothing while idle;
  one Durable Object can hold up to 32,768 of them
  ([WebSockets](https://developers.cloudflare.com/durable-objects/best-practices/websockets)), and it
  takes about 1,000 requests a second before slowing. In Docker, one Node program holds a few
  thousand idle connections.

**Expected use (owner, third round):** most notebooks will have 20 to 30 people at once, some 50 to
80, rarely over 100 and very rarely over 150. So the 1,000 figure is a stretch goal for the load test,
not something to optimise for up front.
- **Spread by notebook.** A school's load is many notebooks, each with its own actor, so they do not
  queue behind each other.

**The real limit is the app, not the server.** Every device that writes in a notebook adds one log to
it. A shared notebook with 400 students on two devices each is 800 logs for every app to read and
merge, which Openote has never been tested with. So:

- Plan large classes so that most notebooks have few writers: material written by teachers, a
  notebook per student, and **shared notebooks per group** rather than one for 400 people.
- Before release, a **load test**: a tool that acts as 1,000 devices against both builds, plus the
  app opening a notebook with hundreds of logs. Optimise what it finds, not before.

## 4. People and joining

The owner's model, made concrete.

### Who exists

- **Admin**: made on the setup page. Approves teachers, sets school-wide switches, handles erasure.
  Gets a **recovery code** at setup, printed once.
- **Teacher**: joins with the school's **staff code**, approved by an admin. Makes classes.
- **Student**: joins a class with that class's **class code**, approved by its teacher.

No email, no password, no single sign-on. A person is a name the school can see, and the devices
approved for them. That is also the data-protection answer: we collect as little as possible about
children.

**What "no password" means**, since the first summary was unclear: a student never makes or types a
password for the server. When they join, their device makes a secret key and keeps it; the server
remembers that key belongs to them once approved. From then on the device proves who it is by itself,
like a phone app that stays signed in. The catch is that anyone using that device is that student.
On a shared lab device that is handled by signing out (below); on a student's own device it is the
same as any app that stays signed in. Whether a student can also set a password, for a new device
when no teacher is around, is open (§11).

### Joining

1. The teacher opens the class and shows the **code, link and QR code** (on the board, in a message).
2. The student opens the link (or types the code into Openote). If Openote is not installed, the page
   offers the download and keeps the code for after.
3. The student types their name and taps **Ask to join**. Their device makes a key and the server
   records the request.
4. The teacher sees the request (name, when, device type) and **approves** or **declines**, one at a
   time or all at once. The student's app opens the class.

**Two ways to join (decided, owner, 2 December).** Each class has a setting:

- **Ask me to approve** (the default): as above.
- **Anyone with the code**: the student is in straight away. For a lecture of 400, where approving one
  by one would be a chore. The teacher sees everyone who joined and can remove anyone. Two safety
  nets are worth offering with it: stop accepting after a date, and stop after a number of people.

Teacher controls on the class: **pause** the code, **make a new code** (the old one stops), switch
between the two ways, **rename** a student, **remove** a student, **merge** two requests that are the
same person.

Codes are short and typeable (eight characters, no look-alike letters), and the server limits
attempts. A code is useless without approval, so it can be shared openly.

### Proposed details

- **A second device** (school laptop and home device), nice to have: from a device already in, **Add a
  device** shows a one-time code or QR; the new device enters or scans it and is in as the same
  person. **No approval needed (decided):** it belongs to an account that is already approved. If
  every device is lost, the teacher taps **New sign-in code** on that student, which joins a device to
  the existing person.
- **One person across the school (decided).** A device already known to the server, opening another
  class's code, asks "Join as Sam?". A teacher can give a student a **class nickname**, which is what
  that class shows; the name the student set is always one click away for teachers.
- **Shared lab devices:** signing out removes that person's server notebooks from the device (as in
  ADR-0009 §12).
- **Teachers' devices** work the same way, with a staff code and admin approval.

## 5. Classes: our own design

### 5.1 What a class has

| Part | Who writes | Notes |
|---|---|---|
| **Class notebook** | Teachers | Material for the class. Students read it. |
| **Shared notebook** | Everyone | Group work. A teacher can **pause** it (everyone becomes read-only) and resume. Nothing deleted is lost, and a teacher sees who changed what and can bring any page back. |
| **Each student's notebook** | The student and the class's teachers | The student's own work for the class. |
| **To do** | Made by teachers | What the teacher has asked for, with due dates and each student's status. |
| **Handed in** | Made by students | Frozen copies of handed-in work, with feedback. |

The three notebooks are ordinary Openote notebooks on the server, grouped under the class in the
sidebar. To do and Handed in are server records, shown by the app.

### 5.2 Asking for work (Proposed)

A teacher makes a **request**: a title, a due date, who it is for (the class, or chosen students),
and optionally a **starting page** from the class notebook.

- The request appears in each student's **To do**.
- **How the starting page reaches each student (revised, third round).** The owner asked what "Start
  copies the page" meant. There are two ways to put a worksheet into thirty students' notebooks:
  1. **The teacher's app writes thirty copies**, one into each student's notebook, the moment the
     teacher gives it out. This is what OneNote does. It is slow with a big class, the teacher's
     device has to hold every student's notebook, and students who join later miss it.
  2. **Each student's app makes its own copy.** The worksheet sits once in the class notebook. The
     next time a student's app opens the class, it copies the worksheet into that student's notebook
     by itself, with no tap. Giving it out is instant, the teacher's device does nothing more, and a
     student who joins in week five gets it too.

  **Proposed: the second.** To the student it looks the same: the page is just there.
- If the teacher improves the starting page, students whose app has not copied it yet get the new
  one, and students who already have it are offered the change. (OneNote cannot do this: a change
  never reaches copies already handed out.)
- A student can also hand in work nobody asked for, which goes to the teacher as **Other work**.

### 5.3 Handing in (decided in outline, 2 December; replaces ADR-0011's mechanism)

A student chooses **Hand in** on a page (it brings the subpages) or a section, from the page's menu
or from To do. The app asks which request it answers, if any, and confirms. The confirmation says
plainly that **the teacher gets a copy of the page as it is now**, and that the page is locked until
it comes back.

**What gets handed in is a frozen copy**, made by the student's app in the same way as the Openote
file export (the current pages only, no history), and uploaded. It keeps the pages' own block ids, so
feedback written on the copy lands in the right place on the student's page later. The server stores
it whole and records the time by its own clock, the student and the request. It never reads it.

**Then the student's page locks (decided).** The page, its subpages or the section become read-only
for the student while handed in. This keeps one version of the work: when feedback comes back it is
written onto the same, unchanged page, so there are never two copies of the page to reconcile.

- **Take back.** The student can unlock it and take the hand-in back, in case they handed in too
  early. The teacher's side must handle that well: if the teacher has not opened it, it simply goes
  back to "started"; if the teacher has started feedback, they are told, their unfinished feedback is
  kept with that version, and the request shows "taken back" until it is handed in again.
- **Return** writes the teacher's feedback (comments and ink, §5.5a) onto the student's own page and
  unlocks it. The frozen copy with the feedback stays with the teacher as the record.
- **Enforced by the app, with a minimum version.** The server only stores notebooks, so the lock is
  kept by the app. The server tells apps the oldest version allowed to join a class; an older app is
  asked to update before it can open the class. Very old devices eventually lose support, as they
  would with OneNote sooner. A student with a tampered app could still edit a locked page, but it
  changes nothing that matters: the teacher marks the frozen copy, not the live page.

Why a frozen copy instead of benschi11's Submit grant pinned to a byte offset:

- **It is frozen by nature.** Nothing can change it after the upload, so the server needs no
  byte-offset pinning and nothing a tampering app does can alter what the teacher sees.
- **No history is shared.** The teacher sees the work, not every deleted draft.
- **Handing in again** after a take-back makes a new version; the teacher sees each one.
- **It is the same thing share links need** (§7), so it is built once.
- Pictures and PDFs are not uploaded twice: the copy refers to files the server already has.

**Late** is marked, never refused, by the server's clock. Because Openote works offline, the app also
records when the student pressed Hand in, and the teacher sees both. A teacher can **close** a request
so no more hand-ins are taken.

### 5.4 How this differs from OneNote's page locking

In OneNote Class Notebook, **page locking** makes a distributed page read-only for the student after
the due date or while the teacher marks it, because the teacher marks the student's live page; it
depends on every student's OneNote version. Ours locks too, but for a different reason (one version
of the page for feedback to land on), the teacher marks a frozen copy, and the student can take it
back. The minimum app version settles the version problem.

### 5.5 Marking and giving work back

- **The class view:** students down the side, requests across the top, a status in each cell
  (not started, started, handed in, late, returned, excused). Click a cell to open that hand-in.
- **Review:** open a request and step through every student's hand-in with next and previous. This is
  the screen teachers live in, the one thing OneNote gets most right.
- **Feedback:** the teacher writes, draws and leaves comments (§5.5a) on the hand-in. **Return**
  writes that feedback onto the student's own locked page and unlocks it (§5.3).
- **No marks or grades in the first version** (as ADR-0009 §22).

### 5.5a Comments (new, owner's idea, 2 December)

A teacher **highlights text, or drops a pin on a spot on the page**, and writes a note for the
student. Useful well beyond marking: on any shared page, between teachers, and in group work.

- **Anchors.** A comment on text remembers the block and the words it covers, and keeps the quoted
  words so it can find them again if the text moves. A pin remembers a point on the page. If the
  anchor's text is deleted, the comment stays, shown at the nearest remaining spot, never dropped
  (content must never be lost).
- **Replies and resolving.** The student can reply; either side can mark it resolved. Resolved
  comments fold away but stay in history.
- **Who can comment** follows who can write, plus one extra: a student can reply to a comment on their
  own page even while it is locked.
- **Stored as ordinary changes in the notebook**, written by the commenter's device, so they sync,
  show who wrote them, and survive offline like everything else. Nothing new on the server.
- Not on the server only: comments are a normal app feature, so they work in local and folder-synced
  notebooks too, and can ship before the server.

### 5.6 The end of the year

The owner expects most teachers simply to **delete** a class's notebooks at the end of the year, so
that is the plain, first option. Also offered:

- **Archive:** everything read-only and hidden.
- **Delete student names:** keeps the pages, replaces each student's name with "Former student". It
  does not remove what they wrote, and the screen says so (see §6).
- **Keep a copy**, offered to each student before deletion or archiving: their class notebook and
  returned work become an ordinary notebook on their own device.
- **Reuse:** copy the class notebook into next year's class in one step.

### 5.7 Other ideas worth considering later

- Flashcards in the class notebook that students study. Their study schedules stay on their own
  devices, as now.
- Groups inside a class, each with its own shared notebook.
- Co-teachers, invited to a class by another teacher.

### 5.8 Seeing the teacher, and following them (third round)

Two of the owner's ideas, built on the same thing:

- **The teacher's cursor and typing position**, shown to students when the teacher switches it on, as
  in Miro or Google Docs: a pointer with the teacher's name, and a coloured caret where they are
  typing.
- **Bring everyone here.** The teacher sends their place (notebook, page, scroll position) and each
  student's app offers **Go there**, or goes straight there if the teacher chose that.
- **Follow me.** While on, students' apps move with the teacher from page to page; a student can stop
  following at any time, and **Back to the teacher** brings them back.

How it works: a **live channel per notebook**, beside the logs. Messages on it ("the teacher's
pointer is here", "the teacher is on this page") are passed on and forgotten, never stored, so they
add nothing to the notebook or its history. The server only passes them to people who can read that
notebook. If the teacher is on a page a student cannot see, the student is told so instead of being
moved.

Cost on Cloudflare: messages into a Durable Object count as one request per 20, and messages out are
free ([pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/)). A teacher's
pointer sent ten times a second for an hour is 36,000 messages, billed as 1,800 requests: fine even on
the free plan. Students seeing **each other** is thirty times that per class, which would use up a
free day's allowance in a couple of lessons, so leaving it out for now (as the owner suggested) is also
right on cost. In Docker there is no per-message cost.

### 5.9 Templates, and deleting a notebook (third round)

**Deleting a notebook entirely** is a first-class action for its owner: everything on the server, all
history and files. It goes to a **bin for 7 days** and is then gone for good; an admin can empty the
bin at once (and must, for an erasure request, §6). Devices are told to remove their copies, as a
courtesy.

**A template** (working name; the word list decides) is the owner's "skeleton": a saved version of a
class that next year's class starts from. For example, "Year 9 Maths" with the teacher's notes and
slides, and the layout and starting pages of the student notebooks.

**What goes in.** The hard part is telling lasting material from this year's notes. Proposed:

- **Everything in the class notebook is in, unless marked.** A teacher marks a page or a section **This
  year only** (temporary notes, a notice about an excursion), and it is left out.
- **From student notebooks, only the layout:** section names and starting pages, never what students
  wrote. The same for the shared notebook.
- **Requests come along** with their starting pages; due dates become "week 3" style, relative to the
  start of the class.
- Saving shows a tree with ticks, already set by these rules, so the teacher sees and can change
  exactly what goes in before saving.

**Saving and updating.** **Save as template** stores a frozen copy (the same format as a hand-in)
on the server. Saving again later makes a new version; earlier versions are kept. A template can be
shared with other teachers at the school, for example a whole department.

**Using it:**

- **New class from a template** (the expected way each year): new notebooks, new code, nothing from
  last year. The old class can then be deleted or kept.
- **Reset a class to its template:** replaces the class's notebooks with the template, removing every
  student's work and every "This year only" page. Safeguards, because this destroys a year of work:
  only the class's owning teacher can do it; it lists what will be removed, with numbers of students
  and pages; the teacher types the class's name to confirm; students are offered **Keep a copy** first
  and given a short time to take it; and the old notebooks go to the **7-day bin**, so it can be
  undone within a week.

**Linked templates** (changes to the template flowing out to classes made from it): not in the first
version. It is the "update the copies" problem again, across classes. A later, safer step is
**Compare with template**, which shows the teacher what changed and lets them bring in chosen pages.

## 6. Erasure and other privacy law

Not legal advice. What the sources say, and what the software must let a school do.

### What the law asks

- **The school is responsible, not the Openote project.** A self-hosted server is run by the school,
  so the school is the controller of the data. If it uses Cloudflare, Cloudflare is the school's
  processor. Our job is to give schools the tools to comply, and to say so in the docs.
- **EU and UK (GDPR):** a person can ask for their data to be erased (Article 17), with exceptions where
  the school must keep it for a legal duty or a task in the public interest, which covers some school
  records ([SWGfL guide for schools](https://swgfl.org.uk/resources/gdpr-guidance-for-schools-and-colleges/part-5-gdpr-rights-and-obligations/),
  [EU guide for schools](https://school-education.ec.europa.eu/en/discover/tutorials/brief-guide-gdpr-schools-and-teachers)).
  Separately, data must not be kept longer than needed, so schools have **retention periods** and must
  delete at the end of them. People can also ask for a **copy** of their data. For **backups** that
  cannot be overwritten at once, the UK regulator accepts putting the data "beyond use" until the
  backup expires ([ICO, right to erasure](https://ico.org.uk/for-organisations/guide-to-dp/guide-to-the-uk-gdpr/individual-rights/right-to-erasure)).
- **Australia:** organisations under the Privacy Act must destroy or de-identify personal information
  they no longer need. State schools are mostly under their state's privacy law instead. The OAIC's
  **Children's Online Privacy Code** is due to be registered by **10 December 2026**, and its draft
  includes letting children ask for their personal information to be deleted; submissions argue about
  how it applies to services a school chooses
  ([OAIC announcement](https://www.oaic.gov.au/news/media-centre/oaic-releases-exposure-draft-of-the-childrens-online-privacy-code),
  [code page](https://www.oaic.gov.au/privacy/privacy-registers/privacy-codes/childrens-online-privacy-code)).
  Check the final code when it is registered.
- **United States:** under FERPA the school must keep "direct control" over student data, including
  when it is deleted. The amended COPPA rule says children's data must not be kept indefinitely
  ([CDT on FERPA and edtech](https://cdt.org/?p=12827),
  [overview](https://privacylawmap.com/blog/ferpa-vs-coppa-compliance-student-data-privacy-guide)).
  Check the FTC's text before relying on details.

**So the server needs:** erase a person, delete a class or notebook, automatic deletion after a
retention period the school sets, a copy of one person's data, and an honest statement of what stays
on devices and in backups.

### How to erase without rewriting logs (Proposed)

The design already makes the main case easy: **every log belongs to one device, and every device to
one person.** So:

- **Erase a person:** delete their account, name, devices, their own notebooks and hand-ins, and **the
  whole log files of their devices** in every other notebook. Deleting a whole file is not rewriting
  one, so it avoids the trap in the [compaction review](v0.13-op-log-compaction-review.md), where
  shortening a log in place made other devices silently skip changes. What they wrote in the shared
  notebook disappears from it.
- **Remove the name only** (the softer option): keep the logs, replace the name with "Former student".
  This is not full anonymisation if the work itself names them, and the admin screen says so.
- **Files** a person uploaded are deleted when no remaining log uses them. For that the server must
  know which notebook and device use each file, so the app records a file's use even when the file was
  already on the server. That belongs in the protocol from the start.
- **Devices that already hold a copy** are told the log was withdrawn and drop it at their next sync.
  That is a courtesy, not a guarantee, and the docs say so (as ADR-0009 §8).
- **Backups:** Cloudflare keeps 30 days of Durable Object history for restores; Docker backups are the
  school's own. The docs give the "beyond use until it expires" wording.

What the app must learn: a log that vanishes from a notebook is **withdrawn**, so its changes go
away, and a change from someone else to a block that no longer exists is skipped, not an error. That
needs checking in the sync code before it is relied on.

**Partial wipes** (a photo of another student pasted into the shared notebook, a name written on a
page) cannot be done by deleting whole logs. The honest options:

1. **Delete the page** normally and accept that its history still holds it, until
2. **compaction**, which rewrites a notebook's history once, made by an owner's app and uploaded as a
   new generation that every device fetches afresh. A partial wipe is then "compact this notebook and
   leave this out". This matches the owner's line: no rewriting except at compaction.

Optional later: the server encrypts each person's logs with a key of their own, so deleting the key
also makes copies in backups unreadable ("crypto-shredding"). It does not touch copies on devices.

## 7. Share links (lower priority)

Decided: **live, always read-only, no sign-in.** The research stands
([server-research.md §4](server-research.md)): never serve the logs, because they hold deleted
drafts. So "live" means the **owner's app keeps a current copy uploaded**, refreshed a short while
after each change, using the same frozen-copy format as handing in. The server never reads it. When
none of the owner's devices is running, the link shows the last copy.

Unchanged from the research: long random token stored only as a hash, revocable, optional expiry,
`noindex`, rate limits, admin switch, **students cannot make links unless the admin allows it**.

## 8. Cloudflare limits, in Openote terms

From Cloudflare's docs as read on 2 December 2026. **Always check Cloudflare's own pages for current
prices and limits:** [Workers pricing](https://developers.cloudflare.com/workers/platform/pricing/),
[Workers limits](https://developers.cloudflare.com/workers/platform/limits/),
[Durable Objects pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/),
[Durable Objects limits](https://developers.cloudflare.com/durable-objects/platform/limits/),
[R2 pricing](https://developers.cloudflare.com/r2/pricing/).

| | Free | Paid (US$5 a month minimum) | What it means for Openote |
|---|---|---|---|
| Requests to the server | 100,000 a day | 10 million a month, then US$0.30 per million | Every sync check and upload is a request. |
| Durable Object requests | 100,000 a day | 1 million a month, then US$0.15 per million | Each notebook is one Durable Object, so most sync requests count here too. |
| Durable Object storage | 5 GB in total; 1 GB per object | 5 GB-month, then US$0.20 per GB-month; 10 GB per object | The notes, handwriting and history of one notebook must fit in one object. Ours are a few MB. |
| Rows written | 100,000 a day | 50 million a month | A batch of changes is about one row. |
| R2 (files) | 10 GB, 1 million writes, 10 million reads a month | then US$0.015 per GB-month | Pictures, PDFs and video. |
| Largest upload | 100 MB per request (free domain plan) | same | Big files must be uploaded in pieces. |
| CPU per request | 10 ms | 30 s | Plenty for passing logs along. The server should let R2 check file hashes rather than hash big files itself. |

**What happens at a free limit:** that kind of request fails until the daily reset at **00:00 UTC**,
which is **10 or 11 in the morning in eastern Australia**, in the middle of the school day. The app
must keep working offline and retry, and the admin page should warn before the limit is hit.

**Rough sizes (our estimate, not Cloudflare's).** Assume a student's app makes about 600 requests on a
school day (a check a minute while open for six hours, plus uploads while writing):

- **Free:** about **150 students active on a day**, so a teacher with a few classes.
- **Paid:** the base covers several hundred students. A school of 1,000 students would be roughly
  **US$5 to US$20 a month** including files, depending on how much they use pictures, PDFs and video.
  Push updates over a connection that sleeps when idle, instead of checking every minute, would lower
  this a lot, and is worth building early for that reason.

## 9. Implementation plan (Proposed, nothing to build yet)

Each step is usable on its own.

1. **Decisions and the spec.** Settle the language (§3) and hand-in (§5.3) with benschi11. Rewrite
   protocol spec 15 to describe behaviour, not a folder layout, and add joining, requests, hand-ins,
   updates and erasure. Write the shared test suite before either build.
2. **Comments in the app** (§5.5a). Needs no server, so it is built first, but ships with the rest
   (owner: the server is for the next release, and everything comes together).
3. **The server core**, both builds: setup page, admin page, people and devices, codes and approval,
   notebooks with Read, Write and Owner, logs and files (sealed into R2 on Cloudflare, §3b), the live
   channel (§5.8), **signed self-updates**, and setting up a Cloudflare server from the app.
4. **The app:** join by link, code or QR; the server as a sync transport (the `FolderBridge` pattern);
   read-only notebooks; names on who wrote what; the minimum version check.
5. **Load test** against both builds (§3a), before classes add more on top.
6. **Classes:** the three notebooks, To do, requests and starting pages, Hand in with the lock and
   Take back, the class view, Review, Return; the teacher's cursor, "bring everyone here" and
   "follow me".
7. **Erasure, retention, a person's data copy, end of year, deleting with the 7-day bin, templates.**
   Before any school uses it for real.
8. **Share links.**
9. **The setup guides**, written and tested on a fresh account and a fresh machine by someone who has
   never done it.

Live updates over sleeping connections are part of step 3, not a later extra: §3a and the Cloudflare
costs in §8 both depend on them.

## 10. Devices: the web and Chromebooks (third round)

**The app first (decided).** The server is for the installed app. A fuller web version may come later.

**A web version later.** Flutter already builds Openote for the browser (the demo), and a server means
nothing has to be saved to the device's files, so it is possible. Two things to solve first:

- **Memory.** The demo reads a whole notebook into memory, and many school laptops have only a few GB.
  A web version would have to load a section or a page at a time. The server cannot cut a notebook
  into pages without reading it, so either the teacher's app uploads ready-made copies per section,
  as it does for share links, or the server learns to read pages using `onote_core` compiled to
  WebAssembly. That second option is the one real reason the server might one day read notes.
- **Loading everything every time.** Browsers can keep files between visits (the Origin Private File
  System, IndexedDB), so a web version need not start from nothing each time.

**Chromebooks.** Flutter has no separate Chromebook build: Chromebooks run Android apps from Google
Play, and Flutter's Android build is how a Flutter app reaches them
([Flutter on ChromeOS](https://docs.flutter.dev/platform-integration/android/chromeos)). Openote's
Android build is under way ([android.md](android.md)) but not released. So the path is:

1. Release the Android app on Google Play.
2. Test it on a Chromebook: keyboard and mouse, a stylus, resizing windows.
3. Schools put apps on managed Chromebooks through Google's admin console, so it must be available
   there too.

Linux apps on Chromebooks also exist, but schools usually switch them off on managed Chromebooks, so
they are not the route.

**The opening is real.** Microsoft withdrew OneNote and its other Android apps from Chromebooks in
2021 and sent users to the web versions, which do not work offline
([TechCrunch](https://techcrunch.com/2021/08/27/microsoft-is-discontinuing-its-office-apps-for-chromebook-users-in-favor-of-web-versions/),
[Android Police](https://www.androidpolice.com/2021/08/25/microsoft-is-ending-support-for-android-office-apps-on-chromebooks/)).
An installed notes app that works offline on a Chromebook, with a class server behind it, is
something schools with Chromebooks do not have.

## 11. For the next grilling round

Answered in rounds two and three: hand-in, Australia, updates, identity, the second device,
comments, erasure and share links. Still open:

1. **TypeScript for the one server (§3)**, instead of benschi11's .NET? Needs their agreement.
2. **Signed releases for the app's updater too (§2a)**, at the same time as the server's?
3. **Each student's app copies the starting page by itself (§5.2)**, instead of the teacher's app
   writing a copy into every student's notebook?
4. **Templates (§5.9):** "everything in, unless marked This year only" as the rule? And is "template"
   the word?
5. **"Follow me" (§5.8):** should students be moved straight away, or always asked first?
6. **Chromebooks (§10):** release the Android app on Google Play as part of the server release, or
   after it?
