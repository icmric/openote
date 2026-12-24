# Trying the server on Cloudflare itself

Going back in time (docs/server/05 §5a) uses Cloudflare's own stored history. Its local runtime has none, so
that part can only be tried on Cloudflare. `driver.ts` runs inside a Worker made for the test, beside the
built server, and on a timer: it sets up a server of its own, writes, moves everything into a second Worker by
archive, goes back, undoes that, and checks each step. Nothing answers from outside. What it finds is written
to a KV store under `notes`; the last line is `END`.

1. `npm run bundle`, then `node tools/cloudflare-check/build.mjs`: `dist/driver.js` and `dist/server.js`.
2. One Worker with only `server.js`, and one with `driver.js` as its main module and `server.js` beside it.
   Both have the Durable Objects of `packages/host-cloudflare/wrangler.jsonc`, `SESSION_KEY` and the same
   `SETUP_TOKEN`. The second also has `DRIVER` (class `Driver`), a KV store `OUT`, the first Worker as the
   service `OTHER`, and the cron `* * * * *`.
3. Read `notes` after about ten minutes, then delete both Workers and the store.

Never on a Worker that holds a real server.
