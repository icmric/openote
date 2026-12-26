# 04. Permissions

One table of who may do what. The server checks every row on every request and every relayed
message; the app hides what a person cannot do, but that is convenience, not protection (plan §1).
Each row becomes at least one shared test (build brief, "Tests first").

## 1. Organisation

| Action | Admin | Lead | Member |
|---|---|---|---|
| See the Organisation window | ✓ | | |
| Change organisation name, time zone, settings | ✓ | | |
| Approve or decline staff (lead) requests | ✓ | | |
| Change a person's role | ✓ (not their own, and never the last admin) | | |
| Suspend, resume, erase a person | ✓ (not themselves) | | |
| Revoke any device | ✓ | | |
| Revoke their own device | ✓ | ✓ | ✓ |
| Add a device of their own (code from a device already signed in) | ✓ | ✓ | ✓ |
| Make a sign-in code for someone with no device to hand | ✓ (anyone, including another admin) | Students in their classes | |
| See people list, use, last seen | ✓ | Their spaces' members only | |
| See member IDs and emails | ✓ | Their spaces' members | Their own |
| Import a member ID list | ✓ | | |
| Make or replace the staff code | ✓ | | |
| Set storage limits | ✓ | | |
| See and empty the bin | ✓ | Their own spaces' items (restore only) | |
| Updates, backups, sign everyone out, move the server | ✓ | | |
| See the audit list | ✓ | | |
| Export one person's data | ✓ | | Their own |

**The last admin** cannot be removed, demoted, suspended or erased. If every admin's device is lost,
the recovery code on the server's own page makes a new admin (05 §7).

## 2. Spaces

| Action | Admin | Lead of this space | Member of this space | Others |
|---|---|---|---|---|
| Make a space | ✓ | ✓ if `spaces.whoCreates` allows | ✓ if `anyone` | |
| Rename, colour, options | ✓ | ✓ | | |
| Add or remove leads | ✓ | ✓ (never the last) | | |
| Hand the space to another lead | ✓ | ✓ | | |
| Show, pause, replace the code; approval mode | ✓ | ✓ | | |
| Approve or decline join requests | ✓ | ✓ | | |
| Add members by name or member ID | ✓ | ✓ | | |
| Remove a member, set a nickname | ✓ | ✓ | | |
| See the member list | ✓ | ✓ | Only if `membersSeeEachOther`; otherwise leads and their group | |
| Leave the space | | ✓ unless last lead | ✓ | |
| Archive, delete, restore | ✓ | ✓ | | |
| See the space's pages | Only if also a member or lead | ✓ | Per notebook grants | |

An admin sees every space's settings and members, **not its pages**, unless also in it (plan §4). An
admin who must look at a space's work (a complaint, a safeguarding concern) adds themselves as a lead,
which is audited and shown to the other leads.

## 3. Notebooks

| Action | `read` | `write` | `manage` |
|---|---|---|---|
| Download, open, receive changes | ✓ | ✓ | ✓ |
| Push changes | | ✓ | ✓ |
| Upload files | | ✓ | ✓ |
| Rename, pause, resume | | | ✓ |
| Change grants | | | ✓, within the kind's limits below |
| Move to the bin | | | ✓ |
| Share codes, who has it, let in, remove, stop sharing (14 §3.2) | | | ✓, `personal` notebooks on a `personal` server; never the owner's own access |

**Limits by kind**, which even `manage` cannot pass, because they are what makes privacy hold:

| Kind | Fixed rule |
|---|---|
| `part` | Its owner always has `write`; the space's leads have `read`, and `write` only while the admin has given leads the permission *Edit members' pages* (`permissions.lead.editMemberPages`, off by default; never `manage`); nobody else may be granted anything. A lead's feedback and marks go in a notebook of their own, not here |
| `group` | Only the group's members and the space's leads |
| `material` | The space's members have at most `read` |
| `personal` | The owner always has `manage` and is the only one who can give or take it (*Can manage*, 20 Dec 2026: a teacher or a second device of someone else); sharing with others needs `personal.membersMayShare` for members |

**Feedback notebooks** (25 Dec 2026). A lead's notes, marks and decisions go in notebooks of kind `group` told apart by `purpose`, never in a member's own pages: a member's *Feedback* notebook (the team's leads `manage`, that member `read`) and a team's *Drafts* notebook (leads only), where feedback waits until it is sent. Both are made when a lead first gives feedback to that member (`POST /spaces/:id/feedback/:person`, safe to repeat).

A `paused` notebook answers every push from a non-manager with `forbidden` until resumed. A `deleted`
notebook refuses everything but restore.

## 4. Names and presence (privacy between students, plan §5)

What a device is told about other people, in `welcome.people` (03 §5.1), the space member list and
presence (03 §8):

| Viewer | Sees names and presence of |
|---|---|
| Lead | Everyone in the space |
| Member, `membersSeeEachOther` off (school default) | The space's leads; members of a group they are in, inside that group's notebook; people who wrote in a `shared` notebook, inside that notebook only |
| Member, `membersSeeEachOther` on (business default) | Everyone in the space |

Presence (pointers) follows `spaces.cursors`: `leads` means everyone sees leads and leads see everyone;
`everyone` means everyone sees everyone the table above allows.

A device not named to a viewer appears to them as *Classmate* (or *Team member*), never by id.

## 5. Sessions and devices

- A request is allowed only if its token is valid, its device is not revoked, its person is `active`,
  and (for a notebook) the device is in that notebook's `access_device` copy.
- Approving, suspending, revoking or changing a grant updates the affected notebooks' copies before
  the admin's request returns, so the change is in force by the time the screen says it is done.
- A revoked device's open connections close within a second; what it already sent stays (plan §12).

## 6. What someone gets from the server's address alone

Students will find the address; it is in every join link. That gives them nothing, because **all
setup after the first page, and all management, happens in the app**, and every action there is
checked against the person the device belongs to (§1 to §3). The server's own web pages are few and
each is closed by something a student does not have:

| Page or request | Without being signed in | Closed by |
|---|---|---|
| `/setup` | Nothing | Exists only until setup is finished, and only with the one-time setup token (Cloudflare, held by the app that set it up) or code (Docker, printed in the machine's log) |
| `/recover` | Nothing | The recovery code (24 characters, stored only as a hash, rate-limited). Each use is shown to every admin |
| `/status`, `/healthz` | Working or not, and the version | Says nothing about people or notes |
| `/j/<token>`, code lookup | The class name and teacher for a valid code | Needs a code; 8 characters, rate-limited (03 §9). A guessed code still only *asks* to join, and most classes need approval |
| `/api/...` | Nothing | Every request needs a session token, which needs a device key the server approved (03 §4) |
| Organisation and class management | Nothing | The session's person must be an admin (or that class's teacher) on the server's own records, checked on every request (§1, §2). A student's device is a member, so its requests are refused with `forbidden` |

**How a teacher or admin proves who they are.** Not with a password: with their device. A teacher's
device joins with the staff code and an admin approves it; an admin is made at setup or by another
admin. From then on the device signs in with its own key (03 §4), so knowing a teacher's name or the
staff code is not enough: the staff code only puts in a request that an admin must approve, and the
request shows the name and device. A student who tries the staff code is seen and declined.

**If a teacher's or admin's device is lost or stolen**, an admin revokes it (B2) and it is cut off at
once (§5). An admin who loses their only device uses another admin, or the recovery code.

## Sending a page to a reviewer

A member can send a page of their own to one lead of their team (`POST /api/v1/spaces/:id/reviews`). The server makes a hand-out for that one person with no template, and records the lead as its `reviewer`. Only that lead sees it on the board and only that lead can return it. An admin who is not the reviewer cannot. The sender can take it back. A member can name only a lead of their own team, never themselves or another member, and has at most 200 open requests in a team. This is the only thing a member can create on the hand-out board.
