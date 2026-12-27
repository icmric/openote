# Renumbering the server for launch (plan only)

Written 27 Dec 2026. **Nothing here is done.** It is a plan for when the server ships.

## The rule

A public server is at most 1.0.0, or a prerelease if not fully confident (owner, 23 Dec). The code says
`SERVER_VERSION = '1.1.3'` in `server/packages/core/src/version.ts`. 1.1.x was only a way to tell the
internal builds from the first one Eric put on Cloudflare.

## Which number

- **1.0.0.** Use this. It is the number the code comments, `docs/server/20-updates.md` and the update
  tests already treat as "launch".
- **Not 0.1.0.** The rule names it as the prerelease number, but 0.1.0 and 0.2.0 are already taken by old
  builds. `MIN_SERVER` is `0.2.0` (the first build that could update itself), so a 0.1.0 launch would be older than
  the oldest server that can install a release. If Eric wants a prerelease label the free numbers are 0.3.0
  and up. Question for Eric: launch as 1.0.0, or as 0.3.0 for a prerelease?

## What the fingerprint guard does

`server/tools/fingerprint.mjs` hashes the server source and `release-fingerprints.json` keeps the hash of
each version that was released. `server/packages/core/test/release-version.test.ts` fails when
(1) the current version was released with different code, or (2) the current version is not newer than every
released one. The release tool (`tools/release-manifest.mjs`) also refuses an unrecorded version.

The file holds one entry, `1.0.0`, and that hash is of **old code**: the first Cloudflare build, which kept its
number while its code moved on. Going to 1.0.0 breaks check (1) with a message telling you to give
the code a new version. That is the tangle the notes mean.

## Steps

1. In `version.ts` set `SERVER_VERSION = '1.0.0'`. Rewrite the history comment: the 1.1.x lines
   become "internal builds, never released", and the first line says the launch number.
2. In `release-fingerprints.json` delete the old `1.0.0` entry. It was never a public release and no public
   server runs it. This is the one deliberate change to the guard. Say so in the commit.
3. Leave the guard's two checks as they are. They still protect the first release after launch (1.0.1
   must be newer than 1.0.0).
4. Run `npm run bundle` in `server/` and commit `app/assets/server`. The server check in CI fails
   if the bundles are out of date.
5. At the release run `node tools/fingerprint.mjs --record` and commit. This records the real 1.0.0.
   Do this last. Any server code change after it needs 1.0.1.
6. `MIN_APP` is `'1.1.0'` and the app's `ServerClient` sends `appVersion = '1.1.0'` (a fixed string, not the
   app's own version). The app is 1.0.4. Set `MIN_APP` to `'1.0.4'` and make the client send the app's real
   version. The server only reports `minApp` today and the app does not enforce it, so this is tidiness.
   It still has to be right before an older app is ever refused. The same `1.1.0` appears in the test
   client (`packages/testkit/src/client.ts`), a few tests and `tools/vectors/generate.mjs`.
7. Update `docs/server/20-updates.md`, `03-protocol.md` and `27-web-sharing-links.md` where they name 1.1.x.
8. `tools/upgrade-check.sh` builds "the 1.0.0 launch commit" to prove an upgrade keeps data. After
   renumbering, "1.0.0" means something else. Rename that to the old first build (give it a git tag such as
   `server-first-build`, or the commit hash).
9. `tools/release-manifest.mjs` `MIN_SERVER = '0.2.0'` stays.

## What it means for Eric's test servers

A server never installs a version that is not newer than its own (`update.ts`: "never backwards, never the
same again"). Every test server now on 1.1.x sees 1.0.0 as older. So:

- **They keep working.** They talk to the new app. They just never get the launch build as an update.
- **They cannot be updated to 1.0.0.** Each one has to be moved: make an archive from the old server
  (Server ▸ Backups), make a fresh server on the launch build, and restore the archive onto it. This path is built
  and was tested in both directions on Cloudflare and Docker. Change address can follow.
- **The old keys and addresses** are a new server's to set again. All of his current servers are throwaway
  by his own words (26 Dec), so the plain answer is to make new ones.
- **A server on the old first build (1.0.0 with the old hash)**, if one still exists, would look the same
  as the launch build to an update check. Check that none is left. Eric's servers were all updated since.
- **After launch** the order is fixed: 1.0.1, 1.0.2 and so on, each with a new record.

## Risks

- Forgetting step 2 makes the server test fail with a message that sounds like a mistake. It is not one.
- Bundles must be rebuilt after step 1, or the app ships the old number.
- The signed release must carry the new number. Servers read it from the signed update file, so there is
  nothing to edit by hand.
