// Every query the Notebook actor runs. Constants only (lint rule).
export const Q = {
  metaGet: 'SELECT * FROM meta LIMIT 1',
  metaInsert: 'INSERT INTO meta (notebook_id, kind, epoch, acl_version, state, created_at) VALUES (?, ?, ?, 0, ?, ?)',
  metaSetAccess: 'UPDATE meta SET acl_version = ?, state = ?, generation = ?, see_each_other = ?',
  metaNextPos: 'UPDATE meta SET last_pos = last_pos + 1 RETURNING last_pos',

  accessClear: 'DELETE FROM access',
  accessDeviceClear: 'DELETE FROM access_device',
  accessInsert: 'INSERT INTO access (person_id, level, name, role) VALUES (?, ?, ?, ?)',
  accessDeviceInsert: 'INSERT INTO access_device (device_id, person_id) VALUES (?, ?)',
  accessOfDevice: 'SELECT a.level, a.person_id, a.name, a.role FROM access_device d JOIN access a ON a.person_id = d.person_id WHERE d.device_id = ?',
  accessAll: 'SELECT person_id, level, name, role FROM access ORDER BY person_id',
  accessDevicesAll: 'SELECT device_id, person_id FROM access_device ORDER BY device_id',

  logGet: 'SELECT * FROM log WHERE log_id = ?',
  logInsert: "INSERT INTO log (log_id, device_id, person_id, origin, last_seq, bytes, created_at) VALUES (?, ?, ?, ?, 0, 0, ?)",
  logAdvance: 'UPDATE log SET last_seq = ?, bytes = bytes + ? WHERE log_id = ?',
  logsAll: 'SELECT log_id, device_id, person_id, last_seq, withdrawn_at FROM log ORDER BY log_id',
  logWriters: 'SELECT DISTINCT person_id FROM log WHERE withdrawn_at IS NULL',

  batchInsert: 'INSERT INTO batch (pos, log_id, first_seq, last_seq, codec, key_id, nonce, size, digest, refs, received_at, bytes) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
  batchSame: 'SELECT pos FROM batch WHERE log_id = ? AND first_seq = ? AND last_seq = ? AND digest = ?',
  batchesAfter: 'SELECT b.pos, b.log_id, l.device_id, b.first_seq, b.last_seq, b.codec, b.key_id, b.nonce, b.size, b.bytes, b.segment_id FROM batch b JOIN log l ON l.log_id = b.log_id WHERE b.pos > ? ORDER BY b.pos LIMIT ?',
  batchesBetween: 'SELECT b.pos, b.log_id, l.device_id, b.first_seq, b.last_seq, b.codec, b.key_id, b.nonce, b.size, b.bytes, b.segment_id FROM batch b JOIN log l ON l.log_id = b.log_id WHERE b.pos BETWEEN ? AND ? ORDER BY b.pos',
  unsealedBytes: 'SELECT COALESCE(SUM(size), 0) AS n FROM batch WHERE segment_id IS NULL',
  unsealedRows: 'SELECT pos, log_id, size FROM batch WHERE segment_id IS NULL ORDER BY pos',
  unsealedCountBetween: 'SELECT COUNT(*) AS n FROM batch WHERE pos BETWEEN ? AND ? AND segment_id IS NULL AND bytes IS NOT NULL',
  batchesSeal: 'UPDATE batch SET segment_id = ?, bytes = NULL WHERE pos BETWEEN ? AND ? AND segment_id IS NULL',
  segmentInsert: 'INSERT INTO segment (id, first_pos, last_pos, size, created_at) VALUES (?, ?, ?, ?, ?) ON CONFLICT (id) DO NOTHING',
  segmentGet: 'SELECT * FROM segment WHERE id = ?',
  fileRefInsert: 'INSERT INTO file_ref (file_id, log_id) VALUES (?, ?) ON CONFLICT DO NOTHING',

  deviceDocGet: 'SELECT * FROM device_doc WHERE device_id = ?',
  deviceDocPut: 'INSERT INTO device_doc (device_id, doc, pos, updated_at) VALUES (?, ?, ?, ?) ON CONFLICT (device_id) DO UPDATE SET doc = excluded.doc, pos = excluded.pos, updated_at = excluded.updated_at',
  deviceDocsAfter: 'SELECT device_id, doc, pos FROM device_doc WHERE pos > ? ORDER BY pos LIMIT ?',
  deviceDocPositions: 'SELECT device_id, pos FROM device_doc ORDER BY device_id',
} as const;
