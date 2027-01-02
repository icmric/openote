# Renumbering the server for launch (plan only)

Written 27 Dec 2026. **Nothing here is done.** It is a plan for when the server ships.

## The rule

A public server is at most 1.0.0, or a prerelease if not fully confident (owner, 23 Dec). Eric chose the preview on 27 Dec. The code says
`SERVER_VERSION = '1.1.6'` (3 Jan 2027; it was 1.1.3 when this was written) in `server/packages/core/src/version.ts`. 1.1.x was only a way to tell the
internal builds from the first one Eric put on Cloudflare.

## Which number

**0.1.0, as a preview** (Eric, 27 Dec: "why 0.3.0 over 0.1.0?"). I first said 1.0.0 or 0.3.0 because 0.1.0 and 0.2.0
were already used by old builds and `MIN_SERVER` is `0.2.0`. Checked again: **nothing real breaks**, because no
server was ever public. What each of those is:

- **`MIN_SERVER = '0.2.0'`** (`server/tools/release-manifest.mjs`) is written into each release's update file
  as `minServer`: the oldest server allowed to install that release by itself. Set it to `'0.1.0'`. It is only
  read when a server installs an update (`update.ts`), and the only test values for it are made-up fixtures
  (`minServer: '0.2.0'` in the Cloudflare test is a fixture, not this constant). No test reads the constant.
- **The old 0.1.0 and 0.2.0 builds** exist only as Eric's earliest test servers, if any are left.
  Their old-code 0.1.0 would have the same number as the launch build. An update check would call the
  launch build "not newer", and the server would stay on old code without saying so. That is the one real
  risk (see "Test servers" below). Nothing public is affected.
- **The `docs/server/20-updates.md` text** about "0.1.0 servers have no `CF_TOKEN`, so set up again" is
  history. Servers are now updated by sign-in, so it can go.
- **`compareVersions`** treats 0.1.0 like any number. The tests that mention 0.1.0 and 0.2.0
  (`core/test/update.test.ts`) compare plain numbers and keep passing.

So 0.1.0 works. 0.3.0 would only be needed if a server on old 0.1.0 code is still running somewhere.
The first update after launch would be 0.1.1 and so on. 1.0.0 stays free for the real launch.

## What the fingerprint guard does

`server/tools/fingerprint.mjs` hashes the server source and `release-fingerprints.json` keeps the hash of
each version that was released. `server/packages/core/test/release-version.test.ts` fails when
(1) the current version was released with different code, or (2) the current version is not newer than every
released one. The release tool (`tools/release-manifest.mjs`) also refuses an unrecorded version.

The file holds one entry, `1.0.0`, and that hash is of **old code**: the first Cloudflare build, which kept its
number while its code moved on. Going to 0.1.0 breaks check (2) because 0.1.0 is not newer than the recorded 1.0.0. That is the tangle the notes mean.

## Steps

1. In `version.ts` set `SERVER_VERSION = '0.1.0'`. Rewrite the history comment: the 1.1.x lines
   become "internal builds, never released", and the first line says the launch number.
2. In `release-fingerprints.json` delete the old `1.0.0` entry. It was never a public release and no public
   server runs it. This is the one deliberate change to the guard. Say so in the commit.
3. Leave the guard's two checks as they are. They still protect the first release after launch (0.1.1
   must be newer than 0.1.0).
4. Run `npm run bundle` in `server/` and commit `app/assets/server`. The server check in CI fails
   if the bundles are out of date.
5. At the release run `node tools/fingerprint.mjs --record` and commit. This records the real 0.1.0.
   Do this last. Any server code change after it needs 0.1.1.
6. `MIN_APP` is `'1.1.0'` and the app's `ServerClient` sends `appVersion = '1.1.0'` (a fixed string, not the
   app's own version). The app is 1.0.4. Set `MIN_APP` to `'1.0.4'` and make the client send the app's real
   version. The server only reports `minApp` today and the app does not enforce it, so this is tidiness.
   It still has to be right before an older app is ever refused. The same `1.1.0` appears in the test
   client (`packages/testkit/src/client.ts`), a few tests and `tools/vectors/generate.mjs`.
7. Update `docs/server/20-updates.md`, `03-protocol.md` and `27-web-sharing-links.md` where they name 1.1.x.
8. `tools/upgrade-check.sh` builds "the 1.0.0 launch commit" to prove an upgrade keeps data. After
   renumbering, "1.0.0" means something else. Rename that to the old first build (give it a git tag such as
   `server-first-build`, or the commit hash).
   **A second catch (3 Jan 2027).** The upgrade test in `packages/host-node/test/upgrade.test.ts` ends by
   checking that the new build's version is higher than the old build's. The old build it starts from is 1.1.x,
   so after renumbering to 0.1.0 that line fails. At the renumber, delete that one assertion (and the
   `compareVersions` import). Every data check before it stays. The real update path's rule that a server never
   goes back is covered by its own tests in `update.ts`.
9. In `tools/release-manifest.mjs` set `MIN_SERVER = '0.1.0'` and fix its comment.

## What it means for Eric's test servers

A server never installs a version that is not newer than its own (`update.ts`: "never backwards, never the
same again"). Every test server now on 1.1.x sees 0.1.0 as older. So:

- **They keep working.** They talk to the new app. They just never get the launch build as an update.
- **They cannot be updated to 0.1.0.** Each one has to be moved: make an archive from the old server
  (Server ▸ Backups), make a fresh server on the launch build, and restore the archive onto it. This path is built
  and was tested in both directions on Cloudflare and Docker. Change address can follow.
- **The old keys and addresses** are a new server's to set again. All of his current servers are throwaway
  by his own words (26 Dec), so the plain answer is to make new ones.
- **A server still running old 0.1.0 or old 1.0.0 code**, if one exists, would look like the launch build
  to an update check and never update. Eric should open each test server's page and read its version. Any
  that shows 0.1.0, 0.2.0 or 1.0.0 is remade, not updated.
- **After launch** the order is fixed: 0.1.1, 0.1.2 and so on, each with a new record.

## Risks

- Forgetting step 2 makes the server test fail with a message that sounds like a mistake. It is not one.
- Bundles must be rebuilt after step 1, or the app ships the old number.
- The signed release must carry the new number. Servers read it from the signed update file, so there is
  nothing to edit by hand.

## Added 3 Jan 2027: the database steps since the baseline

The baseline (30 Dec) made step 1. Four steps have been added since, all `-- additive`: 2 share-link passcode,
3 roles, 4 browsers that manage a server, 5 quicker counts. No public server has run any of them, so until the
release they could still be folded into the baseline again, which would leave each database with one step. It is
optional. The benefit is tidiness: after launch each step is there for ever. The cost is half a day and another
run of `tools/upgrade-check.sh`. Suggest doing it in the same sitting as the renumber, and only if the server ships.
If any more steps arrive before the release, this matters a little more.
