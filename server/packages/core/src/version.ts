// What this server build is and speaks (spec 15 §2.3, §15).
// 1.0.0 at launch (owner, 19 Dec 2026). It moves on its own, not with the app's version. The
// servers before it (0.1.0, and 0.2.0 on v1.0.4) are older to every comparison here.
// 1.1.0: locked backups and restore from the app, the organisation archive, change of address,
// sign-in with Google or Microsoft, the second-admin rule, fully saved writes.
// 1.1.1: going back to an earlier time and copies kept elsewhere, new admins ask first, the admin log,
// and letting go of replaced file versions.
// 1.1.2: a recovery that can be asked again when its answer was lost (the app brings the new code).
// 1.1.3: the sharing answer says whether the server carries the web viewer, and says who shared a
// notebook; people already on the server can be found and added to a notebook.
// 1.1.4: a share link can end (a time or a date) and can need a passcode.
// 1.1.5: roles an organisation makes itself, what each opens, and the role an email address gives.
// 1.1.6: managing the server in a browser, with passkeys.
// ANY change to the server's code needs a new version before it is released: a server cannot tell
// that code is newer when the number is the same. tools/fingerprint.mjs records each release, and
// test/release-version.test.ts fails if a released version's code changed.
export const SERVER_VERSION = '1.1.6';
export const PROTOCOL_MIN = 1;
export const PROTOCOL_MAX = 1;
export const MIN_APP = '1.1.0';
export const FEATURES = ['spaces', 'personal', 'deviceCodes', 'updates', 'discover', 'ownDevices', 'roles'] as const;
