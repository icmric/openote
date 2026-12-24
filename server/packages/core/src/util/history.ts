// Finding a moment in an actor's own history (docs/server/05 §5a).
import type { History } from '../ports.js';

/**
 * The host writes its history down a little late (about two minutes, tried on Cloudflare itself 24 Dec 2026), and a
 * time gives what had been written down by then: a state up to that much earlier. So nothing nearer than this to the
 * server's own beginning can be chosen, or it could go back to before it was set up.
 */
export const SETTLE_MS = 10 * 60_000;

/**
 * The bookmark of an actor for a time. One made shortly before may not have been in the history yet: then its first
 * moment that is, up to `SETTLE_MS` later, so nothing it held is lost. Null when not even that has been written down
 * (it is minutes old): it stays as it is. Throws when its history should be there and is not.
 */
export async function bookmarkFor(h: History, to: number, now: number): Promise<string | null> {
  try {
    return await h.at(to);
  } catch (e) {
    let hi = Math.min(to + SETTLE_MS, now);
    let mark: string;
    try {
      mark = await h.at(hi);
    } catch {
      if (hi === now) return null;
      throw e;
    }
    for (let lo = to; hi - lo > 1000; ) {
      const mid = Math.floor((lo + hi) / 2);
      try {
        mark = await h.at(mid);
        hi = mid;
      } catch {
        lo = mid;
      }
    }
    return mark;
  }
}
