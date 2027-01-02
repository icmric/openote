// The Notebook actor's tables (server design 02 §4).
//
// Step 1 is the BASELINE: the whole schema as the first public server starts with it (6 earlier steps were
// folded into it before launch). From now on migrations are additive only: never edit a step that has shipped;
// add a new one at the end, starting a step that only adds with the line `-- additive`. The ORDER of the tables
// matters: an archive dumps them in this order, and `batch` must come before `segment` so that a seal while an
// archive is taken loses nothing. See the Org actor's
// schema.ts and docs/server/29-adding-to-the-server.md.
export const NOTEBOOK_MIGRATIONS: readonly string[] = [
  /* 1: the baseline */ `
-- The notebook's own record and the signatures it has seen (docs/server/02 §4)
CREATE TABLE meta (
  notebook_id TEXT PRIMARY KEY,
  kind TEXT NOT NULL,
  last_pos INTEGER NOT NULL DEFAULT 0,
  epoch TEXT NOT NULL,
  acl_version INTEGER NOT NULL DEFAULT 0,
  state TEXT NOT NULL,
  importing INTEGER NOT NULL DEFAULT 0,
  generation INTEGER NOT NULL DEFAULT 0,
  see_each_other INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  import_device TEXT
);

-- The log of edits, kept in segments (docs/server/02 §4.3)
CREATE TABLE log (
  log_id TEXT PRIMARY KEY,
  device_id TEXT NOT NULL,
  person_id TEXT NOT NULL,
  origin TEXT NOT NULL CHECK (origin IN ('live','import','import-copy')),
  last_seq INTEGER NOT NULL DEFAULT 0,
  bytes INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL,
  withdrawn_at INTEGER
);

-- Who may open the notebook and its pages (docs/server/04)
CREATE TABLE access (
  person_id TEXT PRIMARY KEY,
  level TEXT NOT NULL CHECK (level IN ('read','write','manage')),
  name TEXT NOT NULL DEFAULT '',
  role TEXT NOT NULL DEFAULT 'member'
);
CREATE TABLE access_device (
  device_id TEXT PRIMARY KEY,
  person_id TEXT NOT NULL,
  public_key TEXT,
  web INTEGER NOT NULL DEFAULT 0
);

-- The log of edits, kept in segments (docs/server/02 §4.3)
CREATE TABLE batch (
  pos INTEGER PRIMARY KEY,
  log_id TEXT NOT NULL REFERENCES log(log_id),
  first_seq INTEGER NOT NULL,
  last_seq INTEGER NOT NULL,
  codec TEXT NOT NULL,
  key_id TEXT,
  nonce BLOB,
  size INTEGER NOT NULL,
  digest BLOB NOT NULL,
  refs TEXT NOT NULL DEFAULT '[]',
  received_at INTEGER NOT NULL,
  bytes BLOB,
  segment_id TEXT
);
CREATE INDEX batch_log ON batch(log_id, first_seq);
CREATE TABLE segment (
  id TEXT PRIMARY KEY,
  first_pos INTEGER NOT NULL,
  last_pos INTEGER NOT NULL,
  size INTEGER NOT NULL,
  created_at INTEGER NOT NULL
);

-- Who may open the notebook and its pages (docs/server/04)
CREATE TABLE device_doc (
  device_id TEXT PRIMARY KEY,
  doc TEXT NOT NULL,
  pos INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);

-- Files, uploads in parts, and files kept for a hand-in (ADR-0007; docs/server/02 §4.4)
CREATE TABLE file (
  id TEXT PRIMARY KEY,
  kind TEXT NOT NULL CHECK (kind IN ('blob','media')),
  mime TEXT NOT NULL,
  size INTEGER NOT NULL,
  state TEXT NOT NULL CHECK (state IN ('uploading','ready')),
  uploaded_by TEXT NOT NULL,
  upload_id TEXT,
  parts INTEGER NOT NULL DEFAULT 0,
  created_at INTEGER NOT NULL
);
CREATE TABLE file_ref (
  file_id TEXT NOT NULL,
  log_id TEXT NOT NULL,
  PRIMARY KEY (file_id, log_id)
);
CREATE TABLE upload (
  id TEXT PRIMARY KEY,
  file_id TEXT NOT NULL,
  size INTEGER NOT NULL,
  mime TEXT NOT NULL,
  person_id TEXT NOT NULL,
  created_at INTEGER NOT NULL
);
CREATE TABLE upload_part (
  upload_id TEXT NOT NULL,
  n INTEGER NOT NULL,
  size INTEGER NOT NULL,
  PRIMARY KEY (upload_id, n)
);

-- The notebook's own record and the signatures it has seen (docs/server/02 §4)
CREATE TABLE seen_signature (
  signature TEXT PRIMARY KEY,
  at INTEGER NOT NULL
);
CREATE INDEX seen_signature_at ON seen_signature(at);

-- Files, uploads in parts, and files kept for a hand-in (ADR-0007; docs/server/02 §4.4)
CREATE TABLE file_let_go (
  id TEXT PRIMARY KEY,
  kind TEXT NOT NULL,
  mime TEXT NOT NULL,
  size INTEGER NOT NULL,
  uploaded_by TEXT NOT NULL,
  created_at INTEGER NOT NULL,
  let_go_at INTEGER NOT NULL
);
CREATE INDEX file_let_go_at ON file_let_go(let_go_at);
CREATE TABLE file_pin (
  file_id TEXT PRIMARY KEY,
  reason TEXT NOT NULL,
  pinned_at INTEGER NOT NULL
);
`,
  /* 2: an imported log known to have every edit from its first, so a push need not read through it again */ `
-- additive
ALTER TABLE log ADD COLUMN whole INTEGER NOT NULL DEFAULT 0;
`,
];
