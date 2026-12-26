// The Notebook actor's tables (server design 02 §4). Additive migrations only.
export const NOTEBOOK_MIGRATIONS: readonly string[] = [
  /* 1 */ `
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
  created_at INTEGER NOT NULL
);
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
CREATE TABLE access (
  person_id TEXT PRIMARY KEY,
  level TEXT NOT NULL CHECK (level IN ('read','write','manage')),
  name TEXT NOT NULL DEFAULT '',
  role TEXT NOT NULL DEFAULT 'member'
);
CREATE TABLE access_device (
  device_id TEXT PRIMARY KEY,
  person_id TEXT NOT NULL
);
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
CREATE TABLE device_doc (
  device_id TEXT PRIMARY KEY,
  doc TEXT NOT NULL,
  pos INTEGER NOT NULL,
  updated_at INTEGER NOT NULL
);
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
`,
  /* 2: resumable uploads (build plan 12 §13, 4c) */ `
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
`,
  /* 3: import and signed requests (build plan 12 §13, 4e) */ `
ALTER TABLE access_device ADD COLUMN public_key TEXT;
ALTER TABLE meta ADD COLUMN import_device TEXT;
CREATE TABLE seen_signature (
  signature TEXT PRIMARY KEY,
  at INTEGER NOT NULL
);
CREATE INDEX seen_signature_at ON seen_signature(at);
`,
  /* 4: files let go (spec 15 §9.4). A row moves here from `file`, and goes when its bytes do. */ `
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
`,  /* 6: a browser is a device that may only read (docs/server/27). The Org actor says which devices are browsers. */ `
ALTER TABLE access_device ADD COLUMN web INTEGER NOT NULL DEFAULT 0;
`,
  /* 7: files kept for a hand-in (feedback design, 25 Dec 2026). The Org actor pins what a member handed in, so the
     member cannot let it go afterwards and the lead can always see what was handed in. */ `
-- additive
CREATE TABLE file_pin (
  file_id TEXT PRIMARY KEY,
  reason TEXT NOT NULL,
  pinned_at INTEGER NOT NULL
);
`,
];
