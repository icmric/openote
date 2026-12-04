// Every query the Notebook actor runs. Constants only (lint rule).
export const Q = {
  metaGet: 'SELECT * FROM meta LIMIT 1',
  metaInsert: 'INSERT INTO meta (notebook_id, kind, epoch, acl_version, state, created_at) VALUES (?, ?, ?, 0, ?, ?)',
  metaSetAccess: 'UPDATE meta SET acl_version = ?, state = ?',
  accessClear: 'DELETE FROM access',
  accessDeviceClear: 'DELETE FROM access_device',
  accessInsert: 'INSERT INTO access (person_id, level) VALUES (?, ?)',
  accessDeviceInsert: 'INSERT INTO access_device (device_id, person_id) VALUES (?, ?)',
  accessOfDevice: 'SELECT a.level, a.person_id FROM access_device d JOIN access a ON a.person_id = d.person_id WHERE d.device_id = ?',
  accessAll: 'SELECT person_id, level FROM access ORDER BY person_id',
  accessDevicesAll: 'SELECT device_id, person_id FROM access_device ORDER BY device_id',
} as const;
