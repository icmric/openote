# ADR-0009: The phase 2 op format change (D7), and how to spend it

> **Status:** Accepted by the owner, 3 December 2026 (all four answers in §8, as recommended). Nothing here is
> built. This is step S8 of the [sync core rework](../planning/sync-core-rework.md); S9 builds it.
> **Related:** [ADR-0006](ADR-0006-sync-transport-and-text-model.md) (the op log) ·
> [sync-core-rework.md](../planning/sync-core-rework.md) D7, D8, §6 ·
> [sync-core-progress.md](../planning/sync-core-progress.md) ·
> [server plan](../planning/server-plan.md) §3 ("Ready for end-to-end encryption", "Conflicts with
> defined answers"), §6.9, §7 · [live-editing review](../reviews/2026-12-sync-live-editing-review.md)
> findings D, G, J.

## 1. What has to be decided

D7 in the rework plan bundles three things the server needs into **one** envelope change, because an
envelope a build cannot read makes the notebook read-only on that build (`Op.envelopeReadable`,
`SyncRecorder.logIsAhead`):

1. a **base stamp** on edits, so a device can tell an edit made concurrently with another from one
   made after seeing it;
2. **two people in one box** (finding D): today a `block.patch` whose base text is not current is
   dropped on every device, and `block.set` is plain last-writer-wins, so one person's typing vanishes;
3. **purge against a late upsert** (finding G): a `node.upsert` from a device that never saw a
   `node.purge` recreates an empty live node.

The plan also asks this ADR to settle: per-stroke ink fields (the owner agreed on 3 December they wait
for this change), the reserved `enc` field and a server that stores batches it cannot read, when the
new format is written, compatibility with 1.0.x devices, and the conformance corpus (D8).

## 2. What reading the code showed (facts the options rest on)

- **Every 1.0.x build ignores data fields it does not know.** `Materializer` reads named keys from `d`
  (checked at the `v1.0.0` tag: `block.set` reads `pageId` and `block` only). A new key inside `d`, or
  a new top-level key in the envelope, changes nothing for an old reader. Only `v` above 2, `enc` other
  than `none`, a payload that is not a map, or a new op kind changes what an old build does.
- **A new op kind is skipped by 1.0.x** (`OpKind.unknown`, kept verbatim). Skipped means that device
  shows something different: divergence, not corruption. So a new kind that changes content is no
  better than an envelope bump.
- **Changing what an existing op means is worse than a bump.** If a phase 2 device rebased a patch
  that a 1.0.x device drops, the two would show different text for ever, which breaks rule 3 (the
  result is a function of the sorted op list) across versions. That is why D7 assumed a bump.
- **Phase 1 already merges at the writer.** S2's `recordEdit` three-way merges a box changed on both
  sides and records the merged result as an ordinary `block.set`. The conflict-copy work records "Keep
  both" as ordinary ops too. Both are readable by every 1.0.x build, because only the result travels.
- **The op fingerprint was the Dart VM's `String.hashCode`** where two ops under one stamp were told
  apart. The Dart language does not promise that value stays the same across SDK versions, and a
  TypeScript server cannot compute it. The order already used SHA-256; see §7 for what changed.
- **Ink in the container is the `OIS1` binary blob** (`ink/ink_codec.dart`), a fixed layout. `Stroke`
  drops unknown keys, so no per-stroke field can be added without a new blob layout, and blobs travel
  to 1.0.x devices, which cannot read a new one.
- **Device files exist now.** Since "Before S1", each device writes `devices/<id>.json` and only its
  own. That is the natural place for a device to say which formats it can read.

## 3. The main choice: change what ops mean, or have the writer repair

### Option A: the format change as planned (new envelope `v: 3`)

The materialiser gains new rules. A patch whose base is not current is rebased over the ops between
(single-splice, as D5); a `block.set` whose base is not current keeps both values (the later wins the
box, the earlier goes beside it). Every device computes the same answer at once.

- For: no extra ops; the answer does not depend on any device coming back online.
- Against: the first v3 op makes the notebook read-only on every 1.0.x device, so nothing gets better
  until every device is updated and the gate (§5) opens. Notebooks shared with an old device never get
  the fix. The TypeScript server, if it ever materialises pages, must port the rebase and keep-both
  rules exactly, which is the hardest part of the conformance corpus. And a v3 envelope still needs the
  gate for every later change.

### Option B (recommended): the writer whose work is hidden repairs it, with ordinary ops

No op changes meaning. The materialiser keeps today's rules (last-writer-wins by total order, a patch
whose base does not match is dropped, delete wins for nodes). What changes is the client:

1. **Base stamp as an extra data field.** `block.set`, `block.patch`, `ink.strokes` and `block.remove`
   carry `"b": [lamport, device, seq]`: the stamp of the last op for that box the writer had applied
   when it made the edit. 1.0.x ignores it. A missing `b` (every 1.0.x op) means "saw everything
   before it", which is today's behaviour.
2. **Hidden work is noticed by its author.** After each pull, for each box this device wrote, if the
   replay no longer shows its last edit because of an op whose `b` is older than that edit (the other
   person had not seen it), the edit was concurrent and lost. Only the device that wrote the hidden
   edit acts on it, so the repair is written once, not once per device.
3. **The repair is ordinary ops, written before the page is handed to the editor** (inside S3's
   `PageWriteThrough` slice, so the author never sees their text flicker away):
   - text: three-way merge (base, mine, theirs) with the existing `mergeText`, which keeps both where
     the splices overlap, recorded as a `block.set` with `b` = the other person's op;
   - other fields: the existing `mergeJson` (fields by who changed them); where both changed the same
     field, the other person's value keeps the box and mine is added beside it as a copy (the same
     `besideCopy` "Keep both" uses);
   - an edit to a box someone else removed: the box is put back, marked, as server plan §3 promises
     ("an edit to a box someone else deleted brings the box back, marked").
4. Repairs can race new edits; each round is the same rule and it settles when typing pauses.

- For: **no envelope change, no read-only, no gate, no opt-in.** It works in notebooks shared with
  1.0.x devices from the day it ships (their own lost edits are not repaired, which is today's
  behaviour). The merge result stays a function of the sorted op list, because repairs are ops.
  The materialiser, and so the TypeScript port and the conformance corpus, stays as simple as today.
  The merge code already exists from S2 and the conflict-copy work; this reuses it.
- Against: for a moment (one round trip, about 2 s on a server) other people see the winning version
  before the merged one arrives. If the author's device never syncs again after its edit was hidden,
  the edit stays only in history (Earlier versions still shows it). Each conflict costs one extra op.

**Recommendation: B.** It gives the server plan's promise ("show both versions where they clash", "an
edit to a deleted box comes back, marked") without spending the one format change, and without
putting any 1.0.x device into read-only. Option A's one real advantage (no dependence on the author
coming back) matters least on a live server, where the author is online when the clash happens.
The format change stays unspent until something truly needs it (§5).

## 4. Purge against a late edit (S6 needs this)

The case: device A empties the recycle bin (`node.purge`: the page and its content are gone for good).
Device B, offline, had edited that page or renamed it. B comes back.

| Option | What happens | Fits |
|---|---|---|
| Today | The node comes back live, empty or with only B's touched boxes | Nothing; it is the bug |
| Purge wins | B's late work is dropped from the notebook (still in B's history) | The plan's earlier recommendation (§6 Q3): "gone for good" means gone |
| **Late work goes to the recycle bin** (recommended) | B's device, seeing a purge it had not seen undo its work, re-records the page with what it changed, as deleted (in the recycle bin), marked as changed on another device after it was deleted | CLAUDE.md ("content is never lost"), server plan §3 (edit to a deleted box comes back, marked), and Option B (B repairs its own work) |

The recommendation changes the plan's earlier one, for two reasons. Purge-wins loses B's work with no
way back in the notebook. And under Option B, purge-wins could only be done by B purging its own work,
while the recycle-bin answer is B's ordinary repair. A's intent is kept: the page does not reappear in
A's live notebook. A can purge it again, and that second purge is final, since B has now seen it.

**Erasure is separate.** Removing a person for privacy law (server plan §7) deletes their whole log
files, not ops. A device must then treat a withdrawn log as gone and skip ops for boxes that no longer
exist; that is not a purge and is not decided here.

## 5. When a format older devices cannot read may be written (the gate)

Under Option B the op envelope does not change. Two things in this ADR still cannot be read by 1.0.x:
the new ink layout (§6) and, later, encrypted ops (§7). Anything after that will be the same. So the
rule is decided once, for every format:

- Each device writes the formats it reads into its own `devices/<id>.json`:
  `"reads": {"op": 2, "ink": 1}`. A device with no file (every 1.0.x device) reads `op 2, ink 1`.
- A notebook writes a newer format only when **every device that has written to it** says it reads
  it (`deviceIds()` is the list). Until then, the old format is written and nothing changes.
- A device that is gone for good (lost, replaced) would block for ever, so another device can retire
  it: the retiring device lists it in its own file (`"retired": ["<id>"]`), keeping every device file
  single-writer, as git sync needs. UI for that is later work, with its words in all seven languages.
- On a server, the server already knows every member's devices and has a minimum version check
  (server plan §11 step 4); the same rule applies with its list.

Alternatives: per-notebook opt-in by the person (they must know which devices are old, and get it
wrong silently), or a date after which new builds just write it (puts someone read-only by surprise).
**Recommended: the "every writer reads it" rule**, which is the plan's §6 Q4 recommendation made
concrete. Nobody is put read-only by surprise.

## 6. Per-stroke ink fields

The owner agreed per-stroke fields wait for this change. The blob layout is what must change:

- `OIS2` = `OIS1` plus, per stroke, a list of tagged fields (tag, length, bytes). A reader keeps tags
  it does not know and writes them back, so later fields need no further layout change. `Stroke` keeps
  unknown keys, in the blob and in `ink.strokes` JSON.
- First fields: **the time a stroke was drawn** (server plan §6.9 writing history) and **the device
  that drew it** (names on who drew what when several people draw in one block). Group or other
  fields later, as tags.
- Written only behind the §5 gate (`"ink": 2`). Until then, `OIS1` is written and the new fields ride
  only in `ink.strokes` JSON, which 1.0.x ignores.

## 7. Encryption, the reserved `enc`, and the fingerprint

- **The server stores batches, not ops.** A server batch is `{device, firstSeq, lastSeq, keyId, nonce,
  bytes}`. `device` and the seq range stay readable, because the server needs them for "ops after
  (device, seq)", gap checks and compare-and-append. Everything else, including Lamport stamps, is
  inside `bytes`, which the server never opens. That matches server plan §3 and needs nothing from the
  op line.
- **The op line's `enc` stays as reserved.** If a cloud-folder notebook is ever encrypted op by op,
  the line gets `"enc": "<scheme>"` with `"kid"` and `"nonce"` as new top-level keys and a string
  payload. 1.0.x already treats any `enc` other than `none` as unreadable and goes read-only, which is
  the correct, safe answer, so no envelope bump is needed for it. It goes through the §5 gate like any
  format. Key management is its own design (server plan §3).
- **The fingerprint must become a specified hash.** *Done, 3 Dec.* The order of two different ops
  under one stamp (two installs as one device) was already the SHA-256 of the line, compared byte by
  byte (`Op.digest`, pinned in `op_order_pin_test.dart`), since the conflict-copy merge. What was left
  on `String.hashCode` was the in-process test of "are these two the same op". Sets of ops now
  compare the lines themselves (`stampOf`), so a hash never decides it. The materialiser's applied
  record (two ints per op) keeps `line.hashCode` as its key: SHA-256 of every line costs about 530 ms
  on a 150,000-op open, against about 900 ms for the whole open, and that record only compares ops
  already under one `(device, seq, lamport)`. It is never written anywhere, so no released build can
  depend on it. This is not a format change and needs no gate.
- **No author or session id per op.** On a server every device belongs to one person, so the device id
  already says who. Per-person undo (D6) works per device. Paste source (server plan §6.9), if built,
  is an optional data field, which needs no change either.
- **The structured text model (data model §5.1)** is not reserved. If it is ever built, it is a new
  format behind the §5 gate.

## 8. Questions for the owner

1. **Approach.** *Answered 3 Dec: B.* B: no format change; the device whose edit was hidden writes the merge (both texts
   kept where they clash), readable by 1.0.x. Or A: a new envelope that makes old devices read-only
   until all are updated. *Recommended: B.*
2. **Purge against a late edit.** *Answered 3 Dec: recycle bin.* The late edit goes to the recycle bin, marked (nothing lost), or the
   purge wins (the late edit is dropped). *Recommended: recycle bin.* S6 waits on this.
3. *Answered 3 Dec: yes.* **The gate for formats old devices cannot read** (new ink layout, encryption later): only once every
   device that has written to the notebook says it can read it, with a way to retire a lost device.
   *Recommended: yes.*
4. *Answered 3 Dec: yes.* **Per-stroke ink fields:** an extensible `OIS2` with drawn-at time and device first. *Recommended:
   yes, behind the gate.*

Not questions (stated so they can be objected to): the fingerprint fix in §7, batch-level encryption
on the server, no author field per op.

## 9. The conformance corpus (D8) for this

`app/test/fixtures/sync_conformance/` holds op lines verbatim (strings, so fingerprints come from the
bytes) and the pages and nodes they must give. Under Option B the materialiser's rules do not change,
so the six existing cases stand. S9 adds:

- `base_stamp_ignored`: the same ops with and without `b` give the same state (proves 1.0.x and new
  builds agree);
- `repair_text`, `repair_beside`, `repair_removed`: a concurrent pair and the author's repair op; the
  state with the repair is what every device must show;
- `late_edit_after_purge`: the purge, the late edit, and the repair into the recycle bin;
- `same_stamp_order`: two different ops under one stamp, ordered by the sha256 fingerprint (this is
  the case a TypeScript port is most likely to get wrong);
- `holes_and_copies`: a log with permanent seq holes, and a conflict copy repeating it.

The repair rule itself is client-only (the server never writes repairs), so it is tested in the sync
harness, not in the corpus: two devices typing in one box, and a late edit after a purge, must end
with both people's text present and nothing lost, for 1,000 seeds. A TypeScript materialiser runs the
corpus files and nothing else.

Ink: a small `OIS2` decode corpus (bytes and the strokes they give, including an unknown tag kept) in
the same folder, so a web viewer can check itself.

## 10. Consequences

- S6 can be built on today's format once question 2 is answered.
- S9 shrinks from "bump the envelope" to: the `b` field, the author's repair in the pull pipeline, the
  device `reads` record and gate, `OIS2`, and the fingerprint fix (which can go first, alone).
- `opFormatVersion` and `opWriteVersion` stay at 2 and 1. The envelope change is kept for something
  that truly needs every device to agree on new rules.
- If B turns out not to be enough in practice (clashes too frequent, repairs racing on a crowded page),
  Option A is still available later, behind the gate, with this ADR's corpus as its starting point.

## 11. As built (S9, 3 December)

Option B as decided, with three details settled while building it (the progress file has the rest):

- **The base of a repair comes from the box's own history, through `b`**, not from the sorted log. An
  op from the other branch can sort before mine without my device having seen it, so "the log up to a
  stamp" is not what either side had. `box_history.dart` follows each op's `b` to the op it was made
  on; mine is my op applied to that, the base is the op both branches grew from.
- **`retired` is a map, `{id: that device's last seq}`**, not a list: a device retired by mistake that
  then writes again counts again, since it may be an old build.
- **The ink layout keeps the `OIS1` magic and says 2 in its version byte.** 1.0.x already refuses any
  version but 1. Layout 2 is written only behind the gate and only when some stroke has a field, so a
  drawing's bytes (and its name) do not change for nothing. Tags: 1 the device that drew it, 2 when
  it was added, 0 any other field as JSON; anything else is kept as it came.
