<!-- Draft: review. The What's new below was written with the
     tag, from CHANGELOG.md's 1.0.3 section. Then publish. -->

*Better flashcards, all your notebooks, and a time machine.*

## What's new

- **Flashcards, rebuilt**: write each side like a page, with maths, lists and pictures.
- **Every notebook in one sidebar**, each in its own colour. Drag sections between them.
- **Earlier versions**: see a page as it was, and bring back what you lost.
- **Spelling and grammar in your English**, with every suggestion on the page in one list.
- **Export anything** to PDF, Markdown or a single Openote file.
- **New looks**: Midnight, high contrast, and the whole window from 75 to 200 per cent.
- **Big PDFs open on Windows**, so a 30 MB lecture deck just works.

## The big ones

### Flashcards, rebuilt

Insert ▸ Flashcard makes a card with a question side and an answer side, and each side is a full
text box. Bold, lists, equations, code and pictures all work, with the same buttons as the rest
of the page. Tap a card to flip it.

Your existing cards upgrade themselves and keep their review schedules. The Study badge now
counts only cards you have studied that are due again, so twenty new cards made before bed no
longer greet you with a 20 in the morning.

### All your notebooks, side by side

Every notebook now sits in the sidebar as a row that folds open to its sections. Give each a
colour, drag them into your own order, and hide the ones you rarely need. Drag a section or a whole
group from one notebook into another, and Ctrl+Z puts it back.

Click **Notebooks** for the manager: where each notebook lives, how much room it takes, and its
backups. To combine two, choose **Merge into another notebook** from its menu, and one Ctrl+Z
undoes the lot. Importing from OneNote? Tick several notebooks and bring them over at once.

### Earlier versions

Right-click a page, section or group and choose **Earlier versions**. Pick a time, from any of
your devices, and see the page exactly as it was beside how it is now, with the changes marked.
Bring back the whole page, one box, or a copy.

For a second safety net, switch on **Backups** in a notebook's Files and space. **Restore** opens
any dated copy as a new notebook.

### Spelling and grammar in your English

Openote checks grammar as well as spelling now, in Australian, British, Canadian, Indian or
American English (Settings ▸ Writing). Each kind has its own line and colour, chosen to stay clear
for colour-blind eyes, and names, dates and contractions are no longer underlined.

Small slips like `dont` and `recieve` are fixed as you finish the word, and a marker under it puts
it back in one click. Before you hand something in, press **F7** for **Review writing**: every
suggestion on the page in one list, with **Fix all**. Writing in another language? It stays out
of your way.

### Export anything

Export a page, a section, a group or a whole notebook from any right-click menu. **PDF** is
ready to hand in. **Markdown** is plain files for other apps, without handwriting. An **Openote
file** is the whole thing in one file that a friend opens as a new notebook, nothing left out.

## Also new

**Writing and drawing**

- **Hold the pen still to erase.** Keep it still for a moment and it erases until you lift it.
- **A new colour picker**, with a wheel for any colour and room for 16 of your own.
- **Hold Space and drag** to move around the page, with a pen, mouse or finger.
- **Copy boxes into Word or Google Docs** and the formatting comes too.
- **The toolbar names its buttons**, and Home gains Clear formatting and a Line.

**Notebooks and the sidebar**

- Drag a section onto another to group them.
- The Recycle bin holds notebooks too, and says when each thing went in.
- Right-click the empty part of a list to make a page, section, group or notebook.
- Deleting a notebook in a shared folder asks: remove it from this device, or delete everywhere?

**Looks and the rest**

- New themes: **Midnight** (a black page) and **high contrast**, light and dark.
- **Interface size** in Settings ▸ Appearance makes the whole window bigger or smaller.
- Code blocks ask before they run.
- On Windows, videos play straight away, with nothing extra to download.
- On a Mac, Openote has its own icon at last.
- From 18 December, a small hat turns up on your notebook icon. It leaves after the 28th, or
  sooner in Settings ▸ Appearance.

## Fixed

- **Dollar signs stay put.** Opening a page could turn "Lunch was $5 and the bus $3" into "Lunch
  was 5 and the bus 3", and a typed equation like `x=5` into plain text. If it happened to one of
  your pages, Earlier versions has the original.
- **Handwriting no longer multiplies.** A page saved while it wasn't open (ticking its to-do in
  the planner, for one) could copy its strokes many times over. Affected pages are put right as
  you open them.
- **PDFs over about 1 MB open on Windows**, by every route.
- **Older Intel Macs (macOS 10.15) open Openote again**, and typing in a flashcard or table cell
  on a Mac keeps every letter.
- **Closing waits for your last save**, and says so if it can't finish. Thanks to Noxy229 for this.
- **Paste pastes what you copied**, right where the pointer is.
- **OneNote imports** keep numbered lists' numbers and pictures in table cells, without a second
  copy of the table.
- Dragging is smooth on a busy page, and notices go away on their own.
- More of the app speaks your language, including the planner and Sync window.

The page menu's **Recent changes** is gone. Earlier versions does its job, and more.

## Downloads
- **Windows**: `openote-*-windows-x64-setup.exe` — the installer.
  Installs for your user only, so it never asks for an
  administrator password. (Prefer no installer? The
  `…-windows-x64.zip` is the same build — unzip it anywhere and run
  `openote.exe` from inside the folder it extracts.)
- **Linux**: `openote-*-linux-amd64.deb` on Ubuntu/Debian/Mint, or
  `openote-*-linux-x86_64.rpm` on Fedora/RHEL/openSUSE. Double-click
  it, or install from a terminal — then Openote is in your
  applications menu like any other program. To open a notebook from
  your file manager, double-click the **Open this notebook** file
  inside the notebook's folder; whether double-clicking the folder
  itself opens Openote depends on which file manager you use.
  (Neither package fits? The `.tar.gz` runs from anywhere: extract
  it and run `./openote` inside. It has no package manager to ask
  for libmpv, so if you want video to play in the page, install
  `mpv-libs` on Fedora or `libmpv2` on Ubuntu/Debian yourself —
  the app says so too.)
- **macOS**: `openote-*-macos-universal.dmg` — drag Openote to Applications.

---

### Both warnings below are expected. Here is exactly why.

Openote is not code-signed. Signing certificates cost a few hundred
dollars a year each, and Openote is free, so that money isn't spent.
Nothing about the warnings says the software is unsafe, only that we
have not paid to tell your operating system who we are. Every build
here is produced by the public workflow in this repository, from the
tagged commit, and you can read both.

**Windows: "Windows protected your PC"**

Click **More info**, then **Run anyway**. SmartScreen shows this for
any installer it has not seen often enough to have an opinion about.

**macOS: "openote can't be opened" or "is damaged"**

macOS holds back apps it hasn't been told about. Copy Openote to
Applications and try to open it once. Then open **System Settings ▸
Privacy & Security** (on macOS 12 and earlier, **System Preferences
▸ Security & Privacy ▸ General**) and click **Open Anyway** next to
Openote. You only do this once.

If there is no Open Anyway button, run this once in Terminal instead:

    xattr -cr /Applications/openote.app

Your notes never leave your device either way. See the project's
local-first principles.
