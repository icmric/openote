# 24. Setting up a Docker server from the app

Eric, 23 Dec: a person who has never used Docker should set up their own server from inside Openote in one or
two minutes, as close to one click as is realistic. Cloudflare first, Docker second in *Set up a server*.
Screens: `docker-setup/` in the project files (v3). Code: `app/lib/sync/docker_setup.dart`, the Docker steps of
`app/lib/ui/setup_server_dialog.dart`.

## What the app does

1. **Docker.** The screen looks for Docker every two seconds and carries on by itself: not installed (a *Get
   Docker* button opens Docker's page and the screen keeps watching), installed but off (Openote opens Docker
   Desktop once), running (moves on). The Windows and macOS places Docker Desktop keeps its command are tried
   when the usual path has none.
2. **Cloudflare key and web address.** The same key screen as the Cloudflare setup, with the permissions for a
   tunnel and a web address (`cloudflareTunnelKeyLink`). The key is used once and never kept. The person picks a
   name and one of their own web addresses (zones).
3. **Setting up.** The server program built into the app (`app/assets/server/openote-server-node.mjs`, made by
   `npm run bundle` in `server/`, checked by CI like the Cloudflare one) is written to the app's own folder and
   run in Docker's public Node image (pinned by digest, the same as the Dockerfile; a test keeps them equal).
   Nothing has to be published for this to work. The container is read-only, non-root, no extra rights, keeps its
   data in a Docker volume and starts again with Docker. Nothing is published on a port. A Cloudflare tunnel
   program runs beside it; the web address is made in the person's Cloudflare account and goes through it, so no
   router setting is needed. The app then tests the address from outside.
   It first waits until Cloudflare's own DNS knows the new name (`addressKnown`): a name looked up too early is
   remembered as missing by the person's DNS for up to 30 minutes, which failed the first real run (24 Dec).
4. The usual name, kind and recovery code steps, then this device joins as first admin.

## Reached through Tailscale

On the first screen, *Docker* shows a second choice: *Reached through* Cloudflare or Tailscale. Tailscale needs no
web address of one's own, and the people who use the server install nothing. Code: `app/lib/sync/docker_tailscale.dart`.

1. Tailscale's own program runs in a container beside the server (`openote-tailscale-tunnel`), as a device of its own
   called `openote`. A Tailscale already on this device is neither needed nor touched.
2. **No key.** The person signs in at Tailscale in their browser; the program is given its sign-in there. Openote
   never sees a key or a password and has none to keep. The device's sign-in is kept in a Docker volume only that
   container reads.
3. **Nothing is public until *Make public*.** That screen shows the address and says what becomes public. Where the
   network has not allowed Funnel yet, Tailscale's own page to allow it opens. Going back, or closing the window,
   signs the new device out of Tailscale again.
4. The server starts, Funnel is turned on for it, and what Tailscale says is public is read back. If that is anything
   but the one server on port 443, it is closed again and setup stops.

What is turned off: remote sign-in (`--ssh=false`), file sharing (Taildrop), routes and DNS, sending logs to Tailscale.
The container has no network card of Tailscale's own (userspace), no port opened on the device, and no extra rights.
A link the program prints is opened only when it leads to `https://login.tailscale.com`. Tailscale's proxy replaces any
client address a visitor makes up, so `OPENOTE_TRUST_PROXY` is right here as well.

Limits, said on screen: Funnel is a beta with limited speed, the Personal plan is for non-commercial use, and the
address appears in public certificate lists. Tailscale signs a device out after 180 days unless *Disable key expiry* is
chosen; the last screen gives the date and the page, and the reminder goes once it is done. After it has run out,
setting up again signs the same device in and keeps its address and data.

**Another way to reach a Docker server** is another `DockerWayIn` (`docker_setup.dart`): the images it needs, the
address before the server starts, and opening it after. Add its chip in `_whereChoice`, its step, and its name in
`PendingServer.through`.

**Testing it with no account.** `app/test/docker_tailscale_live_test.dart` runs the real program in a real container
against a stand-in for Tailscale's service, and is skipped without one. `tools/tailscale-stand-in/run.sh` builds
the stand-in and runs it.

## Safety rules

- Never deletes: a container, network, tunnel or web address that is not this setup's own (labelled
  `org.openote.setup=<name>`) is `taken` and left alone. A server of ours is replaced on the same volume, so its
  data and sign-ins are kept. No volume is ever removed.
- The setup code and the tunnel token reach containers through the environment, not a command line.
- `OPENOTE_TRUST_PROXY` is now off by default in the server (the tunnel and the compose file turn it on), so a
  server whose port is opened directly cannot be told a made-up client address.
- The server's off-server copy no longer trusts the look of an address: it connects only to public places, checked
  on the address actually connected to (`guarded-fetch.ts`).

## Not built yet (written down so it is not forgotten)

- **Only on this network** (invite carries the server's key; screens L1 to L3): later, after an independent check.
- **An own address** with no Cloudflare or Tailscale, and **another device** (one pasted line): drawn, not built.
- The website's Docker guide still says to choose *A server I already have* (a rewrite is under way). Finishing a
  server someone else started is now **Finish a server**, in the Servers list and the notebook manager.
- More than one Docker server of a kind on a device (the names are fixed: `openote` through Cloudflare,
  `openote-tailscale` through Tailscale, so the two never touch each other).
