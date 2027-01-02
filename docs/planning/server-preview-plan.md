# Shipping the server as a preview: what it would cost (plan only)

Written 29 Dec 2026. **Brought up to date on 3 Jan 2027: read section 7 first.** Eric would like to ship the server in this launch but not push the release back by
more than about two weeks (so about Tuesday 12 Jan 2027). His worry: a preview means a lot of debt to support.
This lists what we would be stuck with, what already limits it, what to settle first, and a schedule.
Nothing here is built.

## 1. What we would be stuck with

The first public server is the last time we can change these freely. After it, real people hold data in them.

| What | Why it sticks | Can it change before launch? |
|---|---|---|
| **The server's database steps** (`ORG_MIGRATIONS`, about 26 steps, plus the notebook and file stores) | Additive only. A step a public server has run can never be edited or removed. Today they include tables for parked class features (hand-outs, held work, feedback, layouts) and one number (25) reserved for find-a-person. | **Yes, once.** No server was ever public, so the list can be rewritten as a clean baseline, or the parked tables left out. All test servers are remade anyway (see the renumber plan). |
| **Cloudflare setup names** (`OrgObject`, `NotebookObject`, `FileObject`, binding names, migration tags `v1` and `v2` in `wrangler.jsonc`) | Cloudflare keeps data by class name. Renaming a class later means moving every server by archive. | Yes, once. |
| **Links people share** | An invite or join link is pasted into messages and kept. It carries the server address, `openote://join`, the `/web/` viewer path and a long secret after the `#`. | Yes, before launch. After it the shapes must keep working. |
| **Join code shape** | Seven digits with a check digit. Older apps read only the old 8-character form. | Settled (Eric: keep the 7th digit). |
| **Sync format** (the log of numbered edits, ink, the format gate in ADR-0009) | Local notebooks use it too, so it is stuck whether or not servers ship. | Not a server cost. |
| **Wire protocol** (`protocol=1`, `minApp`, unknown keys ignored, `upgrade_required`) | Every app that ever joined must keep working or be told to update. The rules for this already exist. | Fix the app's hard-coded `1.1.0` (see renumber plan) before launch. |
| **Archive and backup formats** (`ARCHIVE_FORMAT = 1`, locked backup files, the key file, copies on OneDrive, S3 or a folder) | People keep these files. Restore must read old ones for ever. | Not after launch. Check the version field is where we want it. |
| **The admin activity log chain** | A hash chain that is checked. Its record shape cannot change without breaking the check on old entries. | Last chance to tidy. |
| **Keys we cannot swap quietly** | Two release signing keys built into the app and servers, device keys, the key a server signs a change of address with. | Rules for rotation are written (`packaging/signing/README.md`). |
| **Later encryption** (`keyId` and `nonce` are empty placeholders) | Notebooks made before it stay readable by the host until converted. It is planned and sized (`docs/server/11`). | Document it as a known limit. |
| **Support for things we do not control** | Cloudflare's sign-in scopes and API, Docker, the Microsoft and Google registrations, hosts' quirks. These change under us. | No. This is the real ongoing cost. |

## 2. What already limits the debt

- Steps are additive only, and a guard test fails if a released server version's code changes
  (`release-fingerprints.json`).
- Old apps and servers are told, not broken: `minApp`, the protocol range and `upgrade_required`. Unknown
  fields are ignored on both sides.
- The format gate: a new stored format is written only once every device can read it (ADR-0009).
- A proof that an update keeps everything, on both Docker and Cloudflare (`tools/upgrade-check.sh`).
  It builds an older server, fills it, upgrades and checks nothing moved. It must keep running from 0.1.0.
- **An escape hatch.** A whole server can be moved to a new one by archive, even from a broken one. If a
  step ever has to change, people can be moved instead of patched.
- Features that are not ready are off: class features (`Features.classes`), joining across servers, Google
  Drive backups, Send for review, Android.
- "Preview" in the name and the notes sets expectations.

## 3. Worth settling before launch

1. **The baseline.** Rewrite the database steps as one clean baseline, or at least cut the steps for parked
   class features. Recommended: baseline, since it is free now and impossible later. About one day plus a
   full upgrade run. Needs Eric's yes.
2. **Link shapes.** Read the join link, the invite link and the viewer path once more and freeze them. Half a day.
3. **What "preview" promises.** Suggested wording for Eric to confirm: *Updates keep your data. If a change
   cannot be an update, you will be told and can move by archive.* That is already true and keeps us honest.
4. **Names.** Cloudflare class names and binding names, as above.
5. **Hard-coded app version** in the server client, and `MIN_APP`. Small.
6. **Who checks joining across servers.** It stays off in a preview, so it does not block.
7. **Room in the baseline for share-link passcodes.** Another thread is designing links that end and carry a
   passcode (nothing approved). If Eric says yes it needs one column on the code table, `passcode INTEGER NOT NULL
   DEFAULT 0`, and maybe `max_joins INTEGER NULL` later. Expiry needs nothing new. If a baseline is written, decide
   with Eric whether these columns go in it or come as a later step. Design: `web-sharing/expiry-passcode/design-note.md`.
8. **Server owner docs.** A short setup and recovery guide must exist before real owners arrive. Drafts
   exist. Never publish before the server is live.

## 4. What must be done and tested to ship by about 12 Jan

Eric's own time is the slowest part. Real runs need his accounts and devices.

| # | Work | Who | Time |
|---|---|---|---|
| 1 | Decide: ship as a preview, baseline yes or no | Eric | 2 Jan at the latest |
| 2 | Renumber to 0.1.0, baseline migrations, fix the app version string, rebuild bundles, upgrade check | me | 2 days |
| 3 | Real runs: Cloudflare setup by sign-in, own domain, Docker by sign-in, Microsoft, Google and organisation sign-in, share and web viewer, Gmail alerts, OneDrive, going back on Cloudflare, two devices, a second admin | Eric, with me watching GitHub and fixing | 3 to 4 days |
| 4 | Fix what the real runs find | me | 3 days kept spare |
| 5 | Pre-release checklist on a packaged Windows build, then Linux | Eric and me | 1 day |
| 6 | Signing: run the key check, then tag and release | Eric | half a day |
| 7 | Release notes and changelog final | me | half a day |
| 8 | Owner guides finished, held back until the server is live | me | 2 days, in parallel |

Critical path: decision, 2 days of work, 4 days of real runs, 3 spare, 1 for the checklist, 1 to release.
That fits in 14 days only if the real runs start by 31 Dec and go well.

**Decide by Saturday 2 Jan.** If the key real runs (Cloudflare setup by sign-in, Docker, one real sign-in,
share and web viewer) have not passed by then, hide the server and ship on the date.

## 5. The fallback: the switch

Plan in `docs/planning/server-parked-switch.md`. About one day to build and one day for a full GitHub run,
since the Mac runners queue. Start by **Fri 8 Jan** at the latest to keep 12 Jan. Better: build it early as
an insurance and keep it out of the way. If the server ships, the switch is left on for everyone and costs nothing.
Class features stay off either way.

## 6. What changed since the review

- The OneNote link import merged into v1.0.4 after my first review. The *pending* mark on it in the changelog can come off after a check.
- Speed work and the dock and viewer fixes are still being merged. Re-check the changelog marks at release.

## 7. Where it stands on 3 Jan 2027 (v1.0.4 = 4f61b453, server 1.1.6)

**Eric's words (2 Jan):** decide closer to the date. He is fine with the release slipping a few days past 12 Jan
and fine with hiding the server if needed. Roles and a browser panel are wanted in the release. Passkeys: yes,
on every browser and platform. So the Saturday 2 Jan decision day in section 4 is gone. The real deadline is the
day the switch would have to start (below).

**What has moved since section 1 (the list of things we would be stuck with):**

- The baseline is done (30 Dec). Five steps now: the baseline, then share-link passcode, roles, browsers
  that manage, quicker counts. They can be folded once more before release (see the renumber plan).
- Link shapes: share links now end on a date and can need a passcode. The shape of a link did not change.
- New things that would stick after launch: the roles model (custom roles, starting roles Admin, Manager,
  Team lead, Member, Guest), the browser panel and its passkey rules, the log's plain sentences. The roles
  are a new set of permissions people will hold data against, so they are the biggest new thing to get right.
- Cost: the load work brought a 2,000-person server from about $470 to about $10 to $95 a month on Cloudflare,
  depending on how much is shared. The rest of the cost is Eric's own time, not money.

**What still blocks a server preview (in order):**

1. **No real run has passed on the new build.** The six tests of 30 Dec, the browser panel with Windows Hello
   and a role given to a real person have never been run by Eric. Everything else passed against stand-ins,
   copies and local servers. A real Cloudflare setup by sign-in (test 1) and a second person joining (test 5)
   matter most.
2. **Passkeys have not been tried on a real device.** The browser panel is built and tested, but a real
   Windows Hello, a phone and a hardware key are not yet proven. This one is also the riskiest for support.
3. **Going back in time on a real Cloudflare server** waits for Eric's yes (asked 2 Jan, no answer seen).
4. **Organisation sign-in with a real provider** has never run. A preview can say it is untried, or hide that one row.
5. **Notebook links on organisation servers** do not exist. Suggested: after the server release. Eric has not answered.
6. **Tailscale for Docker** is built and not merged. Suggested: out of the release until tried with a real
   account. Eric has not answered.
7. **At release only:** renumber to 0.1.0 and `fingerprint --record`, as the renumber plan says. Then the checklist.

None of these is code we know to be wrong. They are all "not yet proven on the real thing", and only Eric's
accounts and devices can prove them. If they have not passed by the last start day, hide the server.

**Last day to start hiding it: Thursday 7 Jan 2027, Friday 8 Jan at the very latest** (about one day to build and
one for a full GitHub run, which the Mac queue stretches to nearly two hours). That keeps 12 Jan. Each day the release
slips moves this day one day later. If Eric decides to hide, the build should start the same day, so it is
not left to the last moment. If he decides to ship, leave the switch unbuilt.

**The hide plan against the new screens.** Checked on 3 Jan. It still fits. The entry points are the same
and there are a few more to cover. The table in `server-parked-switch.md` is updated. The server window's
new pages (Overview, People, Roles, browser panel) sit behind the same one door, the server window, so one
switch at its entry covers them.
