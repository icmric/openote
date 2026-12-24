// How Openote is known to Google and Microsoft when a server puts copies of itself in someone's Drive or
// OneDrive (docs/server/05 §8c). One registration each, for every Openote server; a kind with none here is not
// offered. A server owner can use a registration of their own instead (the host's settings).
//
// These are not secrets: the sign-in is the kind for devices with no browser, whose client id and secret ship
// inside the program. What protects a person's files is that they approve it themselves, and that it reaches
// only the files Openote made.
export type DriveKind = 'google' | 'microsoft';
export interface DriveApp {
  id: string;
  /** Google gives one with a device client; Microsoft has none. */
  secret?: string;
}
export type DriveApps = Partial<Record<DriveKind, DriveApp>>;

const BUILT_IN: DriveApps = {};

/** The registration for a kind: the host's own, or the one built in. */
export const appFor = (kind: DriveKind, own: DriveApps | undefined): DriveApp | null => {
  const app = own?.[kind] ?? BUILT_IN[kind];
  return app?.id ? app : null;
};

/** Reads a host's settings: Google as `id secret` (Google gives both), Microsoft as the id alone. */
export function driveAppsFrom(google: string | undefined, microsoft: string | undefined): DriveApps {
  const [id, secret] = (google ?? '').trim().split(/\s+/);
  const ms = (microsoft ?? '').trim();
  return { ...(id ? { google: { id, ...(secret ? { secret } : {}) } } : {}), ...(ms ? { microsoft: { id: ms } } : {}) };
}
