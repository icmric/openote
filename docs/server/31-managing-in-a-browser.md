# 31. Managing a server in a browser (design, 2 January 2027)

**Status:** built on a branch, not merged (§6).

Eric, 2 January 2027: the app stays the main way to manage a server. People should also be able to sign in on
the web. This replaces the 4 December decision that all management lives in the app.

## 1. Is it easier now that we sign in with Cloudflare?

Mostly no. Checked in the code on `v1.0.4` (9905b8a4) and in Cloudflare's documentation.

- The app signs in to Cloudflare to **make and update** a server (`app/lib/sync/cloudflare_oauth.dart`). The
  server is given no Cloudflare access and is never told which Cloudflare account made it
  (`workerMetadata` in `cloudflare_setup.dart`). So a server cannot recognise its owner by a Cloudflare sign-in.
- The second registration, *Openote sign-in*, was made for that. Nothing in the code uses it yet.
- Cloudflare sends people back only to addresses registered beforehand. The app uses five fixed addresses on the
  person's own device. Every server has its own address, so a browser page on a server cannot be one of them.
  Getting round that needs a page on openote.org that passes people on, which makes every server's web sign-in
  depend on our site.
- Both registrations are private today, so only members of Eric's Cloudflare account can use them. Making them
  public is permanent.
- Docker servers need no Cloudflare account, and a second admin usually isn't on the owner's account.

What does make it easier is the web viewer: a browser can already be a signed-in device on a server, and the
whole app already builds for a browser.

Cloudflare Access can put Cloudflare's own sign-in in front of one path (`/manage`). An owner may add it
themselves as an extra lock. Openote doesn't set it up or need it.

## 2. Signing in

The same on Cloudflare and Docker. No company's service is needed.

1. **First time on the same device:** *Open* in the app opens the browser already signed in, with a one-time
   secret after the `#` (never sent to a server by the browser). Used once, gone in a minute.
2. **First time on another device:** go to `https://<server>/manage` and type the 8-character code that
   *Add a device* makes in the app. It exists already, lasts 15 minutes and works once.
3. **After that, a passkey:** the browser asks for a fingerprint, face or device PIN. The passkey is tied to the
   server's address, so a look-alike page gets nothing. `workers.dev` is on the public suffix list, so one
   server's passkey can't be used at another's `workers.dev` address.
4. **Lost everything:** the existing `/recover` page. Nothing new.

Without a passkey the browser can do the everyday work only.

**Microsoft, Google or an organisation's own sign-in.** A server with its own registration can already sign a
browser in. That may open the panel for someone who is already an admin. It never counts as the passkey for a
big change. The built-in Microsoft sign-in returns to the app on the person's device and can't be used here.

**Passkeys belong to an address.** After *Change address* each admin saves a new one. The app says so first. A
server reached by a bare IP address can't use passkeys, so it gets the everyday work with a code.

## 3. What a browser can do

| Browser | Browser, with the passkey again | App only |
|---|---|---|
| Let members in or decline | Let staff in, make a team lead, make or remove an admin, change roles | Set up a server |
| Search people by name or email, filter by role, see devices | Delete a notebook or team | Update a Cloudflare server (needs Cloudflare sign-in) |
| Suspend someone, sign out a browser | Change how people sign in | Move a server, change its address, go back in time |
| Arrange notebooks, teams and collections | Change the server's settings, sign everyone out | Download or restore a backup, copies kept elsewhere |
| Stop sharing a notebook | Share a notebook, let in someone who asked for one, hand a team over | Turn managing in a browser on or off |
| Add a member to a team | Sign out a device that isn't a browser, remove a passkey | Add a device or a way to sign in |
| Make a backup on the server | Update a Docker server, approve what another admin asked for | See or change backup and recovery codes |
| See activity | Change email alerts, make a sign-in code for someone | Open and edit notes |

Some routes are everyday for one thing and need the passkey for another (`CONFIRM_WHEN`): could whoever this lets in
read other people's notebooks or run the server, or does it sign a real device out? So letting members in needs it too
once the role new people get is more than an ordinary member's. Anything the server can't place needs the passkey.

The full list is `PANEL_MAY` in `server/packages/core/src/org/panel.ts`. The third column takes data out of the server, replaces everything on it, lets in something that would outlast the browser, or needs something only the app has.

The page opens for an admin and for anyone whose role manages something (`managesServer`, docs/server/30). They see
only what their role shows in the app, and only their own browsers in the list.

Every existing rule still applies: new admins ask for the big actions (23), two admins agree where they do now,
and the activity log records it. Entries say *in a browser*. Custom roles apply unchanged, because the server
decides who may do what and the panel only asks. Team leads can use it later for their own teams.

## 4. Security

This opens a new way in to admin power from any browser, so:

- **Off until an admin turns it on** from the app. While off, `/manage` answers a page that says so and the
  server refuses every panel request.
- **A viewer's browser can never become a manager.** Today a browser's session may reach only
  `/api/v1/me/devices` (`WEB_MAY` in `org/gate.ts`). That stays. A panel session is a separate kind, made only
  by the sign-ins in §2, with its own list of allowed routes. Anything not listed is refused. A test checks
  that every management route is in exactly one column of §3.
- **The passkey signs the change itself.** The challenge covers the method, path and body, works once and lasts
  a minute. The server requires the fingerprint, face or PIN check. Someone at an unlocked browser can't
  make a big change, and a script can't make one silently. A script could still show one thing and ask for
  another, which is why the three defences below matter.
- **The page is locked down:** the viewer's existing content policy (own scripts only, no framing, talks to this
  server only), plus `Cross-Origin-Opener-Policy: same-origin`. The panel never opens notes or files people
  uploaded.
- **Nothing stays behind.** The browser's key lives in the tab's memory. Closing or reloading the tab signs out.
  So does 30 minutes without use, and 12 hours whatever happens.
- **Guessing:** the existing limits on codes, and the same kind of limit on passkey tries.
- **People are told.** A new passkey or a new browser sign-in goes in the activity log, to the other admins and
  to email alerts where they are on. The app lists browsers signed in and passkeys, each with a way to remove it.
  Saving another passkey needs a code from the app or an existing passkey.

What it doesn't stop: malware on the admin's device, or a browser extension that can read every page. The app has
the first risk too. The second is new, and is why the last column of §3 exists.

## 5. What is reused

- **Screens: nearly all.** `main_viewer.dart` already builds the whole app for a browser, server pages included.
  The panel is those same pages (`ServerWindow` and its pages) filling the browser instead of sitting in a
  dialog. There is no second set of screens to keep in step.
- **Server: all the management routes.** None is rewritten.
- **Viewer: delivery, fonts, languages, caching and browser sign-in.** A first visit to the viewer was measured at about
  9.6 MB, and a reload at about 0.02 MB. The panel would be the same build.
- **Needs changing for a browser:** saving a file (the activity log export uses device files), and buttons that
  hand over to the app (`openote://`). None of this has been run in a browser yet.
- A server only offers the panel when it carries the viewer's files, as web viewing does now.

A small hand-written set of web pages was considered. It would load faster but would mean every server screen is
made twice, in seven languages, and drifts.

## 6. What has to be built

Steps 1 to 5 are built (2 Jan 2027). Passkeys rather than a Cloudflare button is a recommendation the owner has not
answered yet. Server: `org/panel.ts` (sessions and the list of routes), `org/passkeys.ts` and `auth/passkey.ts`. App:
`viewer/panel_gate.dart`, `viewer/passkeys_web.dart`, `ui/server_browser_section.dart`. `tools/viewer-browser/panel.cjs`
runs all of it in Chromium, with its stand-in for a fingerprint reader.

**How a big change is confirmed.** The server refuses it with `passkey_required` and a challenge it keeps with the
method, the path, the query and a hash of the body. The page asks for the passkey and sends the same request again with
the header `Openote-Passkey` (`id.authData.clientData.signature`, each base64url). A challenge works once, for five
minutes (time to fetch a phone and scan the browser's code) and for the browser it was given to.

**Saving a passkey** needs a code or *Open* from the app in the last ten minutes, good for one passkey, or a passkey
already saved. An organisation's own sign-in doesn't count. Removing a passkey signs out the browsers it signed in.
Passkeys work only at the address they were made at.

**The first big change** offers *Add passkey* on the spot and then goes on with the change. *Add passkey* says it needs
a new code before the browser makes one, so no passkey is left behind that the server would not keep.

**Browsers and systems** (checked 2 January 2027 against [passkeys.dev](https://passkeys.dev/device-support/)). Nobody
needs a passkey to sign in or for everyday work, and there is never a weaker way to make a big change: the app is the
other way, and everyone who manages has it.

| Where | What works |
|---|---|
| Chrome, Edge on Windows, Mac, Linux | The device's own, a phone by QR code, a security key. On Linux a phone or a key |
| Firefox 119 or later | The device's own on Windows and Mac. On Linux a security key with a PIN, or a password manager's extension |
| Safari 16 or later, iPhone, iPad | The device's own, a phone, a security key |
| Android | The device's own |
| An address that is only numbers, a page without https, an older browser | None. *Passkeys don't work here* on Account, and a big change says *Do this in the Openote app* |
| Cancelled, or none on this device | *Nothing changed. Try again or do it in the Openote app.* At sign-in, *or use a code* |

Some browsers ask only just after a press, and a slow connection can lose it. The page then shows one small dialog with
the button again (`viewer/panel_passkeys.dart`).

`tools/viewer-browser/real.cjs` runs the page in Chrome, Edge, Firefox and Safari through their own drivers (the *viewer
browser* workflow: Windows, Mac and Linux). Safari has no stand-in for a fingerprint reader, so there it goes up to the
browser's own question. Windows Hello, Touch ID, Face ID, a phone by QR code and security keys need a real device.

A request a new admin made in a browser still stands when that browser runs out or they sign it out, and not when
someone else removed it.
Signing out the device that opened a browser, or signing everyone out, ends the browser too. One person can have three
browsers in at once.

| Step | What | Size |
|---|---|---|
| 1 | Check by running: the server pages in a browser against a local server | small |
| 2 | Server: switch, panel sessions, allowed routes, timeouts, log entries | medium |
| 3 | Server: passkeys (save, sign in, confirm a change) using the hosts' built-in cryptography, tested on both hosts | medium |
| 4 | Web: sign-in screens, full-page frame, passkey confirm | medium |
| 5 | App: switch, *Open*, list of browsers and passkeys. Style guide first, seven languages | small |
| 6 | Security test of the panel, then a real run by Eric on one Cloudflare and one Docker server | medium |

It starts after the app's new server screens merge, since it shows those pages. Steps 2 and 3 don't wait.

**Release.** Recommended for the update after the one hoped for about 12 January. The code is not the long part.
This is a new way in to admin power and deserves its own security test and real runs, while the server itself is
still waiting for its six real tests.

## 7. Open

1. Release: after 12 January (recommended), or in it?
2. Passkeys rather than a Cloudflare button (recommended). A Cloudflare button can be added later for servers on
   Cloudflare, at the cost of the openote.org page and the permanent public registration in §1.

## Sources

Cloudflare: [OAuth clients](https://developers.cloudflare.com/fundamentals/oauth/create-an-oauth-client/),
[Access for Workers](https://developers.cloudflare.com/workers/configuration/cloudflare-access/).
Passkeys: [where they work in Chromium](https://chromium.googlesource.com/chromium/src/+/main/content/browser/webauth/origins.md),
[OWASP passkey guidance](https://cheatsheetseries.owasp.org/cheatsheets/Passkey_Security_Cheat_Sheet.html),
[public suffix list](https://publicsuffix.org/list/public_suffix_list.dat).
