# 27. Web sharing links: the plan (24 Dec 2026, built the same day)

Mockups: `web-sharing-light.png` / `-dark.png` (W1 to W6). Builds on 21 (links, joining), 04 (permissions),
22 (Google/Microsoft sign-in), 25 (email alerts), and the web demo (`wrangler.demo.jsonc`).

## 0. Decisions (Eric, 24 Dec)

1. Web viewing is **off by default on every server**, personal included. The owner turns it on per notebook.
   (Replaces the school-off, personal-on default in §2 point 4 below.)
2. **Each server serves its own viewer**, with no reliance on openote.org or any domain of Eric's.
3. **No "anyone with the link" option for now.** Revisit if the web version becomes a full editor.
4. Editing on the web is a later goal; if it happens, the default for it can be revisited.

## 1. What it does

One link, `https://<server>/j/<code>`, already exists. It stays the only link.

- **Openote installed:** the page's *Open in Openote* button opens `openote://join?server=…&code=…`. The app
  shows what is being joined and asks only for a name (new to that server) or just adds it (already joined).
  Built (21 §3). Browsers cannot hand an https link to an app by themselves on desktop, hence the button.
- **Not installed:** same page also has *View on the web* and *Get it*. The web view is read only for now.

## 2. Approvals and permissions (reuses what exists, adds nothing new to the rules)

A browser is treated as one more **device** with `platform = web` (already a legal value in 02 §devices).

1. The browser makes a signing key (Web Crypto, non-extractable, kept in IndexedDB) and asks to join with the
   code and a name, exactly as the app does. Same rate limits as codes (10/hr per network, 200/hr global).
2. The owner sees it in Share, tagged *web browser*, with Let in / Decline. Same as app requests, including
   "Let people in without asking" per code, and email alerts (25).
3. **A web device is capped at Can view, whatever the code says.** Enforced by the server on every request
   (writes, uploads, grant changes refused), not by the page. A browser is known by the platform it names when it
   asks to join, so a hand-made client could name another platform; the owner then sees an ordinary device and
   approves it like one. The owner's approval of the person is the real gate, the web cap protects the honest viewer. A *Can edit* link opened on the web asks for
   view only; editing still needs Openote.
4. Owner can turn web viewing off per notebook (*Also open on the web*), **off by default everywhere** (Eric, §0).
   The owner turns it on per notebook; A server shared by several people also needs an admin to allow it for the whole server.
5. Removing someone, or suspending a person, closes their web session within a second (04 §5).
6. A web viewer who later installs Openote uses **Add device** (6-digit code shown in the viewer) so
   they are one person, not two.

**Shared computers.** The name step has *Remember me on this browser* (on by default). Off means the key is
kept in memory only: closing the tab ends it and the person asks again next time. Private windows behave the
same way, and the page says so.

**Sign in with Google or Microsoft** works unchanged in the browser: it ends on the device that began it, and a
browser is that device. Offered only where the server owner has set it up (22).

## 3. Security

- The server's names are self-declared: the owner sees the name as typed, marked as the visitor's own words
  (as in the sign-in confirm page). A forwarded link still only *asks*.
- Web sessions are short (12 hours), renewed by the browser's key without asking again; a revoked or
  suspended device cannot renew. Tokens never go in URLs.
- **Where the viewer is served from matters most (question 2).** Recommended: the **server's own address**
  (`/j/…/view`). Then every server is its own origin, no cross-origin access is opened on the API (today it
  answers none), and a hole in one server's viewer cannot reach another's keys. Serving one shared viewer from
  openote.org would put every server's key in one browser origin and need CORS opened for it.
- Viewer page security: strict CSP, no inline script, no framing, `Referrer-Policy: no-referrer`
  (as the server's other pages, 10 §5). Notebook text and pictures are shown by the same renderer as the app;
  uploaded files are still never served as pages (`Content-Disposition: attachment`, `sandbox`).
- Read-only is a server rule, so a modified viewer cannot write. Viewers can already copy everything
  they can see, so **Export** is allowed on the web (#49: the demo keeps it off only because it has no
  server; this is the real thing).
- New abuse surface: more traffic on `/j/` and the viewer. Cloudflare and Docker both already rate-limit by
  network; viewer downloads count against the notebook's owner's quota like any device.

## 4. What has to be built (steps, each with tests)

| Step | What | Done when |
|---|---|---|
| 0 | **Spike**: does the web build run the sync client and replay a notebook from a server? Measure size of a viewer-only build. | A browser opens a copy of a real notebook from a local server; size and load time written down |
| 1 | Server: `web` devices capped at read, per-notebook web switch, org setting | permission table tests; a web device write is refused |
| 2 | Server: viewer files served at the server's address (Cloudflare assets, Docker static) | works on both hosts; CSP tests |
| 3 | Viewer: join (W3, W4), reading (W5), Export, Add device | goldens; two-browser end-to-end on a local server |
| 4 | App: Share toggle and *web browser* tag (W1, W6); style guide section first, seven languages, word list | guard tests, goldens |
| 5 | Landing page (W2) gains *View on the web*; security pass and pen test on the viewer | findings in code-review/ (private) |

Risks: the web build is the weakest Flutter target (ADR-0001), ink on large notebooks may be slow in a
browser, and the bundle may be large for a Worker (step 0 decides). Cloudflare 25 MB per-file asset limit.

## 5. Later, not now

Editing on the web (needs live merge, conflict handling and keyboard/ink testing in browsers); a public
"anyone with the link" view with no approval (question 3); one shared hosted viewer at openote.org.

## 6. The browser-safe transport (design, 24 Dec)

Today `ServerClient` (`app/lib/sync/server_client.dart`) uses dart:io `HttpClient` and `WebSocket`, and
`server_wire.dart` uses dart:io zlib. None of these exist in a browser. What the viewer needs, and how:

| Piece | Today | In the browser |
|---|---|---|
| Requests | `HttpClient` | `package:http` (already a dependency; picks the browser's fetch). Same paths, headers and bodies |
| Live updates | one WebSocket per notebook, HTTP fallback already built (`since` + `waitAfter` long poll) | **HTTP long poll only.** A viewer needs no instant pointers; it removes the WebSocket path and the Origin check from this feature |
| Compression | dart:io raw zlib | `package:archive` (already a dependency, pure Dart) or the browser's `DecompressionStream('deflate-raw')`. Viewer only decompresses, never compresses |
| Signing | device key from `secret_store` | Ed25519 through `pinenacl` (pure Dart, already used). Key kept in IndexedDB; **Web Crypto non-extractable Ed25519** where the browser has it (Chrome, Firefox, Safari current), otherwise the pinenacl key in IndexedDB or memory only (shared computer) |
| Storage | op log in folders | the existing in-memory file system (`store/memory_fs.dart`); nothing written to disk |
| Platform name | `Platform.isWindows` etc. | `web`, a legal value already |

**How to build it without forking the client.** `ServerClient` already hides the live channel behind
`LiveChannel`. Add one small interface, `ServerTransport` (request, long poll), with a native half
(`server_transport_native.dart`, today's code moved) and a web half (`..._web.dart`), joined by the
`x.dart` / `x_native.dart` / `x_web.dart` seam the README describes. The wire format, signing rules and
`ServerBridge` replay are untouched, so a viewer cannot drift from the app. Read-only is enforced twice: the
web client has no push path, and the server refuses writes from a web device (§2).

**What stays open until step 0 is finished** (needs a browser build run against a local server, which this
thread can do on CI): replay time for a large notebook, memory for big ink, and whether `ServerBridge`
touches dart:io anywhere else. Sizes are known: the web build is 64 MB on disk, `main.dart.js` 10.6 MB
(3.1 MB gzipped), the largest file 7.2 MB, so Cloudflare's 25 MB file limit is no obstacle. The first
usable viewer build can drop pdfium and the desktop-only parts.

## 7. Built so far (24 Dec)

- Server: `web` devices capped at read; per notebook switch (`PUT /api/v1/notebooks/:id/web`), server setting `web.allowed` (off on a server shared by several people, on for Just me; each notebook still off until switched on); browsers may only join through a notebook code that is open to them; browser sessions can use only `/api/v1/me/devices` on the organisation side. Tests: `server/packages/core/test/web-viewer.test.ts`.
- App: server client has a fetch transport and a polling channel, so it compiles for the web (`server_http_*`, `PollingChannel`, `server_deflate_*`).
- Viewer: `lib/main_viewer.dart` and `lib/viewer/viewer_gate.dart` (ask, wait, open; read-only banner; no demo banner, no spare notebook). Built by `tools/build_viewer.sh` (about 40 MB, served under `/web/` with its own security headers; the code travels in the address fragment, which a browser never sends). Checked in a real browser against a real local server: ask, owner approves, session, notebook download, reading, and a PDF export download. A notebook of 200 sections and about 2,000 blocks was on screen about 2 seconds after approval (local server).
- Share dialog switch *Also open in a web browser* (style guide §7k), and *View on the web* on the link page when the notebook is open to browsers.
- Delivery: Docker and Node serve a folder (`OPENOTE_WEB`). On Cloudflare the app uploads the viewer as the Worker's static assets when it sets a server up or updates it. The files come from one signed zip on the release (`openote-viewer-<version>.zip`, listed in `SHA256SUMS`), so the installers do not grow by 40 MB. A server updating itself keeps the files it has (`keep_assets`). **Not yet tried against a real Cloudflare account**: the asset upload and `keep_assets` follow Cloudflare's documented API and are tested against a fake only.
- Nothing outside (25 Dec): the viewer fetches nothing from any other host. The engine's fallback fonts are pointed at the server's own `/web/fonts/` (a few Roboto and Noto files, each pinned by hash in `tools/viewer-fonts.txt`). Chinese (simplified, traditional, Hong Kong), Japanese and Korean fallback fonts are carried as small slices (about 12 MB on the server); a browser fetches only the slices its text needs.
- *Remember this browser* (off unless ticked; `lib/viewer/remembered.dart`): the device key and the account record are kept in this browser's IndexedDB; the notebook is fetched again each visit. Removing the server's access or forgetting the server forgets the browser.
- Sign in with Google or Microsoft in the viewer: the page goes to the provider and comes back to `/web/#signin=<secret>`; what it needs is kept in the tab's session storage in between. A browser's sign-in code makes a browser device, which does not count toward the device limit and never signs a real device out (`WEB_DEVICES_MAX` 3, oldest browser replaced). Tested on the server against the stand-in provider; **not yet run in a browser against a provider**.
- Docker: the image copies `packages/host-node/web-viewer/` to `/app/web` (empty unless the release pipeline fills it).
- Caching (25 Dec): every viewer file carries an ETag and is answered 304 while unchanged; the Node host sends scripts and WebAssembly as Brotli or gzip, and Cloudflare compresses on its way out; fonts, named by their content, are kept for a year. Measured in a real browser against a Node host: a first visit is about 9.6 MB over the wire (script 2.6 MB, canvaskit 1.9 MB, the app's Inter fonts about 3 MB; CJK slices come only if the page has such text), a reload about 0.02 MB.
- People: a person with a web browser signed in is tagged "A browser" in the server's People list and in a notebook's share list.
- Opening a link (25 Dec): the link page (`/j/<code>`) tries the app by itself (`openote://join`), and when the page is still in front after 2.5 seconds, moves on to the web viewer without a click. A web page cannot tell whether an app is installed; a browser may ask "Open Openote?", which stops the countdown and leaves the buttons, and an app that is not installed simply does nothing, so the timer is the only signal. Phones go straight to the viewer (no app for them yet). The page's one script is allowed by hash in its policy (`LINK_SCRIPT_HASH`, kept in step by a test); every other server page has none. The viewer itself shows *Open in Openote* and *Download Openote* under whatever it is asking.
- A server with no viewer answers `/web/…` with a page that says so (404, 7 languages), not the API's raw "no route". The link page only offers the web when the viewer is there and the notebook is on.
- **How a server gets the viewer.** The viewer's files come only from a release's signed `openote-viewer-<ver>.zip` and are uploaded next to the server: by the app's *Set up a server* on Cloudflare, or in the Docker image. A server set up before the first release that carries the viewer (1.1.1 and earlier) has none, and *Update* from the app keeps assets but cannot add them. Until a release carries the zip, no server can have it.
- Only offered where it exists (25 Dec): a server offers web viewing (the Share switch, the link page button, a browser's join) only when its host really carries the viewer files, not just because the setting allows it (`webAllowed`). A server whose notebook had web viewing on, with no viewer files, sent people to a raw JSON error before this.
- Adding it later: on a Cloudflare server with no viewer the app's *Server* page says so and offers *Add web viewer*, which is *Set up again* (same account, data stays) with the viewer uploaded.
- Trying a viewer before a release carries one: in a development build, run `.\tools\dev.ps1` from the Openote folder (Windows, PowerShell). It builds the viewer from the code in the folder (again only when something it is made from changed), then runs the app with `--dart-define=OPENOTE_DEV_VIEWER=<folder>`; Set up and Update then upload that folder, unsigned. Released builds never look there and keep checking the signed viewer in a release. The workflow *dev viewer script* runs the script from a clean checkout on Windows.
- `openote://` links are registered by the Windows installer only (per user, `HKCU\Software\Classes\openote`, since 20 Dec 2026), the .deb and .rpm, and the macOS app. A portable zip or a `flutter run` build registers nothing, and an installer older than 20 Dec has no such entry, so *Open in Openote* then does nothing.
- Not yet: the release pipeline publishing the Docker image.

## View links (server 1.1.3)

A notebook's link is `https://<server>/j/<code>#<secret>`. The secret is 43 characters made from the organisation key and the code's id, so the owner's app can show the link whenever it likes while the server keeps only a hash of it. It follows the `#`, so a browser never sends it: it is in no log and no referrer (the link and viewer pages also send `Referrer-Policy: no-referrer`). The link page copies it on to `openote://join?...&token=` and to `/web/#<code>.<secret>`. If a chat app cuts the `#...` off, the page says so and the person is asked as before.

- **View links need no asking.** A browser that joins with the secret of a `read` code joins as one shared stand-in person ("Web viewers", member id `link:<code id>`). It has no name and no form, is not listed under People or in the organisation's people, can read only that notebook, and sees nobody. The owner sees a count (`web.watching`).
- **Limits.** 300 devices per link (the longest unused is replaced) and 300 joins per network per hour.
- **It ends with the link.** A new link, replacing the code or Stop sharing ends the stand-in's devices and its access.
- **Edit links and typed codes still ask**, unless the owner's "without asking" switch is on.
- **Dev builds** have a "Reinstall this version" button on the Updates page, to put the app's own server and viewer on a server again.

## A link can end and can need a passcode *(server 1.1.4, 30 December 2026)*

- **Ends.** `PUT /api/v1/notebooks/:id/link` with `{ends: ms | null}` sets `code.expires_at` on every active code of the notebook (at most 366 days ahead). A new code inherits a future end. An ended code refuses joins (`code_closed`, reason `expired`), the gate refuses its browser guests (`link_ended`), and an alarm (`org/linkends.ts`) ends the guests of a code at its end.
- **People who already joined stay.** Named people are in People with their own level, and the owner removes them there. Browser guests are the shared "Web viewers" stand-in and end with the link.
- **Passcode.** `{passcode: 'on' | 'off' | 'new'}`. The server makes 8 characters from the organisation key, the notebook and a counter (`linkPasscode`), so nothing secret is stored: `code.passcode` holds only the counter. Managers see it again. A right passcode is the approval, at the code's level. Once a passcode is on, the link's secret alone is not enough. A browser that uses it is still a nameless read-only guest. `new` ends the guests who used the old one.
- **Guessing.** Wrong tries an hour: 10 per device or browser (what one person mistyping meets), 300 per network (a whole school is often one network, so this sits far above honest mistakes), 1000 for the whole link. A passcode is 31^8, about 850 billion, so 1000 an hour is hopeless for a guesser. A device id is free to make up, so the network and link limits are what hold a guesser. Keys are in the `rate_limit` table (`passcode:<code id>` with `:d:<device>` or `:<network>`). Reaching a limit is audited as `link.passcode.locked`.
- **Audit.** `link.expiry.set`, `link.passcode.set`, `link.passcode.new`.

