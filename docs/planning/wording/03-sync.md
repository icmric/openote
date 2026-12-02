# 3. Sync: review sheet

Agreed by the owner and applied in all seven languages, 27 November 2026.
Everything went in as proposed except:

- **Q1**: as recommended. The bar names the place; its new tooltip counts the
  devices.
- **#16** is *cut*. It sat under #18 to #21 in the same window and said the same
  thing, so each of those now ends with the reason: *so your notes open faster
  and without a connection*.
- **#18 to #21** name each app's own menu on this system, taken from that app's
  help pages in all seven languages: Windows and Mac differ for Google Drive,
  iCloud and, in German and Italian, OneDrive. Linux and any other system get
  *In {service}, keep the notebook folder available offline*, with no menu name.
- **#89** (the *Same* entry) is **That name is already in use. Choose another.**
- **#39 to #53** are in as proposed, to be looked at again with the Android
  work.
- **The save indicator** beside the place now says **Changes saved**, not
  *Saved on this device*, which read as a contradiction next to a cloud's name.

*merge* means two entries become one. *cut* means it goes.

**Not in this sheet:** tidy up, free up space, videos, leftover files, storage
updates and save failures (section 4).

## One question

**Q1.** The button in the bottom bar says **2 devices** once a second device has
used the notebook, so you can no longer see where it syncs. Recommendation:
always show the place (**Google Drive**), and put the device count in its
tooltip. That also follows the "no counts on buttons" rule.

## Status: the bottom bar and the dot

All written only in English today.

| # | Now | Proposed |
|---|---|---|
| 1 | Sync… (not synced) | **This device only** |
| 2 | {count} devices | The place, such as **Google Drive** (Q1) |
| 3 | Syncing | **Synced** |
| 4 | Syncing through {where} — this notebook lives in a folder your cloud keeps in step | **Synced with {where}** |
| 5 | Syncing to {where} — pushed a minute after you stop typing, and again when you close Openote / Pushed to {where} a minute after you stop typing, and again when you close Openote. | **Synced with {where} a minute after you stop typing** (*merge*) |
| 6 | · {count} devices using it / {count} devices have edited it in the last month — changes arrive automatically. | **{count} devices edited it in the last month** (*merge*) |
| 7 | Open this notebook on another device to sync it. | **Open it on another device to sync** |
| 8 | Backed up to {count} places, but not syncing — copies are made on a schedule, not as you type | **Backed up, but not synced** |
| 9 | On this device only — not synced or backed up anywhere / Only on this device. Put it in a folder your cloud already syncs. | **This device only. Put it in a cloud folder to use it on your other devices.** (*merge*) |
| 10 | {count} backup destinations. | **Also copied to {count} places** |
| 11 | Already up to date. / Up to date / Synced | **Up to date.** (*merge*) |
| 12 | Pulled {count} changes / Synced — brought in {count} changes | **Received {count} changes.** (*merge*) |

## Moving a notebook to a cloud folder

| # | Now | Proposed |
|---|---|---|
| 13 | No cloud folders found. Install your cloud app (Drive, OneDrive, iCloud, Dropbox…) or pick any folder below. | **No cloud folders found. Install a cloud app, such as Google Drive or OneDrive, or choose Other folder.** |
| 14 | Moved — one thing left to do | **One more step** |
| 15 | Your notebook is in {folder} now, and your other devices can pick it up from the same folder. | **Your notebook is now in {folder}.** |
| 16 | Openote cannot change that setting for you — it belongs to {folder}, not to Openote. Without it, your notes may not open when you are offline. | **Change this in {folder}. Without it, your notes may not open offline.** |
| 17 | Notebook moved to {path}. Open Openote on your other device and add it from the same folder. | **Notebook moved to {path}. Open it from there on your other devices.** |
| 18 | Google Drive mounts files on demand. Turn on "Available offline" for the notebook folder so your notes work without a connection. | **In Google Drive, turn on “Available offline” for the notebook folder, so your notes open without a connection.** |
| 19 | OneDrive Files On-Demand can leave files as placeholders. Right-click the notebook folder ▸ "Always keep on this device". | **Right-click the notebook folder ▸ “Always keep on this device”, so your notes open without a connection.** |
| 20 | iCloud may evict files it thinks are unused. If a notebook seems empty after a while, open its folder in Finder to fetch it back. | **iCloud may remove files you haven’t used. If a notebook looks empty, open its folder in Finder to download it.** |
| 21 | If you use Dropbox Smart Sync, set the notebook folder to "Local". | Same, with curly quotes |
| 22 | Good choice for self-hosting — this stays entirely on devices you control. | *cut*. Openote can't know this for a Nextcloud someone else runs |

## A notebook already in a cloud folder

| # | Now | Proposed |
|---|---|---|
| 23 | In your {folder} folder | **In {folder}** |
| 24 | {count} devices have edited this notebook in the last month. | **{count} devices edited it in the last month.** (*merge* with #6) |
| 25 | No other device has picked it up yet — install Openote there and open it from the same folder. | **To use it on another device, open it there from the same folder.** |
| 26 | Move elsewhere / Move it somewhere else | **Move elsewhere** (*merge*) |
| 27 | Couldn't open {path} | **Couldn’t open {path}.** |
| 28 | Only part of this notebook is in {folder}, so it isn't syncing. Move it to another folder to fix this. | **Only part of this notebook is in {folder}, so it isn’t syncing. Move it to another folder.** |
| 29 | This notebook keeps a working file in {folder} | **The working file is in {folder}** |
| 30 | Openote uses that file to open this notebook quickly. It is not the notes themselves, and it should stay on this device: while {folder} is copying it, Openote may be writing to it, and that can damage the notebook. Moving it out changes nothing you can see. Your notes stay in {folder} and keep syncing to your other devices exactly as they do now. | **Syncing this file can damage the notebook. Moving it to this device is safe, and your notes keep syncing.** |
| 31 | Move the working file out of {folder} | **Move working file** |
| 32 | Done — the working file is back on this device, and your notes are still syncing. | **Moved the working file to this device.** |
| 33 | Open containing folder | **Open folder** (*merge*) |
| 34 | not created yet | **Not created yet** |

## Mirrors and backups

| # | Now | Proposed |
|---|---|---|
| 35 | Openote only writes to these; it never reads them back. | **Openote never reads these back.** |
| 36 | Add mirror… / Add backup… | **Add mirror** / **Add backup** |
| 37 | Couldn't reach this the last time it tried: {reason} | **The last copy failed. {reason}** |
| 38 | {bad} of {total} couldn't be reached — see the list above. | **Couldn’t copy to {bad} of {total} places. See the list above.** |

## Google Drive on a phone or tablet

| # | Now | Proposed |
|---|---|---|
| 39 | Keep this notebook in Google Drive | **Keep in Google Drive** |
| 40 | Choose a folder in your Google Drive and tap "Use this folder". Openote makes a folder for this notebook inside it and keeps it up to date, so you can open it on your other devices. No sign-in. | **Choose a folder in Google Drive and tap “Use this folder”. You can then open the notebook on your other devices. No sign-in needed.** |
| 41 | Choose a Drive folder | **Choose folder** (*merge*) |
| 42 | Done. This notebook is in your Google Drive and will keep itself up to date. | **Added to Google Drive.** |
| 43 | Could not open the folder picker on this phone. | **Couldn’t open the folder picker.** |
| 44 | Your changes are safe on this phone. They will be sent as soon as Drive can be reached. / Your changes are saved on this phone. They could not be sent to the Drive folder just now (no connection, or the folder is not reachable), and will be sent when it can be reached. | **Your changes are safe on this device. They’ll be sent when Drive can be reached.** (*merge*) |
| 45 | Everything on this phone is in Drive. Checked {when}. | **Up to date. Checked {when}.** |
| 46 | To open it on another device: open the notebook list there and choose Open. Openote finds it in your Google Drive folder. | **To open it on another device, use Open from folder there.** |
| 47 | Check Drive now | **Check now** |
| 48 | Open the notebook you want to keep in Drive first. | **Open this notebook first.** |
| 49 | Saving your changes… / Looking at the folder… / Making the notebook folder… | **Saving changes…** / **Checking folder…** / **Creating folder…** |
| 50 | Sending the notes… / Sending pictures… {done} of {total} | **Sending notes…** / **Sending picture {done} of {total}…** |
| 51 | That folder is already a notebook. Choose the folder it sits in, or a different one. | **That folder is a notebook. Choose the folder it’s in, or another one.** |
| 52 | That folder already has too many notebooks with this name. Choose another folder. | **That folder has too many notebooks with this name. Choose another one.** |
| 53 | Could not put the notebook in that folder. Check that this phone is online and that you allowed access, then try again. | **Couldn’t add the notebook to that folder. Check you’re online and allowed access, then try again.** |

## Getting changes (in Settings)

| # | Now | Proposed |
|---|---|---|
| 54 | Pull changes automatically | **Get changes automatically** |
| 55 | Watches for other devices' changes and folds them in. (under the switch) | **Brings in changes from your other devices** (tooltip) |
| 56 | Watching this notebook. Nothing has arrived yet. | **No changes yet.** |
| 57 | Watching this notebook. Last change seen {when}. Last pull {when} ({count} changes). | **Last change {when}.** The rest is *cut* |
| 58 | Not watching: the change log is turned off in this build / pulling changes automatically is switched off, below / no notebook is open | **Not watching for changes.** (*merge*) |
| 59 | Not watching: this notebook has no change log yet / this notebook has no changes folder yet; it appears on the first save | **Watching starts after the first save.** (*merge*) |
| 60 | Not watching: the folder could not be watched. | **Couldn’t watch the folder for changes.** |
| 61 | What should other people call this device? | **Device name** |
| 62 | Changes you make are shown against this name, so everyone sharing the notebook can see it. | **People who share a notebook see this name beside your changes.** |
| 63 | Openote couldn't save that name. Your notes are unaffected. | **Couldn’t save that name.** |
| 64 | Windows PC / Linux PC / Android phone (names a device starts with, English only) | **Windows device** / **Linux device** / **Android device**, in your language. Mac, iPhone or iPad and Another device stay |

## Git (under Advanced)

| # | Now | Proposed |
|---|---|---|
| 65 | Pushes your notes to a git repository as you work. | **Sends your notes to a git repository as you work.** |
| 66 | Git is not installed on this device, so this is not available here. Installing it from git-scm.com is all that is needed. (and a shorter copy) | **Install git from git-scm.com to use this.** (*merge*) |
| 67 | or use a repository you already have | **or use your own** |
| 68 | Leave empty to keep a history on this device only | **Leave empty to keep history on this device only** |
| 69 | Using this device's usual key / Use another key… / Change… / Go back to the usual key | **Usual key** / **Choose key** / **Change** / **Use the usual key** |
| 70 | Only needed if these notes live on a server you sign in to as a different user from the rest of your work. | **Only needed if this server uses a different key.** |
| 71 | That is the public half of a key. Choose the file with the same name but no “.pub” on the end. | **That’s a public key. Choose the file without “.pub” at the end.** |
| 72 | Signed in to GitHub as {login}. Openote keeps the token in this device's own password storage and sends it only to GitHub — it is never written into a plain file, the notebook, or its repository. | **Signed in as {login}. The token stays in this device’s password storage and is only sent to GitHub.** |
| 73 | Openote never asks for your password: it runs the git already on this device and uses whatever sign-in you have set up for it. If a push needs credentials you have not configured, it will say so here rather than appear to work. | **Openote uses the git sign-in already on this device.** |
| 74 | Openote can create the repository and push to it for you. It needs a token from GitHub first — one page, once. | **Openote can create the repository for you. First, make a token on GitHub.** |
| 75 | Openote couldn't open your browser. Go to {url} and make a token there. | **Couldn’t open your browser. Go to {url} to make a token.** |
| 76 | On the page that just opened, scroll to the bottom and press “Generate token”, then copy it and paste it here. Openote asked for the “repo” permission and nothing else. | **At the bottom of the page, press “Generate token”, then paste the token here. It only asks for “repo” access.** |
| 77 | Paste your token | **Token** |
| 78 | Keep it private | **Private** |
| 79 | ANYONE ON THE INTERNET WILL BE ABLE TO READ THESE NOTES | **Anyone on the internet can read these notes.** (in red) |
| 80 | Create and push | **Create repository** |

## Git messages

All written only in English today.

| # | Now | Proposed |
|---|---|---|
| 81 | Paste the token you copied from GitHub. | **Paste your GitHub token.** |
| 82 | GitHub did not accept that token. Check it was copied whole, and that it has not expired. / That token was not accepted. It may have expired, or been copied incompletely. | **GitHub didn’t accept that token. Check it’s complete and hasn’t expired.** (*merge*) |
| 83 | GitHub accepted the token, but Openote could not keep it. Openote stores the token in your device's own password storage — never in a plain file — and this device's password storage did not take it. (Linux: installing the "libsecret-tools" package usually fixes this.) | **Couldn’t save the token in this device’s password storage, so you’re not signed in.** (Linux: **Installing “libsecret-tools” usually fixes this.**) |
| 84 | That token does not have permission to create repositories. It needs the "repo" scope. | **That token can’t create repositories. It needs “repo” access.** |
| 85 | Connect a GitHub account first. / Open a notebook first. | **Connect GitHub first.** / **Open a notebook first.** |
| 86 | Creating the repository… / Pushing to {name}… / Pushed to {name} | **Creating repository…** / **Sending to {name}…** / **Sent to {name}.** |
| 87 | Created {name}, but the first push failed: {reason} | **Created {name}, but couldn’t send your notes. Press Sync now. {reason}** |
| 88 | Could not create the repository: {reason} | **Couldn’t create the repository. {reason}** |
| 89 | You already have a repository with that name. | Same |
| 90 | Could not reach GitHub. {reason} / GitHub sent a reply I could not read / GitHub refused those details: {reason} / GitHub said {code}: {reason} | **Couldn’t reach GitHub. {reason}** / **Couldn’t read GitHub’s reply.** / **GitHub refused those details. {reason}** / **GitHub error {code}. {reason}** |
| 91 | Could not sync: {reason} | **Couldn’t sync. {reason}** |
| 92 | GitHub rejected this device's access key — it may have expired, or not have permission for this notebook. Open Sync and connect GitHub again with a fresh token. | **GitHub rejected this device’s token. Connect GitHub again in Notebooks ▸ Advanced.** |
| 93 | Anyone can read this notebook, but sending changes needs your GitHub access key on THIS device too. Open Sync, press Connect GitHub, and sync again. | **To send changes, connect GitHub on this device in Notebooks ▸ Advanced.** |

## Open from git

All written only in English today.

| # | Now | Proposed |
|---|---|---|
| 94 | Open a notebook from a git address | **Open from git** |
| 95 | Paste the address of a repository holding an Openote notebook. It is copied to this device and kept in step from then on — this machine writes its own file, so the two can never overwrite each other. | **Paste the address of an Openote notebook’s repository. It’s kept synced from then on.** |
| 96 | Signed in to GitHub as {login}, so private repositories on that account work too. / A private repository needs a connected GitHub account — that is under Sync, on any notebook. | **Signed in as {login}.** / **For a private repository, first connect GitHub in Notebooks ▸ Advanced.** |
| 97 | Opened {title}. | **Opened “{title}”.** (*merge*) |
| 98 | Fetching… / Reading the notes… / Opening… | **Downloading…** / **Reading notes…** / **Opening notebook…** (*merge*) |
| 99 | Paste the address of the repository. | **Paste a repository address.** |
| 100 | That repository does not look like an Openote notebook — there is no ops folder in it. | **That repository isn’t an Openote notebook.** |
| 101 | That repository needs a sign-in. Connect your GitHub account above and try again. | **That repository needs a sign-in. Connect GitHub, then try again.** |
| 102 | No repository at that address — or it is private and this account cannot see it. Check the address, and that you are signed in to the right account. | **Couldn’t find that repository. Check the address and the account you’re signed in to.** |
| 103 | Could not reach that address. Check your connection. / Could not fetch it: {reason} | **Couldn’t reach that address. Check your connection.** / **Couldn’t download it. {reason}** |

## Also in the same change

- The sidebar-style dot with a word beside it is no longer used anywhere in the
  app. It is removed, with its words.
- A git failure is shown in red by what happened, not by the message starting
  with "Could not", which would stop working once translated.
- The description Openote gives a new GitHub repository becomes **Openote
  notebook: {title}**, in your language.
- Technical lines (the notes under *Details (advanced)*, git's own error text
  and commit messages) stay in English.

## Staying as they are

Open folder · Got it · Use · Starting… · Working… · Not on Drive yet · In Google
Drive · Checking Drive… · Sync here · Back up here · Mirror here · Mirror ·
Backup · keeps {count} · Stop copying here · Copy now · Copied to {count} places.
· the two mirror and backup tooltips · Backups · Measuring… · this device · Sync
with git · Sync now · Syncing… · Remote address · Put this notebook on GitHub ·
Connect GitHub · Connect · Checking… · Repository name · Repository address ·
Only you can see it · Sign out · This notebook is already in Google Drive. · Open
this notebook to set up git. · Your own server and its line about Syncthing,
Nextcloud and rsync
