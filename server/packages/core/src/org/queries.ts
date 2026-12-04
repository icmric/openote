// Every query the Org actor runs. Constants only; never built from strings (lint rule).
export const Q = {
  // Organisation and settings
  orgGet: 'SELECT * FROM org LIMIT 1',
  orgInsertSetup: "INSERT INTO org (id, name, kind, time_zone, locale, state, created_at, updated_at) VALUES (?, ?, ?, ?, ?, 'setup', ?, ?)",
  orgFinishSetup: "UPDATE org SET name = ?, kind = ?, time_zone = ?, locale = ?, state = 'active', updated_at = ? WHERE state = 'setup'",
  orgBumpGeneration: 'UPDATE org SET generation = generation + 1, updated_at = ?',
  settingGet: 'SELECT value FROM setting WHERE key = ?',
  settingPut: 'INSERT INTO setting (key, value, updated_by, updated_at) VALUES (?, ?, ?, ?) ON CONFLICT (key) DO UPDATE SET value = excluded.value, updated_by = excluded.updated_by, updated_at = excluded.updated_at',

  // People
  personGet: 'SELECT * FROM person WHERE id = ?',
  personByMemberId: 'SELECT * FROM person WHERE member_id = ?',
  personInsert: 'INSERT INTO person (id, name, role, status, member_id, email, created_at, approved_by, approved_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
  personSetRole: 'UPDATE person SET role = ?, updated_at = ? WHERE id = ?',
  personSetStatus: 'UPDATE person SET status = ?, updated_at = ? WHERE id = ?',
  personSeen: 'UPDATE person SET last_seen_at = ? WHERE id = ? AND (last_seen_at IS NULL OR last_seen_at < ?)',
  personList: 'SELECT * FROM person WHERE id > ? AND status != ? ORDER BY id LIMIT ?',
  countActiveAdmins: "SELECT COUNT(*) AS n FROM person WHERE role = 'admin' AND status = 'active'",

  // Devices
  deviceGet: 'SELECT * FROM device WHERE id = ?',
  deviceInsert: 'INSERT INTO device (id, person_id, public_key, box_key, label, platform, app_version, protocol, created_at, last_seen_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
  deviceRevoke: 'UPDATE device SET revoked_at = ?, revoked_by = ?, updated_at = ? WHERE id = ? AND revoked_at IS NULL',
  deviceSeen: 'UPDATE device SET last_seen_at = ? WHERE id = ? AND (last_seen_at IS NULL OR last_seen_at < ?)',
  devicesOfPerson: 'SELECT * FROM device WHERE person_id = ? AND revoked_at IS NULL ORDER BY COALESCE(last_seen_at, created_at), created_at',
  devicesOfPersonAll: 'SELECT * FROM device WHERE person_id = ? ORDER BY created_at',

  // Sign-in records
  challengeInsert: 'INSERT INTO challenge (nonce, device_id, expires_at) VALUES (?, ?, ?)',
  challengeTake: 'DELETE FROM challenge WHERE nonce = ? AND device_id = ? AND expires_at > ? RETURNING nonce',
  challengePrune: 'DELETE FROM challenge WHERE expires_at <= ?',
  signatureSeen: 'INSERT INTO seen_signature (signature, at) VALUES (?, ?) ON CONFLICT (signature) DO NOTHING',
  signaturePrune: 'DELETE FROM seen_signature WHERE at < ?',
  rateGet: 'SELECT * FROM rate_limit WHERE key = ?',
  ratePut: 'INSERT INTO rate_limit (key, window_start, count) VALUES (?, ?, ?) ON CONFLICT (key) DO UPDATE SET window_start = excluded.window_start, count = excluded.count',
  ratePrune: 'DELETE FROM rate_limit WHERE window_start < ?',
  secretHashGet: 'SELECT hash FROM secret_hash WHERE name = ?',
  secretHashPut: 'INSERT INTO secret_hash (name, hash, updated_at) VALUES (?, ?, ?) ON CONFLICT (name) DO UPDATE SET hash = excluded.hash, updated_at = excluded.updated_at',

  // Codes
  codeInsert: "INSERT INTO code (id, scope, space_id, person_id, replaces_device, short, token_hash, state, expires_at, created_by, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, 'active', ?, ?, ?)",
  codeByShort: 'SELECT * FROM code WHERE short = ?',
  codeByTokenHash: 'SELECT * FROM code WHERE token_hash = ?',
  codeGet: 'SELECT * FROM code WHERE id = ?',
  codeSetState: 'UPDATE code SET state = ? WHERE id = ?',
  codeActiveStaff: "SELECT * FROM code WHERE scope = 'staff' AND state IN ('active','paused') ORDER BY created_at DESC LIMIT 1",
  codeActiveForSpace: "SELECT * FROM code WHERE scope = 'space' AND space_id = ? AND state IN ('active','paused') ORDER BY created_at DESC LIMIT 1",
  codesVisible: "SELECT * FROM code WHERE scope IN ('staff','space') AND state IN ('active','paused') ORDER BY created_at",
  codePrune: "UPDATE code SET state = 'used' WHERE scope IN ('device','admin') AND state = 'active' AND expires_at <= ?",
  codesOfSpace: "SELECT * FROM code WHERE scope = 'space' AND space_id = ? AND state IN ('active','paused') ORDER BY created_at",

  // Join requests
  joinInsert: 'INSERT INTO join_request (id, code_id, device_id, public_key, box_key, name, member_id, email, as_person, replaces_device, platform, app_version, state, created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
  joinGet: 'SELECT * FROM join_request WHERE id = ?',
  joinLatestForDevice: 'SELECT * FROM join_request WHERE device_id = ? ORDER BY created_at DESC LIMIT 1',
  joinPendingForDeviceAndCode: "SELECT * FROM join_request WHERE device_id = ? AND code_id = ? AND state = 'pending'",
  joinDecide: "UPDATE join_request SET state = ?, decided_by = ?, decided_at = ? WHERE id = ? AND state = 'pending'",
  joinPendingList: "SELECT j.*, c.scope AS code_scope, c.space_id AS code_space FROM join_request j JOIN code c ON c.id = j.code_id WHERE j.state = 'pending' AND j.created_at > ? AND c.scope IN ('staff','space') ORDER BY j.created_at",
  joinExpire: "UPDATE join_request SET state = 'expired', decided_at = ? WHERE state = 'pending' AND created_at <= ?",
  memberIdInRequests: "SELECT id FROM join_request WHERE member_id = ? AND state = 'pending' AND device_id != ?",

  // Spaces (membership only in step 2)
  spaceGet: 'SELECT * FROM space WHERE id = ?',
  spaceLeadNames: "SELECT p.name FROM space_member m JOIN person p ON p.id = m.person_id WHERE m.space_id = ? AND m.space_role = 'lead' AND m.ended_at IS NULL AND p.status = 'active' ORDER BY m.added_at LIMIT 20",
  spaceMemberCount: "SELECT COUNT(*) AS n FROM space_member WHERE space_id = ? AND space_role = 'member' AND ended_at IS NULL",
  spaceMembership: 'SELECT * FROM space_member WHERE space_id = ? AND person_id = ? AND ended_at IS NULL',
  spaceMemberInsert: 'INSERT INTO space_member (space_id, person_id, space_role, added_by, added_at) VALUES (?, ?, ?, ?, ?)',
  spacesOfPerson: "SELECT s.id, s.name, s.color, m.space_role AS role FROM space_member m JOIN space s ON s.id = m.space_id WHERE m.person_id = ? AND m.ended_at IS NULL AND s.state = 'active' ORDER BY s.name",
  isLeadOfMember: "SELECT 1 AS ok FROM space_member l JOIN space_member m ON m.space_id = l.space_id WHERE l.person_id = ? AND l.space_role = 'lead' AND l.ended_at IS NULL AND m.person_id = ? AND m.space_role = 'member' AND m.ended_at IS NULL LIMIT 1",

  // Audit
  auditInsert: 'INSERT INTO audit (at, actor, device, action, target, detail) VALUES (?, ?, ?, ?, ?, ?)',
  auditList: 'SELECT * FROM audit WHERE id < ? ORDER BY id DESC LIMIT ?',
  auditPrune: 'DELETE FROM audit WHERE at < ?',
} as const;
