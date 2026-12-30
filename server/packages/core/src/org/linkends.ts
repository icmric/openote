// A share link that has an end time (docs/server/27): when it passes, the browsers that came in through it stop,
// as they do when the link is replaced or sharing stops. People who were added by name stay (owner, 30 Dec 2026).
import type { OrgActor } from './actor.js';
import { endLinkViewers } from './identity.js';
import { Q } from './queries.js';
import type { CodeRow } from './rows.js';

/** Alarm hook: lets go of the browsers of every notebook link whose end has passed. */
export function onAlarm(a: OrgActor): void {
  const now = a.env.clock.now();
  for (const c of a.env.sql.all<CodeRow>(Q.codesEndedWithViewers, now)) endLinkViewers(a, c.notebook_id!, c.id);
}

/** Wakes the server at the next end time, if that is sooner than whatever wakes it already. */
export async function arm(a: OrgActor): Promise<void> {
  const next = a.env.sql.one<{ at: number | null }>(Q.codeNextEnd, a.env.clock.now());
  if (!next || next.at === null) return;
  const at = next.at + 1000;
  const have = await a.env.scheduler.getAlarm();
  if (have === null || at < have) await a.env.scheduler.setAlarm(at);
}
