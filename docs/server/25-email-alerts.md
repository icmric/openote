# 25. Email alerts

*(Built 24 December 2026. The owner asked for emails to admins when a server is attacked, without a
central mail server that he or anyone else has to run.)*

The server sends through a mailbox its owner already has, over SMTP, on Docker and Cloudflare alike.
It is optional and off until an admin sets it up.

## What is sent

| Event | Log entry | When |
|---|---|---|
| A network, a device or the whole server is blocked for wrong codes | `join.blocked` | At once, then gathered for an hour |
| The recovery code is used | `org.recovery` | At once |
| Someone becomes an admin | `person.role` to `admin` | At once |

An email says what was tried, from where, until when it is blocked, and which codes let people in
without approval. It is plain text, in the language of the app that set it up, with times in the
server's time zone.

**No flood.** After an email, blocks are gathered for an hour into the next one, and at most 50 wait.
Only the last two events skip the hour: an outsider cannot cause them over and over.

**When it cannot be sent** it is tried again after 5 minutes, doubling to 12 hours, and dropped after 3
days. The window says so, and the app's own card and Activity have it either way.

## Setting it up

Activity, then **Email alerts**. Gmail, iCloud, Yahoo and Fastmail need an address and an app password;
any other address is also asked for its mail server and user name. The app does not guess a mail server,
because the password would be sent to it. **Save and test** sends a test email first, and nothing is kept
unless the mail server took it.

Many Outlook and Microsoft 365 mailboxes no longer take a password from another program. Use a different
mailbox to send from; the alerts can still go to an Outlook address.

## Routes (admins)

- `GET /api/v1/org/mail`: `{"configured": false}`, or `address`, `host`, `port`, `user`, `to` and `last`
  (`at`, `ok`, `error`). Never the password.
- `PUT /api/v1/org/mail`: `{address, host, port, user, secret?, to, lang}`. Up to 5 recipients. A refusal
  is `bad_request` with `field` and `why` (`refused`, `unreachable`, `insecure`, `recipient`, `port`,
  `bad_answer`).
- `DELETE /api/v1/org/mail`: turns it off and forgets the password.

A new admin's `PUT` and `DELETE` wait for approval (23). Both are logged (`mail.set`, `mail.off`).

## Safety

- **Always encrypted before the password is sent:** TLS from the start on 465, STARTTLS on 587 and 2525,
  with the certificate checked. Anything received before the encryption ends the attempt.
- **Not a way into the network:** only those ports, never a private address. Docker checks the address a
  name really points at as it connects; Cloudflare refuses private addresses itself.
  `OPENOTE_OFFSITE_PRIVATE=1` allows a mail server on the owner's own network.
- **The password cannot be taken by changing the server:** it may be left out only while server, port
  and user name stay the same.
- **Names cannot forge an email:** addresses are checked, the subject and body are encoded, and names are
  cut to one short line with nothing a mail program would turn into a link.
- The password is kept in the server's database and is in its backups, but not in an archive.

## In the code

`core/src/mail/`: `smtp.ts` (the conversation), `alerts.ts` (what, when, settings), `words.ts` (seven
languages). A host gives the core `dial` (`ports.ts`): `host-node/src/dial.ts`,
`host-cloudflare/src/dial.ts`. Sending happens in the alarm, so no request waits for a mail server.
