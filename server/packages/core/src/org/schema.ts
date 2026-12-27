// The Org actor's tables (server design 02 §2, §3). Migrations are additive only; never edit a
// shipped step, add a new one.
export const ORG_MIGRATIONS: readonly string[] = [
  /* 1 */ `
CREATE TABLE org (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('school','business')),
  time_zone TEXT NOT NULL,
  locale TEXT NOT NULL,
  region TEXT,
  state TEXT NOT NULL DEFAULT 'active' CHECK (state IN ('setup','active','moving','moved')),
  moved_to TEXT,
  generation INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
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
  updated_at INTEGER NOT NULL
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
  updated_at INTEGER NOT NULL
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
CREATE TABLE code (
  id TEXT PRIMARY KEY,
  scope TEXT NOT NULL CHECK (scope IN ('staff','space','device','admin')),
  space_id TEXT,
  person_id TEXT,
  replaces_device TEXT,
  short TEXT NOT NULL UNIQUE,
  token_hash BLOB NOT NULL UNIQUE,
  state TEXT NOT NULL CHECK (state IN ('active','paused','replaced','used')),
  expires_at INTEGER,
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL
);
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
  created_at INTEGER NOT NULL
);
CREATE INDEX join_request_device ON join_request(device_id);
CREATE TABLE roster (
  member_id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  imported_at INTEGER NOT NULL
);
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
  updated_at INTEGER NOT NULL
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
CREATE TABLE usage (
  person_id TEXT NOT NULL,
  notebook_id TEXT NOT NULL,
  log_bytes INTEGER NOT NULL,
  file_bytes INTEGER NOT NULL,
  PRIMARY KEY (person_id, notebook_id)
);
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
CREATE TABLE audit (
  id INTEGER PRIMARY KEY,
  at INTEGER NOT NULL,
  actor TEXT,
  device TEXT,
  action TEXT NOT NULL,
  target TEXT NOT NULL,
  detail TEXT NOT NULL DEFAULT '{}'
);
CREATE INDEX audit_at ON audit(at);
`,
  /* 2: short-lived security records (build plan 12 §9) */ `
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
`,
  /* 3: access copies sent (build plan 12 §10) */ `
ALTER TABLE notebook ADD COLUMN access_pushed INTEGER NOT NULL DEFAULT 0;
CREATE INDEX access_grant_subject ON access_grant(subject);
`,
  /* 4: Personal servers and notebook share codes (docs/server/14 §3.1, §3.2). A CHECK can
     only change by rebuilding its table. The code table is a parent of join_request, and SQLite counts a
     dropped parent's children as broken even when the table comes straight back, so the child is
     set aside first and put back after. */ `
CREATE TABLE org_v4 (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  kind TEXT NOT NULL CHECK (kind IN ('school','business','personal')),
  time_zone TEXT NOT NULL,
  locale TEXT NOT NULL,
  region TEXT,
  state TEXT NOT NULL DEFAULT 'active' CHECK (state IN ('setup','active','moving','moved')),
  moved_to TEXT,
  generation INTEGER NOT NULL DEFAULT 1,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
INSERT INTO org_v4 SELECT id, name, kind, time_zone, locale, region, state, moved_to, generation, created_at, updated_at FROM org;
DROP TABLE org;
ALTER TABLE org_v4 RENAME TO org;

CREATE TABLE join_request_v4_aside AS SELECT * FROM join_request;
DROP TABLE join_request;

CREATE TABLE code_v4 (
  id TEXT PRIMARY KEY,
  scope TEXT NOT NULL CHECK (scope IN ('staff','space','device','admin','notebook')),
  space_id TEXT,
  person_id TEXT,
  replaces_device TEXT,
  notebook_id TEXT,
  level TEXT CHECK (level IS NULL OR level IN ('read','write')),
  mode TEXT CHECK (mode IS NULL OR mode IN ('approve','open')),
  short TEXT NOT NULL UNIQUE,
  token_hash BLOB NOT NULL UNIQUE,
  state TEXT NOT NULL CHECK (state IN ('active','paused','replaced','used')),
  expires_at INTEGER,
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL
);
INSERT INTO code_v4 (id, scope, space_id, person_id, replaces_device, short, token_hash, state, expires_at, created_by, created_at)
  SELECT id, scope, space_id, person_id, replaces_device, short, token_hash, state, expires_at, created_by, created_at FROM code;
DROP TABLE code;
ALTER TABLE code_v4 RENAME TO code;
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
  created_at INTEGER NOT NULL
);
INSERT INTO join_request SELECT * FROM join_request_v4_aside;
DROP TABLE join_request_v4_aside;
CREATE INDEX join_request_device ON join_request(device_id);
`,
  /* 5: the server's own updates (docs/server/20-updates.md). One row: where the last update got to. */ `-- additive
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
`,
  /* 6: a notebook anyone on the server can find (owner, 19 Dec 2026). Its "discover code" is an
     ordinary notebook code that is never shown and only used through POST /notebooks/:id/join. */ `-- additive
ALTER TABLE code ADD COLUMN discover INTEGER NOT NULL DEFAULT 0;
`,
  /* 7: the name a device gives itself when it asks to join, shown in Your devices. */ `-- additive
ALTER TABLE join_request ADD COLUMN label TEXT;
`,
  /* 8: *Can manage* on a share code (owner, 20 Dec 2026): the CHECK on the code's level gains 'manage'.
     Rebuilt the way migration 4 did it: the child set aside, the parent rebuilt, the child put back. */ `
CREATE TABLE join_request_v8_aside AS SELECT * FROM join_request;
DROP TABLE join_request;

CREATE TABLE code_v8 (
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
  discover INTEGER NOT NULL DEFAULT 0
);
INSERT INTO code_v8 (id, scope, space_id, person_id, replaces_device, notebook_id, level, mode, short, token_hash, state, expires_at, created_by, created_at, discover)
  SELECT id, scope, space_id, person_id, replaces_device, notebook_id, level, mode, short, token_hash, state, expires_at, created_by, created_at, discover FROM code;
DROP TABLE code;
ALTER TABLE code_v8 RENAME TO code;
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
INSERT INTO join_request (id, code_id, device_id, public_key, box_key, name, member_id, email, as_person, replaces_device, platform, app_version, state, decided_by, decided_at, created_at, label)
  SELECT id, code_id, device_id, public_key, box_key, name, member_id, email, as_person, replaces_device, platform, app_version, state, decided_by, decided_at, created_at, label FROM join_request_v8_aside;
DROP TABLE join_request_v8_aside;
CREATE INDEX join_request_device ON join_request(device_id);
`,
  /* 9: a second admin agrees to making or removing an admin when there are two or more (owner, 20 Dec 2026). */ `-- additive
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
`,
  /* 10: sign in with Google or Microsoft (docs/server/21-setup-joining-admin-plan.md, S-S1 to S-S3). One row of
        settings, the accounts people have linked, and the sign-ins in progress. */ `-- additive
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
CREATE TABLE identity (
  provider TEXT NOT NULL,
  subject TEXT NOT NULL,
  person_id TEXT NOT NULL REFERENCES person(id),
  email TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  PRIMARY KEY (provider, subject)
);
CREATE INDEX identity_person ON identity(person_id);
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
`,
  /* 11: a copy of the server kept somewhere else, S3-compatible or WebDAV (docs/server/05 §8c). One row; the
        credentials and the archive key are never sent back out. */ `-- additive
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
`,
  /* 12: a newly added admin asks an established admin before the big actions (docs/server/23), and the
        audit log is chained so that a change or a cut shows (each entry holds the hash of the one before). */ `-- additive
ALTER TABLE person ADD COLUMN admin_since INTEGER;
ALTER TABLE person ADD COLUMN trusted INTEGER NOT NULL DEFAULT 0;
ALTER TABLE audit ADD COLUMN prev TEXT;
ALTER TABLE audit ADD COLUMN hash TEXT;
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
`,
  /* 13: emails to the admins through the owner's own mailbox (docs/server/25). One row of settings; the
        password is never sent back out, and neither table is in an archive. */ `-- additive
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
`,
  /* 14: the copy kept somewhere else, again: Google Drive and OneDrive too, and it picks up where it left
        off. Takes over from `offsite`, which an older build still finds, empty. Neither table is in an archive. */ `-- additive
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
INSERT INTO copy_place (id, kind, tag, url, bucket, region, path, user, secret, archive_key, keep, updated_by, updated_at)
  SELECT 1, kind, lower(hex(randomblob(3))), url, bucket, region, path, user, secret, archive_key, keep, updated_by, updated_at FROM offsite;
DELETE FROM offsite;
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
`,
  /* 15: one kind of server besides "Personal": an organisation (Eric, 24 Dec 2026). A school or business server keeps
     exactly what it had: what its old kind chose for itself is written down as settings first, so nothing changes.
     The CHECK on the kind changes by rebuilding the table, as in migration 4. */ `
INSERT OR IGNORE INTO setting (key, value, updated_by, updated_at)
  SELECT k.key, k.value, NULL, 0 FROM (
    SELECT 'spaces.membersSeeEachOther' AS key, 'true' AS value
    UNION ALL SELECT 'spaces.cursors', '"everyone"'
    UNION ALL SELECT 'spaces.submitting', 'false'
    UNION ALL SELECT 'personal.membersMayShare', 'true'
    UNION ALL SELECT 'links.allowed', 'true'
  ) k WHERE (SELECT kind FROM org LIMIT 1) = 'business';
INSERT OR IGNORE INTO setting (key, value, updated_by, updated_at)
  SELECT 'storage.limit.member', '1000000000', NULL, 0 WHERE (SELECT kind FROM org LIMIT 1) = 'school';

CREATE TABLE org_v15 (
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
INSERT INTO org_v15 SELECT id, name, CASE WHEN kind = 'personal' THEN 'personal' ELSE 'organisation' END, time_zone, locale, region, state, moved_to, generation, created_at, updated_at FROM org;
DROP TABLE org;
ALTER TABLE org_v15 RENAME TO org;
`,
  /* 16: a notebook can be read in a web browser (docs/server/27). Off until its manager turns it on. */ `
ALTER TABLE notebook ADD COLUMN web_view INTEGER NOT NULL DEFAULT 0;
`,
  /* 17: a person's own devices (docs/server/28). `pairing` is a device waiting for the person's next one;
     its tries and messages go with it. `device_mail` is what a person's devices leave for each other: the
     server cannot read it. A code with `bound_key` lets in that one device and is never typed. */ `
-- additive
ALTER TABLE code ADD COLUMN bound_device TEXT;
ALTER TABLE code ADD COLUMN bound_key BLOB;
CREATE INDEX code_bound ON code(bound_device);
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
CREATE INDEX pairing_try_pairing ON pairing_try(pairing_id);
CREATE INDEX pairing_try_device ON pairing_try(device_id);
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
`,
  /* 18: collections (Eric, 25 Dec 2026): a named group of notebooks and teams on an organisation's server, up to
     two levels deep. It only organises; it never decides who can see a notebook. A notebook or a team is in one
     collection or none. */ `
-- additive
CREATE TABLE collection (
  id TEXT PRIMARY KEY,
  name TEXT NOT NULL,
  parent_id TEXT,
  created_by TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
ALTER TABLE notebook ADD COLUMN collection_id TEXT;
ALTER TABLE space ADD COLUMN collection_id TEXT;
`,  /* 20: hand-outs (Eric, 25 Dec 2026): a team lead hands out a page of the team's material; each member's own
     device makes its own copy in My work and reports how it is going. The server only keeps this record. */
`
-- additive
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
  updated_at INTEGER NOT NULL,
  PRIMARY KEY (handout_id, person_id)
);
`,
  /* 19: sign in with an account Openote is already registered with (docs/server/ sign-in with existing accounts, 25 Dec
     2026). The organisations whose people may join by signing in, with no approval step. A Microsoft organisation is
     its directory (tenant) id. */ `
-- additive
CREATE TABLE signin_org (
  provider TEXT NOT NULL CHECK (provider IN ('microsoft')),
  tenant TEXT NOT NULL,
  label TEXT NOT NULL DEFAULT '',
  added_by TEXT,
  added_at INTEGER NOT NULL,
  PRIMARY KEY (provider, tenant)
);
`,
  /* 21: an organisation's own sign-in (Okta, Keycloak, a university's), named by its address (Eric, 25 Dec 2026). One
     row. Its people join as members when the signed token's email is in `domains`. */ `
-- additive
CREATE TABLE signin_custom (
  id INTEGER PRIMARY KEY CHECK (id = 1),
  issuer TEXT NOT NULL,
  client_id TEXT NOT NULL,
  label TEXT NOT NULL DEFAULT '',
  domains TEXT NOT NULL DEFAULT '[]',
  updated_by TEXT,
  updated_at INTEGER NOT NULL
);
`,  /* 22: what a copy looked like when it was handed in (Eric, 25 Dec 2026: what is done after hand-in shows
     differently): each block's id with a short fingerprint, so a lead's review can mark what was added or changed. */
`
-- additive
ALTER TABLE handout_copy ADD COLUMN snapshot TEXT;
`,
  /* 24: held student work, and ready-made layouts people add (Eric, 26 Dec 2026). A student's imported work waits in a
     leads-only group notebook until a lead confirms who they are. A layout with no owner is for everybody. Positional: renumber when merged in order. */ `
-- additive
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
`,
  /* 26: leads read a member's own pages (Eric, 25 Dec 2026: feedback goes in its own layer; writing to a member's page is
     a permission, `permissions.lead.editMemberPages`, off by default). Rows are left as they are (access.ts caps a lead's
     level on a member's notebook by the permission, so an older row can never open more). This only bumps the access
     copy of every member's own notebook so each is sent again with the new level. Nothing is dropped or rewritten.
     (This was 23 before layouts took 24. Positional: it sits after 24, and the find-a-person work takes the next place after it.) */
`
-- additive
UPDATE notebook SET access_version = access_version + 1 WHERE kind = 'part';
-- What each hand-in held (feedback design): the page as handed in, a file in the member's own notebook that the
-- server keeps (pins) so it cannot be let go or replaced. A hand-in again makes the next one; none is overwritten.
-- What a notebook is for when its kind is not enough: 'feedback' (a member's returned feedback, marks and decisions)
-- or 'drafts' (a team's feedback not yet sent). Null for every other notebook.
ALTER TABLE notebook ADD COLUMN purpose TEXT;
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
  /* 27: a person sends a page of their own to a reviewer (Eric, 25 Dec 2026: the same system for a business as for a class).
     It is a hand-out for one person with no template behind it: `reviewer` is the lead who may see and decide it.
     Null for every ordinary hand-out. */
`
-- additive
ALTER TABLE handout ADD COLUMN reviewer TEXT;
`,
];
