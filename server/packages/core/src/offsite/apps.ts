// How Openote is known to Google and Microsoft when a server puts copies of itself in someone's Drive or
// OneDrive (docs/server/05 §8c). One registration each, for every Openote server; a kind with none here is not
// offered. A server owner can use a registration of their own instead (the host's settings).
//
// Only what has no secret may be built in: Microsoft's id. Google's client has a secret, and Google's rules
// forbid putting its client details in a public repository, so a Google registration is always the host's own setting.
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
