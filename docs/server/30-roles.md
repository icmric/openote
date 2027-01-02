# 30. Roles

**Status:** built for the first public server (owner, 2 Jan 2027: roles go out with it). The details below were
picked while building and are easy to change: which ticks exist, what the presets have, what a collection opens.

## 1. What a role is

A name, a set of ticks and the collections it opens. Only an organisation has roles. On a personal server there are
the owner and the people they share with, and every route here refuses.

A person can hold several. **They only add up.** No role takes anything away, and the highest level wins.

| Starts with | Has | Can be changed | Can be removed |
|---|---|---|---|
| Admin | Everything | No | No |
| Manager | Everything in §2 but writing on members' pages | Yes | Yes |
| Team lead | Makes notebooks, shares them, makes teams | Yes | No |
| Member | Makes notebooks; the rest as the server's settings say | Yes | No |
| Guest | Nothing but what is shared with them | Yes | Yes |

Until someone changes Team lead or Member, its ticks are worked out from the settings that decided this before roles
(`presetTicks` in `org/permissions.ts`), so an update changes nothing for anyone.

Being a lead or a member **of a team** is separate and works as before (`04-permissions.md` §2).

## 2. The ticks

`org/permissions.ts` is the one place that answers "may this person do that". A handler calls `can` or `requireCan`
with a name from this list. It never compares a role's name; `test/permissions.test.ts` fails if a new file does.

| Name | Lets someone |
|---|---|
| `notebooks.make` | Make a notebook of their own |
| `notebooks.share` | Share the notebooks they own, or let others find them |
| `teams.make` | Make a team, and be put in charge of one |
| `teams.run` | Rename any team, change who is in it and how people join, archive it. Not delete it |
| `members.edit` | Write on members' pages in the teams they lead. Hidden while class features are parked |
| `collections.arrange` | Make collections and put notebooks and teams in them |
| `layouts.shared` | Make layouts for everyone |
| `people.see` | Find anyone by name |
| `people.letIn` | Answer people waiting to join any team, and make its join code |
| `people.manage` | See the list of people with addresses and devices, suspend, sign a device out, make a sign-in code |
| `activity.see` | Read the admin log |

**Always an admin's**, with no tick: making admins, making and giving roles, sign-in, updates, backups and restoring,
going back, moving the server, email alerts, settings, and signing everyone out. These ask `requireAdmin`.

## 3. Rules the server keeps

1. **Nobody acts on someone who can do more than they can** (`mayActOn`). Suspending, signing a device out and making
   a sign-in code are refused on an admin, on anyone with a tick the caller lacks, and on anyone whose roles open a
   collection theirs do not. A sign-in code *is* that person, so without this rule one tick would become every tick.
   It also opens that person's notebooks, for whoever has `people.manage` as for an admin: the tick's tooltip says so.
   Both checks are made again when the code is **used**: it lasts a day, and the person may have been given more by then.
2. **Running every team does not open its notebooks.** With `teams.run` or `people.letIn` nobody puts themselves in a
   team, makes themselves its lead, or answers their own request to join it. An open team's code makes them wait as
   well, since they could have opened it. They could still let in someone else, which is in the log and which they
   cannot change.
3. **Only an admin puts something where a role opens it.** `collections.arrange` alone may move things out of such a
   collection, not in, or arranging would be a way to read.
4. **A tick the server does not know gives nothing.** A role that is gone gives nothing. A share link's viewer holds no role.
5. **A change is in force before its request is answered**: checks read the tables every time, and each notebook whose
   access changed is sent its new copy first (`touch`, `04` §5).
6. **Nobody is left with no role.** When the last one goes they are a member.
7. **A new admin asks first** to change anything about roles (`23-new-admin-probation.md`).
8. Every change is in the log: `role.create`, `role.update`, `role.delete`, `role.default`, `person.roles`,
   `signin.rules`, `notebook.agree`.

## 4. What a role opens

A collection opens to a role at **Can view** or **Can edit**. Managing a notebook is only ever given to a person.
Everything inside opens, including collections inside it:

| In the collection | Opens |
|---|---|
| A team's material and shared notebooks | Yes. Not the team itself: they are not in its list of people |
| A member's own pages, feedback, held work | **Never** |
| Someone's own notebook | Only once its owner agrees, and only as far as they agreed |

The owner's agreement names the role and the level. If the role is later given more there, or another role opens the
collection, the notebook waits to be agreed to again and the earlier agreement still holds at its own level. Moving the
notebook ends it. Until then the notebook's entry in the session answer carries `asks`.

A notebook can also be shared with a role by name, as with a person (`role:<id>` in its grants). In the app this is Share:
`POST /notebooks/:id/people` takes `{role, level}` or `{person, level}`, and `PATCH` and `DELETE …/people/role:<id>` change and
end it. It needs the **owner's** `notebooks.share`, whoever presses the button. Links and codes stay with personal servers.
*Stop sharing* also takes back what the owner agreed to for a collection.

Nobody sees a notebook for being an admin. An admin may hold roles too, and those open what they open for anyone.

## 5. The role of someone new

`roles.default` is what anyone new gets: Member until an admin chooses another, and never Admin. Rules can name a role
for the part of an email address after the @:

- **Exact.** `school.edu` does not match `student.school.edu`.
- **Only an address the sign-in vouches for.** For Google that is a verified address. For Microsoft it is the name people sign in with,
  whose ending the directory has proved is its own. Its `email` claim can be set to anything, and a guest of a directory says nothing
  about where they are from. An address typed when joining with a code never counts.
- **Only the first time.** What an admin gives later is never undone by signing in again.
- **Never Admin.** A role that a rule or the default names cannot be removed until it is not.

## 6. How it is stored

Step 3 of the Org actor, additive: `role`, `role_person`, `role_collection`, `role_agreed`, `role_domain`.

`person.role` stays (`admin`, `lead`, `member`). It is the truth about admins, and it is what an older app or an older
build goes by: someone whose roles can make or run teams is a `lead`, everyone else a `member`. `setRoles` in `org/roles.ts` is
the only writer of both. Each `role_person` row remembers the `person.role` it was written with (`base`) and counts only
while they agree, so if an update is undone and the older build changes someone's role, its word stands.

Someone holding just Team lead or just Member has no row. Three ticks are also settings that notebooks and older builds read
(`spaces.membersSeeEachOther`, `personal.membersMayShare`, `permissions.lead.editMemberPages`); changing the role changes them.

## 7. Routes

| | |
|---|---|
| `GET /org/roles` | Admins: every role, the default, the ticks there are. People who may share or look after people: names and how many hold each |
| `POST /org/roles`, `PATCH`, `DELETE /org/roles/:id` | Admins. `{name, can, opens}`; what is left out stays |
| `PUT /org/roles/default` | Admins. `{role}` |
| `PUT /org/people/:id/roles` | Admins. `{roles}`, exactly these |
| `GET`, `PUT /org/sign-in/rules` | Admins. `{items: [{domain, role}]}`, all at once |
| `PUT /notebooks/:id/collection/agree` | The notebook's owner only. `{roles: [{role, level}]}` |

The session answer says `person.roles` and `person.can`, so an app hides what someone cannot use. The server decides
again every time. `features` names `roles` on a server that has them. `GET /notebooks/:id/sharing` lists the roles that have a notebook.

## 8. Tests

`test/roles.test.ts`. The last one makes 250 random changes of every kind and after each compares every notebook's own copy
with levels worked out separately from the plain tables. Another times 2,000 people.

`roles:` in `app/test/server_e2e_test.dart` uses the app's own code against a real server (`server/tools/live-server-tests.sh "roles:"`),
and `app/test/server_roles_test.dart` has the screens.
