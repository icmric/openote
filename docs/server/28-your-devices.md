# 28. Your devices

Built 25 December 2026. How a person's own devices come to know each other, get onto the servers the
others are on, and are removed. There is no central account: the devices themselves hold the list.

Status: adding and removing devices is on everywhere. Everything about **other servers** (offers, Join,
Allow, notes from other devices) sits behind `OwnDevicesState.crossServer`, which is off in release
builds until someone outside the project has reviewed the code below.

## 1. The rule

**A device gets onto a server only when a device already on that server says yes.** Nothing secret for
one server ever passes through another. No code for another server is ever sent. Every shortcut that
breaks either sentence is a security hole, however convenient.

## 2. The code

Nine letters and digits in three groups (`K7Q-4XH-9TP`), from the 31-character alphabet of the other
codes (`lib/sync/device_code.dart`): 3 to find the other device, 5 secret, 1 check.

- The old device makes it. **The server only ever gets the first three.** The app never sends the rest,
  not even to ask what a code is.
- The app picks the path from the shape alone. Nine characters go to the pairing below and never to the
  server's code lookup, whatever the server answers. The older `ABCD-EFGH` codes, made by a server,
  keep working, and need their dash typed at eight characters so that an unfinished device code can
  never be mistaken for one.
- 15 minutes, one use, closed after 3 wrong tries. There are 31^5 (28.6 million) secret halves.

## 3. Adding a device

`lib/sync/device_pairing.dart`, over `/api/v1/me/pairings` (old device) and `/api/v1/pair` (new).

1. The old device opens a pairing under the first three characters.
2. Both run SPAKE2 (`lib/sync/spake2.dart`) with the secret half as the password and the server's
   identity key in the transcript. A server or anyone in between learns nothing it can test guesses
   on: one try is one guess, and the third closes the code. Before the code is used, the server at that
   address proves it holds the identity key, by signing its address and a fresh number
   (`ServerAccount.proveServer`, docs/server/05 §8.2a). SPAKE2 here is the variant the Python `spake2`
   package and Magic Wormhole speak: the fixed points and the transcript are not RFC 9382's.
3. Inside the resulting key they swap **cards**: name, platform, device id, a signing key and a sealing
   key.
4. The new device asks *Are you Eric?*, the old one *Is this your device?*.
5. On *It's mine* the old device gives the new device's fresh key a **grant** on the server (`POST
   /me/grants`): this key, from this device, may join as me, once, within a day. The new device joins
   by signing with that key. The code itself never lets anyone in.

A device already on the server (added with an older code) can go through the same steps to become known
to the other. No grant is made then.

`devices.selfAdd` off closes this to everyone but admins, as before. The device limit works as before.

## 4. Other servers

`lib/state/own_devices_state.dart`, over `/api/v1/me/mail`.

- Own devices leave each other messages on every server they share: signed by the sender, sealed to the
  receiver, padded to one size, addressed, numbered, dropped when seen before. The server sees that a
  message passed, not what kind.
- Each tells the others which servers it is on, except those marked *Hide from my other devices*.
- **Join** makes a fresh key for the other server and asks. **Allow** on a device that is on it tells
  *that* server, directly, to grant that key, then answers with the server's address and identity key.
  The server there has to prove it holds that key before the asker joins.
- A question is taken back when it is cancelled or answered elsewhere, and dropped after 14 days.
- **Add** on a device's row skips the question, since the press was made on the device that would be
  asked.
- Nothing is joined by itself, ever. *Not now* on a card keeps the server in *Your devices*.

## 5. Removing

The remover signs the device out of every server it shares with it, directly. That is what cuts it off.
The message to the other devices is a courtesy: a server could withhold it. A server that cannot be
reached is tried again until it answers. Devices the removed one added are offered in the same window.
Before Allow, the asker is checked against the servers' own lists, so a device signed out somewhere
cannot ask its way back in. While one of those servers cannot be reached, Allow waits and says which.
Word of a removal that comes after the device was added again is ignored, and a device's keys are only
ever replaced by adding it with a code, never on another device's word.

## 6. What is kept where

- On each device, in its key store: its signing and sealing keys and the list of own devices. Never on
  a server.
- On a server: pairings (15 minutes), grants (a day) and the mailbox (14 days, capped). Pairings and the
  mailbox stay out of archives, and a restore ends every grant, so an old one cannot come back.

## 7. What it does not do

- A server in the middle can delay or drop messages. It cannot read, change or invent them.
- Notes on a stolen device stay on it, and a thief who gets to it first can remove the other devices.
- Someone can be talked into pressing *It's mine*. The windows warn; they cannot prevent it.
- Notes are not end-to-end encrypted: whoever runs a server can read what is kept on it.

## 8. Tests

`app/test/spake2_test.dart` (against values from an independent implementation), `device_pairing_test.dart`
and `own_devices_test.dart` (against a server that swaps, replays, drops and forges),
`server/packages/core/test/devices.test.ts`, and *your devices:* in `app/test/server_e2e_test.dart`
(the real app and the real server).
