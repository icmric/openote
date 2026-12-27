# Send for review

**Status (27 December 2026): built for one reviewer, designed for several, parked for launch.** It lives on the branch `claude/project-thread-qklx3z` only and is not in v1.0.4. This note is enough to pick it up again.

## Intent

A class hands work out and marks it. A business has no hand-out: a person writes a page and wants someone to look at it. Eric's rule is one system for both, so a person can **send a page of their own to a reviewer**. After that it is the same loop a class uses: hand-in, feedback, a decision, then resubmit. The word is **Send for review** and the verb on the button is **Send**.

## What is built (one reviewer)

- **Server.** Migration 27 adds `handout.reviewer`. `POST /api/v1/spaces/:id/reviews` makes a hand-out for one person with no template. Only a member of the team can call it. The reviewer has to be a lead of the same team and not the sender. A person can have 200 open requests in a team. Only the named lead sees it on the board and only that lead can return it. An admin who is not the reviewer cannot. The sender can take it back. Tests are in `server/packages/core/test/handouts.test.ts` (the `a page sent to a reviewer` block) and `app/test/server_e2e_test.dart` (`review request:`).
- **App.** A page menu item **Send for review** on a page in the person's own notebook in a team, when they are a member and not a lead. `lib/ui/review_dialog.dart` picks the reviewer. `AppState.sendForReview` creates the request and hands the page in. Everything after that is the existing feedback loop.
- **Why it is a hand-out.** The hand-in snapshot, the "edited after hand-in" view, the decision, Changes needed with suggestions, Resubmit and the student notification all already work on a hand-out. A request reuses them and adds nothing new to the page, the feedback notebook or the marking panel.

## Eric's answer on the first picture (27 December)

Make choosing reviewers clearer: **boxes, close to the names, and more than one reviewer at once.** Keep the documentation good enough to pick up later. Probably parked for launch.

## Design for several reviewers

Pictures: `reviewers_picker_*.png` and `reviewers_answers_*.png` in `/mnt/project-files/team-work/feedback/`. They are drawn from the real tokens and panel frame. They are not wired up.

**Picker.** A tick box to the left of each name, as in the hand-out dialog's "Chosen members". More than one can be ticked. **Send** is a Primary button and is off until at least one is ticked. No count on the button.

**One request, one answer from each reviewer.** Each reviewer decides on their own and is the only one who sees their own board entry for that request. They never see each other's notes unless the sender shows them (not designed).

**What the sender sees.** The Feedback panel shows an **Overall** line, then one row per reviewer with their decision, then everyone's notes with the name beside each. Decisions use a word and a tick or cross, never red or green.

**When reviewers answer differently.** The Overall word follows one rule, in this order:
1. Anyone **Rejected**: Rejected.
2. Else anyone **Changes needed**: Changes needed.
3. Else anyone **Pending**: Pending.
4. Else: Approved.

Under it, a quiet line says what is needed: **Everyone has to approve** by default. Eric to decide whether the sender can choose **Any one can approve** (see the question below).

**Suggestions that disagree.** Two reviewers may suggest different words for the same place. Both stay in the list with the reviewer's name. **Use this** on one applies it as the sender's own edit. The other stays **Open** for its reviewer to see, and a quiet line says why. Nothing is merged or chosen for the sender.

**Resubmit.** Goes to the reviewers who asked for changes or have not answered. A reviewer who approved is not asked again. If the page changes after they approved, their board entry shows the **Edited after hand-in** chip as it does now, so they can look again if they want.

## How it would be built

1. Server: `POST /api/v1/spaces/:id/reviews` takes `reviewers: []` (1 to 10 leads of the team) and makes one hand-out row per reviewer, tied together by a new `request` id (additive column). Each row keeps today's rules.
2. App: `_myHandouts` is one hand-out per page today. It needs to hold the group, so `handoutOfPage` returns the request and a list of its hand-outs. Hand-in and Resubmit go to every hand-out in the group that is open.
3. Feedback panel: the Overall line, the per-reviewer rows, and names beside notes.
4. Style guide: add the picker and the answers block to §7o first, then build.
5. Hand-test steps are in the thread that built the first version. The basic ones: send, decide with Changes needed, use the suggestion, resubmit, and check that another lead or admin cannot see it.

## Questions only Eric can settle

1. Must **everyone** approve, or does **any one** reviewer's approval do? The design starts with everyone. A person who wants a quick yes would want "any one".
2. Should a reviewer be able to see the other reviewers' notes? The design says no.

## Traps

- The first build reused the existing l10n key `reviewTitle`, which is the writing-review panel's heading. It is now `reviewSendTitle`. `flutter gen-l10n` does not warn about a repeated key, so check new keys against the file first.
- A revert commit inherits `[skip ci]` from the commit it undoes. If the first push after a revert starts no run, start the runs with the workflow dispatch.
