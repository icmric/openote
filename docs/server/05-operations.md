# 05. Setting up, running and looking after a server

What the person who runs a server does, from nothing to years of use. Plan §2 chose the two hosts
(Cloudflare and Docker, one program); this says exactly what happens on each. Screens named here are
drawn in [07-screens.md](07-screens.md).

## 1. Who does what

| Person | Does |
|---|---|
| **Whoever sets it up** (a confident teacher, or IT) | Chooses a host, follows one guide, finishes the setup page, becomes the first admin |
| **Admins** | Everything after setup, from the Organisation window in the app (07 §3) |
| **IT** (Docker) | Keeps the machine running and the data folder backed up; nothing inside Openote |
| **Nobody** | Updates. They install themselves (§4) |

## 2. Setting up on Cloudflare (from the app)

**Before starting:** a Cloudflare account made for this with an organisation email address (plan §2),
and about 15 minutes.

1. In Openote, **Notebooks ▸ Add notebook ▸ Set up a server**, then **Cloudflare** (07 A9).
2. The app opens Cloudflare's *Create token* page with these permissions already ticked, through a
   token template link: Account ▸ *Workers Scripts: Edit*, Account ▸ *Workers R2 Storage: Edit*,
   Account ▸ *Account Settings: Read*. (A custom domain later adds Zone ▸ *Workers Routes: Edit* for
   that domain only.) The person makes it and pastes it into Openote.
3. The app checks the token (`/user/tokens/verify`), reads the account id, and shows what it will
   make: *a Worker called `openote`, a storage bucket called `openote-files`, and a daily update
   check*. **Set up** starts it.
4. The app downloads the latest server release, checks its signature (the same Ed25519 keys and
   `SHA256SUMS` as app releases, `packaging/signing/README.md`), and through Cloudflare's API:
   - makes the R2 bucket;
   - uploads the Worker with its Durable Object classes (`Org`, `Space`, `Notebook`) and their
     migration, the R2 binding, and a daily Cron Trigger;
   - sets the secrets `SESSION_KEY` (32 random bytes, made on this device and never shown) and
     `CF_TOKEN` (the pasted token, so the server can update itself), and a one-time `SETUP_TOKEN`;
   - turns on its `workers.dev` address.
   Each step is shown as it happens and can be retried; a failure says which step and leaves
   everything made so far in place, so trying again carries on rather than starting over.
5. The app opens the server's setup page (§3) with the setup token, so only this person can finish it.
6. Finishing setup signs this device in as the first admin. The new server appears in the sidebar and
   the Organisation window opens.

**Why from the app:** no GitHub account and no command line (plan §2). The token is used once on this
device and then kept only inside the Worker as a secret. The app does not keep it.

## 3. Setting up with Docker

**Before starting:** an always-on machine with Docker, an SSD, a web address that points at it, and
ports 80 and 443 open (or a Cloudflare Tunnel).

```yaml
# compose.yaml, from the guide
services:
  openote:
    image: ghcr.io/icmric/openote-server:1
    restart: unless-stopped
    environment:
      OPENOTE_ADDRESS: https://notes.riverside.example
    volumes:
      - ./data:/data
  caddy:
    image: caddy:2
    restart: unless-stopped
    ports: ["80:80", "443:443"]
    command: caddy reverse-proxy --from ${OPENOTE_ADDRESS} --to openote:8080
    volumes:
      - ./caddy:/data
```

1. `docker compose up -d`.
2. `docker compose logs openote` shows one line: **Open https://notes.riverside.example/setup?code=…
   to finish setting up.** The code is single use and lasts until setup is done, so nobody who finds
   the address first can claim the server.
3. The setup page (§3.1), then the same as Cloudflare from step 6, on whichever device opens the link
   it gives.

**Settings by environment variable** (everything else is in the Organisation window):

| Variable | Default | Means |
|---|---|---|
| `OPENOTE_ADDRESS` | required | The public address, used in links |
| `OPENOTE_PORT` | `8080` | Port inside the container |
| `OPENOTE_DATA` | `/data` | Data folder |
| `OPENOTE_PROCESSES` | the number of cores | Processes to run, one per core (09 §2.2) |
| `OPENOTE_MAX_OPEN_NOTEBOOKS` | from the memory it has | Notebooks held open at once; sized from the machine unless set (09 §2) |
| `OPENOTE_TRUST_PROXY` | `true` | Read the client address from the proxy, for rate limits |
| `OPENOTE_CLASS_FEATURES` | `1` | Turns on class features (hand-outs, marking, feedback, new class teams). Off by default: parked for launch. On Cloudflare it is a Worker variable of the same name. Existing class data is never touched either way |

### 3.1 The setup page

Served by the server at `/setup`, only while `org.state = 'setup'`, only with the setup token or code.
One page, top to bottom (07 S1):

1. **What kind of organisation?** School or Business (choice cards).
2. **Name** of the organisation; **time zone** (guessed from the browser, changeable); **language**.
3. **Updates:** *Update automatically* (ticked), and the time (*Midnight*).
4. **Your name**, as the first admin.
5. **Recovery code.** 24 characters, shown once, with *Copy* and *Download*. The page will not finish
   until the person ticks *I've saved the recovery code*. Stored only as a hash.
6. **Finish.** The page then shows *Open in Openote* (the link carries a one-time admin join code) and
   the address and code for setting up from another device.

## 4. Updates

### 4.1 How an update runs

Once a day (Cron Trigger on Cloudflare; a timer on Docker) the server reads the project's release
list on GitHub. For a newer server release:

| Step | Ordinary release | Urgent release |
|---|---|---|
| Download the bundle and `SHA256SUMS` + signature | at once | at once |
| Check the signature against the built-in keys; check the hash | at once | at once |
| Install | at `updates.time` in the organisation's time zone | at once, after the check |
| Health check: the new version answers `/healthz` and opens the Org database read-only | within 2 minutes | within 2 minutes |
| If the health check fails | roll back to the previous version, record why, try again next day | the same |

A release that fails its signature is deleted and recorded, and never installed. **Nothing is ever
installed that the built-in keys did not sign**, whoever asks.

- **Cloudflare:** the Worker uploads the new version with `CF_TOKEN`. Durable Objects carry on with
  their data; Cloudflare keeps the previous versions, so rollback is re-deploying the last one.
- **Docker:** the launcher (the program the container actually runs) keeps verified releases in
  `/data/releases/`, starts the newest, and goes back to the previous one if it fails its health check.
  The launcher itself changes only with the image; the Organisation window says when a newer image is
  out (*Run `docker compose pull`*), which is rare.

Live connections get `bye` with `update` and a spread wait (03 §10), so apps return over a minute.

### 4.2 Database changes in an update

Each actor's database carries a schema version. A new release migrates an actor the first time it
opens it, inside one transaction, **adding only**: new tables, new columns with defaults. A column is
never dropped or renamed in the same release that stops using it, so rolling back one release always
works. A release that needs more than that says so and is never marked urgent.

### 4.3 When automatic updates are off

The Organisation window shows *Update available* with what it fixes, and **Install now** (07 A5).
An urgent one is marked as a security fix. Apps newer than the server tell admins it is behind.

## 5. Backups and restoring

**Cloudflare** keeps every Durable Object's data restorable to any point in the last 30 days, and R2
files are never changed in place. The guide shows how to restore, and says plainly that Openote does
not hold a separate copy.

### 8b. A copy kept in a folder on a device (23 Dec 2026)

From the Archive part of the updates window an admin can have the app save a locked archive of the server
into a folder, about once a day while the app is open, keeping the newest seven and touching nothing else in
the folder. The file name ends in a tag of the archive key, so two devices or servers sharing a folder never
drop each other's copies. The folder can be one Google Drive, OneDrive or SharePoint syncs, which takes the copies off the
device with no sign-in on the server. The archive key is made in the app and shown once; the app keeps it too
only so the next copy can be made. The window says when the last copy was saved, or that the last try failed
(the folder gone, the server away). Switching it off leaves the files. It runs only while the app is open and
the person is an admin there.

### 8c. A copy kept in another place, from the server itself (23 Dec 2026)

An admin gives the server an S3-compatible store (Amazon S3, Cloudflare R2, Backblaze B2, Wasabi, MinIO) or a
WebDAV folder (Nextcloud and most others), the server's name typed to confirm. The server tries the place with a
small file before it keeps it, makes an archive key (shown once, kept by the server only to lock each page) and
from then on puts a locked archive there about once a day. A copy is a folder `openote-archive-<date>-<time>/`
of numbered pages (`000001.jsonl` …) and, last, `DONE`; a run is spread over alarms, a few pages at a time, so
one run never holds the server up, and a failed run is tried again after an hour, doubling to a
day. A place that does not work gives one answer whatever went wrong there, so it cannot be used to find out
what is listening where; the reason is in the server's own log. Only finished copies of its own name are dropped beyond the number kept (7); anything else in the place is
left alone. Restoring: choose all the pages of one copy when setting up a new server (the app sorts them by
name). Credentials and the key are never sent back to anyone. The address must be https and not a private
network (a rogue admin cannot aim the server at its own network), judged by where the name really points: Docker
checks as it connects (`guarded-fetch.ts`), Cloudflare's own `fetch` refuses them. Redirects are never followed; a Docker server on a private network sets
`OPENOTE_OFFSITE_PRIVATE=1` to allow http and private addresses.

**Google Drive and OneDrive.** (Google is parked, 25 Dec 2026: its client has a secret, which cannot be public, and
registering is too much to ask of server owners. It is offered only where the host sets its own registration; everyone
else uses a folder Google Drive syncs, §8b.) The admin picks one, the window shows a short code and a button that opens the
provider's page, and the admin types the code there (the sign-in for devices with no browser, so the server
needs no address the provider knows about). The server keeps the sign-in it is given and nobody can read it
back. It reaches only what Openote made: Google's `drive.file`, Microsoft's app folder (`Apps/<name>`). A
sign-in that was withdrawn shows as a failed copy, and the admin signs in again.

Each provider has to know the program. The registrations are in `core/src/offsite/apps.ts` (`BUILT_IN`; never Google's, whose secret may not go in public code), one for
every Openote server; a provider with none is not offered. A server owner can use their own instead:

| | Docker | Cloudflare | Value |
|---|---|---|---|
| Google | `OPENOTE_GOOGLE_DRIVE_APP` | `GOOGLE_DRIVE_APP` | the client id, a space, the client secret |
| Microsoft | `OPENOTE_ONEDRIVE_APP` | `ONEDRIVE_APP` | the application (client) id |

- **Google** (console.cloud.google.com): a project; turn on the Google Drive API; the consent screen for
  External users with the scope `drive.file`, then **publish it** ("In production": while it is "Testing" every
  sign-in ends after 7 days); a client of the type *TVs and Limited Input devices*.
- **Microsoft** (entra.microsoft.com, App registrations): a registration for *any organisation and personal
  Microsoft accounts*, no redirect address; Authentication: *Allow public client flows* on; the Graph
  permissions `Files.ReadWrite.AppFolder` and `offline_access`. No secret.

### 5a. Going back to an earlier time (Cloudflare, 23 Dec 2026)

An admin chooses a day and time inside the last 29 days in the Organisation window (*Go back*) and types the
server's name. Every notebook the earlier state had is asked to go back first (a check pass, then the
real one, so one that cannot stops it before anything has moved), then the organisation itself. Each
actor goes back through Cloudflare's own point-in-time recovery of its storage and restarts. Notebooks
made after the chosen time are left alone; devices send what they hold that the server no longer does.
Pictures are stored separately and are not put back.

**The copy from before is kept, and contained.** Before anything moves, each actor takes the
bookmark that undoes the going back. They are written to a record in the file store, outside every
actor's database, so going back does not erase them. No route a signed-in person can reach reads that
record or uses a bookmark in it: the window only says that a copy exists and until when (30 days).
Using it (`POST /api/v1/org/rollback/undo`) needs the server's `SETUP_TOKEN`, a secret in the hosting
account, **and** the recovery code, with the same guess limit as the recovery page. So whoever went back, or
took an admin's place, cannot bring back the earlier state, and the owner can.

The audit trail survives: what it held after the chosen time is carried across (marked as kept) and
"server.rollback" says who went back, to when, and until when the earlier state is kept. Going back
again from a copy keeps its own copy, so it can be flipped back once more.

A new admin asks an established one first (23).

**How exact the time is.** Cloudflare writes a change into its history about two minutes late, and a time gives
what had been written by then, so the state can be up to that much earlier than the time chosen. So
(`core/src/util/history.ts`):

- a notebook made just before the time, not in its own history yet, goes to its first moment that is; one only
  minutes old stays as it is. A notebook whose history should be there and is not stops the whole thing, with
  nothing moved;
- the server's first ten minutes, from its setup or from a restored archive, cannot be chosen;
- an organisation found empty afterwards goes forward again by itself (`server.rollback-failed` in the log), and
  a notebook found empty goes back to where it was.

**Tried on Cloudflare itself** (24 Dec 2026, a throwaway server made for it, `server/tools/cloudflare-check`):
notebooks, a picture, a second person, a notebook deleted afterwards and one made afterwards; an archive of it
into another Worker; going back, writing and removing someone there; and the owner's undo. The local runtime
has the calls but keeps no history, so a change to this is tried that way again.

**Docker backups are the organisation's** (plan §2). The server helps:

- Each night at `backup.time` it writes a consistent copy into `/data/backups/<date>/`: every
  database through SQLite's backup call (safe while running), plus new segments and files (they never
  change, so each night copies only what is new, by hard link when the disk allows).
- It keeps `backup.keep` nights (14) and deletes older ones.
- **Backups are encrypted** with a key the admin is shown once at the first backup (10 §9), so a
  copied backup folder is unreadable on its own. Restoring asks for it.
- The Organisation window shows when it last worked and how big it is, and warns if a night failed
  or the disk is nearly full.
- The school's own backup copies `/data/backups/` off the machine. The guide says this is the step
  that matters.

**Built (22 Dec 2026):**

- **Nightly copy** of every database, the files, the secrets and the alarms index into
  `/data/backups/nightly-<date>-<time>/`, at the time and for the number of nights the organisation's
  settings give (`backup.time`, `backup.keep`, changed through `PATCH /api/v1/org/settings`; the
  environment variables `OPENOTE_BACKUP_TIME` and `OPENOTE_BACKUP_KEEP` are only the first values,
  and `OPENOTE_BACKUP_TIME=off` turns backups off). Files already held by last night's backup are
  hard-linked, not copied again. A failed night is written to `backups/last.json` and shown.
- **Locked with a key.** An admin makes a backup key (`POST /api/v1/org/backups/key`, board B8): 24
  letters and numbers, shown once. Only its public half is kept, so the server locks every backup
  without being able to open one. Each backup folder holds `key.json` (a random data key, wrapped
  to the key) and every file is encrypted with its own sub-key in 64 KiB authenticated chunks, so a
  changed, reordered or cut-short file is refused. The data key itself stays in `/data/backup-key.json`,
  never in the backups folder. Until a key is made, backups are written unlocked and the window says so.
- **Admin routes:** `GET /api/v1/org/backups` (time, nights kept, last try, whether a key is set),
  `POST /api/v1/org/backups/now`, `POST /api/v1/org/backups/key`.
- **One server to a data folder.** A second one started on the same folder waits until the first has
  stopped, and the restore command refuses while a server runs (`host-node/src/lock.ts`).
- **Restoring, on the same server or a new one.** Stop the server, then
  `openote-server restore <name> [backup key]` (the key can also be in `OPENOTE_BACKUP_KEY`). With no
  name it lists the backups. For a server that is gone, copy one `nightly-…` folder to the new
  machine, anywhere, and give its path instead of a name. The backup is opened into a side folder
  first and every database is checked, so a wrong key or a damaged file stops it before anything is
  touched; then what was there moves to `backups/replaced-<time>`, the backup goes into place, every
  notebook gets a new epoch, and the data key comes with it so the new server keeps locking its
  backups for the same key. Apps send again whatever the backup was missing.
- **Power cuts.** SQLite now commits with `synchronous=FULL` (a commit is a batch of one device's
  edits, a few a second at most), so what a device was told is safe is on the disk. A slow disk can
  set `OPENOTE_DURABILITY=normal`, which risks the last moments before a power cut. Uploaded files
  were already synced to disk before their answer. Cloudflare's storage is already durable.

**Restore from the Organisation window (built).** Backups ▸ **Restore** lists the backups, asks for the
backup key of a locked one and the server's name typed, and says what is replaced. `POST
/api/v1/org/backups/restore` opens the backup into a side folder and runs SQLite's check on every
database first (a wrong key or a damaged file refuses with nothing touched), writes
`backups/restore-pending.json`, and a supervised server restarts; the swap is done at start-up, before
anything opens the data, and the data it replaces is kept in `backups/replaced-<time>`. An unsupervised
server says to restart it by hand. The swap can be cut off at any step (a power cut) and the next start
finishes it, or puts everything back if it cannot; then the window says the restore failed.

**Backing up and opening run in a process of their own**, so the server keeps answering however big it is. One
at a time: `backups/busy.json` names the process, and one left by a process that is gone is ignored. A request that takes
longer than 20 seconds is answered with `running`, and the window follows it through `GET /api/v1/org/backups`
(`running`: `backup` or `restore`, `restoreFailed`). A backup that cannot be read is marked damaged in the list. **Check.** Each finished backup is opened straight away (every database
passes SQLite's check, the secrets read, every new file's locks verify) and the window says so; the
person's own backup key is the one thing it cannot test.

**Restoring is safe because every device has its own copy.** A restored server is behind the devices.
Each restore (and each fresh import, §8) gives the server a new **epoch** id; an app that meets a new
epoch (03 §5.1 `welcome.epoch`) whose `lastPos` is below its own `have`:

1. sends again every op of its own that the server's `logs[].lastSeq` shows is missing (it has them
   all in its own log);
2. downloads from position 0 and skips what it already has, by `(device, seq)`, as it does now.

**The epoch must change on every restore, however it is done**, or new batches could take positions
an app thinks it already has. So each database in a nightly backup is written with a flag that makes
the server give it a new epoch the first time it is opened, whether IT copies the folder back by hand
or uses `openote-server restore`. On Cloudflare a restore is done from the Organisation window (*Restore
to an earlier time*), which uses Cloudflare's point-in-time recovery and then sets a new epoch. As a
second guard, an app that finds `lastPos` below its own `have` treats it as a restore even if the
epoch is unchanged.

So a restore loses nothing that any device still holds. What only the lost part of the server held
(a device that has since been wiped) is what a backup can't bring back, and the guide says so.

## 6. New devices, and lost ones

Each person can use 2 devices at once on a school or business server, 10 on a Just me server
(`devices.max`, 02 §2; an admin can change it, 1 to 20, in the server window), with no new approval.
An admin can also turn off `devices.selfAdd` (owner, 25 Dec 2026): people then cannot make an Add a
device code, and only an admin can make them a sign-in code (admins can always add their own). A new
device brings every notebook its person is on in that server, and the notebooks they make later
appear on all their devices; hiding one on a device stays on that device (`mine` in the session answer):

| Situation | What they do |
|---|---|
| **New device, old one still to hand** | On the old one: Settings ▸ Connections ▸ Devices ▸ **Add a device**. It shows the server address and a one-time code (15 minutes, 07 A8). On the new one: Add notebook ▸ Join with a code. The new device is that person at once, with their classes and notebooks |
| **Old device lost, broken or wiped** (a teacher) | An admin opens People, chooses the teacher, **Sign-in code** (07 A9): one time, 24 hours, given in person. Optionally revokes the lost device in the same place |
| **A student's device is lost** | Their teacher, or an admin, makes a sign-in code the same way |
| **An admin's device is lost** | Another admin makes a sign-in code. Every school is advised to have two admins, and the Overview says so while there is only one |
| **The only admin's only device is lost** | The recovery code (below) |

A sign-in code is as good as the person's identity for a day, so it is shown only to admins (or the
student's teacher), never sent anywhere, and its use is audited and shown to the person on their other
device: *A new device signed in as you on 4 December.*

## 7. Recovery

For the one case the app cannot handle: every admin's device lost (plan §4).

- **On the server's page** `/recover`: enter the recovery code. The page gives a one-time admin join
  code (and its link), valid 1 hour. Joining with it makes a new admin. The recovery code
  is then replaced, and the new one shown once.
- **From the app** (Servers, and Join: *Use a recovery code*) the same call is made as data, and the
  app brings the new recovery code itself (`newRecoveryCode`), kept on the device before it is sent.
  That makes the call safe to repeat when its answer was lost: the same old code with the same new
  code, while that new code is still the one in force and for at most a day, is answered again with
  a fresh sign-in code and changes nothing else. The old code alone, or with any other new code,
  gets nothing. Without `newRecoveryCode` the server makes the new code, as the page does.
- **On a Just me server** the code it gives brings back the owner instead: the device that joins with
  it signs in as the owner, with all their notebooks, and no second person is made (owner, 19 Dec
  2026: multi-device admin on personal servers).
- **On Docker** also: `docker compose exec openote openote-server recover` prints the same one-time
  code, for an IT person who has the machine but not the recovery code.
- Every use is audited, and the next time any admin opens the Organisation window it says *Recovery
  was used on 3 March to add “Jo Smith” as an admin.*

## 8. Moving to another server

Schools will move: to a bigger machine, from Cloudflare to their own hardware, or the other way. A move
must be seamless for everyone but the admin: **nobody re-joins, nothing is lost, and apps follow by
themselves.** Three cases, from the most common:

### 8.1 Same address, new machine (the easy one)

When the server uses the school's own domain (`notes.riverside.example`), most moves are just moving
the data and pointing the address at the new place:

- **Docker to bigger Docker:** stop the old container, copy `/data` (or restore last night's backup) to
  the new machine, start it, point the address at it. Apps see a short disconnect and carry on.
- **Any host to any host at the same address:** the move below (§8.2), then point the address at the
  new server instead of using `moved`.

**This is why the guides recommend the school's own domain from the start**, even on Cloudflare: the
address then belongs to the school, not to a host, and any later move is invisible to apps.

### 8.2 To a different host or address (Move server)

From the Organisation window, **Move server** (07 B5). Built so the old server keeps working until
the last moment:

1. **Prepare the new server.** Set it up as in §2 or §3 up to its setup page and choose **Bring an
   organisation here**. It shows a one-time move code and stays empty.
2. **Copy while running.** On the old server, enter the new address and move code. The old server
   checks the new one is an empty Openote Server speaking a protocol both understand, then copies
   everything in the host-neutral **organisation archive** format (spec 15 §16): the organisation, people,
   public keys, spaces, grants, every notebook's batches with their positions and epochs, segments,
   files and hand-ins. People keep working on the old server while this runs; it can take hours for
   a large school, shows progress, and resumes after a drop.
3. **Catch up.** The old server then sends what changed during the copy, again and again, each round
   smaller, until a round takes under 10 seconds.
4. **Switch.** The old server pauses writes for that last round (apps keep working offline and hold
   their changes, as on any short disconnect), sends it, the new server checks every notebook's
   position and digest match, and only then does the old server switch to `moved`. If any check
   fails, nothing switches: the old server resumes and the admin sees why.
5. **Apps follow.** Each app is told `moved` with the new address, checks the new server has the same
   organisation id, signs in there with its own key, and carries on from its own positions (spec 15
   §16). Nobody joins again.
6. **The old server stays as a signpost.** It answers only `moved` until the Organisation window on the
   new one shows every device has arrived (or 90 days pass), then the admin removes it (§9).

The move is the same code whatever the two hosts are (Cloudflare to Docker, Docker to Cloudflare,
Docker to Docker), because both speak the same archive format. Moving to an older server version than
the old one is refused; the new one is updated first.

### 8.2a The organisation archive (built 22 Dec 2026)

The part of Move server that works today, on both hosts, by hand: an admin saves an **archive** from
the server's updates window and a new server that has not been set up takes it back (at its setup
step, **Restore**).

- **What is in it.** Every table of the Org actor and of each Notebook actor (rows as JSON, bytes as
  base64url), and every file and sealed segment, in pages of about half a megabyte. Left out: the
  server's own secrets, sessions, replay memory, rate counters, update history and the host's own tables
  (names starting with `_`); the new server makes its own. Devices keep their keys, so people sign in again as they were (same address), or an admin
  signs in with their **recovery code** (its hash is in the archive) and everyone joins again with a
  new code (new address; request signatures name the address).
- **Locked.** The app makes a 24-character archive key, shows it once (tick to carry on) and sends it
  with each page request; the server never keeps it. Each page is AES-256-GCM under a key from the key
  and the archive's id (HKDF), and the page's place and "last" flag are covered, so a page cannot be
  moved, taken from another archive or cut off. Web Crypto only: the same code runs on Workers and Node.
- **Routes.** `POST /api/v1/org/archive` (admin, signed) `{key, cursor}` gives `{line, next}`; the app
  writes `line` as one line of the file. `POST /api/v1/org/archive/import` (setup code only, and only
  while the server is not set up) takes `{code, key, line}`; pages go in order (a repeated page is
  harmless), the server becomes the organisation only when the last is in, and every notebook gets a
  new epoch. The app sends a page again after a dropped connection, on both sides, except the first. An
  import that is given up leaves nothing behind: setting the server up as new clears it first. An archive from a newer format or a newer database is refused with the version to update to.
- **What it is not.** It is a copy at one moment, taken while people work, so edits during it may
  or may not be in it; devices fill the rest back in from their own copies (§5). It only helps if it
  was made before the server was lost: the app says so beside the button. Cloudflare also keeps
  durable-object data for 30 days (§5a).

**Carrying on at a new address (built).** The organisation's id is public (anyone can read it at
`/.well-known/openote`), so a fake server could repeat it. The proof is therefore a **signing key**: the
organisation makes an Ed25519 key the first time it is asked, keeps it in its own database (so every
backup and every archive carries it, and a moved or restored server can still prove itself), publishes
the public half as `key` in `/.well-known/openote` and in the session answer, and signs
`openote-org-v1\n<address that is answering>\n<nonce>` for `POST /api/v1/org/prove`. Nothing else is ever
signed with it. A device remembers the key at its first sign-in (never replaced: a different key later
is `wrong_server`). **Settings ▸ Connections ▸ the server ▸ Change address** then: (1) reads
`/.well-known/openote` at the typed address and refuses unless `org`, `key` and `state: active` match;
(2) asks for a signature over a fresh nonce and checks it against the remembered key for *that* address,
so an answer a fake server got from the real one (which names the real address) fails; (3) signs in
there with the device's own key, which fails if the server does not know the device; (4) only then
switches the account's address and closes the notebooks' connections so they open again at the new
address. Up to step (3) nothing is sent and nothing changes. Unsent edits are in each notebook's own log
on the device, which the switch never touches; they are sent after the switch like any others (the
restored server's new epoch makes devices send what it lacks). A device that never signed in since this
was built has not learned the key and cannot tell: it must sign in once at the old address first, or join
again with a new code. Trust is first-use: a device that first met a fake server at that address would
remember the fake key.

### 8.3 When the old server is gone

A dead machine, a closed Cloudflare account, no move possible:

1. Set up a new server and **restore from the last backup** (§5) at the same address if possible.
2. Every notebook gets a new epoch, so every app fills the new server back in with whatever the backup
   is missing, from its own copy (§5). Nothing a device still holds is lost.
3. At the same address, apps reconnect by themselves. At a new address, each person types the new
   address once (Settings ▸ Connections ▸ the server ▸ **Change address**); the app checks it is the
   same organisation and carries on, without re-joining.

With no backup at all, a new server can be **rebuilt from the devices**: an admin sets up the
organisation again with **Rebuild from devices**, people rejoin with a code, and each device offers to
upload its copy of the notebooks it had. History comes back from whichever devices still hold it.
This is the last resort and the guide says so.

## 9. Removing a server

**Remove this server** in the Organisation window (admins), after typing the organisation's name:

1. Offers **Export everything** first (the same bundle as a move).
2. Tells every app that the server is closing. Each app keeps its notebooks **as they are** on the
   device, no longer synced, and says so (plan §6.11, "Students keep their copy").
3. Then, on Cloudflare, deletes the Worker and bucket through the API; on Docker, stops answering and
   tells IT to remove the container and data folder.

An app whose server is simply gone (nobody removed it properly) keeps working offline, says *Can't
reach “Riverside High School”* after 15 seconds, and after 30 days offers to keep the notebooks as
ordinary ones on the device.

## 10. Watching it run

| Where | Shows |
|---|---|
| Organisation window ▸ Overview (07 A5) | Health, version, last update, people and devices, storage against limits, last backup, Cloudflare free-plan use against its daily limits with a warning at 80% |
| `/status` page (open) | Working or not, version, when it last updated. Nothing about people or content |
| `/healthz` (open, JSON) | `{"ok": true, "version": "…", "db": "ok", "files": "ok"}`, for IT monitoring tools |
| Logs | Docker: `docker compose logs`, one line per event, never content, never names (ids only). Cloudflare: Workers logs, the same lines |

## 11. Costs

Plan §9 has the Cloudflare figures. The Organisation window shows this month's use beside the free
plan's limits, so an admin sees a limit coming. On Docker the cost is the machine.

## 12. The guides

One per path (plan §2): *Set up on Cloudflare*, *Set up with Docker*, *Your first class*, *Restoring
from a backup*, *Moving the server*. Each with what you need before you start, a time estimate,
screenshots, and how to check it worked; tested on a fresh account and machine by someone who has
never done it.
