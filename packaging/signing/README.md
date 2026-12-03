# Release signing

Openote's releases are signed with an Ed25519 key that only the owner holds. A program that
installs updates by itself (the app's own updater since 1.0.4, and later the planned Openote Server) checks the
signature against the public keys in this folder and refuses anything that does not match, wherever
the file came from. The trust is in the key, not in GitHub.

No certificate authority is involved. That is only needed for Windows or macOS to trust a program,
which is a separate matter.

## The files here

| File | What it is |
|---|---|
| `openote-signing.pub.pem` | The public half of the **main** key. Releases are signed with its private half. |
| `openote-spare.pub.pem` | The public half of the **spare** key, built in from the start so that, if the main key is ever lost or leaked, an update signed with the spare can move everything to a new key. Its private half is kept offline and never used in CI. |

Public keys are safe to publish. **The private keys never go in this repository.**

## What a release carries

The release workflow writes `SHA256SUMS` (the SHA-256 of every download, one per line, in the
standard `sha256sum` format) and signs that one file, giving `SHA256SUMS.sig`: a raw 64-byte Ed25519
signature over the exact bytes of `SHA256SUMS`. To check a download: verify the signature on
`SHA256SUMS`, then check the download's hash is listed in it.

By hand, with OpenSSL (it comes with Git for Windows):

```
openssl pkeyutl -verify -rawin -pubin -inkey packaging/signing/openote-signing.pub.pem -in SHA256SUMS -sigfile SHA256SUMS.sig
sha256sum --check --ignore-missing SHA256SUMS
```

Ed25519 signatures like this are checked natively by Cloudflare Workers and Node (WebCrypto), with no
extra library.

## Where the private keys live

- **Main key:** in the owner's password manager, and in GitHub as the secret
  `OPENOTE_SIGNING_KEY` (the whole PEM text), in the `release` environment. Set that environment to
  require the owner's approval, so a workflow cannot use the key without them.
- **Spare key:** in the owner's password manager only.

If `OPENOTE_SIGNING_KEY` is not set, the release workflow fails at the signing step: the app's
updater refuses a release without a valid `SHA256SUMS.sig`, so an unsigned release would be one no
install could update to.

## If a key is lost or compromised

These rules matter once something ships with the public keys built in (the server's self-updater,
the app's updater). Before that, replacing a key is just replacing the files here and the secret.

- **Main key compromised:** make a new main key and a new spare. Release an update that carries the
  two new public keys and drops the compromised one, **signed with the spare** (which every install
  already trusts). Then put the new main key in the `release` environment. Until every install has
  that update, the old key could still sign updates they accept, so installs must check for updates
  regularly and drop a removed key as soon as they learn of it.
- **Spare lost, main fine:** make a new spare and ship its public half in a normal update signed with
  the main key.
- **Both lost, or both compromised:** no update can be trusted automatically. Every install must be
  updated by hand, and their admins told. Keeping the spare somewhere separate from the main key
  (not on the same device) is what prevents this.

Made 2 December 2026 with OpenSSL (`genpkey -algorithm ed25519`). Background: the server plan,
`docs/planning/server-plan.md` §2a.

## How the app checks (1.0.4 onward)

The two public keys are built into the app (`app/lib/update/release_signature.dart`); a test fails
the build if they differ from the files here. The updater downloads `SHA256SUMS` and `SHA256SUMS.sig`
from the release, accepts the update only if the signature is valid under either key and the
installer's file name is listed, and then requires the download to match that hash. A release with no
signature, a bad one, or no listing for the installer is not installed: the dialog says it could not
confirm the update comes from Openote. Installs of 1.0.3 and earlier still use the old
`-setup.exe.sha256` file, which the workflow keeps publishing for them.
