<!-- Draft: review. Brought up to date on 2 Jan 2027 from CHANGELOG.md's 1.0.4 section. Left out on
     purpose: class features, Send for review and page encryption (parked). If the server is hidden
     for the release, take out the server line, the "Your own server" part and "Before you update"
     about servers (docs/planning/server-parked-switch.md). Then paste into the `body: |` block of .github/workflows/release.yml
     and run flutter test test/release_notes_test.dart. -->

## What's new

- **Diagrams**: flowcharts, mind maps, charts and more, saved as draw.io or PDF too.
- **Your own server** to keep your devices in step and share a notebook with anyone.
- **Panels dock** left, right or along the bottom. The PDF viewer floats like a window.
- **Icons and colours** for every notebook, section and page.
- **A safer sync** that keeps both sides when two devices edit one box.
- **Draw a rough shape** and hold still. It turns into a neat one.
- **Much quicker** to start, and to open another notebook or a popup.
- **Import a OneNote notebook** from a share link. No sign-in.

## The big ones

### Diagrams

Insert ▸ Diagram has flowcharts, mind maps, databases, timelines, Gantt charts, circuits and more.
Press the + beside a shape for the next one. Arrows follow when a shape moves. Charts follow a table
as you type in it.

Open a draw.io, Excalidraw, Visio, Obsidian or Mermaid file and it becomes shapes you can change.
Save as writes PNG, SVG, PDF and the same formats back.

### Your own server

A server is a small program you run yourself. It keeps a notebook the same on all your devices and
lets other people read or edit it. Settings ▸ Servers sets one up. On Cloudflare you sign in and
Openote does the rest. With Docker Openote starts it for you.

Make your own roles for who can do what. Manage the server from a browser, with a passkey
for the risky steps. Share is one window. Copy a link or a code and choose View or Edit. A link opens Openote or a web
page, so the other person needs no install to read. You stay in charge. Big changes by a new admin
wait for another admin to say yes. Backups are locked and you can go back to an earlier time.

Openote works as before without a server. You never have to use one.

### Panels and the PDF viewer

Drag any panel to the left, the right or the bottom. Put several on one edge. The PDF viewer opens
as a window. Move it and resize it or dock it like a panel.

### Icons and colours

Give each notebook, section and page its own icon and colour. Search looks in every notebook.
Add a divider with a label to split a long list. Turn the icons off if you prefer plain rows.

## Also new

**Writing and drawing**
- Press Ctrl+Shift+U to change the case of the selection.
- Resize and rotate drawn ink. Scribble over ink to erase it (Settings ▸ Pen and touch).
- Pen size is one control in the row.
- Code cells know LSL, pseudocode, Visual Basic, Assembly, MATLAB, R, VHDL, Verilog, Haskell, Prolog and Racket.

**Notebooks**
- Copy a whole section into another notebook.
- Link to a file or folder. Openote asks first and never opens a program.
- Keep Openote running when you close the window (Settings, Windows only).
- A small hint shows after one action only. It will not nag.
- The page has a scroll bar along the bottom.

**Looks**
- A much smaller download on Windows.

## Fixed

- A OneNote link import could fail at the very end. It now finishes.
- Resuming a OneNote import could delete what you had already brought in. It no longer does.
- A page passcode is now stored in a way that is far harder to guess.
- Two devices editing one page could end up with different pages. They now agree.
- Zooming with a touchpad stays on the cursor.
- A German keyboard can type a backslash in an equation.
- Exports download in the browser demo.

## Before you update

Updates are now checked against a signature, so Openote refuses a release that is not signed.

## For the technically curious

Sync is now a log of numbered edits from each device. Two devices that edit one box settle on the
same result. Cloud conflict copies merge instead of piling up. Replaying the log gave the same
notebook on five real ones. The server is TypeScript and runs on Cloudflare or in Docker from the
same code.
