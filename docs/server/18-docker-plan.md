# 18. The Docker host (build plan 12 §1, "Docker comes along")

Eric, 4 Dec: *"If docker doesnt rely on cloudflare, please give it a bash."* It does not: the core
uses only web-standard APIs and the eight ports (09 §1.2), and every core test already runs on Node
with `node:sqlite` (the test kit). This plan turns the test kit's in-memory host into a real one that
keeps its data in a folder, puts it in a container, and lets a big machine use all its cores.

What stays as designed (05 §3, 09 §1.2 and §2.2, 10 §7): the settings by environment variable, the
`compose.yaml` with Caddy in front for HTTPS, the setup link printed in the log, `/data` as the only
writable place, a non-root image with no Linux capabilities, one process per core.

## 1. The package: `server/packages/host-node`

A host is the eight ports and nothing else (09 §1.2). If a rule creeps into the host, it moves to
core.

| Port | On Node |
|---|---|
| `Sql` | `NodeSql` from the test kit (moved here and shared), one SQLite file per actor: `/data/org/org.sqlite`, `/data/notebooks/<ab>/<id>.sqlite`. WAL, `synchronous=NORMAL` (09 §2.3). An id is used in a path only if it is a UUID; anything else is refused before the file system is touched |
| `Blobs` | A folder, `/data/files/<ab>/<sha of key>`: written to a temporary file in the same folder, flushed to disk, then renamed over the old one, so a reader never sees half a file (as the No card store promises). Size, ETag (SHA-256 of the bytes, computed while streaming) and the key in a small sidecar. Ranges read straight from the file. The key is never used as a path |
| `ActorHost` | A map of actors, built on first use from their file. A notebook with no open socket, no pending request and no alarm due soon is closed after 10 minutes, and at most `OPENOTE_MAX_OPEN_NOTEBOOKS` are open (default from free memory, 2 MB each, 09 §2.1); the least recently used idle one is closed first |
| `Live` | The `ws` package (the one runtime dependency, pinned in the lockfile). The socket's attachment is kept beside it in memory, since a Node process does not hibernate. The upgrade is completed by the actor's `accept`, as on Cloudflare: the HTTP layer parks the raw socket under a one-time ticket, and `accept` takes it |
| `Scheduler` | Each actor's next alarm is kept in its own database (so it survives a restart) and in one small index, `/data/alarms.sqlite`, so start-up does not open every notebook to find its alarm. One `setTimeout` for the earliest |
| `Secrets` | `OPENOTE_SESSION_KEY` and `OPENOTE_SETUP_TOKEN` if set, otherwise `/data/secrets.json` (mode 0600), made with random values at first start. The setup token is printed once, as a link, while the server waits to be set up |
| `Clock` | `Date.now` |
| `Log` | One JSON line per event on stdout (05 §8: ids, never content or names) |

**HTTP.** `node:http`, each request turned into a web `Request` with its body streamed (never read
whole), and the `Response` streamed back. The address used in links is `OPENOTE_ADDRESS`, never the
`Host` header a client sent. The client address for rate limits is the socket's, or with
`OPENOTE_TRUST_PROXY` the last entry of `X-Forwarded-For` (the one the proxy in front added).
`OPENOTE_TIME_ZONE` (or the container's `TZ`) is passed as the host fact `timeZone` only when it is
set; never guessed (as on Cloudflare). Plain HTTP is allowed only behind the proxy: the front's
redirect rule sees the public `https://` address.

**Limits a small machine needs:** request bodies are streamed to the actor with the core's own size
checks; a socket's send buffer is reported through `buffered()` so the core's back-pressure works;
slow clients get the usual Node header and request timeouts.

## 2. Using every core (09 §2.2)

`OPENOTE_PROCESSES` (default: the number of cores; 1 means a single process). The first process is the
**router**: it owns the Org actor and accepts every connection. Each other process owns the notebooks
whose id falls to it (a stable hash of the id, so a notebook always lives in one process and its
SQLite file has one writer). The router sends a request whose path is a notebook's
(`/api/v1/n/<id>/…`, the front's own rule) to the owning process over a private local socket in
`/data/run/`, WebSocket upgrades included; everything else runs in the router. A notebook process that
needs the Org actor calls back to the router the same way. A process that dies is started again and
its notebooks are unavailable for those seconds only; devices retry as they do for any outage.

Changing `OPENOTE_PROCESSES` moves notebooks between processes, which is safe because the owner is
decided at start-up and every notebook is a file.

## 3. The container

- `server/packages/host-node/Dockerfile`: build stage compiles the TypeScript; the final stage is
  `node:22-alpine` (pinned by digest), with only the compiled files and `ws`, installed with
  `--ignore-scripts`. Runs as user `node`, `/data` the only volume.
- `compose.yaml` as in 05 §3, plus `read_only: true`, `cap_drop: [ALL]`,
  `security_opt: [no-new-privileges:true]`, and a health check on `/.well-known/openote`.
- CI (`server.yml`) builds the image, starts it, and checks the setup link line, the health check
  and that it runs as non-root with a read-only file system. Nothing is pushed to a registry: that
  belongs to the release work, with Eric.

## 4. Tests

- **Conformance** (09 §1.4): the scenarios the Cloudflare host runs (discovery, identity, notebook,
  files, sealing, live) move into the test kit as shared functions, so each host runs exactly the
  same ones. The Node host runs them over real HTTP and real WebSockets on a random port, with one
  process and with three.
- **Host-only:** data survives a restart (stop, start, sign in, read the page back); an alarm due
  while stopped runs after start; a half-written file is never served and leftovers are cleared;
  path tricks in ids and keys are refused; `X-Forwarded-For` is read only when trusted; a client's
  `openote-internal-*` headers are dropped; idle notebooks close and reopen with nothing lost.
- **The app's end-to-end test** (`server_e2e_test.dart`) runs against the Node host too.

Tests use temporary folders only.

## 5. Not in this first build (written down so it is not forgotten)

- Nightly backups (05 §5) and the self-updating launcher (05 §4): phase 6, *Running it*, for both
  hosts together. Until then the guide says plainly: every device keeps a full copy of its notebooks,
  and IT backs up `/data` (stop the container, copy the folder).
- Files in S3-compatible storage; several machines (09 §2.2).
- Publishing the image to a registry, and its signing: with the release work.
- The *Set up with Docker* guide on the website goes with the other guides (plan 17), English first.

## 6. Order

1. `host-node` with the eight ports, one process; host-only tests.
2. Conformance scenarios shared through the test kit, run on both hosts.
3. Several processes with the router; the same scenarios with three processes.
4. Dockerfile and `compose.yaml`; the CI job that builds and checks the image.
5. The app's end-to-end test against it; `server/packages/host-node/README.md` (how to run it);
   PROGRESS; the website guide page.

## 6a. Status (5 Dec)

All five steps done. `npm run test:node`: the eight conformance scenarios on one process and on
three, the host's own tests, and the bundled program started as the image starts it (a notebook
process killed and brought back, a clean stop). The image built and checked locally the way the
CI job checks it. The app's end-to-end tests *set up, join* and *moves to* pass against the
bundle with three processes. Guide: `site/guides/docker.html` (not live, like the others).

## 7. Questions for Eric

None blocking. The image name stays `ghcr.io/icmric/openote-server` as in 05 §3; nothing is
published until the release.
