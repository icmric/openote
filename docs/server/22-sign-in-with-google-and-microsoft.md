# Sign in with Google or Microsoft

Built 22 Dec 2026 (plan 21, story S-S1 to S-S3). The device key is still how every request is proved.
This adds a second way to **get a device in**: a person signs in on a new device with a Google or
Microsoft account instead of typing a code.

## How it works (one paragraph)

The server is the one that talks to Google or Microsoft, so there is one address to register per
server (`https://<server>/auth/callback`) and the app needs no redirect address of its own, which is
also why it works the same on Android. The app asks the server to start (signed by the device key),
opens the address it is given in the browser, and asks the server how it is going. When the person
agrees at Google or Microsoft, the server checks the id_token itself (signature from the provider's
published keys, issuer, audience, expiry, nonce, verified email, allowed domain), then shows **which
device is asking and which account is signing it in**, with *Let it in* and *Cancel*. Only on *Let it in*
does the server make a one-use device code for that person and hand it to the device that asked. The
app then joins with it exactly as for *Add one of my devices*. An admin who signs in this way is an admin
on that device, because they are the same person.

## The sign-in ends on the device that began it

Without this, anyone could start a sign-in on their own device, send the provider link to someone, and be
signed in as them when that person pressed *Let it in*. So the app listens on its own loopback address
(127.0.0.1, a port it picks, RFC 8252) and tells the server the port when it starts. After *Let it in*, the
server sends **that browser** to the loopback address with a one-time secret, and releases the device code
only to a poll that shows the secret. A link opened on any other device sends that device's browser to its
own loopback, where nothing is listening, so the sender never gets the secret. The app passes the browser
on to the server's `/auth/done` page. It needs no installed link handler, so it works the same on Windows,
Mac, Linux and Android. Known limit: the browser and Openote must be on the same device, so signing in
through a phone's browser for a desktop app is not possible (use *Add one of my devices* instead).

## Who gets in

- An account **already linked** to a person signs in as that person. A person links their own account
  in the server window under *Account sign-in* (a signed-in device, so nobody can link for someone else).
- An account **not linked** gets a new member account only when the server has **allowed email domains**
  and the account's email is in one. With no domains named (a *Just me* server) nothing is created: only
  linked accounts get in.
- **Required** (switch): a new person can no longer join with a plain code. They sign in first. People
  already on the server, and codes made for a person (Add one of my devices), are not affected.
- Admin and device codes, the recovery code, and the device key keep working whatever is set.

## What is stored

On the server only: the provider, tenant (Microsoft), client ID, **client secret**, domains, the
required switch, and which account (provider and its stable `sub`) belongs to which person. The secret
is written and never read back by any route; it is in the server's database and so in its backups.
In progress sign-ins live ten minutes and are deleted after an hour.

## What can go wrong, and what the person sees

`wrong_domain`, `no_account`, `not_verified` (Google says the email is not verified), `taken` (linking an
account that belongs to someone else), `cancelled`, `expired`, `provider` (anything wrong with the
answer). Each has its own words in the app, in all seven languages. The browser page says only that it
worked or did not; the reason goes to the app.

## What Eric registers

### Google (once per server address)

1. Open **console.cloud.google.com** and pick or make a project.
2. **APIs & Services, OAuth consent screen.** Name it *Openote*. For a school or business on Google
   Workspace choose **Internal**, so only its own accounts can sign in. For one person's own server
   choose **External**; it can stay in *Testing* with yourself added as a test user.
3. **Credentials, Create credentials, OAuth client ID.** Type **Web application**. Under *Authorised
   redirect URIs* add `https://<your server address>/auth/callback` (Openote shows it, with Copy).
4. Copy the **Client ID** and **Client secret**.

### Microsoft (once per server address)

1. Open **entra.microsoft.com, Identity, App registrations, New registration.** Name it *Openote*.
2. **Supported account types:** *Accounts in this organizational directory only.*
3. **Redirect URI:** platform *Web*, `https://<your server address>/auth/callback`.
4. On the Overview page copy the **Application (client) ID** and the **Directory (tenant) ID**.
5. **Certificates & secrets, New client secret.** Copy the **Value** straight away (not the ID). It
   expires (up to 24 months): when it does, make a new one and paste it in again.

### In Openote

Settings, Servers, the server, **Account sign-in** (admins only for this part). Choose Google or
Microsoft, paste the Client ID and Client secret (Microsoft also: the Directory ID in *Microsoft
directory*), type the email domains that may sign in, and Save. Switch *New people must sign in this
way* on only after you have signed in once yourself on another device.

If the server's address changes, the redirect address changes too: register the new one.

## Hand test list (needs real Google and Microsoft accounts)

1. Connect Google, link your own account on device A, then sign in on device B with *Sign in with Google*.
2. Same with a Microsoft account of a school or business directory.
3. A Google account outside the domains: refused with the right words.
4. Required on: a new person with only a class code is told to sign in first.
5. Android: the browser opens, and Openote picks up the answer when you come back.
