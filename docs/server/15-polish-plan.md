# 15. Polish: bring the server's pages and the app's server screens up to the designs

Eric, 4 Dec 2026, after his first Cloudflare test: sync works, but "the integration with the app is
still a bit clunky, the web UI doesn't match the nicety of the designs we made before". This plan
lists every gap between what is built and the agreed designs (the mockups in
[mockups/server-screens.html](mockups/server-screens.html), screens 07, the design board and style
guide §7j, §7k), and the order they are closed in.

The rule from CLAUDE.md holds: the code is the reference, the board and the guide change with it,
and nothing new looks different from the rest of Openote. The mockups predate the style guide's
button rules, so where they differ (the mockups' purple fill, for one) the guide wins.

## What Eric hit

| What happened | Cause | Fix |
|---|---|---|
| The web setup made a School server | The web form put School first and ticked it | A2: Just me first and ticked |
| "This device only" on a notebook he had moved | The list read the folder, not the server | Done (575fc33) |
| No sign the app had connected | Only a tooltip says so | B3 |
| Restarting the server needed a folder deleted by hand | No way to forget a server | B1 |
| No way to check sync from a second device of his own | Add a device is not built in the app | B2 |
| A terminal, `npm run deploy` and a web form | In-app setup on Cloudflare (D1 to D3) is not built | Part C |

## Part A: the server's own pages (S1 to S3)

All in `server/packages/core/src/org/pages.ts`. Plain HTML, no scripts, no outside requests (the
page CSP stays as it is).

- **A1. One frame for every page.** The Openote mark and the server's name at the top, the app's
  paper and ink tokens in light and dark, 8 px rounded rectangles, one filled ink button per page
  (style guide §7a.2b), Standard (outlined) for the rest. Brass only in the mark.
- **A2. Setup page (S1).** "Finish setting up", numbered sections like S1: what kind (choice cards
  with a line each: Just me first and ticked, then School, then Business), about it (name, time
  zone), updates, you, the recovery code in a panel. Above it, one line saying that setting up from
  the app is easier. The time zone is filled in from the host where it knows one (Cloudflare gives
  the visitor's), otherwise left for the person to type. Never guessed from anything else.
- **A3. Done page.** "Your server is ready", then the three steps to join from Openote, the address
  and code large, Open in Openote as the one filled button.
- **A4. Status (S3).** The server's name, a dot and Working (or Waiting to be set up, or Moved),
  the version.
- **A5. Recover (S3).** "Add an admin with the recovery code", the warning line, Continue.
- **A6. Join link (S2).** "Join <what>", the organisation and who invited, Open in Openote
  (filled) and Get Openote (outlined), the come-back-afterwards line.
- **A7. Seven languages.** The words table in en, de, es, fr, it, pt, zh. A page is in the
  organisation's language once set up; before that, the browser's (Accept-Language), else English.

Tests: the server's page tests check each page's words and that the setup form ticks Just me.

## Part B: the app

- **B1. Servers in Settings ▸ Connections.** A Servers row opens a list of the servers this device
  has joined: name, address, and Connected, Waiting or Not connected. Each has Add a device and
  Forget this server.
  - **Forget** never deletes notes. This device signs itself out on the server (when it can reach
    it), its key and account file go, and each of that server's notebooks becomes an ordinary
    notebook on this device, in the folder it is in now. It asks first (a danger confirm), saying
    exactly that.
  - The "This address now belongs to another organisation" error gets a Forget the old server
    button, so a redeployed server can be joined again without touching any folder.
- **B2. Add a device (A8).** Asks the server for a 15-minute device code and shows the address and
  code large, with "Works once, for 15 minutes". When the person is at the device limit it names
  the device that will be signed out. No approval is needed on the other device.
- **B3. Connected, said plainly (A7).** The server card in Details gets a status line with a dot:
  Connected to <server> (green), Connecting, Not connected (with the existing reason). The sidebar
  chip's tooltip uses the same words.
- **B4. After setting up.** The Set up a server dialog ends on a short "ready" step instead of only
  a toast: what to do next (Move a notebook to it, Add a device), with a button that opens the
  notebook list.
- **B5. The design board and the style guide** gain Servers, Add a device and the setup ready step.

All strings in the seven languages in the same change; guard tests and screenshots as usual.

## Part C: set up on Cloudflare from the app (D1 to D3)

The step that makes it hands-off: no terminal and no web form. The app takes a Cloudflare access
key, uploads the server, turns on its address and sets it up, then joins. It uses the same free
features as the test kit only (a Worker and SQLite Durable Objects, the No card store) and never
turns on anything billable. It needs a published, signed server bundle per release, so it gets its
own plan (16) before any code, after Parts A and B.

## Part D: website guides (later)

Short, clear setup and use guides on openote.org, which also help people find Openote in search.
Planned and designed after Parts A to C. Nothing goes live until the server itself does.

## Order

A1 to A7 and B1 to B5 first (one commit each part, pushed to the branch), then before and after
screenshots for Eric, then plan 16 for Part C, then Part D's plan.

## Polish pass 2 (5 December)

Eric, 5 Dec: make every built screen match or exceed the mockups. Each built screen was rendered and
checked against its mockup (A1 to A8, D1 to D3, S1 to S3); the gaps closed:

- **Server pages.** The address and code to type sit in a panel with the steps above them (done
  page, join link page, the recovery done page); *Leave this page open until your device has
  joined* on the done page; the recovery code has **Download** (mockup S1), a plain text file made
  in the page as a data link, so still no script; `color-scheme: light dark`, so radio buttons and
  check boxes are dark in dark mode (they were white).
- **Servers list.** Each server says how it is connected, with the sync dot (B1's "Connected,
  Waiting or Not connected", which pass 1 left out). The empty list offers *Join with a code* and
  *Set up a server* as buttons instead of naming the menu.
- **Ready step.** A tick, the address, then one card per next step with its own button (*Open
  notebooks*, *Add a device*) instead of a paragraph naming menus.
- **Recovery code step.** The code in its own panel, centred, as on S1.

Left as they are, on purpose: *Open in Openote* on the server's pages (S1, S2) needs the app to
register a link handler on each system, which it does not yet; *Hide* while setting up on
Cloudflare (D3), because the setup runs in the dialog and a half-done step is carried on by *Try
again* (plan 16 §2); *Your own machine (Docker)* in D1 waits for the Docker guide to go live with
the server release.
