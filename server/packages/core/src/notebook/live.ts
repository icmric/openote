// Live connections on a notebook (spec 15 §6, §10, §14; build plan 12 §12).
// Everything a socket needs is in its attachment, so the actor may sleep and wake with sockets open.
import type { LiveSocket } from '../ports.js';
import { ApiError } from '../http/errors.js';
import { decodeFrames, encodeFrame, FRAME_BODY_LIMIT, FRAME_HEADER_LIMIT } from '../util/frames.js';
import { validate } from '@openote/protocol';
import { Q } from './queries.js';
import { wantAlarm } from './seal.js';
import type { Caller, Item, Level, NotebookActor } from './actor.js';

/** What each socket carries across the actor sleeping. */
export interface Attachment {
  /** This socket's own id. */
  s: string;
  d: string;
  p: string;
  /** The sign-out generation of the token it opened with. */
  g: number;
  level: Level;
  state: string;
  /** Said hello and was caught up: it now gets new items as they are stored. */
  ready: boolean;
  /** Asked for presence (hello `live`). */
  live: boolean;
  /** Its latest `here`, and when anything last came from it. */
  here: Record<string, unknown> | null;
  seen: number;
}

const CATCH_UP_BYTES = 32 * 1024 * 1024;
/** What is read and sent at a time in a catch-up. The next part waits until the connection has taken most of this one, so
 *  a thousand people coming back at once cost a little memory each, not a whole catch-up each. */
const CATCH_UP_PART = 256 * 1024;
/** What may wait for one connection that has stopped reading (a laptop that fell asleep) before it is let go. It comes
 *  back with `have` and is sent the rest, so nothing is missed. */
export const WAITING_BYTES = 8 * 1024 * 1024;
/** The pace a server asks for (spec 15 §6.4): half a second, so words appear while they are typed. */
export const SEND_EVERY = 500;
/** The pace while no other device has the notebook open: nobody is waiting to see it, and each save costs the server the same. */
export const SEND_EVERY_ALONE = 5000;
/** What it holds a device to: five pushes in any two seconds, room for the pace and a little burst. */
const PUSH_WINDOW = 2000;
const PUSH_BURST = 5;
const HERE_PER_SECOND = 10;
const GONE_AFTER = 30_000;

/** In memory only; losing them when the actor sleeps just resets the counts. */
const pushTimes = new WeakMap<NotebookActor, Map<string, number[]>>();
const hereTimes = new WeakMap<NotebookActor, Map<string, number[]>>();
/** Pushes over plain HTTP, and device documents: a read-only person may write the second, so both are paced. */
export const httpPushTimes = new WeakMap<NotebookActor, Map<string, number[]>>();
export const deviceDocTimes = new WeakMap<NotebookActor, Map<string, number[]>>();

/** Counts one more in the last `windowMs`; false, and not counted, once there have been `max`. */
export function recent(store: WeakMap<NotebookActor, Map<string, number[]>>, a: NotebookActor, key: string, windowMs: number, max: number): boolean {
  let m = store.get(a);
  if (!m) store.set(a, (m = new Map()));
  const now = a.env.clock.now();
  const list = (m.get(key) ?? []).filter((t) => now - t < windowMs);
  if (list.length >= max) {
    m.set(key, list);
    return false;
  }
  list.push(now);
  m.set(key, list);
  return true;
}

/** Live connections one device may hold at once. */
export const MAX_SOCKETS_PER_DEVICE = 4;

const att = (s: LiveSocket) => s.attachment<Attachment>();
const sendJson = (s: LiveSocket, m: Record<string, unknown>) => s.send(JSON.stringify(m));

function sendItem(s: LiveSocket, item: Item): void {
  if (item.body) s.send(encodeFrame(item.header, item.body));
  else sendJson(s, item.header);
}

/** `GET …/live` (spec §6.2): check, then accept; a failed check is a close code. */
export async function open(a: NotebookActor, req: Request): Promise<Response> {
  if (!a.env.live || req.headers.get('Upgrade')?.toLowerCase() !== 'websocket') throw new ApiError('bad_request', 'WebSocket upgrade expected');
  const protocols = (req.headers.get('Sec-WebSocket-Protocol') ?? '').split(',').map((p) => p.trim());
  if (!protocols.includes('openote.v1')) throw new ApiError('bad_request', 'protocol openote.v1 expected');
  const token = protocols.find((p) => p.startsWith('bearer.'))?.slice(7) ?? null;
  const origin = req.headers.get('Origin');
  let code = 0;
  let caller: Caller | null = null;
  if (origin !== null && origin !== new URL(req.url).origin) code = 4403;
  else {
    try {
      caller = await a.callerFromToken(token);
    } catch (e) {
      if (!(e instanceof ApiError)) throw e;
      code = e.code === 'not_found' ? 4404 : e.code === 'unauthorised' ? 4401 : 4403;
    }
  }
  const meta = a.meta();
  const attachment: Attachment | null = caller
    ? { s: crypto.randomUUID(), d: caller.device, p: caller.person, g: caller.gen, level: caller.level, state: meta!.state, ready: false, live: false, here: null, seen: a.env.clock.now() }
    : null;
  // One device keeps a few live connections at most (a reconnect may briefly overlap its old one). A new one
  // beyond that closes the oldest, so a stuck app recovers and a script cannot pile up sockets.
  if (caller) {
    const mine = a.env.live.sockets().filter((x) => att(x)?.d === caller!.device).sort((x, y) => att(x)!.seen - att(y)!.seen);
    for (const old of mine.slice(0, Math.max(0, mine.length - (MAX_SOCKETS_PER_DEVICE - 1)))) drop(a, old, 1000, { t: 'bye', reason: 'replaced' });
  }
  const { response, socket } = a.env.live.accept(req, attachment);
  if (code) socket.close(code, code === 4401 ? 'token' : code === 4404 ? 'no such notebook' : 'no access');
  // While an import is open, nobody else is let in (spec §11).
  else if (meta!.importing && caller!.device !== meta!.import_device) drop(a, socket, 1000, { t: 'bye', reason: 'busy', retryAfter: 60 });
  return response;
}

/** The caller behind a socket, as the notebook's copy says now; or null after closing it. */
function callerOf(a: NotebookActor, s: LiveSocket): Caller | null {
  const at = att(s);
  if (!at) {
    s.close(4401, 'token');
    return null;
  }
  const row = a.env.sql.one<{ level: Level; person_id: string; role: 'lead' | 'member' }>(Q.accessOfDevice, at.d);
  if (!row || row.person_id !== at.p) {
    drop(a, s, 4403, { t: 'access', level: 'none' });
    return null;
  }
  if (at.g < a.meta()!.generation) {
    drop(a, s, 4401, { t: 'bye', reason: 'revoked' });
    return null;
  }
  return { device: at.d, person: at.p, level: row.level, role: row.role, gen: at.g };
}

/** The devices that have this notebook open, each with its connections. */
function watching(a: NotebookActor): Map<string, LiveSocket[]> {
  const by = new Map<string, LiveSocket[]>();
  for (const s of a.env.live!.sockets()) {
    const at = att(s);
    if (at?.ready && at.live) by.set(at.d, [...(by.get(at.d) ?? []), s]);
  }
  return by;
}

type Pace = { sendEvery: number; alone?: true };
const WATCHED: Pace = { sendEvery: SEND_EVERY };
const ALONE: Pace = { sendEvery: SEND_EVERY_ALONE, alone: true };

/** How often `device` may send as things stand. */
export function paceFor(a: NotebookActor, device: string): Pace {
  return a.env.live && [...watching(a).keys()].every((d) => d === device) ? ALONE : WATCHED;
}

/** Someone came or went: a device that is no longer alone, or is now, is told its new pace. */
function tellPace(a: NotebookActor, came: string | null): void {
  const by = watching(a);
  if (by.size !== (came === null ? 1 : 2)) return;
  for (const [d, sockets] of by) if (d !== came) for (const s of sockets) sendJson(s, { t: 'pace', ...(came === null ? ALONE : WATCHED) });
}

/** Closes a socket with a last message, and tells others it has gone. */
function drop(a: NotebookActor, s: LiveSocket, code: number, last: Record<string, unknown>): void {
  const at = att(s);
  try {
    sendJson(s, last);
  } catch {
    /* already closing */
  }
  s.close(code, String(last.reason ?? last.t));
  if (at) {
    if (at.here) tellGone(a, at);
    s.attach({ ...at, ready: false, here: null });
    if (at.ready) tellPace(a, null);
  }
}

/** The largest message a live connection takes: one push, the same as over plain HTTP. */
export const LIVE_MESSAGE_LIMIT = 4 + FRAME_HEADER_LIMIT + FRAME_BODY_LIMIT;
/** Text is small: the largest is a device's own document. */
const TEXT_LIMIT = 256 * 1024;

/** Handles one message from a live connection. */
export async function message(a: NotebookActor, s: LiveSocket, data: string | Uint8Array): Promise<void> {
  // Before anything is read from it. The app never sends one like this, so the connection ends.
  if (data.length > (typeof data === 'string' ? TEXT_LIMIT : LIVE_MESSAGE_LIMIT)) return s.close(1009, 'too large');
  const c = callerOf(a, s);
  if (!c) return;
  const at = { ...att(s)!, seen: a.env.clock.now() };
  s.attach(at);
  if (typeof data !== 'string') {
    if (!at.ready) return sendJson(s, { t: 'error', error: 'bad_request' });
    let frames;
    try {
      frames = decodeFrames(data, 1);
    } catch (e) {
      return sendJson(s, { t: 'error', error: e instanceof ApiError ? e.code : 'bad_request' });
    }
    const f = frames[0];
    if (!f || f.header.t !== 'push') return sendJson(s, { t: 'error', error: 'bad_request' });
    if (!recent(pushTimes, a, c.device, PUSH_WINDOW, PUSH_BURST)) {
      return sendJson(s, { t: 'nack', ref: typeof f.header.ref === 'number' ? f.header.ref : 0, error: 'rate_limited', retryAfter: PUSH_WINDOW / 1000 });
    }
    sendJson(s, await a.push(c, f.header, f.body));
    return;
  }
  let m: Record<string, unknown>;
  try {
    m = JSON.parse(data);
  } catch {
    return sendJson(s, { t: 'error', error: 'bad_request' });
  }
  if (typeof m !== 'object' || m === null || typeof m.t !== 'string') return sendJson(s, { t: 'error', error: 'bad_request' });
  switch (m.t) {
    case 'ping':
      return sendJson(s, { t: 'pong' });
    case 'pong':
      return;
    case 'hello':
      if (validate('live', 'hello', m).length) return sendJson(s, { t: 'error', error: 'bad_request' });
      return hello(a, s, c, at, m as { have: number; epoch: string | null; live: boolean });
    case 'device.put': {
      const ref = typeof m.ref === 'number' ? m.ref : 0;
      if (!at.ready || validate('live', 'devicePut', m).length) return sendJson(s, { t: 'nack', ref, error: 'bad_request' });
      try {
        sendJson(s, a.putDeviceDoc(c, ref, m.doc));
      } catch (e) {
        if (!(e instanceof ApiError)) throw e;
        sendJson(s, { t: 'nack', ref, error: e.code });
      }
      return;
    }
    case 'here':
      if (!at.ready || !at.live || validate('live', 'hereUp', m).length) return;
      if (!recent(hereTimes, a, c.device, 1000, HERE_PER_SECOND)) return;
      return here(a, s, c, at, m);
    default:
    // Unknown types are ignored (spec §6.3).
  }
}

/**
 * `hello`: welcome, catch-up in parts, and going live. Nothing slips between: every part is read from the log itself,
 * and the last look at the log, `caughtUp` and going live are one turn with no wait in it. Until then `relay` passes
 * this connection over, and its own next message waits for this one (one at a time for each connection).
 */
async function hello(a: NotebookActor, s: LiveSocket, c: Caller, first: Attachment, m: { have: number; epoch: string | null; live: boolean }): Promise<void> {
  if (first.ready) return sendJson(s, { t: 'error', error: 'bad_request' });
  const { epoch } = a.meta()!;
  const welcome = a.welcome(c);
  sendJson(s, welcome);
  let from = a.startFrom(m.have, m.epoch);
  let bytes = 0;
  while (from < a.meta()!.last_pos) {
    const { items, upTo } = a.itemsAfter(from, 500, CATCH_UP_PART);
    for (const item of items) {
      bytes += (item.body?.length ?? 0) + 256;
      // The client comes back with what it has by then.
      if (bytes > CATCH_UP_BYTES) return drop(a, s, 1000, { t: 'bye', reason: 'busy', retryAfter: 0 });
      sendItem(s, item);
    }
    if (upTo <= from) break;
    from = upTo;
    if (s.buffered() <= CATCH_UP_PART) continue;
    if (!(await s.drained(CATCH_UP_PART / 4))) return;
    // Time has passed: still let in, and still the same notebook.
    const now = callerOf(a, s);
    if (!now) return;
    c = now;
    const meta = a.meta()!;
    if (meta.epoch !== epoch || (meta.importing && meta.import_device !== c.device)) return drop(a, s, 1000, { t: 'bye', reason: 'busy', retryAfter: 0 });
  }
  sendJson(s, { t: 'caughtUp', pos: Math.max(from, a.meta()!.last_pos) });
  const at: Attachment = { ...(att(s) ?? first), ready: true, live: m.live };
  // `checkSockets` tells of a change of level or state itself, so what it left here stays.
  s.attach(at);
  if (m.live) tellPace(a, at.d);
  const pace = paceFor(a, at.d);
  if (pace.sendEvery !== welcome.sendEvery) sendJson(s, { t: 'pace', ...pace }); // someone came or went meanwhile
  if (m.live) {
    // Who is already here, that this person may see.
    const others = a.env.live!.sockets().map(att).filter((o) => o?.here && o.s !== at.s);
    const sees = others.length ? a.visibleTo(c) : () => false;
    for (const o of others) if (sees(o!.p)) sendJson(s, { ...o!.here, device: o!.d });
  }
}

/** Where in the box (`bx`, `by`, caret height `h`) or on the page (`px`, `py`), in page units: optional (17 Dec 2026). */
const PLACE_KEYS = ['bx', 'by', 'h', 'px', 'py'] as const;

function here(a: NotebookActor, s: LiveSocket, c: Caller, at: Attachment, m: Record<string, unknown>): void {
  const mine: Record<string, unknown> = { t: 'here', page: m.page, box: m.box, x: m.x, y: m.y, sharing: m.sharing };
  for (const k of PLACE_KEYS) if (typeof m[k] === 'number') mine[k] = m[k];
  // The name, so a device that came after the welcome is named too; only those allowed to see it get it.
  const name = a.env.sql.one<{ name: string }>(Q.accessOfDevice, c.device)?.name;
  if (name) mine.name = name;
  const first = at.here === null;
  s.attach({ ...at, here: mine });
  tellOthers(a, { s: at.s, p: c.person, d: c.device }, { ...mine, device: c.device });
  if (first) void ensureSweep(a);
}

/** Sends `m`, about whoever is behind `from`, to everyone connected who may see them present. */
function tellOthers(a: NotebookActor, from: Pick<Attachment, 's' | 'p' | 'd'>, m: Record<string, unknown>): void {
  const sees = a.seenBy(from.p, from.d);
  const text = JSON.stringify(m);
  for (const o of a.env.live!.sockets()) {
    const oa = att(o);
    if (!oa || oa.s === from.s || !oa.ready || !oa.live) continue;
    if (sees(oa.p, () => a.env.sql.one<{ role: 'lead' | 'member' }>(Q.accessOfDevice, oa.d)?.role)) o.send(text);
  }
}

const tellGone = (a: NotebookActor, gone: Attachment): void => tellOthers(a, gone, { t: 'gone', device: gone.d });

async function ensureSweep(a: NotebookActor): Promise<void> {
  await wantAlarm(a, a.env.clock.now() + GONE_AFTER / 2);
}

/** The alarm: anyone silent for 30 seconds is gone (spec §10). Runs only while someone is present. */
export async function presenceSweep(a: NotebookActor): Promise<void> {
  if (!a.env.live) return;
  const now = a.env.clock.now();
  let still = false;
  for (const s of a.env.live.sockets()) {
    const at = att(s);
    if (!at?.here) continue;
    if (now - at.seen >= GONE_AFTER) {
      s.attach({ ...at, here: null });
      tellGone(a, at);
    } else still = true;
  }
  if (still) await wantAlarm(a, now + GONE_AFTER / 2);
}

/** The host says a socket closed. */
export function closed(a: NotebookActor, s: LiveSocket): void {
  const at = att(s);
  if (!at) return;
  if (at.here && a.meta()) tellGone(a, at);
  s.attach({ ...at, ready: false, here: null });
  if (at.ready) tellPace(a, null);
}

/** A newly stored item goes to every other socket that is caught up. */
export function relay(a: NotebookActor, item: Item, fromDevice: string): void {
  if (!a.env.live) return;
  for (const s of a.env.live.sockets()) {
    const at = att(s);
    if (!at?.ready || at.d === fromDevice) continue;
    try {
      if (s.buffered() > WAITING_BYTES) drop(a, s, 1000, { t: 'bye', reason: 'busy', retryAfter: 0 });
      else sendItem(s, item);
    } catch {
      /* closing; it catches up with `have` when it comes back */
    }
  }
}

/** A new access copy arrived: tell or close each socket as it now stands (build plan 12 §12). */
export function checkSockets(a: NotebookActor): void {
  if (!a.env.live) return;
  const meta = a.meta()!;
  for (const s of a.env.live.sockets()) {
    const at = att(s);
    if (!at) continue;
    const c = callerOf(a, s);
    if (!c) continue;
    let next = at;
    if (c.level !== at.level) {
      sendJson(s, { t: 'access', level: c.level });
      next = { ...next, level: c.level };
    }
    if (meta.state !== at.state) {
      sendJson(s, { t: 'state', state: meta.state });
      next = { ...next, state: meta.state };
    }
    if (next !== at) s.attach(next);
  }
}

/** Closes every socket with one last message (an import opening or closing). */
export function closeAll(a: NotebookActor, last: Record<string, unknown>): void {
  if (!a.env.live) return;
  for (const s of a.env.live.sockets()) drop(a, s, 1000, last);
}
