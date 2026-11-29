# 12. AI helpers: review sheet

**Agreed and applied, 29 November.** Q1 and Q2 yes. *Couldn't start AI
access* and *Couldn't save the connection* keep the system's error under
**Details (advanced)**. That fold is now one shared piece (`AdvancedDetails`),
used by the seven screens that had each built their own. The messages after a
set-up button name the tool the way the button does.

## Checked 29 November, against the window as it is now

The window matches this sheet row for row. Every message in it is used; rows 8
and 11 are the two places where two messages say the same thing. Found while
checking:

**Q2. Rows 3 and 13 show the raw error.** *Couldn't start* and *Couldn't save
the connection* put the system's own error text after them, in English (for
example a port already in use, or a permission refused). Section 10 did the
same for an update that wouldn't install: a plain sentence, with the technical
reason under **Details (advanced)**. Recommendation: the same here.
**Couldn't start AI access.** and **Couldn't save the connection.**, each with
the reason folded away.

**Fix. The helper's name in English.** After pressing *Claude-App einrichten*
the message says *Wenn Claude app bereits geöffnet ist…*: the button uses the
translated name and the message after it the English one. The set-up messages
(rows 11, 16, 17) will use the same translated name as the button. *Claude
Code* and *Gemini CLI* are product names and stay.

## Questions

**Q1.** The window says a passcode doesn’t protect the notebook’s files, so an
AI tool that can open files could still read them. The owner has said we
generally don’t need to tell people files aren’t encrypted. Here it is the one
place it matters: a person may think a passcode keeps an AI out. Recommendation:
keep it, shorter (#2).

## The window

| # | Now | Proposed |
|---|---|---|
| 1 | Let an AI helper — like Claude — read your notes, search them, quiz you, and make flashcards from them. It only works while Openote is open, only on this device, and anything it adds is a normal edit: Ctrl+Z undoes it. | **Let an AI helper such as Claude read and search your notes, quiz you and make flashcards. It works only on this device while Openote is open. Undo reverses anything it adds.** |
| 2 | Anything with a passcode stays private: an AI helper can't see it or change it, even while you have it unlocked. A passcode locks Openote, not your notebook’s files, so an AI tool that can open files on your device could still read it. | **AI helpers can’t see or change anything with a passcode, even while it’s unlocked. A tool that can open files on your device could still read it.** |
| 3 | Could not start: {error} | **Couldn’t start. {error}** |
| 4 | An AI helper looks for Openote when it starts. If yours was already open, restart it. | **If your AI helper is already open, restart it.** |
| 5 | {name} — set up | **{name} is set up** |
| 6 | The ChatGPT website can't be connected: its connectors run on OpenAI's servers, which can't see your device. The button above is for the desktop app … The Gemini app is the website case too — its CLI has a button. | **The ChatGPT and Gemini websites can’t connect, as they can’t reach your device. Use their apps or command-line tools.** |
| 7 | Openote speaks MCP, the standard AI tools use to connect to apps. Any MCP-capable tool can use this — the key inside is a password, so paste it only into tools you trust. | **Any tool that supports MCP can connect. The key is a password, so only paste it into tools you trust.** |
| 8 | Copy configuration / Copy config | **Copy configuration** (*merge*) |
| 9 | Or, for tools with a command line, run once: | **For command-line tools, run once:** |
| 10 | Copied. The key inside is a password — paste it only into your own tools. | **Copied. It holds a password, so only paste it into your own tools.** |

## Setting one up

| # | Now | Proposed |
|---|---|---|
| 11 | ChatGPT's settings file couldn't be read, so Openote left it alone. The connection details under Advanced still work. / {name}'s settings file couldn't be read … in any MCP-capable tool. | **Couldn’t read {name}’s settings file, so it wasn’t changed. Use the details under Advanced.** (*merge*) |
| 12 | ChatGPT's settings file has something in it Openote doesn't understand, so it was left alone. Copy the configuration under Advanced and add it by hand. | **ChatGPT’s settings file wasn’t changed. Copy the configuration under Advanced and add it yourself.** |
| 13 | Couldn't save the connection: {error} | **Couldn’t save the connection. {error}** |
| 14 | Set up. Restart the ChatGPT desktop app and Openote will be there under its MCP servers. The website cannot use this — only an app on this device can see Openote. | **Set up. Restart the ChatGPT app.** |
| 15 | Saved. Openote will appear once the ChatGPT desktop app or the Codex CLI is installed on this device. | **Saved. It connects once the ChatGPT app or Codex is installed.** |
| 16 | Set up. If {name} is already open, restart it — it looks for Openote when it starts. Then ask it about your notes: try "quiz me on what I wrote this week". | **Set up. Restart {name} if it’s open, then try “quiz me on what I wrote this week”.** |
| 17 | Openote is ready, but {name} doesn't look installed on this device yet. Once it is, the connection will just work. | **{name} doesn’t seem to be installed. It connects once it is.** |

## Staying as they are

AI access · Ready. {lastUsed} · No AI helper has used it since Openote opened. ·
Last used by an AI helper just now / {count} minutes ago / {count} hours ago /
more than a day ago. · Set up {name} · Claude app · ChatGPT app · Copy address ·
Other AI tools (advanced) · Listening on port {port}, on this device only. · Not
listening. · Copy command · On · Off

The command shown for copying stays as typed.
