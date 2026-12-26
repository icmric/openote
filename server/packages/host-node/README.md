# The Openote Server on Node (Docker)

The same core as the Cloudflare host, on Node 22 with `node:sqlite`, keeping everything in a data
folder (docs/server/18). It needs nothing from Cloudflare.

## Run it with Docker

```sh
cd server/packages/host-node
echo "OPENOTE_ADDRESS=https://notes.example.org" > .env
docker compose up -d
docker compose logs openote | grep setup   # the setup link, while it waits to be set up
```

`compose.yaml` builds the image from this repository and puts Caddy in front for HTTPS. The
container runs as `node`, read-only, with no capabilities; everything lives in the `openote-data`
volume. The image is not published to a registry yet (that comes with the release).

Build the image alone, from `server/`: `docker build -f packages/host-node/Dockerfile -t openote-server .`

## Settings

| Variable | Default | |
|---|---|---|
| `OPENOTE_ADDRESS` | (required) | The address people use, e.g. `https://notes.example.org`. Links are built from it, never from the Host header. |
| `OPENOTE_PORT` | 8080 | |
| `OPENOTE_DATA` | `/data` | |
| `OPENOTE_PROCESSES` | one per core | 1 is a single process. Set it to the cores the container may use: Node sees the machine's cores, not a CPU quota. |
| `OPENOTE_MAX_OPEN_NOTEBOOKS` | from memory | Notebooks held open at once (about 2 MB each), shared between the notebook processes. Reads the container's memory limit. |
| `OPENOTE_TRUST_PROXY` | false | Read the client address from the last `X-Forwarded-For` entry (rate limits). Set true only when a proxy you run is in front and nothing else can reach the port (compose.yaml does). |
| `OPENOTE_TIME_ZONE` / `TZ` | none | Offered at setup. |
| `OPENOTE_SESSION_KEY`, `OPENOTE_SETUP_TOKEN` | made once | Otherwise made on first start and kept in `/data/secrets.json` (0600). A setup code you chose is not written to the log; one the server made is. |
| `OPENOTE_BACKUP_TIME`, `OPENOTE_BACKUP_KEEP` | 02:00, 14 | First values; the app changes them after that. `off` turns nightly backups off. |
| `OPENOTE_GOOGLE_DRIVE_APP`, `OPENOTE_ONEDRIVE_APP` | none | Your own registration for copies to Google Drive (`id secret`) or OneDrive (`id`): docs/server/05 §8c. |
| `OPENOTE_OFFSITE_PRIVATE` | 0 | 1 lets copies go to http and private addresses. |

A wrong setting stops it with one line saying what is wrong; it never guesses.

## Several processes

Process 0 (the router) owns the organisation and takes every connection. Notebooks are spread over
the other processes by a stable hash of their id, so each notebook's SQLite file has one writer.
The router runs the front, then calls the owner's actor over a local socket in `/data/run/`; a live
connection to a notebook is passed to its owner whole, with the client's address in a header only
the router sets. A process that stops is started again after a second; its notebooks answer *busy*
(503, Retry-After) meanwhile, which devices retry. At a start the router opens its port only once they
are all up (or after 15 seconds), so nobody is refused because a process was still starting. Changing `OPENOTE_PROCESSES` is safe: owners
are decided at start-up.

## Data folder

```
org/org.sqlite                  the organisation
notebooks/<ab>/<id>.sqlite      one file per notebook
files/<ab>/<sha256(key)>.<ver>  stored files; <…>.json says which version is current
alarms.sqlite                   when each actor next wakes
secrets.json                    session key and setup code
run/                            local sockets between processes
```

No id or key reaches a path except through `src/paths.ts`. A file is written to a temporary file,
synced, then switched in by renaming its small `.json`, so a reader sees the old file or the new one,
never half. Leftovers are tidied hourly. Backups: nightly in `backups/`, or stop the container and copy the volume.

## Develop

From `server/`: `npm run test:node` (conformance scenarios on one process and on three, the host's
own tests, and the bundled program started as the image starts it), `npm run bundle:node`.
