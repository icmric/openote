// Every query the Org actor runs. Constants only; never built from strings (lint rule).
export const Q = {
  orgGet: 'SELECT * FROM org LIMIT 1',
  orgInsertSetup: "INSERT INTO org (id, name, kind, time_zone, locale, state, created_at, updated_at) VALUES (?, ?, ?, ?, ?, 'setup', ?, ?)",
} as const;
