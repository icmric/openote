# 16. Set up on Cloudflare from the app (plan 15, Part C)

What Eric's first test showed: a terminal, `npm run deploy`, a setup link and a web form is too
much. The agreed design already has the answer (05 §2, mockups D1 to D3): the person pastes a
Cloudflare access key into Openote and the app does the rest. This plan brings that design up to
date with what has been decided since, and says how it is built and tested.

## 1. What changes from 05 §2, and why

| 05 §2 said | Now | Why |
|---|---|---|
| An R2 bucket for files, and the *Workers R2 Storage: Edit* permission | No R2. Files are kept in Durable Objects (the No card store) | Eric's cost rule (4 Dec): R2 needs a payment card; the Workers Free plan never bills |
| The app downloads the latest server release and checks its signature | The first install uses the server built into this app, the same version, already covered by the app's own signature. Later updates download signed releases (05 §4.1) | No server release exists yet, and a branch build must be testable. Nothing unsigned is ever installed either way |
| A daily Cron Trigger for updates | Not yet: added with self-updates | Self-updates are not built. A trigger that does nothing is not added |
| `CF_TOKEN` kept as a Worker secret so the server can update itself | Kept, as designed. The app does not keep it | Self-updates will need it; the key only has Workers rights on that one account |
| Worker named `openote` | `openote` (the address becomes `openote.<account>.workers.dev`). An account that already has Openote servers is asked once: update one, or make a new one, with an **Address name** (the Worker's name, suggested as the next free `openote-2`, checked against every Worker in the account before anything is uploaded; lower-case letters, digits and hyphens). A name that is another Worker's, or an Openote server's when a new one was asked for, is refused. **Set up again** from a server's window updates only that server's Worker (its name is the first part of its address) | A second server in the same account must never overwrite the first. Each is its own Worker, so its data, secrets, session key and admins are separate. The one shared thing is the API token, which reaches every Worker in the account: the app says so when a second server is made and offers **Use a different token** |

Everything else stands: Set up a server ▸ Cloudflare; a token template link with the permissions
ticked; each step shown and retryable from where it stopped; the setup finished from the app.

## 2. The steps (mockups D1 to D3, in the app's existing Set up a server dialog)

1. **Where** (D1): choice cards, *Cloudflare* (Easiest. Free for one person or a small school. You
   need a Cloudflare account) or *A server I already have* (today's address and setup code).
   Docker's guide comes with the Docker work.
2. **Connect your Cloudflare account** (D2): *Open Cloudflare* (Standard) opens the account-token
   template link (`dash.cloudflare.com/?to=/:account/api-tokens&permissionGroupKeys=…&name=Openote
   server`) with *Workers Scripts: Edit* and *Account Settings: Read*. The person pastes the key. The
   app checks it straight away and says *Works with the account "…"* in `success`, or what is wrong.
   **Set up** (Primary).
3. **Setting up your server** (D3): a list of steps with a tick, a spinner or an empty circle.
   *About a minute. You can keep using Openote.* *Hide* keeps it running.
   - Checked the key and the account
   - Made sure the name is free
   - Uploaded the server (the bundle, its three Durable Object classes and their migration, the
     `FILE_STORE=objects` setting, and the secrets `SESSION_KEY`, `SETUP_TOKEN`, `CF_TOKEN`)
   - Turned on its web address (the account's workers.dev subdomain; made if the account has none)
   - Waiting for it to answer (`/.well-known/openote` says `setup`; up to two minutes)
4. Then the existing steps: *About your server* (Just me first), *Your recovery code*, *Ready*. The
   setup code is the one the app just made, so the person never sees or types it.

A step that fails says which one and why, in the words of §11.3, with *Try again*. Everything made so
far stays: trying again carries on. Nothing is deleted on failure.

## 3. Cloudflare API calls (checked against the API reference and wrangler 4, 4 Dec)

All with `Authorization: Bearer <key>` to `https://api.cloudflare.com/client/v4`.

| Step | Call |
|---|---|
| Check the key | `GET /user/tokens/verify` (user key) or `GET /accounts/{id}/tokens/verify` (account key); then `GET /accounts` for the account id and name. More than one account: the person picks |
| Is the name free | `GET /accounts/{id}/workers/services/openote`: 404 means free. Found with Openote's own marker (a `plain_text` binding `OPENOTE=server`) means a re-run of this setup, which carries on. Found without it means taken |
| Upload | `PUT /accounts/{id}/workers/scripts/openote`, multipart: part `index.js` (`application/javascript+module`) and part `metadata` (JSON): `main_module`, `compatibility_date`, `bindings` (`durable_object_namespace` ×3 with `class_name`, `plain_text` `FILE_STORE` and `OPENOTE`, `secret_text` ×3), `migrations: {new_tag: "v2", steps: [{new_sqlite_classes: [OrgObject, NotebookObject]}, {new_sqlite_classes: [FileObject]}]}` (with `old_tag` from the script's `migration_tag` on a re-run), `observability: {enabled: true}` |
| Address | `GET /accounts/{id}/workers/subdomain`; none: `PUT` it with a name made from the account's name; then `POST /accounts/{id}/workers/scripts/openote/subdomain` `{enabled: true}` |
| Ready | `GET https://openote.<sub>.workers.dev/.well-known/openote` until `state: setup` |

The secrets go in the upload as `secret_text` bindings, so there is no moment when the server runs
without them. Re-running keeps `SESSION_KEY` (`keep_bindings: ["secret_text"]` and no new value):
a new one would sign everyone out. The permission group keys in the template link are checked
against `GET /user/tokens/permission_groups` before release, not guessed.

## 4. The server inside the app

CI builds the Worker bundle (`wrangler deploy --dry-run --outdir`, minified, about 0.4 MB) from the
same commit and puts it in the app's assets with its SHA-256. The app checks the hash before
uploading. The bundle version is shown in step 3 (*Uploaded Openote Server 0.1.0*). A local build
without the bundle hides the Cloudflare choice instead of failing late.

## 5. Safety and cost

- Only free features: one Worker and SQLite Durable Objects. No R2, no paid add-on, no plan change.
  Before Set up, one line says: *Uses only Cloudflare's free features. On the free plan, going over a
  daily limit pauses the server until the next day; it never bills.*
- The key is sent only to `api.cloudflare.com` and stored only as the Worker's own secret. It is
  never written to disk on this device, never logged, never shown again.
- The app never deletes anything in the Cloudflare account. Taking a server down stays a dashboard
  step, said in words.
- Tests use a fake Cloudflare API (a local HTTP server that answers like the reference). No real
  account, no real key, no network in tests.

## 6. Build order

1. `app/lib/sync/cloudflare_setup.dart`: the API client and the step runner (resumable), with the
   fake API and unit tests for each step, including a re-run, a taken name, a refused key and a
   failure half way.
2. CI: build the bundle into the app's assets; a test that the asset's hash matches.
3. The dialog steps D1 to D3 in `setup_server_dialog.dart`; strings in seven languages; screenshots;
   style guide §7j; design board.
4. An end-to-end run against the local server for the steps after the upload.
5. Eric tries it on his account with the branch build (he deploys; Claude never does).

## 7. Questions for Eric

None blocking: every choice above follows what he already decided (the cost rule, setup in the app,
Just me first). The one change he should know about is §1: the first install uses the server built
into the app rather than a download.
