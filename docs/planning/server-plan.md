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

**Fourth round, the same day:**

| Question | Answer |
|---|---|
| Updates | One tick box at setup, **Update automatically**, ticked by default. (§2a) |
| Language | Bar: about 250 people actively working at once, as close to real time as realistic. TypeScript vs .NET compared (§3); the owner leans TypeScript and will suggest it to benschi11, and expects to build most of it. |
| Row reads | Fine with batches per row. Sealing to files is worth doing for storage and cost, but must be planned so nothing is ever lost mid-move. (§3b) |
| History | Exact keystrokes not wanted. Teachers need rough timestamps and edit history to spot pasted work. Old history could be compacted. (§5.10) |
| AI | Teachers can switch off the AI connector for their notebooks, with an honest note on its limits. (§5.10) |
| Live channel | Pointer cost is fine. Send nothing when the pointer is still. No student-to-student for now, but built so it can be switched on later. (§5.8) |
| Groups | Wanted: whole-class shared notebooks and teacher-made groups. (§5.7) |
| Follow me | A 10-second countdown with "go now" and "don't follow"; keeps following until stopped; a forced mode exists but is not the default. (§5.8) |
| Scaffolds | The word is **scaffold**. Several classes from one; fix it mid-year without the year's notes leaking in; reset a class to it. (§5.9) |
| Starting pages | Each student's app makes its own copy. (§5.2) |
| Privacy | No student's copy carries another student's details unless given on purpose. (§5.2a) |
| Keeping notebooks | A student keeps their own copy when a teacher deletes a class. (§5.6) |
| Android | Sooner rather than later, as it is also Chromebook support, but not tied to the server release. (§10) |
| Web version | Later. (§10) |

**Fifth round, the same day:**

| Question | Answer |
|---|---|
| Language | **TypeScript, decided.** A realistic ceiling researched, and efficiency across many notebooks on one server, idle ones costing nothing. (§3c, §8) |
| Paste sources | Record where a paste came from; add OneNote's "link to the source" when pasting from the web. (§5.10) |
| Writing history | Only from when the student got the page; the teacher's edits to a student's page shown too. Timeline plus pastes is the right amount. (§5.10) |
| Bring everyone here | A countdown, no option to refuse; students may go back afterwards. (§5.8) |
| Pointer | Ten updates a second; greyed after 30 seconds still; gone when sharing stops or the app closes. (§5.8) |
| Groups | Per lesson, a shared page each, not a whole notebook. (§5.7) |
| Scaffolds | Only what is done in Edit scaffold is saved to it. (§5.9) |
| View as student | Wanted: see and try the class as a student, with nothing saved. (§5.9a) |
| Starting pages | "Not opened yet" is useful, not a problem. Teachers must reach handed-in work with the student offline (they do: hand-ins are on the server). (§5.2) |
| Devices | One per student for now; the back end ready for more. (§4) |
| Student details | Students' devices never get the class list; group members and whole-class page editors are the exceptions. (§5.2a) |
| Deleted classes | Stay exactly as they were on students' devices, classmates' names becoming "Classmate"; removing one from a device must say it deletes nothing. (§5.6) |
| Student ID | Admins can require an ID (with a pattern) or an email; teachers can then add students by ID. (§4) |

**Sixth round, the same day:**

| Question | Answer |
|---|---|
| Capacity | More than expected and plenty; to be verified by deploying and simulating. A school with 2,000 writing at once can use a bigger machine. (§3c) |
| "Notebook" | Means one class notebook covering a whole class. (§3c) |
| Load test | Varied scenarios, for example 1,000 connections across about 50 class notebooks, and a start of year. (§3c) |
| Reconnecting | Must be quick and unnoticeable, even on slow connections. (§3d) |
| Timers | Allowed sparingly, for syncing and critical work only. All optimisations to be reviewed before building. (§3e) |
| Paste sources | Noted; leave room in the design; not built, not on by default, may come after the server. (§5.10) |
| Pointer | A margin before treating a connection as dropped, so freezes and blips do not hide it. (§5.8) |
| Student IDs | Compare against a CSV and confirm mismatches in bulk. (§4) |
| Leaving | One action, **Remove from this device**: leaves the class and removes it locally; the server keeps everything and the teacher can add them back. (§5.6) |
| Scaffolds | Option A, layers. (§5.9) |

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

**Decided (third and fourth rounds):** automatic updates are the default. The setup page has one
tick box, **Update automatically**, ticked to start with; unticking it means updating only when the
admin chooses. It can be changed later on the admin page. Updates will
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
Here the server trusts one key we choose, so the owner makes the key pair themselves, for free.

**Tool (revised, seventh round): OpenSSL, not minisign.** The Chocolatey `minisign` package is version
0.8 from 2018, a 32-bit build, and failed on the owner's device. OpenSSL comes with Git for Windows and
is on every GitHub runner, makes plain Ed25519 keys, and those signatures are checked natively by
Cloudflare Workers and Node (WebCrypto) with no extra library, which minisign's format would need.
The public key is built into the server and the app. The release workflow signs each release with the
private key, kept as a GitHub Actions secret in an environment that needs the owner's approval. If the key is ever lost or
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

**TypeScript or .NET in Docker (fourth round).** The owner's bar: about 250 people all actively
working at once, as close to real time as realistic.

- **250 active people is light for either.** Say each sends a change or a pointer update five times a
  second: about 1,250 small messages a second. One Node process passes on tens of thousands a second;
  the server does almost nothing per message (check permission, append a row, tell the others).
- **Real time is decided by the network, not the language.** A message crosses the internet in
  roughly 20 to 100 ms each way. The server's own part is under a millisecond in either language. No
  one would see the difference.
- **Where .NET is genuinely ahead:** raw throughput (it beats Node in the TechEmpower HTTP benchmarks,
  [one summary](https://dev.to/insight105/on-web-framework-performance-a-net-10-reality-check-4ep5)),
  and it uses every processor core in one program, where Node uses one core per process. That shows
  with thousands of busy users on one machine, not hundreds. If a large organisation ever got there,
  the answer in TypeScript is to run several processes, each owning some of the notebooks.
- **Stability and reliability** come from the design (one owner per notebook, nothing lost on a crash,
  the shared test suite), not the language. Both are mature.
- **The deciding point is Cloudflare:** .NET does not run there at all, so it would mean two servers.

**Other places a school might host it (fourth round).** None rules TypeScript out:

| Where | TypeScript (Node) | .NET | Note |
|---|---|---|---|
| Cloudflare | Yes, native | No | The main target |
| Docker anywhere (school server, NAS, Proxmox, Coolify, a rented server) | Yes | Yes | The second target |
| AWS, Azure, Google Cloud | Yes: containers (ECS, App Service, Cloud Run) or plain virtual machines | Yes | Not their "serverless functions": the server holds live connections and one owner per notebook, which needs a program that keeps running. True of both languages |
| Windows Server without Docker | Yes: Bun or Node can build **one `.exe`** ([Bun executables](https://bun.com/docs/bundler/executables)), run as a Windows service | Yes, natively, including IIS | Many schools run Windows Server, and Docker there is awkward. A one-file program is worth offering later; .NET's only real edge is IIS familiarity |
| Vercel, Netlify | Partly | No | No long-lived connections; not suitable for either |

**Recommendation stands: TypeScript.** The owner plans to suggest it to benschi11, and to do most of
the building.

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

### 3c. How many people one server takes before it slows (fifth round)

**Decided: TypeScript.** The owner asked for a realistic ceiling, and for the design to stay efficient
with many notebooks on one server, for example **800 students working at once, mostly in different
notebooks**, without holding resources for notebooks nobody is using.

**What one active student costs.** While typing, the app sends a batch of changes every couple of
seconds; people pause, so call it about **one message every 3 seconds per student**, plus the server
telling anyone else in that notebook "there is more" (at most once a second per notebook) and their
fetch. For 800 active students that is roughly **300 writes and 300 to 600 reads a second** in total.

**Docker, one Node process (an estimate, to be proven by the load test):**

- Per message the server checks a session it already holds in memory, appends one row to that
  notebook's SQLite file, and notifies. That is a fraction of a millisecond of work. SQLite in WAL mode
  takes thousands of small appends a second
  ([better-sqlite3 benchmarks](https://github.com/WiseLibs/better-sqlite3/blob/master/docs/benchmark.md)).
- So 800 active students use somewhere around half of one processor core. HTTPS itself is handled by
  Caddy, on another core.
- **Realistic ceiling before people would notice** (the server's own delay climbing past about 50 ms):
  in the region of **1,500 to 2,000 students actively writing at once** on one fast core with an SSD,
  or about **1,000 with comfortable headroom on a small 2-core, 4 GB machine**. These are estimates
  from the parts, not measurements.
- **Beyond that**, run several Node processes, each owning a share of the notebooks. The design keeps
  that possible from day one: a notebook is only ever handled by one process, and nothing assumes the
  whole school is in one process's memory.
- **Writes are grouped here too**: a notebook passes each batch on at once but writes to disk every
  few seconds, with the app keeping everything until confirmed (§8 explains why that loses nothing).
- **The weak spot is the disk, not the language.** Hundreds of small writes a second are nothing for
  an SSD but can drag on an old NAS with spinning disks. The guide asks for an SSD.

**Cloudflare:** each notebook is its own Durable Object on Cloudflare's machines, so 800 notebooks
spread out by themselves; there is no single server to fill. One notebook slows at around 1,000
requests a second, far beyond a class. Two design rules keep it that way:

- **No central bottleneck.** Every request must not ask the school's directory (people, classes) for
  permission. Sessions are signed tokens a notebook can check on its own, and each notebook keeps its
  own copy of who may read and write it, updated when that changes.
- **Changes travel over the live connection, not as separate web requests.** Messages into a Durable
  Object over an open connection are billed at one request per 20, and a Worker does not count them
  at all ([pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/)). Sending each
  batch as its own web request would cost about 40 times as much.
- **Notebooks must be able to sleep**: no timers, no held outgoing connections, and database writes
  grouped every few seconds. Both rules are about the bill more than speed (§8).

**Not holding resources for quiet notebooks:**

- **Cloudflare** does it for us: a Durable Object with no activity is taken out of memory and costs
  nothing, while its connections stay open (hibernation).
- **Docker** does the same by hand: a notebook is opened (its SQLite file, its list of who is
  connected) on its first request and **closed after about 10 minutes with no activity**. There is a cap
  on how many are open at once, closing the least recently used first, and each open notebook gets a
  small memory budget. An idle open connection costs a few kilobytes.
- **Apps connect only to notebooks they have open.** Other notebooks are checked now and then, not held
  open.

**What "a notebook" means here (sixth round).** When the owner says notebook, he means **one class
notebook covering a whole class**. That is what teachers and students see. Underneath, to keep students
from receiving each other's work (§5.2a), a class is several server notebooks: the teacher's material,
one per student, shared and group pages. That is good for load: a class of 30 writing at once is spread
over about 30 Durable Objects (or 30 SQLite files in Docker), not crammed into one.

**Spreading out on Cloudflare (sixth round).**

- **No extra cost.** Cloudflare bills requests, time and storage, not the number of Durable Objects,
  and there is no limit on how many an account has
  ([limits](https://developers.cloudflare.com/durable-objects/platform/limits/)). A thousand quiet
  objects cost the same as none.
- **Where they live.** A Durable Object is created near whoever first uses it and stays there. For an
  Australian school that is normally Australia already, but the setup page should record the school's
  region and the server should ask for that region when creating objects (Cloudflare's "location
  hints", [data location](https://developers.cloudflare.com/durable-objects/reference/data-location/)).
  A hint is a preference, not a guarantee, so it does not change the data-residency note in §2.
- **Waking up.** A sleeping object takes a moment to wake on the first message after a quiet spell:
  milliseconds, not seconds. Not noticeable.
- **Things that span a class** (the class view's statuses for 30 students, To do) must not ask 30
  objects every time. They live in one object per class that the student notebooks report to.

**How many people in one server notebook at once (Cloudflare).** One Durable Object runs one thing at a
time and starts slowing around 1,000 messages a second. For each person actively writing: their
batches (about one every 3 seconds), the "there is more" notice to everyone else (at most once a
second), and everyone's fetch. That is roughly two to three messages a second per active person, so:

- **About 300 to 400 people actively writing in the same server notebook** before it slows, by this
  estimate; far more if most are only reading.
- **A single page that a whole lecture types into at once** is the hardest case: every change goes to
  everyone. A few hundred is the practical edge there.
- A 400-student lecture where each student writes in their **own** part is not that case: those are
  400 separate server notebooks.
- To be measured in the load test, like the Docker figure.

**The load test (before classes are built), with varied scenarios (sixth round):**

| Scenario | Shape |
|---|---|
| Start of year | Many joins and first downloads at once: 1,000 students joining across 20 to 50 classes in a few minutes |
| A busy period | 1,000 connections across about 50 class notebooks, most writing |
| A quiet school | 1,000 connected, few writing: checks that idle costs almost nothing |
| One huge class | 400 in one class, all writing in their own parts, then all in one shared page |
| Bad networks | Slow, lossy connections that drop and come back (§3d) |
| A restart | The server stopped and restarted mid-test (and, on Cloudflare, a new version deployed, which disconnects everyone at once) |

Pass mark: the server's own delay stays under 50 ms for 99 messages in 100 on a 2-core, 4 GB Docker
machine, nothing is ever lost, and reconnecting stays unnoticeable (§3d). Measured cost per scenario on
Cloudflare goes into §8.

### 3d. Reconnecting without the student noticing (sixth round)

The owner's requirement: losing and regaining the connection must be quick and invisible, even on a
slow connection.

- **Openote never waits on the server to write.** Every change goes to the device's own log first, as
  now, so a dropped connection never stops a student typing.
- **Resume, do not start again.** On reconnecting, the app says "I have up to here in each log" in one
  small message and gets only what is missing. No full download, no list of every page.
- **Reconnect fast, then back off.** Try again almost at once, then wait a little longer each time,
  with a random spread so a whole class does not reconnect in the same instant (important after a
  server update, which drops everyone together).
- **Say nothing for short drops.** The app shows "not connected" only after the connection has been
  gone for a while (say 15 seconds), and quietly catches up when it returns.
- **Small on the wire.** Messages are compressed, files are fetched only when a page needs them, and
  the newest changes come before old history.
- **Testing on bad networks** is part of the load test (§3c): slow, lossy and dropping connections.

**Slowing down gracefully when a notebook is busy (seventh round, owner's idea).** When hundreds of
people write in one server notebook, nobody needs each change within a second. So the server can tell
apps how often to send: normally every couple of seconds, and when the notebook gets busy, **every 5
seconds or so**, going back to normal when it calms down. Fewer, larger batches mean far fewer
messages for the same writing, and nothing is lost, because the changes are already safe in each
device's own log. The same signal can stretch the "there is more" notices. This turns the "300 to 400
people" edge above into a soft slope rather than a cliff.

**Optimistic by default (seventh round).** The app assumes the connection will come back and lets
people keep working; it only says something when it is clear the device is really offline (§3d). Two
cases need a defined answer, because the latest version from the server may differ from what the
student was typing on:

- **Typing where someone else has since added content** (both wrote into the same text box): the
  text model already merges per block, last writer wins inside one block (ADR-0006). For a class,
  the plan is to show both when they clash rather than silently keep one, so no one's words vanish.
- **Editing a box that has since been deleted** by someone else: the edit must not be lost (content is
  never lost). The box comes back, marked so the people involved can see why, rather than the edit
  being dropped.

Both need tests that simulate exactly this: two devices, one offline, conflicting edits.

**Not swamping a server that has just come back (seventh round).** Beyond the random spread in §3d:

- **The server sets the pace.** When busy it answers new connections with "try again in N seconds",
  and the app waits that long. A resume (which needs little) goes ahead of a first download (which
  needs a lot).
- **Limits per person and per address**, so one broken or hostile device cannot hog the server.
- **Big downloads are spread out**: files are fetched only when a page needs them, a few at a time.
- On Cloudflare much of this is absorbed by its size, but the app's behaviour is the same, so a Docker
  server on a small machine is protected too.

### 3e. To review before building: usage, cost and storage (sixth round)

The owner wants every optimisation in this plan reviewed and refined before any building, mainly for
server use and cost, but also storage. The list to work through then, each to be confirmed or improved
with measurements:

1. **Notebooks sleeping.** No timers in a server notebook except for syncing and other critical work,
   and then only while there is work pending (for example, a flush timer that exists only while
   unwritten changes are waiting, so the notebook still sleeps a few seconds after the last change).
   Owner: some timers are fine, used sparingly.
2. **Grouping database writes** (every few seconds or 64 KB), and what the app must keep until the
   server confirms (§8).
3. **Changes over the live connection**, not separate requests (§3c).
4. **Sealing old log bytes into compressed files** in R2, and the safe-move rules (§3b).
5. **Notifications** coalesced to once a second per notebook; how far that can stretch before it feels
   slow. And the server-set send rate for busy notebooks (§3c).
6. **Pointer and presence messages** (§5.8): only on change, ten a second at most.
7. **Files:** each stored once, compressed where it helps, fetched only when shown.
8. **History size:** whether old detail can be dropped while keeping the coarse writing history
   (§5.10).
9. **Docker:** closing idle notebooks, memory budgets, the cap on open files, several processes for
   very large schools.
10. **A cost calculator in the docs**, from real measurements, so a school can estimate its bill.

### 3b. Storing logs on Cloudflare without running up row reads

The owner's father asked whether reading a long history from a Durable Object, which charges per row
read, would burn through limits when a student joins, and suggested keeping the bulk in a file and
only recent changes in the Durable Object.

**Row reads are not the problem, if a row holds a batch.** The plan stores each upload (a batch of
changes) as one row, not each change. (Not built yet: this is the design, and it must stay that way.)
A notebook with 10 MB of **change log** in rows of about 64 KB is roughly 160 rows, so a student
joining reads about 160 rows. Pictures, PDFs and video are not rows at all: they are files in R2,
fetched when a page needs them. The owner's own large notebook (163 MB: 98 MB of files, 24 MB of
video, 39 MB of changes, 2 MB of pages) would be about 620 rows of changes, still nothing against
the allowance. The free plan allows 5 million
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
- **Compressed.** Sealed files are compressed (the change log is text and shrinks several times),
  which cuts storage and download. The bytes come back exactly as they went in, so this changes
  nothing about the log.

**Moving data without ever losing it (fourth round: the owner wants this planned carefully).** The
rules, each to be proven by a test that stops the move at every step:

1. **Copy first, delete last.** The Durable Object writes the sealed file to R2 under a name made from
   its contents' hash, then reads it back and checks the hash.
2. **One switch.** Only then, in **one database transaction**, it records "bytes A to B of this log
   are in file F" and deletes those rows. Before the transaction a reader finds the rows; after it,
   the index. There is no moment where the bytes are in neither.
3. **A crash in between** leaves a spare file in R2 and the rows still in place: nothing lost. A
   cleaning job later removes files no index points to, and only after a day, so it can never race a
   move in progress.
4. **A student syncing during a move** asks for "this log from byte N". The answer is built from the
   index and the rows as they stand at that instant (a Durable Object answers one request's database
   reads consistently), so they get either the rows or the file, never a gap. Their app does not know
   or care which.
5. **Never seal the newest part** (for example, the last hour or last 1 MB), so the bytes people are
   most likely fetching right now are not the ones moving.

**Shortening the history is a separate thing** (§5.10): sealing keeps every change, compaction drops
detail. They must not be mixed up in code or in the docs.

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

- **One device per student in the first version; the back end ready for more (decided, fifth
  round).** Later, from a device already in, **Add a device** shows a one-time code or QR; the new
  device enters or scans it and is in as the same person, with **no approval** (it belongs to an
  account already approved). If every device is lost, the teacher taps **New sign-in code** on that
  student, which joins a device to the existing person. What the back end must already do: a person
  has a list of devices, each with its own key, log and session, revocable one at a time; and
  nothing assumes one device per person. Two devices of one student then stay in step the same way any
  two writers do: each writes its own log and fetches the other's on connecting.
- **A school identifier as well as a name (fifth round).** An admin can require each student to give
  a **student ID** when joining, with a pattern the admin sets (numbers only, exactly 7 digits,
  letters and numbers, and so on), and optionally an **email**. Teachers then know exactly who is who,
  and once a student has an account, a teacher can **add them to a class by ID**, with no code and
  no joining step.
  - **Mistyped or borrowed IDs:** an ID can belong to one account only; a second account claiming it
    is stopped and the admin is told. An admin can also import the school's list of IDs and names
    (CSV), so a join with an ID that is not on the list, or whose name does not match, is flagged.
  - **Fixing mismatches in bulk (sixth round).** Students mistype their number or name. The admin
    sees the flagged accounts beside the closest match from the list ("7 digits, one swapped"), and can
    **accept the suggested matches all at once**, correct one by hand, or reject.
  - **Privacy:** IDs and emails are seen by teachers and admins only, never sent to other students'
    devices, and are erased with the person (§6). Only ask for what the school actually needs.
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

  **Decided (fourth round): the second.** To the student it looks the same: the page is just there.

  Its downsides, and the answer to each:

  - **The teacher cannot see a student's copy until that student's app has opened the class.** The
    class view shows "not opened yet". A teacher who wants to write on one student's copy in
    advance waits for it.
  - **Two devices of the same student could both copy it.** The copied page's ids are worked out from
    the request and the student, so both devices make the *same* page and it merges into one, never
    two.
  - **The copy is written by the student's device, so history would show the student creating it.**
    That would wreck the writing history (§5.10), making a whole worksheet look pasted in. The copy
    is marked **from the teacher** and the history shows it that way.
  - **A student who never opens the app never gets it.** Same as never opening OneNote; the class view
    shows it.
- If the teacher improves the starting page, students whose app has not copied it yet get the new
  one, and students who already have it are offered the change. (OneNote cannot do this: a change
  never reaches copies already handed out.)
- A student can also hand in work nobody asked for, which goes to the teacher as **Other work**.

### 5.2a No student sees another student's details by default (fourth round)

A rule for every copy, view and message: **nothing a student's device receives carries another
student's name or work**, unless the teacher put them together on purpose (a group, or a page the
whole class edits, where seeing who did what is the point). The owner's reasoning (fifth round): even
though students sit in the same room, never sending this data to a student's device means less to
attack and less to leak by accident. In practice:

- **The class list is never sent to students.** A student's app knows the teachers' names and,
  in a group, the group's members; nothing more.
- Starting pages, returns and feedback carry only the teacher's content.
- The class view, hand-ins, review and writing history are for teachers only.
- Live messages (§5.8) from students go to teachers only, until a future setting allows more.
- In a group, members see each other's names. On a page the whole class edits, the names of the
  people who edited it are shown (decided).
- The server enforces this, not the app: it simply never sends the data.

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
- **Reuse:** see scaffolds (§5.9).

**Students keep their own copy (decided, fourth and fifth rounds).** When a teacher deletes a class
or a notebook, a student's app does **not** remove it. It keeps it **exactly as it was** on that
device, as an ordinary notebook no longer synced, and says so. A student may want their year's notes
for reference. What is kept:

- **Their own notebook**, whole, with its history.
- **The class notebook** (the teacher's material) as it stood, **without history**, so the teacher's
  deleted drafts do not come along.
- **Group and shared pages**: kept, with other people's names replaced by **"Classmate"** (decided).

**When a student removes a class notebook from their device (decided, sixth round)**: one action,
labelled **Remove from this device** (the word list's existing wording). It does two things: the
student leaves the class, and the notebook goes from their device. It changes nothing else on the
server: everything they wrote stays, still shown as theirs, and the teacher sees "Left the class" and
can **add them back** in one step, with nothing lost. The confirmation says so: "You'll leave the class
and it will be removed from this device. Your work stays with the class, and your teacher can add you
back."

Two exceptions: an **erasure** (§6) still withdraws the erased person's logs from other devices, and a
school may switch keeping off on its server, for schools whose rules require it.

### 5.7 Other ideas worth considering later

- Flashcards in the class notebook that students study. Their study schedules stay on their own
  devices, as now.
- **Groups (wanted; per lesson, fifth round).** Groups are usually for one lesson. The teacher splits
  the class (by hand, or at random, then drags people between them) and gives each group **a page to
  work on together**, from a starting page or blank. Members see each other's names and who wrote what;
  nobody else in the class sees the group or its page. Afterwards the teacher can end the groups, and
  each member is offered a copy of their group's page in their own notebook.
  - Under the hood, permissions are per notebook, so each group page is a tiny notebook of its own on
    the server. The app shows it as a page under the lesson, never as a notebook. Notebooks are cheap
    (a quiet one costs nothing, §3c), so a class making ten group pages a week is no burden.
- Co-teachers, invited to a class by another teacher.

### 5.8 Seeing the teacher, and following them (third and fourth rounds)

- **The teacher's cursor and typing position**, shown to students when the teacher switches it on, as
  in Miro or Google Docs: a pointer with the teacher's name, and a coloured caret where they are
  typing.
- **Follow me (decided, fourth round).** The teacher asks students to follow. Each student sees a
  **10-second countdown** with **Go now** and **Don't follow**, so they can finish what they are doing.
  When it runs out they are taken to the teacher's page. Once following, they move with the teacher
  from page to page until they choose **Stop following** or the teacher ends it. A student who
  stopped can rejoin with **Follow the teacher**.
- **Bring everyone here (decided, fifth round)**: a one-off move. Students see a short countdown, but
  **cannot refuse**: when it ends they are on the teacher's page. Nothing stops them going back
  afterwards, and they are not kept following.
- **Make everyone follow**: the teacher can also force it, with no way out until they end it. Not the
  default, tucked away in a menu, and its description says when it is meant for (a test, a
  demonstration to the whole room). Nothing a student is typing is lost when moved: it is saved as it
  is typed, as always.

**How it works: a live channel per notebook**, beside the logs. Messages on it ("the teacher's
pointer is here", "the teacher is on this page") are passed on and forgotten, never stored, so they
add nothing to the notebook or its history. The server passes them only to people who can read that
notebook; if the teacher is on a page a student cannot see, the student is told so instead of moved.

**Sending little:**

- A pointer that does not move sends nothing. A teacher resting the pointer on one spot for minutes
  costs nothing during those minutes.
- While moving, at most about ten updates a second; the students' apps glide between them, so it
  still looks smooth.
- When the pointer has not moved, a quiet **"still here" every 10 to 15 seconds**, so students' apps
  know the teacher has not gone. Nothing extra while it moves.

**How the pointer looks (decided, fifth round):**

- Still for **30 seconds**: it stays, clearly visible, but **greyed slightly** to show it is idle. It
  comes back to full colour the moment it moves.
- **A hiccup is not a disconnection (sixth round).** A laptop freezing for a second or the Wi-Fi
  blinking must not make the pointer vanish. A missed "still here" or two changes nothing; the server
  waits a margin (around 30 seconds without hearing anything) before deciding the teacher has gone, and
  a teacher who reconnects within that time simply carries on, with no "left" and "came back" in
  between.
- It **disappears** when the teacher stops sharing it or closes the app. A clean close sends a
  goodbye, and the server also sees the connection close at once, so it vanishes straight away. If the
  device drops off without a goodbye (lid shut, Wi-Fi lost), it vanishes once the "still here"
  messages stop, about **30 seconds** later. The shorter 10 to 15 second "still here" is what makes
  that work; it is a small addition.

Cost on Cloudflare: messages into a Durable Object count as one request per 20, and messages out are
free ([pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/)). A teacher's
pointer moving constantly for an hour is at most about 1,800 requests, well inside 100,000 a day even
all day. In Docker there is no per-message cost.

**Students seeing each other: not now (decided), but ready for later.** It would cost about thirty
times as much per class on Cloudflare, and it sends one student's activity to other students' devices.
So the channel is built so that **who may see whose pointer is a rule on the server** (today:
everyone sees teachers; teachers see everyone; students see no students). Allowing students to see
each other later, say within a group, is changing that rule and adding a setting, not rebuilding
anything.

### 5.9 Scaffolds, and deleting a notebook (third and fourth rounds)

**Deleting a notebook entirely** is a first-class action for its owner: everything on the server, all
history and files. It goes to a **bin for 7 days** and is then gone for good; an admin can empty the
bin at once (and must, for an erasure request, §6). Students keep their own copies (§5.6).

**A scaffold** (the owner's word, fourth round) is the lasting base of a class: the teacher's notes
and slides, and the layout and starting pages of the student notebooks, for example "Year 9 Maths".
What the owner wants:

1. Build the scaffold once.
2. **Make several classes from it** (three Year 9 Maths classes with different students).
3. Use each class all year: fill things in, annotate, add notes for this year.
4. **Fix the scaffold mid-year** when a mistake turns up (wording, a picture, a question), without that
   fix being lost at the end of the year, and without the year's notes ending up in the scaffold.
5. **Reset a class to its scaffold** at the end of the year, wiping the year's notes and the
   students' work, ready for next year.

**The hard part is point 4**: the teacher is working in one notebook, but some changes belong to the
scaffold and some to this year. Proposed, like a slide master in PowerPoint:

- **Two layers.** A class shows the **scaffold** with the **year** on top. Everything the teacher
  adds during the year (notes, ink, annotations, new pages) goes into the year layer by default.
- **Edit scaffold**, a mode the teacher switches on deliberately. The page gets a coloured frame and a
  banner, "Editing the scaffold. Changes reach every class made from it." Changes made in this mode go
  into the scaffold itself, and so appear at once in every class that uses it.
- **Reset** throws away the year layer only. The scaffold, with every fix made during the year, is
  untouched.
- **New class from scaffold** is a new, empty year layer on the same scaffold.

How it could be built, two options to decide between:

| | A. The scaffold is its own notebook, read beneath each class | B. Each class is a copy, and scaffold edits are copied across |
|---|---|---|
| Idea | Students read two notebooks, drawn as one: the scaffold, and the class's year notebook over it | Each class has its own copy of the scaffold; "Edit scaffold" edits the master and the app applies the same change to each class's copy |
| Fixes reach every class | Automatically: there is one scaffold | Only if the copying never misses: one more thing that can go wrong |
| A note written on a scaffold page | Lives in the year notebook, anchored to the scaffold page's blocks | Lives in the copy, mixed in with scaffold content |
| Reset | Delete the year notebook | Rebuild the copy from the scaffold, dropping year content |
| New in the app | Drawing one page from two notebooks (layers), and anchoring year notes to scaffold blocks | Tracking which content came from the scaffold, and copying changes into copies that may have moved on |
| Risk | Year notes drifting if the scaffold block they sit on changes a lot | Copies and master quietly drifting apart |

**Decided (sixth round): A.** One source of truth, so a fix can never miss a class; reset is deleting
the year layer; and the anchoring it needs is the same anchoring comments already need (§5.5a). B looks
simpler at first but has to keep many copies in step forever, which is where data quietly goes wrong.
A is a real piece of new app work (one page drawn from two notebooks) and needs its own design round.

**Student notebooks** follow the same idea: their layout and starting pages come from the scaffold;
what students write is theirs and is wiped on reset (after they are offered to keep a copy, §5.6).

**Reset safeguards**, because it destroys a year of work: only the class's owning teacher can do it;
it lists what will be removed, with numbers of students and pages; the teacher types the class's name
to confirm; students are offered **Keep a copy** first and given a short time to take it; and the old
year layer and student notebooks go to the **7-day bin**, so it can be undone within a week.

**Saving a scaffold from an existing notebook** (a teacher who has been using Openote without one):
**Make a scaffold from this**, with a tree of ticks so they choose which pages and sections go in.

**Only what is done in Edit scaffold goes into the scaffold (confirmed, fifth round).** Notes and ink
the teacher added to a page during the year stay in the year layer, even if the teacher later edits
that same page in Edit scaffold mode. With layers (option A) this is automatic: the two are stored
apart.

### 5.9a Viewing as a student (fifth round)

A teacher can switch to **View as student** and see the class exactly as a student does: what they can
open, what is read-only, their starting pages, To do. The teacher can type and draw where a student
could, to check it works, but **nothing is saved**: leaving the mode throws it all away, and nothing
reaches the server or any student.

- It must use the **same rules the server uses**: the app asks the server "what would a student in
  this class receive?" and builds the view from that answer, so it cannot drift from the real thing.
- The writing happens in a temporary copy in memory, clearly framed, with **Stop viewing as student**
  always visible.

### 5.10 Writing history, and AI (fourth round)

**How a page was written.** With AI, a teacher may want to see whether an essay was written over two
weeks or pasted in at once and lightly edited. The owner does not want a keystroke-by-keystroke record,
which would be invasive. Proposed: a **writing history** on a student's page, for teachers:

- A timeline: when the page was worked on, and roughly how much was added each time.
- **Only from when the student got the page (decided, fifth round).** What the teacher did before
  the student received it is not part of the student's history.
- **The teacher's own edits to a student's page are shown too**, the same way as the student's.
- **Pastes marked**, with their size and time ("1,800 characters pasted, 9:14 Tuesday"), and where it
  came from when the device knows (below).
- Content from the teacher (starting pages, §5.2) shown as the teacher's, never as the student's.
- **The student can see exactly what the teacher sees**, on their own pages. Fairness, and no hidden
  surveillance.
- The screen says plainly that this is a signal, not proof: people legitimately paste from their own
  drafts.

**Where a paste came from (fifth round).** Yes, often. When text is copied from a web browser, the
browser puts the page's address on the clipboard alongside it: in the HTML clipboard format's
`SourceURL` on Windows, and in browser-specific formats (Chrome and Edge's "source URL", Firefox's
`text/x-moz-url-priv`) elsewhere
([Microsoft: HTML clipboard format](https://learn.microsoft.com/en-ie/Windows/Win32/dataxchg/html-clipboard-format),
[W3C discussion](https://lists.w3.org/Archives/Public/public-webapps-github/2025Nov/0179.html)). Copying
from another app (Word, a PDF reader) usually carries no address, and Android's clipboard carries
none. The app already uses a clipboard plugin that can read these formats; which ones each platform
actually provides needs checking on each.

That makes two possible features. **Decided (sixth round): noted, not built, and not committed to.**
Neither is in the server release; if they come, they may come after it, and they are **off by
default**. What the server release must do is leave room for them: a paste's record in the change log
has an optional "source" field that can be filled later, and the writing history's design has a place
to show it. Nothing more.

1. **Add the source link when pasting from the web**, a setting, as OneNote has
   ([OneNote options](https://support.microsoft.com/en-us/office/onenote-options-advanced-928d1b3f-f580-479b-aa0b-47ac512bd827)).
   Pasting from a web page adds a small "Pasted from" link under it. Useful to everyone, not only
   schools: the owner's PhD friend relies on it to track sources.
2. **The writing history records the source** when known ("pasted from chatgpt.com"). The student
   sees the same history, so nothing is hidden from them.

**This decides how far history can be shortened.** The owner would like old history compacted (few
people ever need to undo a change from months ago). If compaction comes, it should keep a **coarse
timeline** (per page, per hour or so: added, removed, pasted) while dropping the exact detail, so the
writing history survives it. Compaction itself stays the separate, careful job the
[v0.13 review](v0.13-op-log-compaction-review.md) describes.

**Turning off AI access per notebook.** A teacher can switch off the AI connector (MCP) for a class's
notebooks, so AI tools cannot read or write them through Openote. The setting says honestly what it
does not do: it does not stop a student copying text into an AI and back, or taking screenshots. It is
kept by the app, like the hand-in lock, so it needs the minimum app version too.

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

**Rough sizes (revised fifth round; our estimate, not Cloudflare's).** The design now sends changes
over sleeping live connections (§3c), which changes the sums. Assume a student actively writes for
about two hours on a school day, sending a batch every 3 seconds or so while writing:

- **Time billed:** a Durable Object that could sleep is **not billed for time**, even before it has
  gone to sleep; only the moments it is actually handling a message count
  ([pricing](https://developers.cloudflare.com/durable-objects/platform/pricing/),
  [lifecycle](https://developers.cloudflare.com/durable-objects/concepts/durable-object-lifecycle/)).
  A few milliseconds per message is tiny. **Design rule:** the server code in a notebook must never use
  timers (`setTimeout`, `setInterval`) or hold outgoing connections, because either keeps it awake and
  billed for every second; anything timed uses Cloudflare's alarms instead. Cloudflare's own example of
  an always-awake object costs over a hundred dollars a month where the sleeping version costs about
  twenty.
- **Requests:** about 2,400 messages a student a day, billed as about 120 requests, plus opening
  connections and fetching pictures. Fine on both plans.
- **Rows written are the free plan's real limit** (100,000 a day). One row per batch would allow only
  about 40 busy students a day. So a notebook **passes each batch on to the others at once, but writes
  to its database at most every 5 seconds** (or when 64 KB has built up). Nothing can be lost: the
  student's app keeps every change in its own log until the server confirms it is written, and sends
  again anything unconfirmed after a reconnect. That cuts rows several times over.
- **Free:** roughly **150 students busy on a day**, so a teacher with a few classes, or a small school
  that writes little.
- **Paid:** a school of 1,000 students would be roughly **US$5 to US$15 a month** including files,
  depending on how much they use pictures, PDFs and video.

All of this is to be checked against a real Cloudflare bill during the load test (§3c).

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
6. **Classes:** the three notebooks, groups, To do, requests and starting pages, Hand in with the lock
   and Take back, the class view, Review, Return; the teacher's cursor, "bring everyone here" and
   "follow me"; writing history; switching off AI access.
7. **Erasure, retention, a person's data copy, end of year, keeping copies on students' devices,
   deleting with the 7-day bin.** Before any school uses it for real.
7a. **Scaffolds** (§5.9), after their own design round: layers are the largest new piece of app work
   in this plan, and could follow in a later release if needed.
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
2. Test it as a Chromebook would run it: keyboard and mouse, a stylus, resizing windows.
3. Schools put apps on managed Chromebooks through Google's admin console, so it must be available
   there too.

**Testing without a Chromebook.** Android Studio has a **Desktop** emulator that behaves like a
Chromebook's Android (free-form windows, resizing, drag and drop)
([Desktop AVD](https://chromeos.dev/en/posts/desktop-avd-in-android-studio)). That covers most of it;
a cheap second-hand Chromebook is worth having before telling schools it works.

**Can people just install the APK?** Not in practice on school Chromebooks. Installing an APK directly
now needs Linux switched on and a command-line tool (developer mode no longer allows it), and schools
usually switch both off
([XDA](https://www.xda-developers.com/how-sideload-apps-chromebook/),
[Google admin help](https://support.google.com/chrome/a/answer/9962839)). On a managed Chromebook the
route is Google Play, pushed by the school's admin. On a personal Chromebook a technical person could
side-load it.

**Not tied to the server release (decided).** The Android app has bugs the owner wants fixed first,
and Play approval takes time. It ships when it is ready, before or after the server; the server must
not wait for it. Android support is worth bringing forward when it can be, because it is also the
Chromebook support.

Linux apps on Chromebooks also exist, but schools usually switch them off on managed Chromebooks, so
they are not the route.

**The web version waits (decided, fourth round).** Noted for later: load page by page rather than
the whole notebook, for school laptops with little memory.

**The opening is real.** Microsoft withdrew OneNote and its other Android apps from Chromebooks in
2021 and sent users to the web versions, which do not work offline
([TechCrunch](https://techcrunch.com/2021/08/27/microsoft-is-discontinuing-its-office-apps-for-chromebook-users-in-favor-of-web-versions/),
[Android Police](https://www.androidpolice.com/2021/08/25/microsoft-is-ending-support-for-android-office-apps-on-chromebooks/)).
An installed notes app that works offline on a Chromebook, with a class server behind it, is
something schools with Chromebooks do not have.

## 11. For the next grilling round

Answered in rounds two and three: hand-in, Australia, updates, identity, the second device,
comments, erasure and share links. Still open:

1. **TypeScript (§3)**: decided by the owner; to be put to benschi11.
2. **The signing key (§2a)**: being made by the owner; then sign the app's own releases too.
3. **Scaffolds (§5.9)**: layers chosen; the design round for drawing one page from two notebooks.
4. **The optimisation review (§3e)**, before building.
