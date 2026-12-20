# Server work on v1.0.4: handover to the Claude Code project (20 December 2026)

Eric asked on 20 December for Openote work to move from the Claude Duet
threads to his Claude Code project: *"please move everything over to the
project in claude code, hand over the plan and current progress. What follows
should be done there, not here."* This page is the state of the server and
live-sync work as one Duet thread left it, and what Eric has asked for next.

Other Duet threads also changed v1.0.4 in the same days (server updates in
place, admin roles and People, the server window, video through the system
player, release asset order). Their commits are in `git log v1.0.4`; this
page covers only what this thread did, plus Eric's open asks.

## Rules to keep

- Commits are authored by **icmric** with his GitHub noreply address
  (`108448521+icmric@users.noreply.github.com`) and **no co-author line**
  (Eric, 18 December).
- **Never force push or rewrite history without asking Eric right before.**
  The 18 December force push left old history on both his devices; if one is
  ever agreed, remind him to reset each device.
- v1.0.4 is his own dev branch: no PR to main. Pull and rebase before every
  push; several sessions push to it.
- Everything in `CLAUDE.md` (seven languages, word list, guide first, guard
  tests, tests only on copies).

## What is on v1.0.4 from this thread

| Commit | What |
|---|---|
| `15187e8` | Live typing: a server notebook sends while you type (throttled to 0.5 s, not a 2 s debounce restarted on every key); the bridge takes a pace down to 500 ms and never loses a push asked for during one. Cloudflare setup says **API token** (Cloudflare's own word) in all seven languages and the word list. An Add a device code asks for no name (the lookup says who it joins as); *Your name* is filled in from a server already joined, on join and on setup. Pasting a whole copied invite into the address or code box fills both. |
| `b0ee113` | Spec 15 §6.4 and the protocol vectors take the 500 ms pace. |
| `ca58894` | **Other people's carets and pointers** on a server notebook's page (style guide §7m): hello `live: true`; this device sends its caret (box, place in the box, line height) or its pointer (place on the page), at most ten a second, a repeat every 12 s; the server passes optional `bx`, `by`, `h`, `px`, `py` on with the person's `name` (spec 15 §10, server doc 03 §8). Colours are the eight section hues, picked from the name. |
| `808cb66` | **Someone asking to join** a notebook this person shares shows as a card in the alert stack, with Let in and Decline (style guide §7k). The app asks each joined server `GET /api/v1/org/requests` at start and every two minutes. |
| this commit | Eric's 20 December polish: a pointer **glides** between places; while someone writes, their box is **outlined in their colour** and only their caret shows; name tags are **shut by default**, open on hover over the mark or the outlined box, and for 2.5 s when someone starts writing after 20 s; tags open and close with a 180 ms animation. |

The cloud-folder move to a server (`59472a7`, `71839a4`) was built by
another thread, with the confirmation Eric asked for.

Tests: the whole app suite passed on each commit before it was pushed, and
CI passed on Windows, Mac and Linux. New tests: `server_presence_test`,
`presence_layer_test`, `join_ask_test`, presence cases in
`server_bridge_test`, and lookup and presence cases in the server's
`identity.test.ts` and `live.test.ts`. Screenshots: `presence_*`,
`join_ask_*` in `ui_screenshots_test.dart`.

## Not yet checked by hand

- The polished carets and pointers on two real devices (the glide, the box
  outline, the tag on hover and after 20 quiet seconds). Eric tried the
  first version on 20 December and liked the live pointer.
- The join request card with a real second person.
- Pasting a whole invite into the join boxes.
- Exact caret places need an updated server: a server from before
  17 December passes on only the rough `x`/`y` place and sends every 2 s
  until it is updated.
- The design board (the Claude Design artifact "Openote design board") was
  not reachable from the Duet thread, so it does not yet show §7m (carets
  and pointers), the join request card, or the API token wording.

The hand test is the Claude Doc "Openote 1.0.4 hand test"; its server
sections have the steps for all of the above.

## Eric's open asks (20 December), to design and build in Claude Code

His words, then what each needs.

1. **Updating a server is unclear.** *"The update seems to have worked, it is
   a very obtuse and unclear way of doing the update though."* Look at the
   update flow the admin thread built (`2bbef96` and around it) and make it
   plain where to go and what will happen. Ask him which part was unclear if
   it is not obvious.
2. **Keep the Cloudflare API token for a little while.** *"i think its
   reasonable to keep the api key on the device because having to get it
   again every time is a bit of a pain. It should only be kept for a little
   bit though. If the standard is to not store it locally at all and instead
   always just forget it after use then we can do that."* Today the token is
   never kept on the device (word list: *API token*). Decide with him: kept
   in the device's credential store for a short time (for example an hour, or
   until the app closes) and then forgotten, or never kept. Check what the
   update-in-place work now does with the token, since servers update
   themselves with the key they were set up with.
3. **A notebook management section in the app.** *"We need a good notebook
   management section within the app. Design this before implementing."*
   Design first, in the style guide, and show him before building. The
   notebook manager (§7i) and the server window are the starting points.
4. **An elevated role.** *"we have view and edit access at the moment, we
   need some sort of elevated role so that i could share it with myself on
   another device and maintain full admin access to the server from there,
   but give someone else edit access but not let them fiddle with the server.
   Same deal will be needed for schools, like a teacher will need to be able
   to edit stuff, make new notebooks, etc, but they shouldnt be able to mess
   with the server itself. There may be multiple people on the IT team though
   who would all need admin access to the server, same deal with business and
   whatnot too."* Separate *what a person can do to notebooks* (view, edit,
   make notebooks) from *who runs the server* (admin), for all three kinds of
   server, with more than one admin allowed. The admin roles and People work
   another thread pushed (`81c24e0` and around it) is where to start; check
   what it already covers before designing.

## Smaller open items from this thread

- On the server, a device is listed by its platform only ("Windows
  device"). Sending the device's own name at join needs a server database
  change (a migration) and is not built.
- Presence always says `sharing: true`; there is no setting to hide where
  you are. Spec 15 reserves *Follow me* and *Bring everyone here*.
- The join request card polls every two minutes; a live message from the
  server to the owner would be quicker if that ever matters.
- `server_e2e_test.dart` was last run against a local wrangler server on
  17 December (all three passed); it has not been run against the newest
  bundle.
