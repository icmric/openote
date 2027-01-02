// The Org actor's tables (server design 02 §2, §3).
//
// Step 1 is the BASELINE: the whole schema as the first public server starts with it. Before the first
// launch the steps this replaced (24 of them, written as the design grew) were folded into it, because no
// server had been public and a step that a public server has run can never be changed. From now on:
//   - Migrations are additive only. Never edit a step that has shipped; add a new one at the end.
//   - Start a step that only adds (a table, an index or a nullable column) with the line `-- additive`. The
//     database records which steps were additive, so an older build that a failed update goes back to
//     (docs/server/20-updates.md) can still open a database that a newer build moved on.
//   - A change an older build would get wrong (a new CHECK, a rebuilt table) needs no marker.
//   - The ORDER of the tables below matters: an archive dumps them in this order and puts them back in it.
//     A table that another points at comes first, and a table that a seal can change while an archive is taken
//     (segment) comes after the table that names it (batch). Add new tables at the end (in a new step).
//   - Add the test for it beside the others in test/ and run `npm run bundle` (the app carries the server).
// docs/server/29-adding-to-the-server.md says the same with an example.
export const ORG_MIGRATIONS: readonly string[] = [
  /* 1: the baseline */ `
-- The organisation, its people and their devices (docs/server/02 §2, 28)
CREATE TABLE setting (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL,
  updated_by TEXT,
  updated_at INTEGER NOT NULL
);
CREATE TABLE person (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  role TEXT NOT NULL CHECK (role IN ('admin','lead','member')),
  status TEXT NOT NULL CHECK (status IN ('pending','active','suspended','erased')),
  member_id TEXT UNIQUE,
  email TEXT,
  storage_limit INTEGER,
  created_at INTEGER NOT NULL,
  approved_by TEXT,
  approved_at INTEGER,
  last_seen_at INTEGER,
  updated_at INTEGER NOT NULL,
  admin_since INTEGER,
  trusted INTEGER NOT NULL DEFAULT 0
);
CREATE TABLE device (
  id TEXT PRIMARY KEY,
  person_id TEXT NOT NULL REFERENCES person(id),
  public_key BLOB NOT NULL,
  box_key BLOB,
  label TEXT NOT NULL,
  platform TEXT NOT NULL,
  app_version TEXT NOT NULL,
  protocol INTEGER NOT NULL,
  created_at INTEGER NOT NULL,
  last_seen_at INTEGER,
  revoked_at INTEGER,
  revoked_by TEXT,
  updated_at INTEGER NOT NULL
);
CREATE INDEX device_person ON device(person_id);

-- Teams, notebooks and who may open them (docs/server/02, 04; collections: 26 Dec design)
CREATE TABLE space (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  color TEXT NOT NULL,
  layout TEXT NOT NULL,
  join_mode TEXT NOT NULL CHECK (join_mode IN ('approve','open')),
  join_closes_at INTEGER,
  join_limit INTEGER,
  options TEXT NOT NULL DEFAULT '{}',
  state TEXT NOT NULL CHECK (state IN ('active','archived','deleted')),
  deleted_at INTEGER,
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  collection_id TEXT
);
CREATE TABLE space_member (
  space_id TEXT NOT NULL REFERENCES space(id),
  person_id TEXT NOT NULL REFERENCES person(id),
  space_role TEXT NOT NULL CHECK (space_role IN ('lead','member')),
  nickname TEXT,
  added_by TEXT NOT NULL,
  added_at INTEGER NOT NULL,
  ended_at INTEGER,
  PRIMARY KEY (space_id, person_id, added_at)
);
CREATE INDEX space_member_person ON space_member(person_id);

-- The organisation, its people and their devices (docs/server/02 §2, 28)
CREATE TABLE roster (
  member_id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  imported_at INTEGER NOT NULL
);

-- Teams, notebooks and who may open them (docs/server/02, 04; collections: 26 Dec design)
CREATE TABLE notebook (
  id TEXT PRIMARY KEY,
  title TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('material','shared','part','group','personal')),
  space_id TEXT,
  owner_id TEXT,
  state TEXT NOT NULL CHECK (state IN ('active','paused','archived','deleted')),
  deleted_at INTEGER,
  bytes INTEGER NOT NULL DEFAULT 0,
  access_version INTEGER NOT NULL DEFAULT 0,
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL,
  access_pushed INTEGER NOT NULL DEFAULT 0,
  web_view INTEGER NOT NULL DEFAULT 0,
  collection_id TEXT,
  purpose TEXT
);
CREATE INDEX notebook_space ON notebook(space_id);
CREATE TABLE access_grant (
  notebook_id TEXT NOT NULL REFERENCES notebook(id),
  subject TEXT NOT NULL,
  level TEXT NOT NULL CHECK (level IN ('read','write','manage')),
  granted_by TEXT NOT NULL,
  granted_at INTEGER NOT NULL,
  PRIMARY KEY (notebook_id, subject)
);
CREATE INDEX access_grant_subject ON access_grant(subject);
CREATE TABLE usage (
  person_id TEXT NOT NULL,
  notebook_id TEXT NOT NULL,
  log_bytes INTEGER NOT NULL,
  file_bytes INTEGER NOT NULL,
  PRIMARY KEY (person_id, notebook_id)
);

-- The server itself: updates, copies kept elsewhere, and email to admins (docs/server/20, 25)
CREATE TABLE release_event (
  id INTEGER PRIMARY KEY,
  at INTEGER NOT NULL,
  kind TEXT NOT NULL,
  version TEXT,
  urgent INTEGER NOT NULL DEFAULT 0,
  detail TEXT
);
CREATE TABLE backup_event (
  id INTEGER PRIMARY KEY,
  at INTEGER NOT NULL,
  ok INTEGER NOT NULL,
  path TEXT,
  bytes INTEGER,
  detail TEXT
);

-- Admins: a second admin agrees, new admins ask first, and the admin log (docs/server/23)
CREATE TABLE audit (
  id INTEGER PRIMARY KEY,
  at INTEGER NOT NULL,
  actor TEXT,
  device TEXT,
  action TEXT NOT NULL,
  target TEXT NOT NULL,
  detail TEXT NOT NULL DEFAULT '{}',
  prev TEXT,
  hash TEXT
);
CREATE INDEX audit_at ON audit(at);

-- Short-lived security records (build plan 12 §9)
CREATE TABLE challenge (
  nonce TEXT PRIMARY KEY,
  device_id TEXT NOT NULL,
  expires_at INTEGER NOT NULL
);
CREATE TABLE seen_signature (
  signature TEXT PRIMARY KEY,
  at INTEGER NOT NULL
);
CREATE INDEX seen_signature_at ON seen_signature(at);
CREATE TABLE rate_limit (
  key TEXT PRIMARY KEY,
  window_start INTEGER NOT NULL,
  count INTEGER NOT NULL
);
CREATE TABLE secret_hash (
  name TEXT PRIMARY KEY,
  hash BLOB NOT NULL,
  updated_at INTEGER NOT NULL
);

-- The server itself: updates, copies kept elsewhere, and email to admins (docs/server/20, 25)
CREATE TABLE server_update (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  phase TEXT NOT NULL CHECK (phase IN ('idle','queued','downloading','installing','done','failed','rolled_back')),
  from_version TEXT,
  to_version TEXT,
  by_person TEXT,
  previous TEXT,
  backup TEXT,
  error TEXT,
  started_at INTEGER,
  finished_at INTEGER,
  available TEXT,
  checked_at INTEGER,
  next_check INTEGER
);

-- Joining: share codes and the requests made with them (docs/server/14 §3)
CREATE TABLE code (
  id TEXT PRIMARY KEY,
  scope TEXT NOT NULL CHECK (scope IN ('staff','space','device','admin','notebook')),
  space_id TEXT,
  person_id TEXT,
  replaces_device TEXT,
  notebook_id TEXT,
  level TEXT CHECK (level IS NULL OR level IN ('read','write','manage')),
  mode TEXT CHECK (mode IS NULL OR mode IN ('approve','open')),
  short TEXT NOT NULL UNIQUE,
  token_hash BLOB NOT NULL UNIQUE,
  state TEXT NOT NULL CHECK (state IN ('active','paused','replaced','used')),
  expires_at INTEGER,
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  discover INTEGER NOT NULL DEFAULT 0,
  bound_device TEXT,
  bound_key BLOB
);
CREATE INDEX code_bound ON code(bound_device);
CREATE INDEX code_notebook ON code(notebook_id);
CREATE TABLE join_request (
  id TEXT PRIMARY KEY,
  code_id TEXT NOT NULL REFERENCES code(id),
  device_id TEXT NOT NULL,
  public_key BLOB NOT NULL,
  box_key BLOB,
  name TEXT NOT NULL,
  member_id TEXT,
  email TEXT,
  as_person TEXT,
  replaces_device TEXT,
  platform TEXT NOT NULL,
  app_version TEXT NOT NULL,
  state TEXT NOT NULL CHECK (state IN ('pending','approved','declined','expired','withdrawn')),
  decided_by TEXT,
  decided_at INTEGER,
  created_at INTEGER NOT NULL,
  label TEXT
);
CREATE INDEX join_request_device ON join_request(device_id);

-- Admins: a second admin agrees, new admins ask first, and the admin log (docs/server/23)
CREATE TABLE admin_proposal (
  id TEXT PRIMARY KEY,
  target TEXT NOT NULL,
  new_role TEXT NOT NULL,
  proposed_by TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  state TEXT NOT NULL DEFAULT 'open' CHECK (state IN ('open','agreed','declined','withdrawn','expired')),
  decided_by TEXT,
  decided_at INTEGER
);

-- Signing in with an account: Google, Microsoft, an organisation's own (docs/server/22)
CREATE TABLE signin_config (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  provider TEXT NOT NULL CHECK (provider IN ('google','microsoft')),
  tenant TEXT NOT NULL DEFAULT '',
  client_id TEXT NOT NULL,
  client_secret TEXT NOT NULL,
  domains TEXT NOT NULL DEFAULT '[]',
  required INTEGER NOT NULL DEFAULT 0,
  updated_by TEXT,
  updated_at INTEGER NOT NULL
);

-- The organisation, its people and their devices (docs/server/02 §2, 28)
CREATE TABLE identity (
  provider TEXT NOT NULL,
  subject TEXT NOT NULL,
  person_id TEXT NOT NULL REFERENCES person(id),
  email TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (provider, subject)
);
CREATE INDEX identity_person ON identity(person_id);

-- Short-lived security records (build plan 12 §9)
CREATE TABLE signin_attempt (
  id TEXT PRIMARY KEY,
  state TEXT NOT NULL UNIQUE,
  purpose TEXT NOT NULL CHECK (purpose IN ('in','link')),
  device_id TEXT NOT NULL,
  public_key BLOB NOT NULL,
  platform TEXT NOT NULL DEFAULT '',
  label TEXT,
  person_id TEXT,
  nonce TEXT NOT NULL,
  verifier TEXT NOT NULL,
  port INTEGER,
  secret_hash TEXT,
  status TEXT NOT NULL DEFAULT 'waiting' CHECK (status IN ('waiting','verified','done','failed','used')),
  claims TEXT,
  reason TEXT,
  code TEXT,
  as_name TEXT,
  created_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL
);

-- The server itself: updates, copies kept elsewhere, and email to admins (docs/server/20, 25)
CREATE TABLE offsite (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  kind TEXT NOT NULL CHECK (kind IN ('s3','webdav')),
  url TEXT NOT NULL,
  bucket TEXT NOT NULL DEFAULT '',
  region TEXT NOT NULL DEFAULT '',
  path TEXT NOT NULL DEFAULT '',
  user TEXT NOT NULL,
  secret TEXT NOT NULL,
  archive_key TEXT NOT NULL,
  keep INTEGER NOT NULL DEFAULT 7,
  last_at INTEGER,
  last_ok INTEGER,
  last_error TEXT,
  last_pages INTEGER,
  run_set TEXT,
  run_cursor TEXT,
  run_pages INTEGER NOT NULL DEFAULT 0,
  run_started INTEGER,
  fails INTEGER NOT NULL DEFAULT 0,
  updated_by TEXT,
  updated_at INTEGER NOT NULL
);

-- Admins: a second admin agrees, new admins ask first, and the admin log (docs/server/23)
CREATE TABLE admin_request (
  id TEXT PRIMARY KEY,
  by_person TEXT NOT NULL,
  by_device TEXT NOT NULL,
  route TEXT NOT NULL,
  method TEXT NOT NULL,
  path TEXT NOT NULL,
  query TEXT NOT NULL DEFAULT '',
  body BLOB,
  label TEXT NOT NULL,
  target TEXT NOT NULL DEFAULT '',
  created_at INTEGER NOT NULL,
  state TEXT NOT NULL DEFAULT 'open' CHECK (state IN ('open','done','failed','declined','withdrawn','expired')),
  decided_by TEXT,
  decided_at INTEGER,
  result INTEGER
);
CREATE INDEX admin_request_state ON admin_request(state, created_at);

-- The server itself: updates, copies kept elsewhere, and email to admins (docs/server/20, 25)
CREATE TABLE mail (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  host TEXT NOT NULL,
  port INTEGER NOT NULL,
  user TEXT NOT NULL,
  secret TEXT NOT NULL,
  from_addr TEXT NOT NULL,
  to_addrs TEXT NOT NULL,
  lang TEXT NOT NULL,
  next_at INTEGER NOT NULL DEFAULT 0,
  fails INTEGER NOT NULL DEFAULT 0,
  last_at INTEGER,
  last_ok INTEGER,
  last_error TEXT,
  updated_by TEXT,
  updated_at INTEGER NOT NULL
);
CREATE TABLE mail_queue (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  at INTEGER NOT NULL,
  action TEXT NOT NULL,
  target TEXT NOT NULL,
  detail TEXT NOT NULL,
  actor TEXT
);
CREATE TABLE copy_place (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  kind TEXT NOT NULL,
  tag TEXT NOT NULL,
  url TEXT NOT NULL DEFAULT '',
  bucket TEXT NOT NULL DEFAULT '',
  region TEXT NOT NULL DEFAULT '',
  path TEXT NOT NULL DEFAULT '',
  user TEXT NOT NULL DEFAULT '',
  secret TEXT NOT NULL,
  account TEXT NOT NULL DEFAULT '',
  archive_key TEXT NOT NULL,
  keep INTEGER NOT NULL DEFAULT 7,
  last_at INTEGER,
  last_ok INTEGER,
  last_error TEXT,
  last_pages INTEGER,
  run_set TEXT,
  run_cursor TEXT,
  run_pages INTEGER NOT NULL DEFAULT 0,
  run_started INTEGER,
  fails INTEGER NOT NULL DEFAULT 0,
  tries INTEGER NOT NULL DEFAULT 0,
  next_at INTEGER NOT NULL DEFAULT 0,
  tidy INTEGER NOT NULL DEFAULT 0,
  known TEXT NOT NULL DEFAULT '[]',
  memory TEXT NOT NULL DEFAULT '{}',
  updated_by TEXT,
  updated_at INTEGER NOT NULL
);
CREATE TABLE copy_signin (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  kind TEXT NOT NULL,
  device_code TEXT NOT NULL,
  user_code TEXT NOT NULL,
  url TEXT NOT NULL,
  interval_ms INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  next_at INTEGER NOT NULL,
  archive_key TEXT NOT NULL,
  keep INTEGER NOT NULL,
  person_id TEXT NOT NULL
);

-- The organisation, its people and their devices (docs/server/02 §2, 28)
CREATE TABLE org (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('organisation','personal')),
  time_zone TEXT NOT NULL,
  locale TEXT NOT NULL,
  region TEXT,
  state TEXT NOT NULL DEFAULT 'active' CHECK (state IN ('setup','active','moving','moved')),
  moved_to TEXT,
  generation INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

-- A person's own devices: pairing and the messages between them (docs/server/28)
CREATE TABLE pairing (
  id TEXT PRIMARY KEY,
  locator TEXT NOT NULL UNIQUE,
  person_id TEXT NOT NULL,
  device_id TEXT NOT NULL,
  tries INTEGER NOT NULL DEFAULT 0,
  expires_at INTEGER NOT NULL
);
CREATE TABLE pairing_try (
  id TEXT PRIMARY KEY,
  pairing_id TEXT NOT NULL,
  device_id TEXT NOT NULL,
  public_key BLOB NOT NULL,
  state TEXT NOT NULL CHECK (state IN ('open','closed')),
  created_at INTEGER NOT NULL
);
CREATE INDEX pairing_try_device ON pairing_try(device_id);
CREATE INDEX pairing_try_pairing ON pairing_try(pairing_id);
CREATE TABLE pairing_message (
  try_id TEXT NOT NULL,
  n INTEGER NOT NULL,
  side TEXT NOT NULL CHECK (side IN ('old','new')),
  body TEXT NOT NULL,
  PRIMARY KEY (try_id, n)
);
CREATE TABLE device_mail (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  to_device TEXT NOT NULL,
  from_device TEXT NOT NULL,
  body TEXT NOT NULL,
  created_at INTEGER NOT NULL
);
CREATE INDEX device_mail_to ON device_mail(to_device);

-- Teams, notebooks and who may open them (docs/server/02, 04; collections: 26 Dec design)
CREATE TABLE collection (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  parent_id TEXT,
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

-- Class features. Parked: the routes are off in releases (docs/planning/class-features-parked.md)
CREATE TABLE handout (
  id TEXT PRIMARY KEY,
  space_id TEXT NOT NULL,
  notebook_id TEXT NOT NULL,
  page_id TEXT NOT NULL,
  title TEXT NOT NULL,
  audience TEXT,
  hand_in INTEGER NOT NULL DEFAULT 1,
  lock_on_hand_in INTEGER NOT NULL DEFAULT 0,
  version INTEGER NOT NULL DEFAULT 1,
  state TEXT NOT NULL DEFAULT 'active',
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
CREATE INDEX handout_space ON handout(space_id);
CREATE TABLE handout_copy (
  handout_id TEXT NOT NULL,
  person_id TEXT NOT NULL,
  state TEXT NOT NULL CHECK (state IN ('collected','working','handed_in','changed','returned')),
  version INTEGER NOT NULL,
  page_id TEXT,
  updated_at INTEGER NOT NULL, snapshot TEXT,
  PRIMARY KEY (handout_id, person_id)
);

-- Signing in with an account: Google, Microsoft, an organisation's own (docs/server/22)
CREATE TABLE signin_org (
  provider TEXT NOT NULL CHECK (provider IN ('microsoft')),
  tenant TEXT NOT NULL,
  label TEXT NOT NULL DEFAULT '',
  added_by TEXT,
  added_at INTEGER NOT NULL,
  PRIMARY KEY (provider, tenant)
);
CREATE TABLE signin_custom (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  issuer TEXT NOT NULL,
  client_id TEXT NOT NULL,
  label TEXT NOT NULL DEFAULT '',
  domains TEXT NOT NULL DEFAULT '[]',
  updated_by TEXT,
  updated_at INTEGER NOT NULL
);

-- Class features. Parked: the routes are off in releases (docs/planning/class-features-parked.md)
CREATE TABLE held_work (
  notebook_id TEXT PRIMARY KEY REFERENCES notebook(id),
  space_id TEXT NOT NULL,
  label TEXT NOT NULL,
  person_id TEXT,
  matched_by TEXT,
  matched_at INTEGER,
  collected_at INTEGER,
  collected_part TEXT,
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL
);
CREATE INDEX held_work_space ON held_work(space_id);
CREATE TABLE layout_preset (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('notebook','team')),
  sections TEXT NOT NULL,
  owner_id TEXT,
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL
);
CREATE TABLE handout_submission (
  handout_id TEXT NOT NULL,
  person_id TEXT NOT NULL,
  n INTEGER NOT NULL,
  notebook_id TEXT NOT NULL,
  file_id TEXT NOT NULL,
  size INTEGER NOT NULL,
  at INTEGER NOT NULL,
  PRIMARY KEY (handout_id, person_id, n)
);
`,
  /* 2: a share link can need a passcode (docs/server/27). NULL: none. 1 and up: which one, so a new passcode
     is the next number. The passcode itself is not stored; it is worked out from the organisation key. */ `
-- additive
ALTER TABLE code ADD COLUMN passcode INTEGER;
`,
  /* 3: roles an organisation makes itself (docs/server/30-roles.md). `person.role` stays: it says who is an admin, and
     what an older build or app takes everyone else for. No foreign key to `collection`, so a build from before this
     step can still delete one. */ `
-- additive
CREATE TABLE role (
  id TEXT PRIMARY KEY,
  name TEXT,
  can TEXT,
  created_by TEXT,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
CREATE TABLE role_person (
  person_id TEXT NOT NULL REFERENCES person(id),
  role_id TEXT NOT NULL REFERENCES role(id),
  base TEXT NOT NULL,
  given_by TEXT,
  given_at INTEGER NOT NULL,
  PRIMARY KEY (person_id, role_id)
);
CREATE INDEX role_person_role ON role_person(role_id);
CREATE TABLE role_collection (
  collection_id TEXT NOT NULL,
  role_id TEXT NOT NULL REFERENCES role(id),
  level TEXT NOT NULL CHECK (level IN ('read','write')),
  given_by TEXT NOT NULL,
  given_at INTEGER NOT NULL,
  PRIMARY KEY (collection_id, role_id)
);
CREATE INDEX role_collection_role ON role_collection(role_id);
CREATE TABLE role_agreed (
  notebook_id TEXT NOT NULL REFERENCES notebook(id),
  role_id TEXT NOT NULL REFERENCES role(id),
  level TEXT NOT NULL CHECK (level IN ('read','write')),
  agreed_by TEXT NOT NULL,
  agreed_at INTEGER NOT NULL,
  PRIMARY KEY (notebook_id, role_id)
);
CREATE TABLE role_domain (
  domain TEXT PRIMARY KEY,
  role_id TEXT NOT NULL REFERENCES role(id),
  added_by TEXT NOT NULL,
  added_at INTEGER NOT NULL
);
CREATE INDEX notebook_collection ON notebook(collection_id);
CREATE INDEX space_collection ON space(collection_id);
  `,
  /* 4: browsers that manage the server (docs/server/31). Each is also a device; a row here is what makes it one
     that manages, never one that reads notebooks. Rows stay, so the log can say "in a browser". */ `
-- additive
CREATE TABLE panel (
  device_id TEXT PRIMARY KEY REFERENCES device(id),
  person_id TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  seen_at INTEGER NOT NULL,
  expires_at INTEGER NOT NULL,
  ended_at INTEGER,
  by TEXT
);
CREATE INDEX panel_person ON panel(person_id);
ALTER TABLE code ADD COLUMN panel INTEGER NOT NULL DEFAULT 0;
CREATE TABLE passkey (
  id TEXT PRIMARY KEY,
  person_id TEXT NOT NULL REFERENCES person(id),
  public_key BLOB NOT NULL,
  rp_id TEXT NOT NULL,
  count INTEGER NOT NULL,
  label TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  used_at INTEGER NOT NULL
);
CREATE INDEX passkey_person ON passkey(person_id);
CREATE TABLE passkey_ask (
  nonce TEXT PRIMARY KEY,
  device_id TEXT NOT NULL,
  purpose TEXT NOT NULL,
  expires_at INTEGER NOT NULL
);
`,
  /* 5: finds without reading a whole table what is asked every minute or two: what one notebook uses (each one being
     written in reports it), whether joining was blocked (an admin's app) and who waits to join (every app) */ `
-- additive
CREATE INDEX usage_notebook ON usage(notebook_id);
CREATE INDEX audit_action ON audit(action, id);
CREATE INDEX join_request_state ON join_request(state, created_at);
`,
];
