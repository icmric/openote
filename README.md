<div align="center">

# Openote

**A free, open-source notebook for study.**

Windows · macOS · Linux

<br>

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/01-hero-dark.png"><img src="docs/images/01-hero-light.png" alt="A Biology page in Openote: lecture slides with highlighting and a circled answer, typed notes, a chemical equation, a labelled cell diagram and a flashcard, with the notebook and its sections in the sidebar"></picture>

</div>

---

Type, handwrite, work through maths and mark up lecture slides, all on the same page. Bring your
OneNote notebooks across, and keep your notes in files on your own device.

**[Download](https://openote.org)** · **[Try it in your browser](https://openote.org/demo/)** (nothing is saved there)

## What it does

<table>
<tr>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/03-maths-dark.png"><img src="docs/images/03-maths-light.png" alt="A definite integral typed in a line and shown in 2-D, a substitution worked through, a graph of x squared, and a box that plugs x = 3 into F = x cubed over 3"></picture>

**Typed maths.** Type it in a line and read it in 2-D. Solve it, plug in values, graph it.

</td>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/04-code-dark.png"><img src="docs/images/04-code-light.png" alt="A table of pendulum timings from three lab groups, and an SQL box that groups them by length and works out the average period and g, with the results underneath"></picture>

**Query your tables.** SQL over the tables on a page, with the answer underneath.

</td>
</tr>
<tr>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/02-earlier-versions-dark.png"><img src="docs/images/02-earlier-versions-light.png" alt="The Earlier versions window: yesterday's version of a page drawn beside the list of versions, with a changed and a removed box marked and Restore box offered on one of them"></picture>

**Visual history.** An earlier version drawn beside today's, every change marked.

</td>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/06-flashcards-dark.png"><img src="docs/images/06-flashcards-light.png" alt="Flashcards on a Biology page, and the study panel open beside it asking what osmosis is"></picture>

**Built-in flashcards.** Made as you take notes, studied beside the page.

</td>
</tr>
<tr>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/07-board-planner-dark.png"><img src="docs/images/07-board-planner-light.png" alt="A task board of assignments in To do, Doing and Done columns, and the planner listing what is due and an exam"></picture>

**Deadlines, sorted.** Dated to-dos and exams in one planner, and a task board.

</td>
<td width="50%" valign="top">

<picture><source media="(prefers-color-scheme: dark)" srcset="docs/images/09-onenote-import-dark.png"><img src="docs/images/09-onenote-import-light.png" alt="The OneNote import asking which notebooks to bring in, with three ticked, as separate notebooks or one"></picture>

**Leaving OneNote?** Bring several notebooks across at once.

</td>
</tr>
</table>

**Write and draw**

- **Write anywhere.** Click anywhere on the page and type, or give a page a set paper size.
- **Handwriting.** A pressure-sensitive pen, highlighter, shapes and lasso, over text, pictures and
  slides. Hold the pen still to erase.
- **Lecture slides.** Add a PDF and write over its pages like a printout.
- **Live formatting.** Markdown headings, lists, bold and tables format themselves as you type.
- **Spelling and grammar** in Australian, British, Canadian, Indian or American English, with every
  suggestion on the page in one list.
- **Pictures, video and files**, placed anywhere on the page.

**Maths and code**

- **Equations** typed in a line and shown in 2-D: fractions, sums, integrals, matrices. Solve them,
  substitute values and draw graphs that follow the equation.
- **Code that runs.** SQL and JavaScript boxes on the page, reading the page's own tables.

**Study and organise**

- **Notebooks, section groups, sections, pages and subpages**, several notebooks in one sidebar.
- **Flashcards** with spaced repetition and a study panel. Export them to Anki.
- **A planner** for due dates, exams and your timetable (any calendar link ending in `.ics`), and
  task boards on any page.
- **Merge notebooks.** Combine several into one, each arriving as its own group. One Ctrl+Z undoes it.
- **Import from OneNote**, from your Microsoft account or from `.one` and `.onepkg` files: text,
  pictures, handwriting, equations, tables and tags.
- **Export** a page or a whole notebook to PDF, Markdown or a single Openote file.
- **Themes**, including True Black and high contrast, and the whole window from 75 to 200 per cent.
- **AI helpers**, if you want one: a local server lets an assistant you choose read and write your
  notes on your own device.

**Yours to keep**

- **Open files.** A notebook is a folder (`Physics.onotebook`) in a
  [documented format](docs/specs/10-file-format-spec.md) that reads without Openote.
- **Your own sync.** Put a notebook in any folder your cloud keeps in step: OneDrive, Google Drive,
  Dropbox, Syncthing. Each device writes only its own log, so two devices never edit the same file.
  There is no account and no server of ours.
- **Backups.** Daily copies on your device, with Restore.
- **Free and open source**, every feature.

## Install

From [openote.org](https://openote.org), or the
[Releases page](https://github.com/icmric/openote/releases).

| | Download | Then |
|---|---|---|
| **Windows** | `…-windows-x64-setup.exe` | Run it. It installs just for you, so no administrator password. The `.zip` is the same build if you'd rather not install. |
| **macOS** | `…-macos-universal.dmg` | Drag Openote to Applications. macOS 10.15 (Catalina) or later. |
| **Linux** | `…-linux-amd64.deb` or `…-linux-x86_64.rpm` | Double-click, or install from a terminal. The `.tar.gz` runs from anywhere. |

To open a notebook from outside the app, double-click **Open this notebook** inside its folder, or
run `openote path/to/Physics.onotebook`.

<details>
<summary><b>The first time you open it</b></summary>

<br>

Openote isn't code-signed, so Windows and macOS warn about it once. Every release is built from its
tagged commit by [a public workflow](.github/workflows/release.yml).

- **Windows:** *"Windows protected your PC"*. Click **More info**, then **Run anyway**.
- **macOS:** *"can't be opened"*. Try once, then **System Settings ▸ Privacy & Security ▸ Open
  Anyway** (macOS 12 and earlier: **System Preferences ▸ Security & Privacy ▸ General**). If that
  button isn't there, run `xattr -cr /Applications/openote.app` once.
- **Linux:** no warning.

</details>

## Problems and plans

Found something wrong? [Open an issue](https://github.com/icmric/openote/issues).
[TESTING.md](TESTING.md) lists what has been tried by hand on each system, the
[roadmap](ROADMAP.md) has what's planned, and the [changelog](CHANGELOG.md) has what each release
changed.

## Documentation

**[docs/README.md](docs/README.md)** is the index. The ones worth knowing about:

- [File Format Spec](docs/specs/10-file-format-spec.md): the `.onote` container. CC0, implement it
  freely.
- [Architecture Overview](docs/04-architecture-overview.md): Flutter and Dart for the app, a Rust
  core over `dart:ffi`, SQLite underneath.
- [ADRs](docs/adr/README.md): the decisions and why, including the ones that turned out wrong.
- [Product Vision](docs/00-product-vision.md): what this is for, and what it deliberately isn't.

## Contributing

Issues and pull requests are welcome. Ink on real touch and stylus hardware, rich-text editing,
CRDTs and maths input are where help goes furthest: see [CONTRIBUTING.md](CONTRIBUTING.md). Build
instructions are in [`app/README.md`](app/README.md).

Contributions are inbound = outbound, with a [DCO](https://developercertificate.org/) sign-off
(`git commit -s`) and no CLA.

## Licence

Three tiers ([ADR-0005](docs/adr/ADR-0005-licensing.md), mapped in [LICENSING.md](LICENSING.md)):

- **[AGPL-3.0-or-later](LICENSE)** for the app. Improvements stay open, hosted forks included.
- **[Apache-2.0](rust/onote_core/LICENSE)** for `onote_core`, the format reader and writer and the
  importers. Build anything on it, commercial and closed included.
- **[CC0-1.0](docs/specs/LICENSE)** for the format spec. No attribution needed.

The app resists closed forks, while reading and writing your own notes stays free of any licence
terms.

---

<div align="center">
<sub>Not affiliated with or endorsed by Microsoft. "OneNote" and "Microsoft" are trademarks of Microsoft Corporation, referenced for comparison and interoperability.</sub>
</div>
