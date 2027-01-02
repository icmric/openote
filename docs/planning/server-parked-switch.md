# Hiding the server with one switch (plan only)

Written 27 Dec 2026. Checked against the new screens on 3 Jan 2027 (v1.0.4 = 4f61b453): still fits, with the extra rows marked NEW below. **Nothing here is built, and it stays unbuilt until Eric decides whether the server ships with this update.** Eric may not ship the server in this release. This is how to
keep it out without deleting anything, the way class features are kept out.

## The model to copy

`app/lib/features.dart` has `Features.classes`, off in releases and turned on with
`--dart-define=OPENOTE_CLASS_FEATURES=true`. Tests turn it on in `test/flutter_test_config.dart`. Nothing stored is
hidden or changed. Add one more flag beside it:

- `Features.servers`, from `OPENOTE_SERVER_FEATURES`. Off in releases.
- Class features need a server, so `Features.classes` becomes `servers && classes`.

## What the switch has to cover

Everything a person can reach that makes, joins, shares through or manages a server. Found by following the
callers of each dialog:

| Where | What goes when the switch is off |
|---|---|
| `settings_dialog.dart` (~501) | The Servers row in Settings, which opens `showServersDialog`. |
| `notebook_manager.dart` (~750) | The Join, Set up a server and Recover a server buttons (NEW: Recover), the "on SERVER_NAME" line with its gear, and any Servers section. |
| `server_add_menu.dart`, `recover_server_dialog.dart`, `setup_server_dialog.dart`, `join_server_dialog.dart` (NEW) | The *Add a server* menu and its three doors. Reached only from rows above, so hiding the rows is enough. Keep a test that no other caller exists. |
| `notebook_details.dart` (~862 to 1132) | The server Share window (`share_dialog.dart`, now the simple window with links that end and a passcode), Move to a server, the sync dot and the server settings gear. |
| `server_window.dart`, `server_window_pages.dart` (NEW pages) | Overview, People, Roles, Sign-in, Server, Backups, Activity and the browser panel switch. One door (`showServerWindow`), so hiding its callers hides all of it. |
| `app_shell.dart` (~217) | The `openote://join` link handler (see below). |
| `your_devices_dialog.dart`, `add_device_dialog.dart` | Your devices and Add a device. |
| Sidebar and status bar | The server sync dot and the join-requests dot. |
| `app_state.dart` | Starting the server bridge, own-devices state, polling, the pending-join link. Nothing starts. |
| Hints, tips and the welcome tour | Any line that names a server. |
| Help and shortcut text | Same. |

Not touched: sharing through Git or a Drive folder, exports, the sync core (it is not server code), and
ordinary notebooks. The new sync rebuild stays in the release.

## Choices (the first is the coordinator's pick, the rest are still open for Eric)

1. **A server link opened in a build with the switch off.** The app opens and says in one plain sentence that
   this version cannot join servers. It must not ignore the link silently. *Coordinator's pick (27 Dec), not
   Eric's decision.*
2. **A notebook already on a server** (his test notebooks only, since no one else has one).
   Recommended: the notebook opens as an ordinary local notebook. Its stored server record is kept. The switch does not
   delete or rewrite anything, so turning it back on resumes syncing. His dev build sets the flag.
3. **The bundled server files** (`app/assets/server`, a few MB per host) could be left out of a release
   build too, to keep the download small. Optional. It means a second change to the build, so leave
   it in unless size matters.

## Tests

- One test with the switch off checks that each row above is absent, like the class test does.
- The full suite runs with it on, as now. Add one CI job that builds and runs the smoke tests with it off.
- Translation strings stay in all seven languages. Hidden text is not removed.
- The server's own tests (`server.yml`) are unchanged. The server code is separate.

## Size

About a day, mostly finding every entry point and writing the off-state test. The risk is a missed entry
point that shows a server word in a release, so the test lists them by text.

## The changelog and the notes if the server stays out

CHANGELOG.md
- Move the whole *Added: Openote Server* section under a heading *Parked*, in the file but not in the 1.0.4
  list, with one line saying it is behind `OPENOTE_SERVER_FEATURES`.
- Keep *Added: sync that cannot lose work* but take out its sentence about servers.
- Remove *Server updates are checked against the release's signature* and the Word and Excel line.
- Keep every fix. Take server wording out of the bug-fix lines that name a server.

Release notes draft
- Delete the bullet **Your own server** and its *The big ones* section.
- Keep **A safer sync** and the signed-update line in *Before you update*.
- In *For the technically curious* delete the sentence about the server.

Other places
- **The release workflow** still builds the server's update files. Skip that step, or let it publish
  files nobody reads. Recommended: skip it, so no server update file exists to be signed by mistake.
- **The website guides** do not go up.
- **Server renumbering** waits. Nothing needs to change in `version.ts` until the server ships.
- **The pre-release checklist** has a web viewer section. Mark it not run.
