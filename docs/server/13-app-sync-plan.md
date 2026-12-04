# 13. Connecting the app: the plan for step 7

**Status:** plan, 5 December 2026, written before any app code (build plan 12 §2). It applies
[06](06-app-integration.md) to the app as it is on `v1.0.4` today, says which `app_state.dart`
functions change (owner rule: say this before starting), and splits the work into pieces that can each
be tested alone.

## 1. What "done" means for step 7

1. Two app installs join the same server (local `npm run local`, or the owner's Cloudflare one).
2. A shared notebook opened on both stays in step **live**: text, ink and pictures, both ways, with no
   lost edit, including after either side was offline, restarted or reinstalled from the same data.
3. The sync harness (`test/sync_harness/`) passes with the server as the transport, and an end-to-end
   test passes against a real local server.
4. Nothing about a folder, Drive or git notebook changes. Their tests still pass.

Out of step 7 on purpose: the Organisation window and other management screens (approving, codes,
spaces), the class sidebar (needs its design round with the owner), several people on one install,
phones, the web build. Until those come, admin work stays in `openote-try` (step 6).

## 2. The shape: one more bridge, nothing new above it

Today a Drive notebook works like this, and a server notebook will work the same way (06 §1):

```
other devices ──(transport)──▶ ops/<device>.oplog files ──▶ LogDirOpSource ──▶ pull pipeline ──▶ pages
this device  ◀──(transport)── ops/<this device>.oplog   ◀── SyncRecorder (writes own log on save)
pictures: blobs/<sha256>.blob, fetched on demand by want(hash)
```

`FolderBridge` (`lib/sync/folder_bridge.dart`) is the Drive transport: `pull()`, `push()` and
`want(hash, arrived)`. `ServerBridge` is a second class with the same three calls, plus a live
connection. `AppState` already calls those three through `_bridgeFor(nb)`; that function returns
either kind. Everything that reads logs, merges, repairs, gates formats and shows pages is untouched.

**Rule kept from FolderBridge:** the bridge only ever *appends* complete lines to another device's log
file, writes device documents and verified pictures, and never touches this device's own log. The
recorder alone writes that.

## 3. New files (all in `app/lib/sync/`, no new packages)

| File | What | Uses |
|---|---|---|
| `server_wire.dart` | Frames (§6.1), batch bodies (raw deflate, 64 MiB limit, every line's `dev` checked), segments (§8), base64url, signed-request and session strings (§3.2, §4.3) | `dart:io` `ZLibCodec(raw: true)`, `crypto`, `pinenacl` (already a dependency) |
| `server_client.dart` | HTTPS calls: discovery, challenge and session, join lookup/ask/wait/withdraw, files (missing, upload single and resumable, download with check), segments, the HTTP fallback (`since`, `wait`, `push`, `device`). The live WebSocket with the bearer subprotocol. Reconnect waits (§14). Sends `Openote-Protocol` and `Openote-App` | `dart:io` `HttpClient`, `WebSocket` |
| `server_account.dart` | One server on this device: `account.json` (address, org id, org name, person, device id, no secrets), the device key in `SecretStore`, sign-in and a token kept fresh in memory, the notebook list from the session answer | `core/secret_store.dart` |
| `server_bridge.dart` | One server notebook: `server.json`, receiving (§5), sending (§6), pictures (§7), the connection's state for the sync dot | the three above, `OpLogStore` |

Each file is plain Dart with no Flutter imports, so it is tested with `flutter test` without a window.

**Plain http** is accepted only for private addresses (10.x, 172.16-31.x, 192.168.x, localhost),
matching the server's `--lan` test mode. Anything else must be https. Fail safe: a public http address
is refused, never tried.

## 4. Where things live on the device

```
<workspace>/servers/<org id>/
├── account.json
└── <notebook id>.onotebook/          an ordinary log folder (spec 10): ops/ devices/ blobs/ media/ manifest.json
    └── server.json                   notebook id, space id, kind, title, level, state, epoch, have, sent
```

- `<workspace>` is the app's workspace folder (app data on a new install), not raw app data as 06 §2
  said: the workspace already copes with Windows' Controlled Folder Access, so server notebooks get the
  same protection. The working `.onote` file sits in the workspace as for any joined notebook
  (`Repository.adoptLogDirectory`).
- The notebook is registered with a setting `serverSync:<nb>` = `{org, notebook}` (beside the existing
  `folderSync:<nb>`), so `_bridgeFor` knows which transport it has.
- **Never in a cloud folder**: the path is under the workspace, which the app keeps out of cloud
  folders already; a check refuses it anyway.
- The device key: `SecretStore` key `openote.server.<org id>`. Never in a file, setting or backup. If
  the store refuses to save (no credential store on this Linux box), joining stops with a message.

## 5. Receiving (other devices' work)

1. On opening a server notebook: sign in if needed, open the live connection, send `hello` with
   `have` and `epoch` from `server.json`.
2. **Each `batch`**: check the codec, inflate within 64 MiB, check every line parses with `dev` equal
   to the batch's `device` and seqs `firstSeq..lastSeq` in order. Then:
   - Another device's log: append the lines to `ops/<log>.oplog` **only if** `firstSeq` is that
     file's last seq + 1. Lower and fully present already: skip (a repeat). Anything else: **hold**,
     do not append, stop moving `have`, report the gap, reconnect from `have` later. Never write a log
     with a hole (06 §4, spec §7.6).
   - Import logs (`device (n)` names, or holes the server marks as import): holes are permanent, so
     the lines are appended in order with the hole left (as today's file copies already allow).
   - This device's own log: never written. Its batches only confirm what was sent (§6).
3. **`segment`**: download, check the SHA-256, then treat its frames as batches, before anything that
   came after the `segment` message.
4. **`device`**: write `devices/<device>.json` (another device's only; atomic write).
5. `have` (in `server.json`) moves to an item's `pos` only after its lines are on disk (flushed). The
   pull pipeline's own watermark decides what is applied, so a crash between the two means reading the
   file again, never skipping.
6. After each burst and after `caughtUp`, wake the pull (`AppState.syncPull`, already guarded against
   running twice).
7. **New epoch, or `lastPos < have`** (spec §7.7): resend own ops above the server's `lastSeq` for
   this log; set `have` to 0; read again. Lines already in the files are skipped by rule 2.
8. **`log.withdrawn`**: not in step 7. The app logs it and keeps the file. Fail safe: nothing is
   deleted until the erase flow and its rebuild are built and tested (later step).
9. **`access` / `state` / `bye revoked`**: the notebook turns read-only with a reason (below); `none`
   or `revoked` stops the connection. Local files are kept.

## 6. Sending (this device's work)

1. After each save (the moment `scheduleFolderPush` already fires), read this device's log from the
   last seq the server holds (`sent`, set from `welcome.logs` on connect).
2. Pictures first: every picture in `blobs/` the server is not known to have (pages name pictures
   in blocks, not always with a `blob.put`), ask `files/missing`, upload what is missing
   (single up to 50 MiB, resumable in 8 MiB parts above), each checked against its hash before it
   leaves. Videos in `media/` are not sent in step 7, as Drive folders do not send them either; a later piece.
3. Send `push` frames: at most 1 MiB deflated and 10,000 ops each, `refs` for the files, one per
   `sendEvery`, the next only after the `ack`. `sent` moves on `ack`.
4. `nack seq_conflict`: the server holds more of this log than this device wrote. Another install uses
   this device's id. **Stop sending** this notebook, keep everything local, and show it in Details.
   (06 said fork to a new id; on a server a new id is a new device that must be added with a code, so
   that is a later step. Nothing is lost by waiting.)
5. `nack over_limit` / `file_too_large`: stop sending, keep everything local, show the reason.
   `busy` / `rate_limited`: wait (`retryAfter`) and try again.
6. Device document: when `devices/<this device>.json` changes, `device.put` it.
7. **The writer's id must be the server device id.** The app's device id is install-wide and can fork
   (`DeviceIdentity`, a cloned install). If the id the recorder writes with differs from the one this
   device joined the server with, sending stops (as in 4) rather than pushing a log the server would
   refuse. Rare; logged.

## 7. Pictures on demand

`want(hash)`: `GET files/<hash>`, check SHA-256, `OpLogStore.writeBlob`, call `arrived`. Three at
once, wait 30 s after a failure: the same queue FolderBridge uses, moved into a small shared helper so
it is not written twice.

## 8. The connection

- One live connection, for the open server notebook. Other server notebooks catch up when opened.
- Reconnect waits 1, 2, 4 … 60 s with jitter; `retryAfter` wins. After two WebSocket failures, the
  HTTP fallback (`since`/`wait`), trying the WebSocket again each hour.
- Token refreshed a few minutes before it expires; a 4401 signs in again once, then stops with a
  reason.
- Ping after 25 s quiet. Closed when the notebook closes or the app goes to the background.
- The sync dot's states (06 §6): connected, connecting, not connected (after 15 s), update needed,
  moved. The words come with the UI piece (§10).

## 9. What changes in `app_state.dart`

Listed by function, as the owner rule asks. Small changes only: each gets a server branch beside the
Drive one.

| Function | Change |
|---|---|
| `_bridgeFor` | Returns a `NotebookBridge` (FolderBridge or ServerBridge) |
| `_pullFolder` | For a server notebook: make sure the connection is open (no forced pull) |
| `pushFolderNow`, `scheduleFolderPush`, `_startFolderTicker` | Also for server notebooks (shorter delay: the server paces) |
| `isFolderNotebook` | Unchanged. New `isServerNotebook` beside it |
| `notebookIsShared` | True for a server notebook, so the recorder puts pictures in `blobs/` for sending (found by the end-to-end test) |
| `notebookIsReadOnly` | Also true for a server notebook at `read`, paused, or stopped by §6.4/§6.5, with the reason |
| `syncStatus` | `SyncStatus` gains a server field (name and state) |
| `selectNotebook` / closing | Open and close the live connection |
| `dispose` | Close connections |
| New: `joinServer`, `serverJoinState`, `openServerNotebook`, `serverAccounts` | Join and list (§10) |

`FolderBridge` gains `implements NotebookBridge` and nothing else.

## 10. Screens: the minimum to try it

Step 7 needs a way in, and the style guide must have it first (CLAUDE.md):

1. **Join a server**, in the existing open-notebook screen beside the folder and git options: address,
   code, name. Then a waiting state until approved (the code's `mode`), then the person's notebooks.
2. **Server notebooks in the sidebar**: decided by the owner (question sent 5 Dec). Until then they
   show as ordinary notebooks with the organisation's name in Details.
3. Sync dot and Details lines for the server states.

Every string in the seven languages, guard tests, goldens checked. The design board updated with it.

## 11. Tests

| Piece | Test |
|---|---|
| Wire | Reads the spec 15 vectors (`docs/specs/vectors/15/`): frames, segments, signatures, session strings, deflate limits. Same vectors the server passes |
| Client and account | A small in-test HTTP server (`dart:io HttpServer` on localhost) that answers fixed replies: signing, refusals, plain-http rule, token refresh |
| Bridge receiving | Batches in order, repeats, gaps held, own log never written, bad `dev` refused, `have` only after flush, epoch reset |
| Bridge sending | Ack, resend after reconnect, seq_conflict stops, pictures uploaded before the push that names them |
| Harness | `test/sync_harness`: a server network in place of `SimNet` (an in-test relay that gives positions and resends), same seeds and invariants |
| End to end | `ONOTE_TEST_SERVER=http://127.0.0.1:8787 flutter test test/server_e2e_test.dart`: two app devices in temp folders, setup, join, approve (through the API), write, live, pictures, offline, restart. Skipped without the variable. Run here against `npm run local` |

Only temp folders. No real notebooks, no cloud folders, no real Cloudflare account.

## 12. Order of work

| Piece | What | Needs the owner? |
|---|---|---|
| 7a | `server_wire.dart` + vector tests | No |
| 7b | `server_client.dart`, `server_account.dart` + tests | No |
| 7c | `ServerBridge` receiving + tests | No |
| 7d | Sending and pictures + tests, harness | No |
| 7e | `app_state.dart` hooks (§9), end-to-end test against a local server | No |
| 7f | Style guide additions, then the join screen, sync dot and Details | The sidebar question (§10) |

Each piece: tests first, the full app suite and guard tests before it is pushed, a PROGRESS line.

## 13. Follow-ups noted (owner, 4 Dec, 6:52 PM)

Personal sync with no school: the owner asked whether someone can sync only their own notebooks
through their own server. The design already allows it (a one-person organisation, personal
notebooks, import from 4e). Two small follow-ups after step 7: a **"Just me"** organisation kind
(setup wording, no spaces or members shown), and a **Move to my server** action in the app that runs
the import for an existing notebook.

**Sharing (owner, 4 Dec, 6:54 PM).** With "Just me" the owner wants to share a notebook with other
people and control their access, starting with whole-notebook *view only* or *can edit*: "the one
major feature openote is missing compared to onenote". Agreed order: straight after step 7, ahead of
the school management screens. Pieces: a share code for one notebook giving `read` or `write`; on a
"Just me" server, invited people join without the class setup; in the app a Share action and a list
of who has access with Remove. Share links and finer control later. Needs its own short plan
(`14-sharing-plan.md`) and style guide additions before the screens.

**Later (owner, 4 Dec, 6:56 PM):** viewing a shared notebook on the web from a link, once servers
work. Share links are already reserved in the protocol (`links` feature).
