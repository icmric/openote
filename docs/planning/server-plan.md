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

## 2. Which is easier to set up: Cloudflare or Docker

**Short answer: Cloudflare is easier for a person on their own. Docker is easier for a school IT team
that already runs servers, and is the only choice where data must stay on the school's premises or in
a particular country.** Both lead to the same first-run setup page, so the guide splits only for the
first few steps.

### Cloudflare, step by step

1. Make a Cloudflare account (email, verify it).
2. Click **Deploy to Cloudflare** on our site. That also needs a **GitHub or GitLab account**, because
   the button copies our repository into the person's own account and builds from there
   ([deploy button](https://developers.cloudflare.com/workers/configuration/deploy-button/)).
3. Wait a few minutes. The server is live at an `https://….workers.dev` address with a certificate.
   There is no machine, no ports and no domain to buy.
4. Open the address: the setup page (name the school, make the admin, save the recovery code).

What makes it harder than it looks:

- **Two accounts** before anything happens, and GitHub is unfamiliar to many teachers.
- **Updates.** The button copies the code once. A later version means updating that copy. Plan: the
  admin page says when an update exists and walks through it, and the guide covers it with pictures.
  A small command-line deploy tool (sign in to Cloudflare in the browser, no GitHub) is an alternative
  for people who prefer it.
- **A card may be needed.** R2, Cloudflare's file store, is free up to 10 GB, but enabling it may ask
  for a payment method. I could not confirm this from the docs. Check it on a fresh account before
  deciding. If it does, the server could keep files inside the notebook's own database on small setups
  (rows up to 8 MB, so files are stored in pieces) and use R2 only when it is switched on.
- **School web filters** sometimes block `workers.dev` addresses. The guide should show how to use the
  school's own domain name.
- **Where the data lives.** Cloudflare can keep Durable Objects and R2 inside the EU (its
  "jurisdiction" settings), but I found no Australian option. A state school whose department requires
  data held in Australia cannot use it. **Verify** both points before the guide promises anything.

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

### What the guide should look like

One page per path, each with screenshots, a time estimate, a "what you need before you start" list
and a "how to check it worked" step. A short chooser at the top:

- **"I'm on my own and want it working today"**: Cloudflare.
- **"Our IT team runs servers" or "data must stay on our own equipment"**: Docker.

## 3. One codebase for both

The owner wants the logic shared. The options:

| Option | Shared logic | Cost |
|---|---|---|
| **A. One TypeScript server with two storage adapters** (Proposed) | Everything: accounts, joining, classes, hand-ins, permissions, sync rules. Only storage differs: Durable Objects, D1 and R2 on Cloudflare; SQLite files and a folder in Docker (Node or Bun). A small web framework such as Hono runs unchanged on both. | Two adapters and one test suite run against both. Not .NET, so it changes benschi11's ADR-0009 §27. |
| B. Run the Cloudflare code in Docker through `workerd` | All of it, without adapters. | Cloudflare's own runtime keeps Durable Objects on one machine's disk, which it describes as fine for small services but not as a production database ([Deno joins Cloudflare](https://blog.cloudflare.com/deno-joins-cloudflare/)). Projects that make it production-ready (celld, WDL) are young. Risky for a school's only copy of its data. |
| C. benschi11's .NET server for Docker, a separate Worker for Cloudflare | Only the spec and a shared test suite. | Two implementations of every rule, which the project's "no duplicate implementations" rule argues against. Every feature lands twice and they drift. |

**Proposed: A.** One server, one set of rules, two thin storage layers, one conformance suite that
both must pass. It is also the shape that keeps the hard parts (permissions, joining, hand-in) written
once. Dart on the server was considered: it would share a few model classes with the app, but it does
not run natively on Workers, and the server never reads notes anyway, so there is little to share.

This is the biggest open question for benschi11, who planned .NET. Their protocol work (logs as opaque
bytes, offsets the server records, the device bound to a person) carries over unchanged.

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

### Joining

1. The teacher opens the class and shows the **code, link and QR code** (on the board, in a message).
2. The student opens the link (or types the code into Openote). If Openote is not installed, the page
   offers the download and keeps the code for after.
3. The student types their name and taps **Ask to join**. Their device makes a key and the server
   records the request.
4. The teacher sees the request (name, when, device type) and **approves** or **declines**, one at a
   time or all at once. The student's app opens the class.

Teacher controls on the class: **pause** the code, **make a new code** (the old one stops), **rename**
a student, **remove** a student, **merge** two requests that are the same person.

Codes are short and typeable (eight characters, no look-alike letters), and the server limits
attempts. A code is useless without approval, so it can be shared openly.

### Proposed details

- **A second device** (school laptop and home device): from a device already in, **Add a device** shows
  a one-time code or QR; the new device scans it and is in, no approval needed. If every device is lost,
  the teacher taps **New sign-in code** on that student, which joins a device to the existing person.
- **Several classes:** a device already known to the server, opening another class's code, asks
  "Join as Sam?" so one student is one person across the school, not one per class.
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
- **Start** copies the starting page into the student's own notebook, made by the student's own app.
  The teacher's device never writes thirty copies, so giving work to a class is instant.
- If the teacher improves the starting page, students who have not started get the new one. Students
  who have started are offered the change. (OneNote cannot do this: a change never reaches copies
  already handed out.)
- A student can also hand in work nobody asked for, which goes to the teacher as **Other work**.

### 5.3 Handing in (Proposed, replaces ADR-0011's mechanism)

A student chooses **Hand in** on a page (it brings the subpages) or a section, from the page's menu
or from To do. The app asks which request it answers, if any, and confirms.

**What gets handed in is a frozen copy**, made by the student's app in the same way as the Openote
file export (the current pages only, no history), and uploaded. The server stores it whole and
records the time by its own clock, the student and the request. It never reads it.

Why a frozen copy instead of benschi11's Submit grant pinned to a byte offset:

- **It is frozen by nature.** Nothing can change it after the upload, so there is nothing to lock and
  nothing for a tampering app to slip in.
- **No history is shared.** The teacher sees the work, not every deleted draft.
- **The student keeps working.** Their own page stays editable. The teacher sees "changed since handed
  in" and the student can hand in again, which makes a new version.
- **It is the same thing share links need** (§7), so it is built once.
- Pictures and PDFs are not uploaded twice: the copy refers to files the server already has.

**Late** is marked, never refused, by the server's clock. Because Openote works offline, the app also
records when the student pressed Hand in, and the teacher sees both. A teacher can **close** a request
so no more hand-ins are taken.

### 5.4 What "page locking" means, and why we do not need it

In OneNote Class Notebook, **page locking** makes a distributed page read-only for the student, for
example after the due date or while the teacher marks it, so the work cannot change under the
teacher. OneNote needs it because the teacher marks the student's live page. With a frozen copy, the
teacher marks the copy, so the student's page never has to be locked.

### 5.5 Marking and giving work back

- **The class view:** students down the side, requests across the top, a status in each cell
  (not started, started, handed in, late, returned, excused). Click a cell to open that hand-in.
- **Review:** open a request and step through every student's hand-in with next and previous. This is
  the screen teachers live in, the one thing OneNote gets most right.
- **Feedback:** the teacher writes and draws on the hand-in. **Return** puts a copy with the feedback
  into the student's notebook and marks it returned. The original hand-in stays with the teacher as
  the record.
- **No marks or grades in the first version** (as ADR-0009 §22).

### 5.6 The end of the year

Archiving a class makes everything read-only and hides it. Each student is offered **Keep a copy**,
which turns their class notebook and returned work into an ordinary notebook on their own device. A
teacher copies the class notebook into next year's class in one step.

### 5.7 Other ideas worth considering later

- Flashcards in the class notebook that students study. Their study schedules stay on their own
  devices, as now.
- Groups inside a class, each with its own shared notebook.
- Co-teachers, invited to a class by another teacher.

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

1. **Decisions and the spec.** Settle §3 and §5.3 with benschi11. Rewrite protocol spec 15 to describe
   behaviour, not a folder layout, and add joining, requests, hand-ins and erasure. Write the shared
   test suite before either server.
2. **The server core**, both adapters: setup page, admin page, people and devices, codes and approval,
   notebooks with Read, Write and Owner, logs and files.
3. **The app:** join by link, code or QR; the server as a sync transport (the `FolderBridge` pattern);
   read-only notebooks; names on who wrote what.
4. **Classes:** the three notebooks, To do, requests and Start, Hand in, the class view, Review, Return.
5. **Erasure, retention, a person's data copy, year-end archive.** Before any school uses it for real.
6. **Push updates.**
7. **Share links.**
8. **The setup guides**, written and tested on a fresh account and a fresh machine by someone who has
   never done it.

## 10. For the next grilling round

1. **One TypeScript server for both (§3)**, instead of benschi11's .NET? This needs their agreement.
2. **Hand-in as a frozen copy (§5.3)**, instead of the Submit grant pinned to a byte offset?
3. **Start copies the page in the student's app (§5.2)**, instead of the teacher's app pushing a copy
   into every student's notebook?
4. **Students with no password at all**, only approved devices, plus "Add a device" and the teacher's
   "New sign-in code"? Or a short password as well, for home devices?
5. **One person across the school**, or a separate identity per class?
6. **Data in Australia:** does any school we have in mind need it? If so, Docker is their only path.
7. **Erasure:** are "erase a person" (whole logs) and "remove the name only" enough for the first
   version, with partial wipes left to compaction?
8. **Live share links** refreshed by the owner's app: is "shows the last copy when the owner's devices
   are all off" acceptable?
