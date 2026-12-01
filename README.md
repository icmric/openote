<div align="center">

# Openote

**An open-source alternative to Microsoft OneNote.**

Freeform canvas, pen, maths and Markdown — in a documented format, on your own disk.

Windows · macOS · Linux

<br>

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/01-hero-dark.png"><img src="docs/images/01-hero-light.png" alt="A Biology page in Openote: lecture slides with highlighting and a circled answer, typed notes, a chemical equation, a labelled cell diagram and a flashcard, with the notebook and its sections in the sidebar"></picture>

</div>

---

> **It works, and it's young.** Development happens on Windows. Linux gets
> tested occasionally, macOS barely at all. Updates can break things for a
> release. What they can't do is lose your notes: those are files on your disk
> in a [documented format](docs/specs/10-file-format-spec.md) that reads without
> Openote. [TESTING.md](TESTING.md) tracks what's actually been tried by a
> human, as opposed to by the test suite.

## Try it

[openote.org/demo](https://openote.org/demo/) runs the app in a browser, with
a notebook to poke at. Nothing is saved and some things — opening your own
files, anything that needs a file picker — can't work there.

## Install

[openote.org](https://openote.org), or the
[Releases page](https://github.com/icmric/openote/releases).

| | Download | Then |
|---|---|---|
| **Windows** | `…-windows-x64-setup.exe` | Run it. Per-user, so no admin password. The `.zip` is the same build if you'd rather not install. |
| **macOS** | `…-macos-universal.dmg` | Drag Openote to Applications. |
| **Linux** | `…-linux-amd64.deb` or `…-linux-x86_64.rpm` | Double-click, or install from a terminal. The `.tar.gz` runs from anywhere. |

No account, no sign-in, nothing uploaded.

A notebook is a folder — `Physics.onotebook` — with a file called **Open this
notebook** inside it. Double-click that, or run
`openote path/to/Physics.onotebook`.

**Your OS will warn you.** Openote isn't code-signed; certificates cost a few
hundred a year per platform and buy nothing you'd notice yet. Every release is
built by [a public workflow](.github/workflows/release.yml) from its tagged
commit.

- **Windows** — *"Windows protected your PC"* → **More info** → **Run anyway**
- **macOS** — *"can't be opened"* → try once, then **System Settings ▸ Privacy & Security ▸ Open Anyway** (macOS 12 and earlier: **System Preferences ▸ Security & Privacy ▸ General**). If that button isn't there: `xattr -cr /Applications/openote.app`, once
- **Linux** — no warning

## What it does

<table>
<tr>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/02-earlier-versions-dark.png"><img src="docs/images/02-earlier-versions-light.png" alt="The Earlier versions window: yesterday's version of a page drawn beside the list of versions, with a changed and a removed box marked and Restore box offered on one of them"></picture>

**Visual history**: an earlier version drawn beside today's, with every change marked.

</td>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/03-maths-dark.png"><img src="docs/images/03-maths-light.png" alt="A definite integral typed in a line and shown in 2-D, a substitution worked through, a graph of x squared, and a box that plugs x = 3 into F = x cubed over 3"></picture>

**Maths typed in a line**, read in 2-D, solved and graphed.

</td>
</tr>
<tr>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/04-code-dark.png"><img src="docs/images/04-code-light.png" alt="A table of pendulum timings from three lab groups, and an SQL box that groups them by length and works out the average period and g, with the results underneath"></picture>

**Query your tables** with SQL, and see the answer underneath.

</td>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/06-flashcards-dark.png"><img src="docs/images/06-flashcards-light.png" alt="Flashcards on a Biology page, and the study panel open beside it asking what osmosis is"></picture>

**Flashcards from your own notes**, studied beside the page.

</td>
</tr>
<tr>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/07-board-planner-dark.png"><img src="docs/images/07-board-planner-light.png" alt="A task board of assignments in To do, Doing and Done columns, and the planner listing what is due and an exam"></picture>

**A task board on any page**, and a planner of what's due.

</td>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/09-onenote-import-dark.png"><img src="docs/images/09-onenote-import-light.png" alt="The OneNote import asking which notebooks to bring in, with three ticked, as separate notebooks or one"></picture>

**Bring your OneNote notebooks**, several at once.

</td>
</tr>
</table>

- **Infinite freeform canvas.** Click anywhere, put anything there. Free
  placement or snap-to-grid.
- **Notebooks, section groups, sections, pages, subpages** — the hierarchy you
  already know.
- **Markdown that renders where you type it.** No preview pane, no raw
  asterisks left on screen.
- **Maths you type linearly and read in 2-D** — summations with limits,
  integrals, matrices, fractions. It solves them too.
- **Pressure-sensitive ink**, with shapes, lasso select and palm rejection.
- **Tables inside your sentences**, code blocks that run, images, video, and
  PDFs you annotate like a printout.
- **Live windows onto other pages** — a region of another page, rendered here,
  always current, click through to the source.
- **Flashcards from your own notes.** Tag a line Question or Definition and it
  becomes a card, with spaced repetition and Anki export.
- **OneNote import** — `.one` and `.onepkg`, from reverse-engineered
  MS-ONESTORE: text at true positions, styling, images, equations, ink,
  hyperlinks.
- **Sync with no server.** A notebook is append-only per-device logs plus
  content-addressed blobs; put it in any folder your cloud already keeps in
  step. One writer per file, so two devices can't produce conflicting logs.
- **A planner**, notebook-wide search, tags, spell check, and export to
  Markdown, PDF or a plain folder of files.

## Known issues

Known, and on the list for v1.0.3 — the plan is in
[docs/planning/v1.0.3.md](docs/planning/v1.0.3.md), and the write-ups, including what's been
ruled out, in [the v1.0.2 plan](docs/planning/archive/v1.0.2.md).

| | What you'd notice |
|---|---|
| **Screen readers can't read the editor** | The Windows accessibility bridge rejects our semantics tree. Console errors, and no usable Narrator/NVDA support. |
| **Formatting buttons are grey in a table cell** | Type Markdown in the cell instead — that works. |
| **Opening a cloud notebook freezes the app** | Only when its folder is not set "Available offline". Set that on each device; the app reads synchronously and waits on the download. |
| **Text scaling is ignored** | Columns and auto-sized boxes are measured at 100%, so Windows' "Make text bigger" misreports widths. |
| **PDFs of about 4 MB and up won't open** | Reported in [#33](https://github.com/icmric/openote/issues/33) and reproduced. The cause is not known yet. |

Longer-standing defects are carried openly in the
[roadmap](ROADMAP.md#known-defects-carried-openly).

## What's next

The next release, v1.0.3, is planned in [its document](docs/planning/v1.0.3.md). Beyond
that: using the macOS and Linux builds for real, splitting the state class everything
has landed in, and letting a notebook reclaim the space a deleted video left behind. The ranked list is
[the backlog](docs/planning/backlog.md); the phase plan is in the
[roadmap](ROADMAP.md).

## Documentation

**[docs/README.md](docs/README.md)** is the index. The ones worth knowing about:

- [File Format Spec](docs/specs/10-file-format-spec.md) — the `.onote`
  container. CC0, implement it freely.
- [Architecture Overview](docs/04-architecture-overview.md) — Flutter/Dart UI,
  Rust core over `dart:ffi`, SQLite container.
- [ADRs](docs/adr/README.md) — the decisions and why, including the ones that
  turned out wrong.
- [Product Vision](docs/00-product-vision.md) — what this is for, and what it
  deliberately isn't.

## Licence

Three tiers ([ADR-0005](docs/adr/ADR-0005-licensing.md), mapped in
[LICENSING.md](LICENSING.md)):

- **[AGPL-3.0-or-later](LICENSE)** — the app. Improvements stay open, hosted
  forks included.
- **[Apache-2.0](rust/onote_core/LICENSE)** — `onote_core`, the format
  reader/writer and importers. Build anything on it, commercial and closed
  included.
- **[CC0-1.0](docs/specs/LICENSE)** — the format spec. No attribution needed.

The asymmetry is deliberate: the app resists closed forks, while reading and
writing your own notes is legally frictionless.

Contributions are inbound = outbound, [DCO](https://developercertificate.org/)
sign-off (`git commit -s`), no CLA.

## Contributing

Issues and pull requests welcome. Ink on real touch and stylus hardware,
rich-text editing, CRDTs and maths input are where help goes furthest — see
[CONTRIBUTING.md](CONTRIBUTING.md). Build instructions are in
[`app/README.md`](app/README.md).

---

<div align="center">
<sub>Not affiliated with or endorsed by Microsoft. "OneNote" and "Microsoft" are trademarks of Microsoft Corporation, referenced for comparison and interoperability.</sub>
</div>
