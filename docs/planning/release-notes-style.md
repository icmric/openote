# How Openote's release notes are written

Written 1 December 2026, before v1.0.3. The rules in [RELEASING.md §0a](../RELEASING.md) still
hold (they are tested); this page is about what goes inside them. CLAUDE.md's writing rules apply
too: Australian English, "device" not "computer", no "…" outside work in progress, two sentences
rather than a dash.

## What went wrong before

The notes were accurate and thorough, but they read like the changelog with the corners filed off.

- **Written from the code's side.** The detail explained causes a student never saw: *"Flutter
  reports every pen touch as a plain click"*, *"dart2js turns integer bit operations unsigned"*, an
  "inline atom" with a "zero-width placeholder". Interesting to us, noise to the reader.
- **The symptom was missing.** "Every stroke is now its own mark" and "a shared notebook's history
  stops repeating itself" don't say what you would notice, or when you would use it.
- **Everything the same weight.** v1.0.2 gave eight changes a full paragraph each (about 740
  words), then a twelve-item list, then a technical section. Nothing stood out as the big news.
- **Apologetic.** "Still far from perfect", "1.0 is a promise, not a claim of completeness", "while
  the project is this young". The download section still says "young" every release.
- **Dashes and fragments everywhere**, and "machine", "computer", "as in OneNote".

## The shape, every release

1. **A one-line headline above everything** (optional, under 60 characters, in italics). The
   release's personality in a phrase. It costs one of the eight lines the update dialog shows, so
   only when it earns it.
2. **`## What's new`**: three to seven bullets, one line each, 90 characters at most including the
   asterisks (`release_notes_test` enforces this). Bold the thing you can now do; the rest of the
   line says the payoff. The biggest change first. A fix belongs here only if people felt it.
3. **The big ones**: two to five features, each a `###` heading of two or three words (the site's
   style), then two to four sentences: what it is, where to find it (Insert ▸ Flashcard), and a
   moment in a student's week when it helps.
4. **Also new**: one-line bullets grouped under three or four plain headings (Writing, Notebooks,
   Looks). Nothing here gets a paragraph.
5. **Fixed**: the symptom as the person saw it, then that it is fixed. Anything that touched
   someone's notes comes first and says what to do about pages already affected.
6. **Before you update**: only when there is something to do or know. Otherwise leave it out.
7. **For the technically curious**: optional, one short paragraph, 150 words at most.
8. **Downloads and the warnings**: unchanged from the workflow template, always last. GitHub then
   appends the merged pull requests and the full-changelog link; leave those.

## Voice

- **Warm, specific, confident.** Talk to "you". Name the real thing: "a 30 MB lecture deck", not
  "large files". Say what Openote does on its own terms; OneNote is named only for importing.
- **Fun comes from the specifics**, not from decoration. One light touch per section at most (a
  hat that turns up on 18 December, the time machine for your pages). No emoji, no exclamation
  marks in a row, no "we're excited to announce", no hype words (powerful, seamless, blazing).
- **Year-10 test.** Every sentence above "For the technically curious" must make sense to a
  student who has never opened a terminal.
- **Honest without apologising.** A limit is stated once, as a fact, where it applies ("Markdown
  can't hold handwriting, so export a PDF for that"). Never "young", "early", "still rough".
- **Credit every outside contributor the same way**: "Thanks to @name ([#n](link))" at the end of
  the item their pull request made, in Also new or Fixed, never in What's new. The @ is the GitHub
  convention: it notifies them and puts them in the release's contributor list.

## Length

What's new: up to seven lines. Everything above the downloads: 1,000 words at most for a major
release (v1.0.3's draft is about that), 600 for a normal one, under 300 for a patch. If it is longer, move items from paragraphs into "Also new", and from "Also
new" back into the CHANGELOG.

## Leave out

Issue and PR numbers, plan codes (S7, C13), commit hashes, file, class, library and test names,
test counts in the main text, internal causes, and anything not in the build being released. A
feature that ships switched off, half-built or for one platform says so, or waits.

## CHANGELOG.md and the notes

CHANGELOG.md stays the full, precise record for developers and contributors: every change, with
causes and issue numbers. The release notes are a short selection from it, rewritten for students.
**Every claim in the notes must trace to the CHANGELOG or a commit**, and be checked against the
code when in doubt; if the CHANGELOG lacks something that shipped, fix the CHANGELOG first.

**Process:** draft in `docs/planning/release-notes-vX.Y.Z-draft.md`, the owner reads it, then it is
pasted into the `body: |` block of `.github/workflows/release.yml` before tagging, and
`flutter test test/release_notes_test.dart` is run. The notes are English only, as GitHub serves
one body to everyone.
