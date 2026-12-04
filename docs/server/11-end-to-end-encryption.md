# 11. End-to-end encryption: what it would take

**Status:** sizing, 4 December 2026. The owner asked (4 Dec) whether end-to-end encryption is a
reasonable job: worth having if it is not too hard, not needed if it is a big one. This says what it
involves and recommends when to do it.

## 1. What it would give

With it, the notes on the server are unreadable to whoever runs or hosts the server (a school IT
insider, Cloudflare, someone who steals a backup). Only the people the notebook is shared with can
read it. That closes the biggest left-over risk in the security plan (10 §12).

## 2. What is already ready for it

The design has kept it possible from the start (plan §3), so the server side is nearly free:

- The server never reads batches or files, and nothing on it depends on content.
- Batches already carry `keyId` and `nonce` (02 §4.3, 03 §5.2); files are addressed by an id the app
  gives, not a hash the server checks.
- Each device already has its own key pair from joining.
- The app already has an encryption gate: the op line's `enc` field and the format gate (ADR-0009 §5,
  §7), so encrypted notebooks are written only once every device can read them.

## 3. The work

| Piece | What | Size |
|---|---|---|
| **Notebook keys** | Each server notebook gets a random key. Batches are encrypted with it (XChaCha20-Poly1305), after compression | Small |
| **Giving the key to members** | The key is locked to each member device's public key (a second, X25519 key made at join) and stored on the server as a "key envelope" per device, which the server cannot open | Medium |
| **New members** | Someone who already has the key must lock it for the newcomer. With *Ask me to approve*, the teacher's device does it as it approves, so nothing changes for anyone. With *Anyone with the code*, a new student waits until a teacher's device is next online | Medium; the open-code wait is a real cost |
| **Removing someone** | A new key for what is written afterwards, locked to the remaining devices. What they already had, they keep (true of any system) | Medium |
| **Files** | Pictures and videos encrypted the same way, in parts so videos still stream | Medium |
| **Recovery** | If every device holding a notebook's key is lost, nobody can read it. Schools need a way back, so the organisation holds a **recovery key** that every notebook key is also locked to, kept offline by the admin like the recovery code | Medium, and the hardest to get right for people |
| **Erasure, moving, backups, hand-ins** | Work unchanged (they move whole logs). Hand-ins are locked to the teachers' devices | Small |
| **Titles and names** | Notebook titles inside are encrypted; the server keeps only a label the teacher types (02 §3.6). People's names stay readable to the server, since it needs them to approve and list people | Small |
| **Security review** | Cryptography written by a small project must be reviewed by someone outside it before anyone relies on it | Must be done; not code |

**Overall: a medium-to-large job**, roughly the size of phases 2 and 4 together (09 §4), plus an
outside review of the cryptography. It is not research. The building blocks are standard (libsodium's
sealed boxes and XChaCha20-Poly1305, or the same in Web Crypto plus `pinenacl`, which the app already
carries). What makes it a real job is key handling for people: new members, removals, lost devices and
recovery.

## 4. Recommendation

**Build it straight after the first release, as its own phase**, not inside it:

- The first release is already large, and encryption done in a hurry is worse than none, because it
  promises something it may not deliver.
- Nothing has to be redone later: the formats already have room for it (§2), so switching it on is
  adding, not converting. A notebook is encrypted once every device in it can read encrypted batches,
  through the format gate that already exists.
- The protocol spec (15) defines the key envelopes and the encrypted batch format now, marked
  *reserved*, so the first release's apps and servers already carry them correctly.

If the owner prefers it in the first release, it fits as a phase between 6 and 7 (09 §4), with the
outside review in phase 7's.
