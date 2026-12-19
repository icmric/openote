// What this server build is and speaks (spec 15 §2.3, §15).
export const SERVER_VERSION = '0.2.0';
export const PROTOCOL_MIN = 1;
export const PROTOCOL_MAX = 1;
export const MIN_APP = '1.1.0';
export const FEATURES = ['spaces', 'personal', 'deviceCodes', 'updates', 'discover'] as const;
