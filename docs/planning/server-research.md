# Sharing server: research

Written 2 December 2026, before anything is built and before the grilling session. It sits beside
benschi11's design ([school-server.md on their fork](https://github.com/benschi11/openote/blob/feature/server-docu/docs/planning/school-server.md),
with ADR-0009 to 0011 and protocol spec 15 there), and the review of it in this session.

**The owner's brief (2 December):** for any school in theory. As simple to set up as possible:
ideally a non-technical teacher could do it, but at least a school sets up **one central instance**
and teachers join and manage their classes from there, which must be very simple. **Both Docker and
Cloudflare.** Look at OneNote Class Notebook (what it does, what people like and dislike) and at
shared notebooks outside education. Consider **read-only share links**, opened on the web or in the
app, with their security implications.

## 1. OneNote Class Notebook

### What it has

| Part | What it is |
|---|---|
| **Content Library** | The teacher's material. Students read and copy, never change it. |
| **Collaboration Space** | Everyone in the class edits. The teacher can **lock** it to read-only and unlock it again. |
| **Teacher-only section group** | Drafts the students never see, released later to the Library or to students. |
| **Student notebooks** | One per student, private to the student and the teacher(s), with sections the teacher sets (Handouts, Class Notes, Homework, Quizzes). |
| **Distribute page / section** | Copies a page into every student's notebook, or a chosen group's. |
| **Review Student Work** | One page, across every student, in a list: the screen teachers mark from. |
| **Page locking** | Lock a distributed page while marking or after the due date; with Teams Assignments a page locks when handed in and unlocks when returned. |
| **Co-teachers, Teams/LMS** | Several teachers per class; set up from Teams or an LMS; assignments and grades live in Teams. |
| **Year end** | Students "Save a copy" to a personal account; teachers copy the Content Library into next year's class; a script hands a notebook to another teacher. |

Sources: Microsoft's [Class Notebook overview](https://learn.microsoft.com/en-us/training/modules/build-community-teams-onenote/onenote-class-notebook-build-community-learning),
[Library and Collaboration Space](https://support.microsoft.com/en-us/education/onenote/add-new-pages-and-sections-to-content-library-and-collaboration-space),
[page locking](https://support.microsoft.com/en-us/education/onenote/use-page-locking-in-class-notebook),
[Review Student Work](https://support.microsoft.com/en-au/education/review-student-work-in-class-notebook),
[distributing the Content Library](https://support.microsoft.com/en-us/education/distribute-class-notebook-content-library),
[keeping a copy at year end](https://learn.microsoft.com/en-us/archive/blogs/nzedu/school-is-finishing-how-do-i-keep-a-copy-of-my-onenote-class-notebooks).

### What teachers like

- **One place** for the material, each student's work and the shared space.
- **Distribute, then review one page across the class.** This pair is the workflow people stay for.
- **Writing feedback straight onto the student's page**, in ink.
- Works offline, and handwriting on a tablet.

### What they dislike

- **Distribution and sync are slow or partial.** Microsoft has a whole page on it
  ([fix slow sync and distribution](https://support.microsoft.com/en-US/education/fix-slow-sync-times-and-delays-when-distributing-pages-in-class-notebook)),
  advising teachers to distribute before class and force a sync. Q&A threads report distribution
  reaching only part of a class, and sections reported as corrupted
  ([one](https://learn.microsoft.com/en-us/answers/questions/5025957/class-notebook-in-one-note-not-syncing),
  [two](https://learn.microsoft.com/en-us/answers/questions/4936701/onenote-class-notebook-issues)).
- **A student can delete anyone's work in the Collaboration Space, unrecoverably**, and there is no
  setting to stop it. Recovery depends on OneDrive's recycle bin and often fails
  ([forum](https://techcommunity.microsoft.com/discussions/classnotebookb/restoring-deleted-class-notebook-pages-and-sections/2120009),
  [recovery page](https://support.microsoft.com/en-US/education/recover-deleted-class-notebook-files-from-the-onedrive-recycle-bin)).
- **Locking is fiddly**: it depends on every student's OneNote version, the standalone notebook cannot
  lock distributed pages, and auto-lock on turn-in cannot be switched off
  ([Q&A](https://learn.microsoft.com/answers/a/12279304),
  [forum](https://techcommunity.microsoft.com/discussions/classnotebookb/option-to-lock-out-distributed-pages-during-assessment/2936937)).
- **Reuse across years is clumsy**: a change to a page never reaches the copies already distributed,
  material is re-copied each year, and work ends up spread over many pages
  ([VSTE](https://vste.org/solving-the-problem-of-notebooks-in-a-digital-classroom-2/)).
- **Heavy on devices**, a poor fit for shared machines; uneven sync between devices
  ([Common Sense review](https://www.commonsense.org/education/reviews/microsoft-onenote)).
- **Students lose it** when the class is archived unless they save a copy to a personal account.
- Everything hangs off Microsoft 365 and Teams, and co-teacher admin has had outages
  ([UTA notice](https://websites.uta.edu/oit/2025/08/08/co-teacher-features-temporarily-unavailable)).

### What this means for Openote

Openote already answers several of these, which is the pitch:

- **Nothing a student deletes is gone.** Logs are never rewritten, so Earlier versions and the
  recycle bin can bring back any page in a shared notebook, for the teacher, without the server
  reading anything.
- **Locking is a server switch, not a client feature.** Under per-notebook grants, locking the
  shared space is turning the group's Write into Read; no student's app version matters.
- **Students keep their work.** Export as an Openote file already exists; at year end a student's
  notebook simply becomes theirs.
- **Distribution is ordinary sync**, so it is as fast as the change feed, with no separate service.

What we must match: **distribute a page to everyone, and review one page across the class**. The
review screen is the heart of it and benschi11's plan does not have it yet.

What we could do better than OneNote: **"update the copies"**, a change to a distributed page offered
to the students who have not started it.

## 2. Shared notebooks outside schools

| Product | How sharing works | Lesson for us |
|---|---|---|
| **Joplin Server** (self-hosted) | Share a notebook with other users on the same server; "Publish note" makes a public web link through the server. A shared or published note is stored decrypted on the server. ([sharing spec](https://joplinapp.org/help/dev/spec/server_sharing), [publish](https://joplinapp.org/help/apps/publish_note)) | The closest analogue: notebook-level sharing and links both run through one self-hosted server. Whole-notebook publishing is still a feature request there ([forum](https://discourse.joplinapp.org/t/share-notebooks-and-collaborate-on-them-using-joplin-server-2-0/18125)). |
| **Notion** | Workspace, then teamspaces, then pages. Guests for outsiders. "Share to web" with optional expiry; admins can switch public links off. The broadest access a person holds wins. ([sharing and permissions](https://www.notion.com/help/sharing-and-permissions)) | An organisation owns a workspace and people join it; admins need an off switch for public links. "Broadest wins" is simple but surprises people. |
| **Obsidian** | Shared vault: every collaborator has the owner's rights except inviting. Publish sites have one site-wide password, no per-note one; Sync and Publish have separate permission models, a known complaint. ([shared vault](https://obsidian.md/help/sync/collaborate), [Publish security](https://www.mintlify.com/obsidianmd/obsidian-help/publish/security)) | People accept whole-notebook sharing. Keep **one** permission model for people and links. |
| **Docmost, Outline** (self-hosted wikis) | Docker Compose; spaces with members; a page shared publicly "with subpages" or not, and "allow search engines" or not. Turning public sharing off for a space is a paid feature in Docmost. ([Docmost 0.20](https://alternativeto.net/news/2025/4/docmost-v0-20-0-public-page-sharing-introduced/), [docs](https://www.docmost.com/docs)) | The setup bar for self-hosting: one Compose file, reverse proxy for HTTPS. The admin off switch must be free here. |
| **Anytype** (local-first, like us) | Spaces shared with roles; self-hosted sync network through Docker; staff say a web client is hard for a local-first, encrypted design. ([collaboration](https://doc.anytype.io/anytype/collaborate/collaboration), [self-hosting](https://blog.anytype.io/a-new-networked-era-for-anytype/)) | Our existing web build (the browser demo) is an advantage they do not have. |
| **Excalidraw** | Share links carry the encryption key in the part after `#`, which browsers never send to the server; the server stores only ciphertext. ([how](https://plus.excalidraw.com/blog/end-to-end-encryption)) | A pattern for links the server cannot read. Whoever has the full link has the key. |

**The broad shape that works everywhere:** an **organisation runs one instance**; an admin sets it up
once; people **join by invitation**; content is grouped into **shared spaces** (notebooks for us) with
a few roles; a separate, admin-controlled way to **publish to the web**. A school is one such
organisation, with classes as a ready-made layout on top.

So the suggestion is to build a general **Openote Server** (notebooks shared with people and groups),
and the school features (courses, distribution, review, hand-in) as a layer that a school switches on.
benschi11's spec already has the hook: the server's `features` list.

## 3. Setting it up simply

**Docker:** one image and a Compose file that includes an HTTPS proxy (Caddy gets a certificate on its
own). First visit to the address is a **setup page**: name the organisation, make the admin account.
No configuration files to edit.

**Cloudflare:** a **Deploy to Cloudflare** button. It builds the Worker from a public repository and
creates the storage the project declares, including Durable Objects and R2
([deploy buttons](https://developers.cloudflare.com/workers/configuration/deploy-button/)). The same
setup page follows. Storage fits well:

- **One Durable Object per notebook**, holding its logs as rows in its own SQLite. It gives each
  notebook one ordered writer, which the byte-offset appends need. Limits: 10 GB per object on the
  paid plan, 1 GB on free, rows up to 2 MB
  ([limits](https://developers.cloudflare.com/durable-objects/platform/limits)).
- **R2 for pictures, PDFs and video.** R2 objects are written whole, with no append
  ([upload objects](https://developers.cloudflare.com/r2/objects/upload-objects)), which suits blobs
  and media, which are write-once anyway.
- So the spec must describe **behaviour, not a folder on disk**: "the server's data is a `.onotebook`
  folder" is true for Docker and should be informative, not required.

**Joining (the part teachers do):** the admin, or a teacher, makes an **invite link or QR code**. It
opens Openote (or offers the download), which already knows the server's address, and the person signs
in or makes their account. A school can also put the address in a small settings file on managed
laptops (the Zorin case), so students only sign in. Nobody types a server address by hand.

**Sign-in, simplest first:** accounts made by invitation (email and password, or a one-time code), with
**Microsoft and Google sign-in as options** for schools that have them. Running a full OpenID Connect
provider inside a Worker is heavy; that is a reason to start with invitations and add single sign-on
when a school needs it.

## 4. Read-only share links

**Feasible, and most of it exists.** The browser demo already opens a whole notebook in memory and
draws it, handwriting and PDFs included. A share link would be the same web app, loading a notebook
from the server instead of from the demo file. With Openote installed, the same link opens in the app,
as a read-only notebook that follows the owner's changes.

**The first trap is history.** A notebook's logs hold every deleted draft. A link that served the
logs would let anyone with it open Earlier versions and read what the owner deleted. So **a link
serves a snapshot**, the current pages only. The owner's app makes it, exactly as the Openote file
export already does (that export carries no history), and uploads it; the server stores and serves it
without reading it. That keeps both servers simple and the "server never reads content" rule intact.
The owner's app refreshes the snapshot as they edit, or the owner chooses "share this version" to
freeze it.

**Security, as a checklist for the design:**

- A link is a **capability**: a long random token (at least 128 bits), stored on the server only as a
  hash, for **one notebook**, read-only, **revocable**, with optional **expiry** and optional
  **password**.
- The owner sees each link, when it was last opened and how often, and can switch it off.
- **Admin switches** on the server: links allowed at all, for whom (teachers yes, students no by
  default in a school), longest expiry.
- Web pages served for links say `noindex`, so search engines do not list them, and the server limits
  how fast links can be tried.
- **Optional: links the server cannot read.** The snapshot is encrypted in the owner's app and the key
  goes after `#` in the link, as Excalidraw does. The server cannot read it, but revoking only deletes
  the stored copy, and a link pasted into the wrong place gives away the key.
- Minors: in a school, a public link to a student's work is a data-protection decision, so it is the
  admin's to allow, never the default.

**Costs:** the web app is a few megabytes (the PDF engine alone is about 3.8 MB, fetched only for a PDF
page), so a first visit is slow on a phone. A plain HTML rendering for links could come later.

**A personal use, too:** a person with their own Cloudflare account could run the same server just
for links: "share this notebook with my study group". That fits the owner's earlier Cloudflare idea and
needs no school.

## 5. What this changes in benschi11's plan

Keep the core: the server carries logs, never reads them, enforces access, one instance per
organisation. Change or add:

1. **Generalise** to an organisation with people and groups; school features as a switchable layer.
2. **Setup:** first-run setup page, invite links and QR codes, a settings file for managed laptops;
   single sign-on later and optional.
3. **The spec describes behaviour**, so Durable Objects and R2 can implement it; on-disk layout is
   informative.
4. **Snapshots** as a resource: published by the owner's app, served for links (and usable for
   "publish without history", the gap found in the review).
5. **Review one page across the class**, and **distribute**, as first-class teacher screens.
6. The other gaps from the review: names for who wrote what, where a handed-in page sits, last-writer-
   wins inside one text box, the teacher's laptop holding every student's notebook, erasure requests.
7. **A shared test suite** that both servers must pass.

## 6. For the grilling session

Answered on 2 December. The answers and the plan that follows from them are in
[server-plan.md](server-plan.md).

1. **Who sets it up?** An IT person at a school, a confident teacher, or anyone? (It decides whether
   Docker without a proxy, or only the Cloudflare button, is the "easy" path.)
2. **The first version:** sharing notebooks with people and groups only, or with the school layer
   (classes, distribute, review) from the start?
3. **Sign-in:** invitation accounts first, single sign-on later? Which providers matter (Microsoft,
   Google)?
4. **Class layout:** copy OneNote's (Library, Shared, per-student, teacher-only) or simpler?
5. **Hand-in:** benschi11's submission notebook, OneNote's page locking, or both?
6. **Share links:** in the first version or after? Live or frozen by default? The server-cannot-read
   option at all?
7. **Erasure:** what happens when a student or parent asks for a student's data to be removed, given
   logs are never rewritten?
8. **Who builds what:** benschi11 on the C# server and spec; the owner on Cloudflare and the app's side?
   One repository or two?
9. **Pricing and limits:** none from the project, but what does a school need to know about Cloudflare's
   free and paid limits before choosing it?
