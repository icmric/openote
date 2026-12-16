# Trying the Openote server on Cloudflare

This is the test kit (build plan 12 §7). It lets you run the server on your own computer or on your
own Cloudflare account, and try it from the command line before the app can join a server.

**What is there so far:** setup, joining with codes, approving people, classes with their notebooks,
writing and reading notebooks, and live updates. Files, the app's screens and the app itself joining
a server come later.

## Will it cost anything?

No, if your account is on the **Workers Free plan**. The kit uses only what that plan includes: one
Worker and SQLite Durable Objects. It does not turn on R2 (Cloudflare's file storage, which needs a
payment card), and it never changes your plan.

On the Free plan, going over a daily limit (for example 100,000 requests a day) makes requests fail
until the next day. It never bills. If your account is on **Workers Paid**, use over the included
amounts is billed, so check your plan first: Cloudflare dashboard, then **Workers & Pages**, then
**Plans**.

## What you need

- **Node.js 22 or later** (https://nodejs.org).
- This repository. In a terminal, go to the `server` folder and run `npm install` once.

Every command below is run in the `server` folder.

## 1. Try it on your own computer first (no account)

```
npm run local
```

This runs the server with Cloudflare's own runtime on your computer, at `http://localhost:8787`. It
prints a setup link. Open it in a browser, fill in the form, and keep the recovery code it shows.
When you finish, the page shows a code for your first device.

Leave it running and open a second terminal for the next steps. To start again from nothing, stop
it and delete the `.wrangler` folder in `server/packages/host-cloudflare`.

**From other computers on your network.** Start it with `npm run local -- --lan` instead. It prints
the address other computers use (like `http://192.168.1.20:8787`). Open the setup link with that
address, not `localhost`, so the codes it gives carry the right address. Your firewall may ask to let
Node accept connections: allow it on private networks only. This uses plain http, which is fine for a
test at home but not for real notes; for that, deploy it (step 3). Other computers need this
repository and Node too, to run `openote-try`.

## 2. Try it from the command line

`openote-try` acts as a test device. Join with the code the setup page showed:

```
npm run try -- join localhost:8787 ABCD-EFGH "Your name"
npm run try -- space Test class
npm run try -- status
```

`space` makes a class with its Class material and Shared notebooks, and prints the class's join code.

Now join as a student from the same computer, with a second test device (`--as` gives it a name):

```
npm run try -- --as sam join localhost:8787 <class code> Sam Lee
```

It waits for someone to let Sam in. In your first terminal:

```
npm run try -- requests
npm run try -- approve <request id>
```

Then watch a notebook in one terminal and write to it from another:

```
npm run try -- watch 2
npm run try -- --as sam write 2 Hello from Sam
npm run try -- read 2
```

Numbers come from `status` (each device's own list). Each test device's key is kept in
`server/tools/try/.state/`: anyone who can read that folder can act as that test device, so delete
it when you are done.

## 3. Put it on your Cloudflare account

```
npx wrangler login
npm run deploy
```

`wrangler login` opens Cloudflare in your browser to let this computer deploy. `npm run deploy`
explains what it uses, deploys, makes the server's secret keys (once), and prints your server's
address and its setup link. The link works once, until setup is finished: whoever opens it first
becomes the admin, so keep it to yourself. If you lose it before finishing setup:

```
npm run deploy -- --new-setup-code
```

Then use `openote-try` as in step 2, with your server's address instead of `localhost:8787`.

Deploying again later keeps everything: the same address, the same people and notebooks.

**If something fails on Cloudflare but worked locally:** the Free plan gives each request about 10 ms
of processing time, which your computer does not enforce. In the Cloudflare dashboard, open
`openote-server`, then **Logs**, and look for "Exceeded CPU". Send me what you find.

## Taking it down

In the Cloudflare dashboard, open **Workers & Pages**, then `openote-server`, then **Settings**, then
**Delete**. This deletes the server and everything on it.
