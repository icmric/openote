// Sealing old batches into segment files (spec 15 §8; 02 §4.3; build plan 12 §13, 4b).
// Every step can stop and the next run is still right: rows are emptied only after their segment is
// known to be stored, in one transaction that checks nothing changed.
import { b64url, hex, sha256 } from '../auth/bytes.js';
import { encodeFrame, SEGMENT_MAGIC } from '../util/frames.js';
import { batchHeader, type BatchRow, type NotebookActor } from './actor.js';
import { Q } from './queries.js';

export const SEAL = {
  /** Seal once a notebook holds more than this in unsealed batches. */
  above: 1_000_000,
  /** Never seal the newest this-many bytes of any log (spec §8). */
  keepNewest: 64 * 1024,
  /** At most this much per segment, so one is a quick download. */
  maxSegment: 8 * 1024 * 1024,
  /** Not worth a file of its own: fewer bytes than this in a row stay rows until more join them. */
  least: 256 * 1024,
  /** How often a push looks at how much is unsealed: once in this many, and after any big one. */
  every: 64,
  /** After a push, wait this long before sealing, so a burst of writing is sealed once. */
  delay: 30_000,
  /** After a failure (for example the file store could not be reached), try again after this. */
  retry: 10 * 60_000,
};

const sealing = new WeakSet<NotebookActor>();

export const segmentKey = (notebook: string, id: string) => `seg/${notebook}/${id}`;

/** Sets the actor's one alarm to `at`, unless it is already set sooner. */
export async function wantAlarm(a: NotebookActor, at: number): Promise<void> {
  const now = await a.env.scheduler.getAlarm();
  if (now === null || now > at) await a.env.scheduler.setAlarm(at);
}

/** The stretches of positions no segment covers, oldest first. */
function unsealedRanges(a: NotebookActor): { from: number; to: number }[] {
  const out: { from: number; to: number }[] = [];
  let from = 1;
  for (const s of a.env.sql.all<{ first_pos: number; last_pos: number }>(Q.segmentRanges)) {
    if (s.first_pos > from) out.push({ from, to: s.first_pos - 1 });
    from = s.last_pos + 1;
  }
  out.push({ from, to: Number.MAX_SAFE_INTEGER });
  return out;
}

/** How much is stored that has not been sealed into a segment yet. */
export function unsealedBytes(a: NotebookActor): number {
  return unsealedRanges(a).reduce((n, r) => n + a.env.sql.one<{ n: number }>(Q.unsealedBytes, r.from, r.to)!.n, 0);
}

/** After a push stored `size` bytes at `pos`: seal later if the notebook has grown past the mark. */
export async function afterPush(a: NotebookActor, pos: number, size: number): Promise<void> {
  if (pos % SEAL.every !== 0 && size < SEAL.above / SEAL.every) return;
  if (unsealedBytes(a) > SEAL.above) await wantAlarm(a, a.env.clock.now() + SEAL.delay);
}

/**
 * Which rows go in the next segment: the oldest stretch without a protected row in it that is worth a file,
 * up to the size cap. Someone who wrote a little long ago is protected for good, so the run goes on after them.
 */
export function nextRun(a: NotebookActor): { pos: number; size: number }[] {
  const stretches = unsealedRanges(a).map((r) => a.env.sql.all<{ pos: number; log_id: string; size: number }>(Q.unsealedRows, r.from, r.to));
  // A row is protected if any of it is within the newest 64 KiB of its own log.
  const protectedPos = new Set<number>();
  const after = new Map<string, number>();
  for (const r of stretches.flat().reverse()) {
    const newer = after.get(r.log_id) ?? 0;
    if (newer < SEAL.keepNewest) protectedPos.add(r.pos);
    after.set(r.log_id, newer + r.size);
  }
  for (const rows of stretches) {
    let run: { pos: number; size: number }[] = [];
    let bytes = 0;
    for (const r of rows) {
      const stop = protectedPos.has(r.pos);
      if (stop || (run.length > 0 && bytes + r.size > SEAL.maxSegment)) {
        if (run.length > 0 && bytes >= SEAL.least) return run;
        run = [];
        bytes = 0;
        if (stop) continue;
      }
      run.push(r);
      bytes += r.size;
    }
    if (run.length > 0 && bytes >= SEAL.least) return run;
  }
  return [];
}

/**
 * Seals one segment. Returns true if it sealed something. `stopAt` is for tests: it stops the run
 * at that point, as a crash would.
 */
export async function sealOnce(a: NotebookActor, stopAt?: 'beforeFile' | 'afterFile'): Promise<boolean> {
  const run = nextRun(a);
  if (run.length === 0) return false;
  const first = run[0]!.pos;
  const last = run.at(-1)!.pos;
  const rows = a.env.sql.all<BatchRow>(Q.batchesBetween, first, last);
  if (rows.length !== run.length || rows.some((r) => r.bytes === null || r.segment_id !== null)) return false;
  const parts = [SEGMENT_MAGIC, ...rows.map((r) => encodeFrame(batchHeader(r), r.bytes!))];
  const file = new Uint8Array(parts.reduce((n, p) => n + p.length, 0));
  let at = 0;
  for (const p of parts) {
    file.set(p, at);
    at += p.length;
  }
  const digest = await sha256(file);
  const id = hex(digest);
  if (stopAt === 'beforeFile') return false;
  // The same rows always make the same file, so a run that stopped after this is simply repeated.
  await a.env.blobs.put(segmentKey(a.env.id, id), file, file.length);
  const stored = await a.env.blobs.head(segmentKey(a.env.id, id));
  if (!stored || stored.size !== file.length) throw new Error('segment not stored');
  if (stopAt === 'afterFile') return false;
  const sql = a.env.sql;
  return sql.tx(() => {
    const still = sql.one<{ n: number }>(Q.unsealedCountBetween, first, last)!.n;
    if (still !== run.length) return false;
    sql.run(Q.segmentInsert, id, first, last, file.length, a.env.clock.now());
    sql.run(Q.batchesSeal, id, first, last);
    a.env.log.event('notebook.sealed', { notebook: a.env.id, first, last, size: file.length });
    return true;
  });
}

/** The alarm's part: seal while over the mark. A failure is tried again later; nothing is lost. */
export async function sealDue(a: NotebookActor): Promise<void> {
  if (sealing.has(a) || !a.meta()) return;
  sealing.add(a);
  try {
    while (unsealedBytes(a) > SEAL.above) {
      if (!(await sealOnce(a))) break;
    }
  } catch (e) {
    a.env.log.event('notebook.seal-failed', { notebook: a.env.id, error: String(e) });
    await wantAlarm(a, a.env.clock.now() + SEAL.retry);
  } finally {
    sealing.delete(a);
  }
}

/** The `segment` message for a sealed range (spec §6.3). */
export function segmentMessage(notebook: string, s: { id: string; first_pos: number; last_pos: number; size: number }) {
  const digest = new Uint8Array(s.id.match(/../g)!.map((h) => parseInt(h, 16)));
  return { t: 'segment', firstPos: s.first_pos, lastPos: s.last_pos, url: `/api/v1/n/${notebook}/seg/${s.id}`, bytes: s.size, digest: b64url(digest) };
}
