# Sync review: is it safe for live editing, before the server is built?

> **Status:** first pass, **read-only**. Nothing was changed and nothing was run. Every finding below comes
> from reading the code, so each needs a failing test written before it is fixed
> (see `docs/writing-tests.md` and the "verify tests by reverting the fix" rule).
> **Date:** 2026-12-03 · **Branch:** v1.0.4 · **Related:** [server plan](../planning/server-plan.md),
> [ADR-0006](../adr/ADR-0006-sync-transport-and-text-model.md), noxy229's issues #58 to #109

## 1. The question

The sync design (one append-only log per device, merged by a deterministic sort) was built for cloud
folders and git, where changes arrive seconds to minutes apart. The server will deliver changes every
couple of seconds from several people at once. Does the **client** sync logic survive that without losing
data, crashing or diverging? The server can only be as correct as the client code it reuses.

## 2. What was covered, and what was not

**Covered (the most likely points of failure for live editing):**

- `sync/op.dart`, `sync/materializer.dart`: the op format, the total order, and how ops are applied.
- `sync/sync_recorder.dart`: how a save becomes ops, and how foreign ops are ingested.
- `sync/op_log.dart` (append and paced read), `sync/device_identity.dart`.
- `AppState.syncPull`, `_syncPullLocked`, `flushSave` / `_flushSaveOnce`: the save and pull pipeline and how
  they interleave.
- What sits on top: the recycle bin ops, earlier versions (restore), flashcard scheduling.
- noxy229's sync issues, checked against the code: #60, #61, #62, #64, #65, #66, #67, #69, #71, #72.

**Not covered yet (come back to these):**

- `git_sync.dart`, `github_api.dart`, `folder_publish.dart`, `folder_bridge.dart`, `saf_folder.dart`
  (transports). Only `folder_watch.dart` and the push timer were skimmed.
- `earlier_versions.dart` beyond its restore step; `history_store.dart`, `refreshHistory`.
- `backups.dart`, `mirrors.dart`, `notebook_scan.dart`, blob lifecycle (ADR-0007) under concurrent writers.
- The editor side of a live reload (cursor, selection, IME, ink in progress when `docRevision++` fires).
- Rust `onote_core`, the importer, and the non-sync issues from noxy229 (#58, #59, #63 and the rest).
- Performance under a high op rate (the in-memory `Materializer` holds every page; replay cost; log growth
  at two-second batches).
- Anything about the server protocol itself (it is not designed in enough detail to review).

## 3. The core finding

**A save does not record what the user did. It diffs what is on screen against the replayed log.**
`SyncRecorder.page()` compares the saved page with `state`, which is the log replayed in memory, and turns
every difference into ops. That works while one device writes and the others rarely do. It is fragile
whenever `state` holds foreign ops that the editor and container have not yet received, because the diff
then reads "their work is missing from my page" as "I deleted it", and emits `block.remove` or a stale
`block.set` at the highest Lamport, which wins on every replica.

The code already knows this. `foreignPending` exists to suppress the diff while foreign ops are in `state`
but not in the container. That guard is the only thing standing between the design and silent deletion of
other people's work, and live editing keeps it raised or racing nearly all the time. The findings below are
mostly consequences of this one choice, so they should be fixed as one design change, not one by one.

## 4. Findings, most serious first

Severity here means "for live multi-user editing", not for the single-device product.

### P0: will lose or diverge data under live editing

**A. A pull overwrites the local edits made just before it (issue #62). Read and confirmed in code.**
`pendingForeignOps` raises `foreignPending` as soon as any foreign op is pending. `_syncPullLocked` then
calls `flushSave()`, expecting that to protect local edits. But `_flushSaveOnce` writes the page to the
container and then calls `rec.page()`, which returns at once because `foreignPending` is true. So the local
edit is in the container and not in the log. The pull then rewrites the page from the log state and reloads
the editor, and the edit is gone. The comment in `page()` says "unrecorded, not lost, the next save records
it", which is false for any page the pull is about to rewrite. With a two-second server batch, this happens
to whoever is typing whenever someone else's change lands on the same page.

**B. Replicas do not converge when ops arrive out of order (issue #69). Read and confirmed in code.**
`applyForeign` applies each batch to the live `state` with `state.apply(op)`. Within the batch the ops are
sorted, but the batch is not merged with what is already applied. `Materializer` is last-writer-wins *by
application order*, and its own header says it must be a pure function of the sorted list. So a foreign
`block.set` with Lamport 5 arriving after a local one with Lamport 10 overwrites it, while a device that
replays the whole log from scratch ends with the Lamport 10 value. Two devices that both edited offline, or
two people editing within one network round trip, end up showing different content for the same block until
something rewrites it. A fresh join and a long-running device then disagree, which is the one thing the
design says must never happen.
*Direction:* make the register per block, per node and per page-props, stamped with `(lamport, device, seq)`
and applied only if newer than what is held. That makes the order of arrival irrelevant for sets, removes,
node upserts and props. It also needs a rule for `block.patch` and `ink.strokes` (see D).

**C. A save racing the end of a pull can revert the other person's work (issues #61, #62 variants). Read; the
timing needs a test to confirm.** `_flushSaveOnce` waits on `_applyingPull`. The pull completes that gate
in `finally`, then runs `markForeignSeen` (which clears `foreignPending`) and only then awaits
`engine.loadPage`. A save that was waiting resumes in that window, with the editor's old `blocks` and
`foreignPending` already false. It writes the stale page to the container and diffs it against `state`
that already holds the remote edits, which emits `block.remove` and stale `block.set` ops. This is
the same mechanism as the cold-start case in #60, now reachable on every pull while someone is typing.
Edits made while the pull yields (it yields between 8-page chunks and between log windows) are also
replaced when `blocks = data.blocks` runs.
*Direction:* diff against the state the container actually holds (a second watermark, or two
materialisers: "folded" and "all"), not against everything replayed. Then `block.remove` for a block the
device never saw cannot be produced at all, and `foreignPending` can go.

**D. Two people typing in the same text box lose one person's characters, silently (issue #69, design).**
`block.patch` carries a fingerprint of the text it was computed against. If another device's change was
ordered in between, the patch is dropped on every replica. The user who typed second sees their text
until the next reload, then it disappears. This is the most common live-editing case (a shared page, one
text box), and the server plan promises "show both versions where they clash". That behaviour does not
exist in the client. `block.set` is plain last-writer-wins, and the structured text model (data model §5.1)
is not built. This is the biggest design item before the server: either build per-element text merging, or
detect a dropped patch and keep both versions, and test it with two devices.

**E. Cold start can record `block.remove` for another device's blocks (issue #60).** The open-time fold runs
only for Drive-folder notebooks. Anything else (a joined server notebook included) opens with foreign ops in
`state`, `foreignPending` unset, and the first autosave can delete them. The server transport must go
through the same guard, or better through the fix in C.

### P1: serious, narrower trigger

**F. Undo after a pull (issue #61).** The page undo stack survives a pull and restores a whole-page snapshot
from before it. The next autosave then removes or reverts the other person's blocks everywhere. With live
editing, Ctrl+Z is routinely pressed after remote changes arrived. Undo needs to be per-author ("undo my
last change") instead of a page snapshot, or the snapshot must be rebased on pull.

**G. Remote deletion and restore are not fully applied (issue #67).** Restore and purge from the recycle bin
do not reach other devices' containers. Also, `node.delete` on a section drops pages another device added to
it in the meantime: the pull skips pages with no live parent. They stay in the log but are unreachable.
`node.purge` followed by a late `node.upsert` from another device recreates the node as live with no
content. These are rarer than A to E but are real divergence.

**H. A page switch or reload during editing discards unsaved edits (issue #66).** After a failed save,
switching pages clears the edits. Live reloads (below) make the same class of loss more likely.

**I. A live remote change currently means "rewrite the page and reload the editor".** `_syncPullLocked` does
`flushSave`, writes the container page, then `blocks = data.blocks; docRevision++`. Done every two seconds
that will fight the user's cursor, selection, IME composition and any stroke in progress. The server needs an
**in-place apply**: remote ops patch the open blocks while the user keeps typing, with their own edits
rebased on top. Not reviewed (editor side), but it is a hard prerequisite and it depends on the diff model in
section 3 being fixed first.

**J. Ink (issues #65, #72).** `ink.strokes` is last-writer-wins on the stroke list and an erase can delete
ink blocks whose blob has not arrived. Two people drawing on one page is a likely class lesson. Saving also
merges strokes into one block regardless of group. Needs per-stroke identity, which `ink.strokes` mostly has,
plus fixing the eraser and merge.

### P2: matters for the server design, not a bug today

- **Transport is hard-wired to files.** `pendingForeignOps` reads `readDeviceFrom(path, offset)` and stores
  its watermark as a byte offset per device. A server transport needs the same ordering and the same
  `applyForeign` + watermark rules but a different source. Extract "give me ops after (device, seq)" behind
  an interface, and keep `seq` (not byte offset) as the contract. Byte offsets mean nothing on a server.
- **The seq watermark has no gap check.** `op.seq > seen` is fine for files that only append, but a relay
  that drops or reorders a batch would silently skip ops. The server needs "ack up to seq N, contiguous"
  semantics and the client should refuse to advance past a gap.
- **Device identity is per install, not per user session.** Fork detection (`onDisk > remembered`) is how a
  restored backup or cloned machine is caught. On a server the equivalent check must happen server-side,
  or a restored device will append at seqs the server already has.
- **Lamport only advances on fold.** A device that has received but not yet folded foreign ops writes with a
  low Lamport. That is correct by the total order but interacts badly with B.
- **`notebook.json` / manifest is a shared read-modify-write** (`announceDevice`). Harmless for the server,
  but two devices joining a folder at once can lose one entry or create conflict copies.
- **Scheduling.** Today: save 700 ms, folder push 8 s, watcher 0.9 s, plus the cloud client. That is not
  live. The server batch (2 s) needs its own path; do not reuse the 8 s push timer.
- **Flashcard scheduling is workspace-local and not synced** (`study_state.dart`). Issues #68 and #102 are
  therefore local-only today. If class features need review state shared, that is new work.

### P3: not a sync-correctness concern (noted so they are not lost)

#58 and #59 (import resume purges the notebook) are import bugs, but they destroy a notebook that sync may
already have shared, so fix them before the server can hand such a notebook to students.

## 5. What this means for the plan

1. **Fix the diff model (A, C, E, F) as one piece of work.** Diff the saved page against the state the
   container holds, record local edits *before* folding foreign ones, and drop `foreignPending`. This is
   also the shape the server needs: ops are written locally first, then sent.
2. **Make the materialiser order-independent (B).** Stamped per-key registers. Add a property test: shuffle
   delivery order of any two logs and compare the final state with a from-scratch replay.
3. **Decide the same-text-box behaviour (D) before the server protocol is frozen.** It decides whether the
   op format needs a new version (see `opPatchVersion`, and note that a new envelope makes the notebook
   read-only on older builds).
4. **Build the in-place apply (I)** and a transport interface (P2) so files, git and the server share one
   ingestion path.
5. Then the P1 list (G, H, J) and the remaining noxy229 issues.

All of this changes existing logic. The constraint is that existing notebooks must behave exactly as they
do now: the log format stays readable, ops already written must replay to the same state, and the
rebuild-equals-container check must keep passing. A replay-compatibility test over the real logs the owner
has, run before and after, is the way to prove it.

## 6. Suggested next review pass (not yet done)

1. Transports: `git_sync`, `folder_publish`, `folder_bridge`, `saf_folder` against concurrent writers.
2. The editor's reaction to `docRevision++`, and how an in-place apply could work.
3. Blob lifecycle (ADR-0007) with several uploaders and the server's id-based files.
4. Earlier versions and backups reading logs that are being appended to.
5. A scripted two-device (then three-device) test harness that interleaves saves and pulls at random and
   asserts convergence and no loss. This would find more than reading will, and is the best investment
   before the server.
