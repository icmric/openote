// What this server build is and speaks (spec 15 §2.3, §15).
// 1.0.0 at launch (owner, 19 Dec 2026). It moves on its own, not with the app's version. The
// servers before it (0.1.0, and 0.2.0 on v1.0.4) are older to every comparison here.
export const SERVER_VERSION = '1.0.0';
export const PROTOCOL_MIN = 1;
export const PROTOCOL_MAX = 1;
export const MIN_APP = '1.1.0';
export const FEATURES = ['spaces', 'personal', 'deviceCodes', 'updates', 'discover'] as const;
