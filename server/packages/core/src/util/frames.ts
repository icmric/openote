// Frames (spec 15 §6.1): uint32 big-endian header length, the JSON header, then `size` body bytes.
// The same encoding on WebSockets, in HTTP fallback streams and in segment files.
import { ApiError } from '../http/errors.js';
import { fromUtf8, utf8 } from '../auth/bytes.js';

export const FRAME_HEADER_LIMIT = 16 * 1024;
export const FRAME_BODY_LIMIT = 1024 * 1024;

export interface Frame {
  header: Record<string, unknown> & { t: string; size?: number };
  body: Uint8Array;
}

/** One frame: the header as JSON with its length in front, then the bytes. */
export function encodeFrame(header: Record<string, unknown>, body: Uint8Array = new Uint8Array(0)): Uint8Array {
  const h = utf8(JSON.stringify(header));
  const out = new Uint8Array(4 + h.length + body.length);
  new DataView(out.buffer).setUint32(0, h.length);
  out.set(h, 4);
  out.set(body, 4 + h.length);
  return out;
}

/** Reads frames one after another; refuses anything that does not match the rules of §6.1. */
export function decodeFrames(buf: Uint8Array, max = Infinity): Frame[] {
  const out: Frame[] = [];
  const view = new DataView(buf.buffer, buf.byteOffset, buf.byteLength);
  let at = 0;
  while (at < buf.length) {
    if (out.length >= max) throw new ApiError('bad_request', 'too many frames');
    if (buf.length - at < 4) throw new ApiError('bad_request', 'short frame');
    const h = view.getUint32(at);
    if (h > FRAME_HEADER_LIMIT) throw new ApiError('too_large', 'frame header', { limit: FRAME_HEADER_LIMIT });
    if (at + 4 + h > buf.length) throw new ApiError('bad_request', 'header past the end');
    let header: Frame['header'];
    try {
      header = JSON.parse(fromUtf8(buf.subarray(at + 4, at + 4 + h)));
    } catch {
      throw new ApiError('bad_request', 'frame header is not JSON');
    }
    if (typeof header !== 'object' || header === null || typeof header.t !== 'string') throw new ApiError('bad_request', 'frame header');
    at += 4 + h;
    const size = header.size ?? 0;
    if (!Number.isSafeInteger(size) || size < 0) throw new ApiError('bad_request', 'size');
    if (size > FRAME_BODY_LIMIT) throw new ApiError('too_large', 'frame body', { limit: FRAME_BODY_LIMIT });
    if (at + size > buf.length) throw new ApiError('bad_request', 'body past the end');
    const isBatch = header.t === 'push' || header.t === 'batch';
    if (isBatch !== size > 0) throw new ApiError('bad_request', 'body on a non-batch frame, or none on a batch');
    out.push({ header, body: buf.slice(at, at + size) });
    at += size;
  }
  return out;
}

export const SEGMENT_MAGIC = new Uint8Array([0x4f, 0x53, 0x45, 0x47, 0, 0, 0, 1]);
