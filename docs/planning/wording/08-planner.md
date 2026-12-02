# 8. Planner: review sheet

**Agreed and applied, 29 November 2026.** Every row as proposed.

Notes from applying it:

- Rows 35–49: the calendar's problems are stored as a kind (`CalendarProblem`)
  and said in the reader's language where they are shown, so changing the
  language changes them too. A sentence saved by an older Openote is shown as
  it was.
- Row 40: Google Calendar's menu words in each language are a close rendering
  and have not been checked against Google's own screens.
- Row 36: the planner's exam line now says the same as Study: **{count} to
  learn. {perDay} a day gets through them.**, and **All {count} seen. Keep
  studying.** once there is nothing new.
- Merged keys: *Go to the note* uses Study's **Open note**, and *Set an exam
  date* uses Study's **Add exam date**.

*merge* means two entries become one. *cut* means it goes. “English only” means
it has no translation today.

Throughout, from the word list: **calendar** (not *timetable*), **event**,
**due date** (not *deadline*), **alert** for the pop-up before an event,
**reminder** for a time you chose (never *nudge*).

## The panel and its menus

| # | Now | Proposed |
|---|---|---|
| 1 | Show the list / Show the month | **Show list** / **Show month** |
| 2 | Done with all of these | **Mark all done** |
| 3 | Done with this reminder | **Mark done** |
| 4 | Nothing dated yet. (body) Everything with a date shows up here — exam dates, to-dos you give a deadline, reminders, and your timetable if you subscribe to one. | **Exam dates, due dates, reminders and calendar events show here.** |
| 5 | Set an exam date / Exam date… | **Add exam date** / **Exam date** |
| 6 | Add a reminder / Reminder… | **Add reminder** / **Reminder** |
| 7 | Due date on this page… | **Due date on this page** |
| 8 | Subscribe to a timetable / Subscribe to a timetable… / Subscribe to a calendar | **Add calendar** (*merge*) |
| 9 | Add a date / Add a date… | **Add date** (*merge*) |
| 10 | Change the timetable… / Remove the timetable | **Change calendar** / **Remove calendar** |
| 11 | Alerts before classes… | **Event alerts** |
| 12 | Notes about this calendar… / About this calendar | **Calendar problems** (*merge*) |
| 13 | {count} notes about this calendar | **{count} calendar problems** |
| 14 | Openote reads the common parts of a calendar file. Anything it could not read — or could not read exactly — is listed here rather than dropped silently. Times are shown in your device’s time zone. | **These parts couldn’t be read exactly. Times are in this device’s time zone.** |
| 15 | Timetable | **Calendar** |
| 16 | Timetable: {error}. Showing the last copy. | **Couldn’t update the calendar, so the last copy is shown. {error}** |
| 17 | {name} — {error}. Refresh | **{name}: {error}. Refresh** |
| 18 | Go to the note | **Open note** |
| 19 | Move on a week | **Move a week later** |
| 20 | Pick a date… / Pick a date | **Pick date** (*merge*) |
| 21 | Clear the date | **Clear date** |
| 22 | From your calendar — read-only | **From your calendar. Read-only.** |
| 23 | Tag a line on this page first — then it can have a due date. | **Tag a line on this page first.** |
| 24 | (empty line) / (untitled event) | **Empty line** / **Untitled event** |

## Reminders

| # | Now | Proposed |
|---|---|---|
| 25 | Reminder set for {time} {when}. Openote will nudge you if it is open — and tell you if it wasn’t. | **Reminder set for {time} {when}.** |
| 26 | Openote nudges you while it is open. If it was closed when the time came, the reminder is waiting when you next open it. | **Reminders show while Openote is open. A missed one waits for you.** |
| 27 | In 30 min / In an hour | **In 30 min** / **In 1 hour** |
| 28 | An hour (snooze) | **1 hour** |
| 29 | This evening (3 hours) (snooze) | **3 hours** (it snoozes for three hours, whatever the time of day) |

## Adding a calendar

| # | Now | Proposed |
|---|---|---|
| 30 | Paste the calendar address from your university timetable, Google Calendar, Outlook or Apple Calendar. It usually ends in .ics, and it is the only thing Openote ever sees — there is no sign-in and no access to your account. | **Paste your calendar’s private address, from your timetable, Google Calendar, Outlook or Apple Calendar. It usually ends in .ics. No sign-in needed.** |
| 31 | Read-only, one direction: Openote shows your timetable beside your notes and never writes anything back to it. | **Openote only reads your calendar. It never changes it.** |
| 32 | Subscribe | **Add** |
| 33 | Timetable added. It refreshes when Openote opens. | **Calendar added.** |
| 34 | Could not load that calendar: {error} | **Couldn’t load that calendar. {error}** |

## When a calendar can't be loaded (English only)

| # | Now | Proposed |
|---|---|---|
| 35 | No address given | **Paste a calendar address.** |
| 36 | Could not read that file | **Couldn’t read that file.** |
| 37 | That address is not a valid URL | **That isn’t a web address.** |
| 38 | That calendar is larger than {size} MB | **That calendar is too big. The limit is {size} MB.** |
| 39 | That URL did not return a calendar file | **That address isn’t a calendar.** |
| 40 | That calendar needs a password. Most calendars have a separate private link that does not — in Google Calendar it is Settings ▸ the calendar ▸ "Secret address in iCal format". | **That calendar needs a password. Use its private address instead. In Google Calendar: Settings ▸ your calendar ▸ “Secret address in iCal format”.** (Google’s own menu words in each language) |
| 41 | There is nothing at that address (404). Check the link, and that it has not expired. | **Nothing is at that address. Check it hasn’t expired.** |
| 42 | The calendar server asked us to slow down. Try again in a few minutes. | **The calendar server is busy. Try again in a few minutes.** |
| 43 | The calendar server had a problem ({code}). That is at their end — try again later. | **The calendar server has a problem. Try again later.** |
| 44 | The server answered {code} | **Couldn’t load the calendar (error {code}).** |
| 45 | Could not reach that address — check the link and your connection | **Couldn’t reach that address. Check it and your connection.** |
| 46 | Could not establish a secure connection to that server | **Couldn’t connect securely to that server.** |
| 47 | The server took too long to answer (tried {count} times) | **The server took too long to answer.** |
| 48 | The server closed the connection before sending the whole calendar (tried {count} times). If the link works in a browser … downloading the .ics file and choosing it here will work. | **The calendar didn’t finish downloading. Download the .ics file and paste its location here.** |
| 49 | Unknown error | **Couldn’t load the calendar.** |
| 50 | repeats — later dates not shown | **Repeats. Later dates aren’t shown.** |

## Event alerts

| # | Now | Proposed |
|---|---|---|
| 51 | Alerts before classes | **Event alerts** (*merge* with 11) |
| 52 | Openote can pop up before something in your timetable starts. It works out what each event is from its name, so pick the kinds you actually want interrupting for. | **Openote can alert you before an event. Choose which kinds. It guesses the kind from the event’s name.** |
| 53 | Remind me 10 minutes before classes | **Alert me 10 minutes before classes** |
| 54 | Alerts appear inside Openote, so they only reach you while it is running. Anything you missed is waiting in this panel next time you open it. | **Alerts only show while Openote is open. Missed ones wait here.** |
| 55 | Everything else | **Other** |
| 56 | Online (a joining link with no known app, English only) | **Online**, in your language |

## Also in the same change

- A file location pasted with quotes around it (Windows’ *Copy as path*) is
  accepted. Today it isn’t, and #48 asks people to paste one.
- Day and month names and the 12 or 24-hour clock come from one shared place.
- The English copies of *Overdue, Today, Tomorrow, This week, Later, Done* and
  of the event kinds go. The screens use the translated ones.
- *Untitled*, *Untitled section* and *Reminder* become translated.

## Staying as they are

Overdue · Today · Tomorrow · This week · Later · Done · Show all · Nothing on
this day. · {count} reminders · {count} reminders while you were away · Planner
settings · Refresh {name} · Refresh {name} (updated {when}) · Move to today ·
Move to tomorrow · Delete reminder · Which section? · Which line gets the due
date? · Due date · Snooze · 10 minutes · Tomorrow · Remind me · Come back to the
proof of 2.7 · This evening · Tomorrow morning · Now · Next · Then · Join
{provider} · in {minutes} min · at {time} · until {time} · Couldn’t open that
link: {url} · Previous month · Next month · {count} waiting · {count} waiting ·
{hidden} more below · {count} while you were away · Dismiss all · Dismiss ·
starting now · in {count} minutes · Was due at {time} · Turn all off · At start ·
{minutes}m · Lecture · Tutorial · Lab / practical · Workshop · Seminar · Exam /
test · Meeting
