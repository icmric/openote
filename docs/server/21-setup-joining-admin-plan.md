# 21. Simpler setup, joining and admin: plan and user stories

Status: **plan, 20 December 2026.** Design agreed with Eric the same day (mockups: the Claude artifact
"Setup, joining and admin design"). Builds on 04 (permissions), 06 (app integration), 10 (security),
14 (sharing) and 20 (updates). New looks go into the style guide first (CLAUDE.md), every string in
seven languages, new words in the word list (§11.2).

## 1. Decisions (Eric, 20 Dec)

1. **Add notebook** has three rows: *New notebook*, *Import*, *Join with a code*; *Set up a server* is a
   quiet link below. The three imports become one **Import**; the app works out what was picked.
2. **Codes are 6 digits** (shown `482 916`), 15 minutes, one use for Add a device; class and notebook
   codes stay long lived but each person is still let in by the owner or teacher.
3. **Share links** are `https://<server address>/j/<token or 6-digit code>`: the server's own address, so
   any server works. What Share copies is `/j/482916` (the code is the same secret as typing it, so it has
   the same rate limit), because the server keeps only a hash of the long token. Openote installed: opens it. Not installed: the server's page points to openote.org/download.
   That page is the one place a web viewer plugs in later; links already sent keep working.
4. **A link or code for a server already joined** just adds the notebook. For a new server it asks the
   person's name only.
5. **Gear** on the "On SERVER" line of a notebook in Manage notebooks, shown only to server admins, and
   it only jumps to that server's page in Settings. The separate "Connected to" line is removed.
6. **Roles are two layers.** Server role: *Admin* (several allowed) or *Member*. Notebook level: *Can
   view*, *Can edit*, *Can manage* (edit, let people in, make notebooks; no server rights).
7. **Add one of my devices** (since 25 December **Add device**, see [28](28-your-devices.md)) is its own screen (Settings, Servers) and signs in as the same person with
   the same rights. *Share* is only for other people.
8. **Update** is one button using the sign-in the app already has; no Cloudflare token typed, so
   nothing to keep on the device.
9. **Sign-in:** device key for everyone (already built). Organisations get *Sign in with Google /
   Microsoft* (OpenID Connect), default for School and Business; Just me defaults to device only; each
   can switch. Later in the first release.
10. **Second admin agrees** to making an admin, removing one, or moving the server only when there are
    two or more admins; a lone admin confirms.

## 2. User stories

Each has an id, used in test names (`// S-J1`). *Done when* is what a test or screenshot shows.

### Adding and joining

- **S-A1** As a teacher adding a notebook, I see three clear choices so I don't need to know what a
  server is. *Done when:* the dialog has New notebook, Import, Join with a code; golden screenshot.
- **S-A2** As someone importing, I press one Import and pick OneNote, a file or a folder. *Done when:* each of
  the three kinds of source starts its existing import.
- **S-J1** As a student with a code from my teacher, I type 6 digits and see what I am joining before I
  press Join. *Done when:* the summary card appears after the 6th digit; a wrong code says so plainly.
- **S-J2** As a first-time member, I am asked only for my name. *Done when:* no address field when the
  code is for a chosen known server or came in a link.
- **S-J3** As a member already on the server, the notebook just appears when I open a link or enter a
  code. *Done when:* no name step; the notebook is in the list.
- **S-J4** As someone adding my own second device, I type the 6-digit code from my first device and become
  me, admin included. *Done when:* the new device's role equals the old one's.
- **S-J5** As a guesser, I cannot get in by trying codes. *Done when:* the server rate limit, expiry and
  one-use rules have tests; a class code still only asks.

### Links

- **S-L1** As an owner, I copy a link for a notebook and send it. *Done when:* Share shows Copy link.
- **S-L2** As a recipient with Openote, the link opens it and runs S-J2 or S-J3. *Done when:* a link
  handler test parses address and token; works for any server address.
- **S-L3** As a recipient without Openote, I land on a page that tells me to get Openote at
  openote.org/download. *Done when:* the server's `/j/<token>` page shows it; a single place builds that
  page, ready for a viewer.

### Managing

- **S-M1** As a server admin, I see a gear beside "On SERVER" that opens that server's settings. *Done when:*
  gear absent for non-admins; tapping jumps to Settings, Servers.
- **S-M2** As anyone, I read "On SERVER" once, not twice. *Done when:* the "Connected to" line is gone.
- **S-M3** As a server admin, I press Update and the server updates itself. *Done when:* no token is
  asked; the new version shows after; an old server explains what to do.

### Roles

- **S-R1** As a teacher, I can edit, make notebooks, share and let people in, but cannot update, back up
  or make admins. *Done when:* every row of 04 §1 and §3 is enforced and tested for Can manage.
- **S-R2** As IT, several of us are admins. *Done when:* a second admin can be added and the last admin
  can never be removed.
- **S-R3** As an admin, making or removing another admin needs a second admin to agree when there are two
  or more. *Done when:* a lone admin gets a plain confirm instead.
- **S-R4** As a student, I can't make server requests. *Done when:* a member's signed request for an admin
  action is refused `forbidden`.

### Sign-in

- **S-S1** As a school admin, I connect Google or Microsoft once. *Done when:* a client id and allowed
  domains are saved; a test sign-in works.
- **S-S2** As a student, I press *Sign in with school* and return to Openote. *Done when:* the server
  sees the verified email; roles can follow groups.
- **S-S3** As an individual, I need nothing but my device. *Done when:* a Just me server never mentions
  organisation sign-in unless switched on.

## 2a. Built so far (20 Dec)

Steps 1, 2, 5 and most of 3 and 4: 6-digit codes; one Import window; admin gear and one status line in
the notebook's server card; no address box once a server is known, and a notebook for someone already
on the server just appears; Share copies a link; pasting a link fills the join box; the `/j/` page takes
a code and says where to get Openote (openote.org/download). Also built: *Can manage* (given only by the owner; on a Just me server a share code or person can be
Can manage; migration 8 widens the code's level), the updates window looking for an update by itself so
there is one *Update* button, and *Add a device* renamed *Add one of my devices* (all seven languages,
style guide). **Also built (later 20 Dec):** a second admin agrees to making or removing an admin when there are two
or more (7 days; the proposer can withdraw; a lone admin only confirms), the notebook card says *You
own it* only to the owner, and `openote://join?server=…&code=…` links: the app takes them from the command
line or a running copy and opens Join with a code, filled in and looked up; the server's `/j/` page has an
*Open in Openote* button; Windows (registry), Mac (Info.plist) and Linux (a `-url.desktop` entry) register
the scheme. **Eric to hand test those three registrations**, which CI can only build. **Not built:** a Settings screen for *Add one
of my devices* separate from the server window, Google and Microsoft sign-in (Eric: later), https links
opening the app by themselves (a link on any server's own address can't be registered with the OS, hence
the button), and the web viewer.

## 3. Build order

Each step ends with the full suite on GitHub and a screenshot where there is UI. No step starts before
the one above it is on `v1.0.4`. Server and app change together per step.

| Step | What | Touches |
|---|---|---|
| 1 | 6-digit codes: server code generator, lookup, rate limit, app boxes, spec 15 and vectors | server `identity`, protocol, `join_server_dialog.dart`, l10n |
| 2 | Add notebook dialog: one Import, join row, quiet Set up a server | `notebook_manager.dart`, import entry points, style guide §7i |
| 3 | Join flow: known-server code, name-only step, notebook appears | `join_server_dialog.dart`, `server_account.dart` |
| 4 | Links: Copy link, `/j/<token>` page, app link handler, download fallback | server pages, app protocol handler |
| 5 | Manage notebooks: merge the line, admin-only gear to Settings | `notebook_manager.dart` |
| 6 | Roles: Admin vs Can manage, second-admin rule, Add one of my devices screen | permissions, People, Share |
| 7 | One-button Update | `20-updates.md` flow |
| 8 | Organisation sign-in (OpenID Connect), Google then Microsoft | server auth, app browser round trip |

**Conflict rule (memory):** no two sessions change the same `app_state.dart` function at once; list the
functions before starting each step. Never `dart format` `app_state.dart`.

## 4. Risks

- **6 digits are guessable in bulk.** Safe only with the 15-minute life, one use, per-address and global
  rate limits, and approval for long-lived codes. Tests in S-J5.
- **A link can be forwarded.** Same answer as codes: the owner still lets each person in unless the code
  is switched to open.
- **OpenID Connect needs a redirect back to the app** on desktop (a local loopback or a registered link);
  decide in step 8.

## 2b Changes after the first build (22 Dec 2026)

- **Can manage is gone from the screen.** People get **Can view** or **Can edit**; under Can edit the owner can tick **Can also share, rename and delete** (the server level is still `manage`, so nothing changes on the wire). There is no longer a code for it: someone joins as Can edit and the owner ticks the box. A person who has it is shown as **Can edit and share**. Only the owner sees the tick.
- **Updates show when the newer version came out.** The release manifest carries `released` (a day, `YYYY-MM-DD`); the server passes it on in `available.released` and the app says "Released 20 Dec 2026 (3 days ago)". A release without it says nothing.
- **Setup wording is for personal use first**: a server keeps your notebooks up to date on all your devices as you write, and lets you share them. Free for personal use on Cloudflare.

## 2c Sign in with Google or Microsoft (22 Dec 2026)

Built as step 8: server (`org/signin.ts`, `auth/oidc.ts`, migration 10), app (Join with a code shows
*Sign in with Google/Microsoft* when the server offers it; *Account sign-in* in the server window for
admins to connect it and for everyone to link their own account). How it works, what is stored and
what Eric registers with Google and Microsoft: [22-sign-in-with-google-and-microsoft.md](22-sign-in-with-google-and-microsoft.md).
Tested against a stand-in provider run in the tests; never against the real Google or Microsoft yet.
