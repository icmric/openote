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
the recovery code on the server's own page makes a new admin (05 §6).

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

**Limits by kind**, which even `manage` cannot pass, because they are what makes privacy hold:

| Kind | Fixed rule |
|---|---|
| `part` | Its owner always has `write`; the space's leads always have `manage`; nobody else may be granted anything |
| `group` | Only the group's members and the space's leads |
| `material` | The space's members have at most `read` |
| `personal` | `manage` is its owner's alone; sharing with others needs `personal.membersMayShare` for members |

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
