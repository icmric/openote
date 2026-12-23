# 20. A server's own updates

How an Openote Server moves to a newer version in place, with nothing lost. Built 18 December 2026 on
`v1.0.4`. The server's version was 1.0.0 at launch (owner, 19 Dec 2026), 1.1.0 since the code review work, 1.1.1 since; it moves on its own, not
with the app's version. Servers built before it (0.1.0, and 0.2.0 from `v1.0.4`) count as older. The owner's decisions: only an admin can update; updates are automatic by
default, with a tick box at setup and a switch in the app to turn them off; nothing is installed that
Openote did not sign; content must never be lost.

## Where updates come from

A server reads the newest **published** release of `icmric/openote` on GitHub, by its direct file links
(`https://github.com/icmric/openote/releases/latest/download/<file>`), never GitHub's API. A draft
release is invisible to servers, so nothing installs until a release is published.

Each release carries, after its app downloads and `SHA256SUMS`:

| File | What it is |
|---|---|
| `update-server.json` | The manifest: server version, the oldest server that may update straight to it (`minServer`), protocol range, and for each kind of server its file, size and SHA-256. Cloudflare's entry also lists the bindings and Durable Object migrations the new version needs |
| `update-server-cloudflare.js` | The Worker bundle (the same file as `app/assets/server/openote-server.js`) |
| `update-server-docker.mjs` | The Docker server bundle (`packages/host-node/dist/openote-server.mjs`) |

The release workflow's `server` job builds both bundles, checks the Cloudflare one matches the committed
`app/assets/server` copy, and writes the manifest with `server/tools/release-manifest.mjs`. The three
files are listed in `SHA256SUMS` like every other download, so **the existing release signature covers
them**: `SHA256SUMS.sig` is made with `OPENOTE_SIGNING_KEY`, and servers carry both public keys
(`RELEASE_KEYS` in `core/src/update/release.ts`, the same as `packaging/signing/*.pub.pem`; a test keeps
them equal). No separate server key or secret.

## What a server checks before it installs

1. `SHA256SUMS.sig` verifies against one of the built-in keys.
2. `update-server.json` is listed in `SHA256SUMS` and matches.
3. The manifest is well formed, and its version is **newer** than the running one (never the same, never
   older), and the running version is at least `minServer` (otherwise it says `too_old`).
4. The bundle for this kind of server matches both the manifest and `SHA256SUMS`, and is under 25 MB.

Any failure installs nothing and is recorded with its reason (`server.update.failed` in the audit and
history).

## When

- **Automatic** (`updates.auto`, on by default): once a day at the update time (`updates.time`, midnight
  in the server's time zone unless changed), plus a spread of up to half an hour that is the same each day
  for one server, so servers do not all ask at once.
- **By an admin**, from the app: Settings ▸ Connections ▸ Servers ▸ **Updates** ▸ **Check for updates**,
  then **Update now** (confirmed). Only admins see **Updates**, and every route refuses anyone else.
- Turning automatic updates off is confirmed in the app, and the server also asks for its name
  (`confirm`), so no stray call turns it off.

The routes: `GET /api/v1/org/updates`, `POST …/check`, `POST …/install`, `PATCH /api/v1/org/updates`
(`auto`, `time`, `confirm`). All are admin only, session and signed.

## How each kind of server installs

**Cloudflare.** The Worker uploads the new bundle as a new version of itself through Cloudflare's API,
with the API token it was set up with (`CF_TOKEN`, a secret; `CF_ACCOUNT` and `CF_SCRIPT` plain text, all
written by the app's setup). Bindings the manifest names are sent; every other binding, including
`SESSION_KEY` and `SETUP_TOKEN`, is sent as `inherit`, so secrets are never read or re-sent. Durable Object
migrations go from the current tag only, and an unknown tag refuses the install. Before it uploads, it
keeps a point-in-time bookmark of its storage. Durable Object data is untouched by a code upload.

A server set up before this (version 0.1.0) has no `CF_TOKEN`, so the app says **set up again**: running
*Set up a server* ▸ Cloudflare once more with the same Cloudflare account finds its own Worker (named
`openote`, marked as Openote's) and uploads the app's server over it in place: same address, same
Durable Objects, so every notebook, person and sign-in stays, and it adds the three values. **Never
delete the Worker first**: deleting it deletes its Durable Objects, which hold all the server's data.
The dialog ends on *Your server is updated* with the new version (checked from a 0.1.0 server's data
to 1.0.0 on the Node host: every row kept, the new tables added).

**Version rule (22 Dec 2026).** A server tells "newer" only by its number, so any change to the server's
code needs a new `SERVER_VERSION` (`packages/core/src/version.ts`) before it is released. The first
build of the 1.0.0 line kept its number while its code moved on, and updates could not see it. Now
`tools/fingerprint.mjs` hashes the server's source; `release-fingerprints.json` keeps the hash of each
released version (record one with `node tools/fingerprint.mjs --record` when it goes out); a core test
fails if a released version's code differs, and `release-manifest.mjs` refuses to build a release whose
version is not recorded. The server was 1.1.0 from the code review work, and 1.1.1 from letting go of replaced file versions.

**Proof that an update keeps everything (22 Dec 2026).** `tools/upgrade-check.sh node|cloudflare [ref]`
builds the server from the 1.0.0 launch commit, fills it in (a person with two devices, a second person
a notebook is shared with, two notebooks with history, a 70 KB picture), stops it, starts this source on
the same stored data (Docker's data folder, or the same Durable Object storage in the local Cloudflare
runtime) and checks: the same server, every notebook with all its ops and the picture, every device
signs in with the key it already had (nobody joins again), and what a device had written but not yet
sent is taken in order. Passes on both hosts. An app from before the 6-digit codes cannot use a newly
made 6-digit code (it only reads 8-character ones), but joins with and signs in to an updated server
otherwise; older 8-character codes still work on the new server.

**Docker.** The container's first process is a **supervisor** that starts the server as a child. An
install writes the new bundle to `/data/server/<version>.mjs`, marks it as a trial in
`/data/server/state.json` and restarts (exit 75). The supervisor checks the file's SHA-256 again, copies
`org/`, `notebooks/`, `alarms.sqlite` and `secrets.json` to `/data/backups/before-<version>-<time>`
(keeping the three newest), and starts it. A trial that answers `/.well-known/openote` is marked as the
current build; one that fails twice is dropped and the image's own build starts again. A newer image
always wins over an older downloaded build. `OPENOTE_SELF_UPDATE=off` runs without the supervisor, and a
read-only `/data` cannot update.

## After it starts

The new version's first start runs schema steps that only add (`schema_step`), so the previous version
can still read the data if it has to go back. If the new version cannot open the data, it goes back by
itself: Cloudflare re-deploys the previous version, Docker drops the trial. If nothing confirms the new
version within 15 minutes, the install is recorded as failed. Connected devices see the server restart
and reconnect by themselves.

## In the app

**Servers** shows **Updates** (Quiet) on a server the person is an admin of; the role is kept from the
last sign-in, and Servers signs in quietly once when it does not know it yet. **Server updates** shows
the running version, whether a newer one is ready or installing, the automatic switch, **Server page**
(opens the server's `/status`), **Check for updates** and, when one is ready, **Update now** (Primary).
A server that cannot update itself says so and offers no install.
