# 06. The app's side

How the Openote app uses a server **without changing how it stores, merges or shows a notebook**. The
server is a third transport beside cloud folders and git (plan §11 step 4: "the existing
`FolderBridge` pattern").

## 1. The idea: a server notebook is a folder the app fills itself

A server notebook on a device is an ordinary notebook folder (spec 10 §2), kept in the app's own data
directory, which the app fills from the server instead of a cloud client filling it:

| Folder sync today | Server sync |
|---|---|
| A cloud client copies other devices' `ops/<device>.oplog` into the folder | The app appends each batch it receives to `ops/<log>.oplog`. A batch's bytes **are** the log lines, so the file comes out byte for byte the same as the sending device's own |
| `FolderWatch` notices a change and wakes the pull | The live connection wakes the pull (`OpSource.wake`) |
| `LogDirOpSource` reads the logs after `(device, seq)` | **Unchanged.** The same class reads the same files |
| The pull pipeline applies ops, through `PageWriteThrough` for the open page (S4) | **Unchanged** |
| The app appends to its own log; the cloud client uploads it | The app appends to its own log; `ServerBridge` sends the new lines as a batch (§3) |
| `devices/<id>.json` copied by the cloud client | Sent and received as device documents (03 §5.4) |
| Pictures copied by the cloud client, or fetched on demand by `FolderBridge.want` | Uploaded by `ServerBridge`, fetched on demand the same way |

So everything above the transport (the materialiser, conflict copies, the writer's repair, the format
gate, undo rebasing, earlier versions, the recycle bin rules) works on a server notebook with no
change, and is already tested.

## 2. Where it lives on the device

```
<app data>/servers/<org id>/
├── account.json                 server address, person id, device id, name, role (no secrets)
└── notebooks/<notebook id>.onotebook/
    ├── ops/ devices/ blobs/ media/ manifest.json     (spec 10 layout)
    └── server.json              notebook id, space id, kind, level, epoch, have (highest position applied),
                                 unacknowledged batch refs, people (device → name, from welcome)
```

- **Never inside a cloud folder.** A server notebook synced by both a server and Google Drive would
  have two transports writing the same files. The app refuses to put one there, and refuses to add a
  server to a notebook that is in one (a fresh copy is made instead, 03 §6).
- The working file (`.onote`) sits beside it as for any notebook.
- `have` is written only after the batch's lines are in the log file **and** applied, so a crash
  between the two means asking again, never skipping.

## 3. `ServerBridge`: sending

1. After each local save (the same moment `FolderBridge.push` runs), read this device's log from the
   last acknowledged seq.
2. Upload any files those ops refer to that the server lacks (`files/missing`, then uploads, 03 §7).
3. Send one `push` with the lines (deflated) and the file ids in `refs`, at most once per `sendEvery`.
4. On `ack`, record the seq as sent. On `nack` with `seq_conflict`, do what `OpLogTakenOver` does
   today: fork to a new device id, and say so in the details.
5. Unacknowledged batches are sent again after every reconnect. A resend is harmless (02 §4.3).

## 4. `ServerOpSource`: receiving

- Opens the live connection when the notebook is opened (or shown in the sidebar, for the class
  heading's notebooks), sends `hello` with `have`, appends every `batch` to its log file in position
  order, and wakes the pull after each burst and after `caughtUp`.
- Checks each log's seqs as they arrive: a batch whose `firstSeq` is not the last seq + 1 for that
  log is held, not appended, and the gap is reported (`contiguousRun(holesArePermanent: false)`),
  exactly the rule sync-core-progress gives for a relay.
- **A new epoch, or `lastPos` below `have`** (a restored server, 05 §5): resend own ops the server is
  missing, then read again from position 0, skipping what the logs already hold.
- **`log.withdrawn`** (a person was erased): delete that log file and rebuild the working file from
  the logs that remain the next time the notebook opens. Boxes only that person made go, with any
  edits others made inside them; everything else stays. The erase confirmation tells the admin this
  (07 A5).
- **Revoked devices count as retired** for the format gate (ADR-0009 §5): `welcome.logs` marks them,
  so a lost device on a server never holds a new format back.

## 5. Keys, tokens and accounts on one device

- **The device's private key** is kept in the operating system's credential store through the app's
  existing `SecretStore` (`core/secret_store.dart`: Windows Credential Manager, macOS Keychain, Linux
  Secret Service; Android Keystore added with the Android app). No new package. Never in a notebook
  folder, never in settings, never in a backup.
- **The session token** lives in memory only and is made again at each start (03 §4).
- **The device id** for a server is the app's own device id for the first person who signs in on
  this install. A second person signing in on the same install (a shared lab device) gets a new device
  id for their server notebooks, because a device belongs to one person (01 §5). **Sign out** (lab
  devices) removes that person's server notebooks and key from the device after warning if anything
  has not been sent.
- **Several servers** on one device are allowed (a student in two schools); each is its own folder
  under `servers/`.

## 6. What the person sees change

- **Sidebar:** a space is a heading above its notebooks (01 §4, 07 A7), with the server's small mark.
- **Read-only:** a notebook with `read`, or a paused one, opens read-only through the existing
  read-only path, with the status bar saying why (*Class material is read-only* / *Paused by your
  teacher*).
- **Who wrote what:** names come from `welcome.people`; a device not named is *Classmate* (04 §4).
- **The sync dot** (`ui/sync_dot.dart`) gains the server's states: *Connected*, *Connecting*, *Not
  connected* (after 15 seconds), *Update Openote to keep syncing* (`upgrade_required`), *Moved*.
- **Notebook details** say where it lives: *On “Riverside High School”*, with the level.

## 7. App code that changes

Listed so a thread building it can say which `app_state.dart` functions it touches before starting
(owner rule, MEMORY.md).

| Where | Change |
|---|---|
| `lib/sync/server_bridge.dart` (new) | Sending: §3 |
| `lib/sync/server_op_source.dart` (new) | Receiving into the log folder, then `LogDirOpSource`; §4 |
| `lib/sync/server_client.dart` (new) | HTTPS and WebSocket client, sessions, reconnect waits, the HTTP fallback (03) |
| `lib/sync/server_account.dart` (new) | Keys in the key store, `account.json`, join and sign-in |
| `lib/ui/server/` (new) | Join, set up a server, Organisation window, space controls (07) |
| `lib/sync/format_gate.dart` | Revoked server devices count as retired |
| `lib/ui/sidebar.dart` | Space headings above their notebooks |
| `lib/ui/sync_dot.dart` | Server states |
| `app_state.dart` | Opening a server notebook (which transport to start), and the read-only reason. To be listed by function when built |
| `l10n/app_*.arb` | Every new string in all seven languages, in the same change (CLAUDE.md) |
| `docs/05-style-guide.md` | The Organisation window, space headings and join flow, before the screens are built (CLAUDE.md) |
