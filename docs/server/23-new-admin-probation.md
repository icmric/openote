# Limiting what a newly added admin can do, and the admin audit trail (design v2, built 23 December)

**Built.** Routes and fields are in spec 15 §12 (*New admins*, *The admin log*); the screens are style guide §7j-3. The first entry of the chained log is the first one written after this version; older rows have no hash. A recovery-made admin counts as new for 1 day. The server owner who also holds the organisation key and the whole machine could rebuild the chain, which is why the log is copied to every admin's device and into backups; a copy kept off the machine is a later option.

Eric, 23 Dec 2026: with two admins the recovery code alone is enough to suspend one. Beyond that: if someone
unauthorised gets admin access, limit the damage and keep a way to recover and remove them. For a while after an
admin is added, what they do that permanently changes or removes things should need approval from the other
admin(s). Balance: a real new admin must not be too limited, and legitimate hand-overs must still work.

**Changed 23 Dec after Eric's reply:** it is not a wall. A new admin is never blocked from anything: for a big
action they send a **request** and an established admin approves it, the same way a notebook's owner approves a
person who asks to join. So a real new admin who needs full access in the first days gets it by asking, and a
thief gets it only if a real admin says yes. The 7 days Eric chose is now only how long the asking lasts. Part 9
is the new audit trail.

## 1. The idea in one paragraph

A person who has just been made an admin is **new** for 7 days. A new admin can do all the everyday admin work
straight away. For the few actions that cannot be undone, or that take data or control out of the server, they
press the button as usual and the server turns it into a **request**. An **established** admin (an admin who is no
longer new) sees it and presses Approve or Decline. It reuses the agreement machinery we already built
(admin_proposal, "a second admin agrees"). Removing a new admin is the opposite: one established admin can do it
alone and at once, because that is the safe direction.

## 2. What needs approval (Group A) and what does not

**Group A, needs an established admin to agree** (it cannot be undone from inside the app, or it takes data or
control out):
- Delete a notebook or class, erase a person's data, archive a space.
- Restore from a backup or go back to an earlier time (it replaces what is there), set or change the backup key.
- Send copies to another place (S3, WebDAV, Google Drive, OneDrive), or stop them.
- Export the whole server (move to another server, the organisation archive), download a backup.
- Install a server update or turn automatic updates on or off (it runs new code).
- Change who can sign in: the Google or Microsoft settings (domains, required), or turn them off.
- Suspend, remove or change the role of another admin, or make a sign-in code for another admin.
- Lower storage limits or device limits (can lock people out of their own notes).

**Group B, allowed at once, always in the audit trail, and shown to the other admins:** make codes, approve
joiners, suspend or resume a non-admin, remove a device, rename, share, change roles of non-admins, end all
sessions. All of these can be undone by another admin.

**Group C, never limited:** everything for their own account, reading what they could already read.

Why this split: damage that a breach can do in a week and that cannot be put back (data gone, data copied out,
code run, door opened to a wider group) waits for a second human. Everything else stays fast, so a real new admin
(a new IT person, a deputy) can start work on day one.

## 3. How long

**7 days** from the moment the person becomes an admin (Eric to confirm: 3, 7 or 14). The window is fixed: using
the server does not reset it. An established admin can end it early for a person they trust with one tap
(**Vouch**), or restart it. The server's first admin, and any admin made during setup, are established from the
start. If every admin is new (nobody to ask), the oldest admin counts as established so the server is never stuck.

**Full access sooner, three ways:** (1) ask for each thing, it is one tap for the approver; (2) the approver taps
**Approve and trust Alex from now on** on any request, which ends the asking for that person (same as Vouch);
(3) Vouch from the People list at any time. No waiting is ever required.

## 4. How approval works

1. The new admin presses the button. The server does not do it. It answers "needs approval" and creates a
   proposal (the same record and screen as today's second-admin agreement).
2. Every established admin sees **Waiting for you** in the Servers window, in words like "Alex wants to delete the
   notebook Year 9 Maths", with **Agree** and **Decline**. The new admin sees "Waiting for Sam to agree".
3. When an established admin agrees, the server does the action. Proposals expire after 24 hours. One open
   proposal per action. Rate-limited so a thief cannot bury the real admin in requests.
4. **This is not me?** Next to every proposal: one press suspends the new admin at once and ends their sessions.
   One established admin is enough for that (safe direction), no second agreement.

## 5. With two admins and the recovery code

- Two admins, one of them new: the established one can suspend the new one at once, alone. The old rule "only the
  target can agree" no longer traps anyone.
- Two admins, both established: the recovery code alone is enough to suspend one (Eric, 23 Dec). Signing in with
  the recovery code, or an admin sign-in code, gives a session that is treated as new for 24 hours, so someone who
  steals the code cannot do Group A things in their first day without the other admin.
- Three or more established admins: today's rule stays, a second admin agrees to suspend or remove one.
- One admin only: no one to ask, nothing is limited (a breach of the only admin is what the recovery code and
  backups are for).

## 6. Handing over legitimately

- **New admin joins** (new IT person): an admin adds them (needs another admin's agreement when there are 2 or
  more, as now). They start new. Vouch if urgent, else wait 7 days.
- **Owner leaves or steps down**: add the successor, vouch, then the owner removes their own admin role. If other
  established admins exist, that removal needs one to agree, as now. No special "transfer" button is needed.
- **Moving the server**: Group A. The established admin who does it can do it alone if nobody else is
  established. The new server asks for the export key as now.
- **The only established admin is away**: another established admin (or the recovery code with two admins) covers.
  If there is truly none, the new admin waits, or the person with the recovery code vouches.

## 7. What this does and does not stop

Stops: a stolen new admin's device deleting everything, exporting everything, installing code, or widening who can
sign in during its first week without a second human noticing. It also gives an easy, fast removal.
Does not stop: a breach of an established admin (that is what recovery, backups and the audit trail are for), or a
new admin doing Group B things for a week (they are logged and reversible).

## 8. Size and tests

Small to medium. One new column (when the person became an admin, migration 11), a table that says which routes
are Group A (checked in one place), reuse of the proposal code, and a short Servers window change (a "New admin"
tag with the end date, **Vouch**, **Waiting for you**, **This is not me?**). Tests: every Group A route returns
"needs approval" for a new admin and does the action once agreed; an established admin is unaffected; Vouch and the
window ending (fake clock); suspending a new admin alone; the recovery-code session limit; spam of proposals.

## 9. The admin audit trail (new)

Eric: log every admin action, creating and deleting notebooks included, but not every edit; it must not be
possible to delete or change it, so that when something goes wrong we can find out who did it.

**What is logged.** Every action that needs an admin, and every sign-in, device, share, code, backup, restore,
export, update, sign-in setting and role change. Creating and deleting notebooks, classes and spaces are logged
whoever does them (not only admins). Never logged: the content of notes, ordinary edits and reading. Each entry
says who (person and device), what, to what, when, and a few facts (never names or note content).
Most of this is already written to the audit table. Missing today: erasing a person, pausing and replacing codes,
and the new requests and approvals. They get added.

**Why it cannot be quietly changed.** Today the log is plain rows, no admin route can edit it, but it is deleted
after a year and anyone with the server's database could rewrite it. The change:
1. **Chained.** Each entry carries a hash of the one before it. Changing or removing any entry breaks every
   entry after it.
2. **Signed.** The server signs the latest hash with its organisation key (already used for proof of address) every
   hour and after any admin action. A signed head cannot be forged by someone without the key.
3. **Copied to every admin's device.** The app keeps the newest signed head and the entries since. On the next
   connection the app checks that the server's log still extends what it holds. If the log was cut, rewritten or
   rolled back (including by a restore), every admin's app says so. The app also lets an admin save an
   **audit file** (the entries plus the signed head) to check later or hand to an investigator.
4. **No delete, no prune.** The one-year clean-up goes. Entries are kept; the log is small (a few hundred bytes
   per action). If it ever has to shrink, old entries are folded into a signed archive file, never dropped.
5. **Restores keep it.** Restoring a backup never rolls the audit log back: entries after the backup stay, and
   the restore itself is an entry. That also keeps the trail if the restore was done to hide something.
6. **Backups carry it,** so a rebuilt server continues the same chain.

**An honest limit.** Someone who owns the machine the server runs on, and also the organisation key, could still
rebuild the whole chain. The copies on admin devices and in backups are what expose that. For real immutability an
organisation can later send the signed head to somewhere the server cannot change (a mailbox or a cloud folder);
that is a later option, not part of this build.

**Seeing it.** Servers window, People and Activity: a list with a filter by person and by kind (notebooks, people,
sign-in, backups). A line like *Alex deleted the notebook Year 9 Maths, 3:14 pm, from Alex's laptop*. Admins only.

## 10. Questions for Eric

None blocking. Defaults chosen: asking lasts 7 days (your choice); log is never deleted; restores never roll the
log back. Say if you want any changed.
