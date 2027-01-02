// Row shapes of the Org actor's tables (02 §2, §3), as the Sql port returns them.
type R = Record<string, string | number | null | Uint8Array | bigint>;

export interface PersonRow extends R {
  id: string;
  name: string;
  role: 'admin' | 'lead' | 'member';
  status: 'pending' | 'active' | 'suspended' | 'erased';
  member_id: string | null;
  email: string | null;
  storage_limit: number | null;
  created_at: number;
  last_seen_at: number | null;
  admin_since: number | null;
  trusted: number;
}

/** A role (docs/server/30-roles.md). `name` null: the app's own word for a built-in one. `can` null: as the settings say. */
export interface RoleRow extends R {
  id: string;
  name: string | null;
  can: string | null;
  created_by: string | null;
  created_at: number;
  updated_at: number;
}

export interface DeviceRow extends R {
  id: string;
  person_id: string;
  public_key: Uint8Array;
  box_key: Uint8Array | null;
  label: string;
  platform: string;
  app_version: string;
  protocol: number;
  created_at: number;
  last_seen_at: number | null;
  revoked_at: number | null;
}

export interface CodeRow extends R {
  id: string;
  scope: 'staff' | 'space' | 'device' | 'admin' | 'notebook';
  space_id: string | null;
  person_id: string | null;
  replaces_device: string | null;
  notebook_id: string | null;
  level: 'read' | 'write' | 'manage' | null;
  mode: 'approve' | 'open' | null;
  short: string;
  token_hash: Uint8Array;
  state: 'active' | 'paused' | 'replaced' | 'used';
  expires_at: number | null;
  created_by: string;
  created_at: number;
  /** 1 for a notebook's discover code: never shown, never typed. */
  discover: number;
  /** A grant (docs/server/28): the one device, by id and key, this lets in. Never shown or typed. */
  bound_device: string | null;
  bound_key: Uint8Array | null;
  /** A share link's passcode: null for none, else which one (a new passcode is the next number). */
  passcode: number | null;
  /** 1 for the app's Open button: lets in a browser that manages the server, and nothing else. */
  panel: number;
}

/** A browser signed in to manage the server (docs/server/31): its device, and how long it lasts. */
export interface PanelRow extends R {
  device_id: string;
  person_id: string;
  created_at: number;
  seen_at: number;
  expires_at: number;
  /** When it ended by itself or signed out; null while open, and when someone removed it. */
  ended_at: number | null;
  /** What signed it in: `code` (one from the app, until it has saved a passkey), a passkey's id, else null. */
  by: string | null;
}

/** A passkey for managing the server in a browser. It works only at the host name it was made for. */
export interface PasskeyRow extends R {
  id: string;
  person_id: string;
  public_key: Uint8Array;
  rp_id: string;
  count: number;
  label: string;
  created_at: number;
  used_at: number;
}

/** A device waiting for its person's next one (docs/server/28). */
export interface PairingRow extends R {
  id: string;
  locator: string;
  person_id: string;
  device_id: string;
  tries: number;
  expires_at: number;
}

export interface PairingTryRow extends R {
  id: string;
  pairing_id: string;
  device_id: string;
  public_key: Uint8Array;
  state: 'open' | 'closed';
  created_at: number;
}

export interface JoinRow extends R {
  id: string;
  code_id: string;
  device_id: string;
  public_key: Uint8Array;
  box_key: Uint8Array | null;
  name: string;
  member_id: string | null;
  email: string | null;
  as_person: string | null;
  replaces_device: string | null;
  platform: string;
  app_version: string;
  state: 'pending' | 'approved' | 'declined' | 'expired' | 'withdrawn';
  created_at: number;
  /** The name the device gave itself; null from older apps. */
  label: string | null;
}

export interface SpaceRow extends R {
  id: string;
  name: string;
  color: string;
  layout: 'class' | 'team' | 'team-private';
  options: string;
  join_mode: 'approve' | 'open';
  join_closes_at: number | null;
  join_limit: number | null;
  state: 'active' | 'archived' | 'deleted';
  collection_id: string | null;
}

export type ProposalRow = {
  id: string;
  target: string;
  new_role: string;
  proposed_by: string;
  created_at: number;
  state: 'open' | 'agreed' | 'declined' | 'withdrawn' | 'expired';
  decided_by: string | null;
  decided_at: number | null;
};
