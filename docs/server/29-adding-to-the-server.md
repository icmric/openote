# 29. Adding to the server

**Status:** written 30 Dec 2026, when the database steps were folded into one baseline before the first
public server. This is the short path for adding a feature so the next one is easy. It describes what the
code does today. Where it disagrees with an older document in this folder, the code is right.

## The baseline

Before launch the Org actor's 24 steps and the Notebook actor's 6 were folded into **step 1 of each**
(`packages/core/src/org/schema.ts`, `packages/core/src/notebook/schema.ts`). The result is the same database
(checked table by table, column by column and in table order). No server had been public, so it was free to
do. **From now on a step a public server has run never changes.**

Older documents in this folder name old steps ("migration 4", "migration 15", "step 17"). Those numbers no
longer exist. Read them as history.

Rules for steps:

- Add a **new step at the end** of the list. Never edit one that has shipped.
- A step that only adds a table, an index or a nullable column starts with the line `-- additive`. The
  database records which steps were additive. An older build that a failed update goes back to can then still
  open a database a newer build moved on (`util/migrate.ts`). Any other step makes the database too new for it.
- A step that changes a rule an older build would get wrong (a new CHECK, a rebuilt table) has no marker. Rebuild
  a table the way the old steps did: make the new one, copy, drop the old, rename, and make the indexes again.
- **Table order is part of the format.** An archive dumps tables in the order they were created and puts them
  back in it (`archive/pages.ts`, `tablesOf`). Tables that others point at come first. `batch` comes before
  `segment` so that a seal while an archive is taken loses nothing. `test/baseline.test.ts` checks both.
  A new table goes at the end, which is where a new step puts it.
- A step cannot be taken back. If it must go, the way out is a new step.

## Adding a feature, in order

Take collections (`org/collections.ts`) as the example of a small one.

1. **Decide who may do it.** Write it in the permission table (`04-permissions.md`). If a role should be able to have it, it is a
   tick (`30-roles.md`). A parked or half-built
   feature sits behind a switch (see below) so it can stay out of a release.
2. **Schema.** A new step at the end of `ORG_MIGRATIONS` (or `NOTEBOOK_MIGRATIONS`). Start it with `-- additive`
   if it qualifies. Put a test beside the others in `packages/core/test/` that makes a database at the old steps
   (`migrate(sql, ORG_MIGRATIONS.slice(0, n))`), adds rows, runs all the steps and checks nothing was lost.
3. **Rows and queries.** The row type in `org/rows.ts`, the SQL in `org/queries.ts` (the `Q` table). All SQL
   lives there.
4. **The handler** in a file of its own under `org/` (or `notebook/`). It takes the actor and the caller
   (`Who`), checks the role, fails with `fail(code, message)` and answers with `json(...)`. An admin action calls
   `a.audit(...)` so it lands in the admin log, and a big action by a new admin goes through `approvals.ts`.
5. **The route** in the table in `org/actor.ts`: method, path, the kind of sign-in it needs
   (`'session+signed'` for a signed-in person) and the handler.
6. **The message shapes** in `packages/protocol/schemas/*.json`. `npm run build` compiles them into validators.
   Unknown keys are ignored by both sides, so adding a field never needs a new protocol number. A change an old
   app would get wrong raises `protocol.max` (`03-protocol.md` §11).
7. **An admin option**, if people may choose: add it to `org/settings.ts` with its default. The default should
   be the careful one.
8. **Tests.** Use `TestServer` and `TestDevice` from `packages/testkit` (see `test/collections.test.ts`).
   Test the refusal as well as the success: someone who may not, and someone who is not signed in.
9. **Rebuild what the app carries**: `npm run bundle` in `server/`, and commit `app/assets/server`. The server
   check in CI fails if it is out of date.
10. **The app's side**: a call in `app/lib/ui/server_calls.dart` or `app/lib/sync/server_client.dart`, the
    screen, and every new word in all seven languages in the same change (CLAUDE.md).
11. **Version.** Any change to the server's code needs a new `SERVER_VERSION` in
    `packages/core/src/version.ts` before it is released. A server tells newer only by its number
    (`20-updates.md`). `node tools/fingerprint.mjs --record` records the released one.
12. **Prove an update keeps everything**: `tools/upgrade-check.sh node` and `cloudflare` build the earlier
    version, fill it, update it and check every person, device, notebook and picture is still there.

## How to add one

Each of these has one place to start. The tests named fail until the rest is done, so run them first and
follow what they say: `npx vitest run packages/core/test` in `server/`, and
`flutter test test/server_names_test.dart` in `app/`.

### A permission

1. A line in `MEANS` in `org/permissions.ts`. It has to say whether it gives someone something to manage
   and whether the Manager role of a new server starts with it. Servers that have their roles already keep them as they are.
2. Ask for it in the handler with `requireCan`, or `can` where the answer decides what is listed. `extending.test.ts` fails if nothing asks.
3. Its name and tooltip in `roleTick` (`app/lib/ui/server_roles.dart`), in all seven languages. In the app,
   offer what it allows with `account.may('…')`. `server_names_test` fails on a missing or misspelt name.
4. A row in the table in `30-roles.md`.

### A rule about roles

Who gets which role is decided in `org/roles.ts` and nowhere else. `firstRole` picks the role of someone new, and every provider
reaches it through `newcomer` in `org/signin.ts`. Who may act on whom is in `org/permissions.ts`.
A rule can never give admin. A new place that makes a person fails `extending.test.ts`, and a file that compares a role fails `permissions.test.ts`.

### A server setting

1. Its careful default for each kind of server in `SETTINGS` (`org/settings.ts`).
2. If an admin may change it, its check in `EDITABLE`. If it is only right together with another, `TOGETHER`.
3. Read it with `a.setting('…')`. `extending.test.ts` fails for a setting nothing reads, and for a check that refuses the default.
4. If changing it must do something at once, such as closing what is open, that goes in `settingsPatch` (`org/manage.ts`).
5. Say what going back in time or restoring does to it on the `SIDES` list in `org/kept-rules.ts`: what an admin tightened stays tightened. A new table goes on `TABLES` there. A test fails for one that is missing.
5. Its switch in the app, on the page it belongs to.

Seven settings are stored and read by nothing. They keep their names for the feature each was meant for (`02-data-model.md`), and
changing one does nothing today. The test holds the list. Take a name off it when something reads it.

| Setting | Meant for |
|---|---|
| `spaces.cursors` | Whether members see each other's pointers, or only the team leads' |
| `spaces.submitting` | Handing work in, which is a parked class feature |
| `links.allowed` | Whether notebooks may be shared by link. Organisation servers have no share links, and personal servers always do |
| `ai.allowedByDefault` | Whether AI help is allowed in new teams |
| `retention.deletedDays` | How many days a deleted team or notebook can be brought back |
| `retention.inactiveSpaceDays` | Moving a team nobody has opened for that long to the bin |
| `keepCopiesOnDelete` | Whether people's devices keep their copy when a notebook is deleted |

### A page in the app and the web panel

They are the same page. The web panel opens the app's own server window.

1. A name in `ServerWindowPage` (`app/lib/ui/server_window_pages.dart`), in the order it is listed.
   The compiler then asks for its words, its icon and its contents in `server_window.dart`.
2. Who sees it, in `_shows` there. A page nobody decided about shows only to admins. This is only what is offered: the server checks every request.
3. Every new route it calls goes on two lists, and a test fails for each that is missing: who may call it
   (`route-default-deny.test.ts`), and whether a browser may (`PANEL_MAY` in `org/panel.ts`: everyday, with a passkey, or only in the app).

### A way to sign in

Any provider that speaks OpenID Connect works today as an organisation's own, with no code. For one with its own button:

1. Its name in `PROVIDERS` (`auth/oidc.ts`). If Openote itself is registered with it, its client in `BUILT_IN` (`auth/builtin.ts`).
2. The same name in the lists in `protocol/schemas/http.schema.json` and `management.schema.json`. `extending.test.ts` compares them.
3. If each server's owner registers it themselves, a database step: `signin_config` checks the name, so that table is rebuilt (see the rules for steps above).
4. What it vouches for, in `auth/oidc.ts`. Only an address the provider has checked may match a domain rule.
5. Its button in the app: `signInButtonText` in `join_server_dialog.dart`, and the places that ask for `'microsoft'` by name.
6. Tests with the stand-in provider in `signin.test.ts`: a good sign-in, a token meant for someone else, an old one and an address nobody checked.

### A place to host a server

1. A package beside `host-node` that implements the ports in `packages/core/src/ports.ts`. The core never imports a host.
2. Run `scenarios` and `blobsContract` from `packages/testkit/src/conformance.ts` against it, as the other two do. They are the definition of a working host.
3. Setting it up, updating it and going back are the host's own. What it cannot do, it says it cannot, and the app then does not offer it.

### An entry in the admin log, or a big action

`a.audit(...)` writes the entry and `gated(...)` in `org/actor.ts` makes a route wait for a second admin. Each name needs words in
`app/lib/ui/server_activity_dialog.dart`. Without them the app says only that something changed.
`server_names_test` fails for a new one. Put ids in the entry, never what is private: a person's name is looked up
when the log is read (`activityAbout`). The parked class features and layouts have no words yet.

### Not done yet: the route table

`org/actor.ts` holds every route of the Org actor in one list. It is long, and it is safe: one place to read and three tests over it.
After launch, move each group beside its handlers (`export const ROUTES = [...]` in `org/roles.ts` and so on) and
have `actor.ts` join them. Put what is now on separate lists on the route itself (who may call it, whether a browser may, the words of a gated action), as required fields, so the
compiler asks. Keep the order, because the first match wins, and keep the tests as they are to prove nothing moved.

## What the code leaves room for

- **Encryption later.** Batches already carry `key_id` and `nonce`. They stay empty until `11-end-to-end-encryption.md`.
- **A link that ends or needs a passcode** *(built in 1.1.4, see 27)*. Expiry needs nothing new: `code.expires_at` exists and joining refuses
  an ended code. A passcode would be one nullable column on `code`, as its own step.
- **Custom roles** *(built in 1.1.5, see 30)*. A new thing only some people may do gets a name in `PERMISSIONS`
  (`org/permissions.ts`) and its handler calls `requireCan`. Never compare `person.role`; a test fails if a new file does.
- **Parked class features.** Their tables are in the baseline and their routes answer not found while the switch is off
  (`dcc1e8de`). Nothing stored is hidden or changed. `docs/planning/class-features-parked.md` says what is left.

## Where things are

| Looking for | Look in |
|---|---|
| Every route | the table in `packages/core/src/org/actor.ts`, and the same in `notebook/actor.ts` |
| Who may do what | `org/permissions.ts`, `org/gate.ts` (admins), `org/access.ts` (notebooks) |
| Every stored table | `org/schema.ts`, `notebook/schema.ts` |
| Settings and their defaults | `org/settings.ts` |
| The admin log | `org/audit.ts` |
| Archive, backups, going back | `archive/`, `offsite/`, `org/rollback.ts` |
| The two hosts | `packages/host-node` (Docker), `packages/host-cloudflare` |
| Test helpers | `packages/testkit` |
