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
