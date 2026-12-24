// Writes the spec 15 test vectors to docs/specs/vectors/15/.
// Deterministic: fixed keys, nonces and times. Run: node server/tools/vectors/generate.mjs
// Then check them: node server/tools/vectors/check.mjs
import crypto from 'node:crypto';
import zlib from 'node:zlib';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.resolve(here, '../../../docs/specs/vectors/15');
fs.mkdirSync(OUT, { recursive: true });

const b64u = (buf) => Buffer.from(buf).toString('base64url');
const hex = (buf) => Buffer.from(buf).toString('hex');
const sha256 = (buf) => crypto.createHash('sha256').update(buf).digest();
const enc = new TextEncoder();

// Ed25519 key from a 32-byte seed (RFC 8032), via the PKCS#8 wrapper.
const PKCS8_PREFIX = Buffer.from('302e020100300506032b657004220420', 'hex');
export function keyFromSeed(seed) {
  const privateKey = crypto.createPrivateKey({ key: Buffer.concat([PKCS8_PREFIX, seed]), format: 'der', type: 'pkcs8' });
  const spki = crypto.createPublicKey(privateKey).export({ format: 'der', type: 'spki' });
  return { privateKey, publicKey: spki.subarray(spki.length - 32) };
}

const write = (name, obj) => fs.writeFileSync(path.join(OUT, name), JSON.stringify(obj, null, 2) + '\n');

// Fixed inputs. Not secret: test values only.
const seed = Buffer.from('9d61b19deffd5a60ba844af492ec2cc44449c5697b326919703bac031cae7f60', 'hex'); // RFC 8032 test 1
const device = '0198f3c2-0000-7000-8000-00000000d001';
const person = '0198f3c2-0000-7000-8000-00000000a001';
const origin = 'https://notes.riverside.example';
const key = keyFromSeed(seed);

// ---------- 1. Signatures ----------
const T_NOW = 1796083200000;            // 2026-12-01T00:00:00Z
const T_2038 = 2147483648000;           // 2038-01-19T03:14:08Z, one second past the 32-bit edge
const T_2100 = 4102444800000;           // 2100-01-01T00:00:00Z
const sigCases = [];
function reqCase(name, method, p, t, body) {
  const bodyBytes = enc.encode(body);
  const msg = `openote-req-v1\n${origin}\n${method}\n${p}\n${t}\n${hex(sha256(bodyBytes))}`;
  const s = b64u(crypto.sign(null, Buffer.from(msg), key.privateKey));
  sigCases.push({ name, method, path: p, time: t, body, signedText: msg, header: `t=${t},d=${device},s=${s}`, signature: s, valid: true });
}
reqCase('post with body', 'POST', '/api/v1/admin/people/0198f3c2-0000-7000-8000-0000000000a2/erase', T_NOW,
  '{"what":"everything","confirm":"Sam Lee"}');
reqCase('get, no body', 'GET', '/api/v1/admin/people?limit=50&after=abc', T_NOW, '');
reqCase('time after 2038', 'POST', '/api/v1/join', T_2038, '{"code":"K7MP-Q2XH"}');
reqCase('time in 2100', 'GET', '/api/v1/admin/org', T_2100, '');
const good = sigCases[0];
sigCases.push({ ...good, name: 'wrong origin (signed for another server)', checkOrigin: 'https://evil.example', valid: false, error: 'bad_signature' });
sigCases.push({ ...good, name: 'body changed after signing', body: '{"what":"nameOnly","confirm":"Sam Lee"}', valid: false, error: 'bad_signature' });
sigCases.push({ ...good, name: 'clock 61 seconds apart', serverTime: good.time + 61000, valid: false, error: 'bad_signature' });

const nonce = b64u(sha256(Buffer.from('openote vector nonce 1')));
const sessionText = `openote-session-v1\n${origin}\n${nonce}`;
write('signatures.json', {
  about: 'Spec 15 §3.2 signed requests and §4.3 the session challenge. Ed25519 (RFC 8032). Times are Unix milliseconds and must be handled past 2038.',
  seed: hex(seed), publicKey: b64u(key.publicKey), device, origin,
  requests: sigCases,
  session: { nonce, signedText: sessionText, signature: b64u(crypto.sign(null, Buffer.from(sessionText), key.privateKey)) },
});

// ---------- 2. Tokens ----------
const sessionKey = sha256(Buffer.from('openote vector session key k1'));
function token(payload, k = sessionKey) {
  const p = b64u(enc.encode(JSON.stringify(payload)));
  const mac = b64u(crypto.createHmac('sha256', k).update(`v1.${p}`).digest());
  return `v1.${p}.${mac}`;
}
const pl = (iat, extra = {}) => ({ k: 'k1', d: device, p: person, r: 'member', iat, exp: iat + 3600000, g: 3, ...extra });
const tokenCases = [
  { name: 'good', payload: pl(T_NOW), now: T_NOW + 60000, orgGeneration: 3, valid: true },
  { name: 'good, issued after 2038', payload: pl(T_2038), now: T_2038 + 1000, orgGeneration: 3, valid: true },
  { name: 'good, issued in 2100', payload: pl(T_2100), now: T_2100 + 1000, orgGeneration: 3, valid: true },
  { name: 'expired', payload: pl(T_NOW), now: T_NOW + 3600001, orgGeneration: 3, valid: false, error: 'unauthorised' },
  { name: 'old generation (everyone signed out)', payload: pl(T_NOW), now: T_NOW + 1000, orgGeneration: 4, valid: false, error: 'unauthorised' },
  { name: 'lifetime over one hour', payload: pl(T_NOW, { exp: T_NOW + 3600001 }), now: T_NOW + 1000, orgGeneration: 3, valid: false, error: 'unauthorised' },
].map((c) => ({ ...c, token: token(c.payload) }));
const forged = token(pl(T_NOW, { r: 'admin' }), sha256(Buffer.from('not the key')));
tokenCases.push({ name: 'mac under another key', payload: pl(T_NOW, { r: 'admin' }), now: T_NOW + 1000, orgGeneration: 3, token: forged, valid: false, error: 'unauthorised' });
const [h0] = tokenCases[0].token.split('.');
const tampered = b64u(enc.encode(JSON.stringify(pl(T_NOW, { r: 'admin' }))));
tokenCases.push({ name: 'payload changed, old mac', payload: pl(T_NOW, { r: 'admin' }), now: T_NOW + 1000, orgGeneration: 3,
  token: `${h0}.${tampered}.${tokenCases[0].token.split('.')[2]}`, valid: false, error: 'unauthorised' });
write('tokens.json', {
  about: 'Spec 15 §4.3 token format: v1.<base64url JSON>.<base64url HMAC-SHA-256 over "v1.<payload>">.',
  keys: { k1: b64u(sessionKey) }, cases: tokenCases,
});

// ---------- 3. Batches (codecs) ----------
const ops = [
  { seq: 413, ts: T_NOW, op: 'box.add', page: '0198f3c2-0000-7000-8000-0000000000b1', box: '0198f3c2-0000-7000-8000-0000000000c1', x: 120, y: 80 },
  { seq: 414, ts: T_NOW + 250, op: 'text.insert', box: '0198f3c2-0000-7000-8000-0000000000c1', at: 0, text: 'Résumé of week 3 ✓' },
  { seq: 415, ts: T_2038, op: 'text.insert', box: '0198f3c2-0000-7000-8000-0000000000c1', at: 18, text: ' (after 2038)' },
];
const jsonl = Buffer.from(ops.map((o) => JSON.stringify(o)).join('\n') + '\n');
const deflated = zlib.deflateRawSync(jsonl, { level: 9 });
write('batches.json', {
  about: 'Spec 15 §7.1 codecs. The digest is SHA-256 of the body as sent. Compressed bytes may differ between DEFLATE libraries: a check inflates and compares the lines, and checks the digest against the bytes given.',
  cases: [
    { name: 'jsonl', codec: 'jsonl', body: b64u(jsonl), digest: b64u(sha256(jsonl)), lines: ops.length, firstSeq: 413, lastSeq: 415 },
    { name: 'jsonl+deflate', codec: 'jsonl+deflate', body: b64u(deflated), digest: b64u(sha256(deflated)), inflated: b64u(jsonl), firstSeq: 413, lastSeq: 415 },
  ],
});

// ---------- 4. Frames ----------
function frame(header, body = Buffer.alloc(0)) {
  const hb = Buffer.from(JSON.stringify(header));
  const len = Buffer.alloc(4); len.writeUInt32BE(hb.length);
  return Buffer.concat([len, hb, body]);
}
const pushHeader = { t: 'push', ref: 77, log: device, firstSeq: 413, lastSeq: 415, size: deflated.length, codec: 'jsonl+deflate', digest: b64u(sha256(deflated)), refs: [], keyId: null, nonce: null, import: false };
const batchHeader = (pos, firstSeq, lastSeq, body) => ({ t: 'batch', pos, log: device, device, firstSeq, lastSeq, size: body.length, codec: 'jsonl+deflate', keyId: null, nonce: null });
const welcomeHeader = { t: 'welcome', epoch: 'e1', level: 'write', state: 'active', lastPos: 9007199254740991, sendEvery: 2000,
  logs: [{ log: device, device, lastSeq: 415, retired: false }], people: [{ device, name: 'Sam Lee', role: 'member' }], devices: [{ device, pos: 9007199254740991 }] };
const frameCases = [
  { name: 'push with a deflated batch', header: pushHeader, body: b64u(deflated) },
  { name: 'batch from the server', header: batchHeader(1042, 413, 415, deflated), body: b64u(deflated) },
  { name: 'welcome as a frame (HTTP fallback), empty body, largest safe position', header: welcomeHeader, body: '' },
  { name: 'caughtUp after 2^32 positions', header: { t: 'caughtUp', pos: 4294967297 }, body: '' },
].map((c) => ({ ...c, frame: b64u(frame(c.header, Buffer.from(c.body, 'base64url'))), headerLength: Buffer.byteLength(JSON.stringify(c.header)) }));
const jsonlFrames = Buffer.concat([frame(batchHeader(1042, 413, 415, jsonl), jsonl), frame({ t: 'caughtUp', pos: 1042 })]);
frameCases.push({ name: 'stream: an uncompressed batch then caughtUp (HTTP fallback)', stream: true, frame: b64u(jsonlFrames), headers: [batchHeader(1042, 413, 415, jsonl), { t: 'caughtUp', pos: 1042 }] });
const short = frame({ ...batchHeader(1042, 413, 415, deflated), size: deflated.length + 5 }, deflated);
frameCases.push({ name: 'size says more bytes than there are', frame: b64u(short), valid: false, error: 'bad_request' });
frameCases.push({ name: 'header length past the end', frame: b64u(Buffer.from([0, 0, 1, 0, 0x7b, 0x7d])), valid: false, error: 'bad_request' });
frameCases.push({ name: 'header over 16 KiB', frame: b64u(Buffer.from([0, 0, 0x40, 0x01])), valid: false, error: 'too_large' });
write('frames.json', {
  about: 'Spec 15 §6.1: uint32 big-endian header length, UTF-8 JSON header, then the body. Cases without "valid" are valid.',
  cases: frameCases,
});

// ---------- 5. Segments ----------
const b2 = zlib.deflateRawSync(Buffer.from(JSON.stringify({ seq: 416, ts: T_2100, op: 'box.move', box: '0198f3c2-0000-7000-8000-0000000000c1', x: 140, y: 90 }) + '\n'), { level: 9 });
const segBytes = Buffer.concat([
  Buffer.from([0x4f, 0x53, 0x45, 0x47, 0, 0, 0, 1]),
  frame(batchHeader(1042, 413, 415, deflated), deflated),
  frame(batchHeader(1043, 416, 416, b2), b2),
]);
const segId = hex(sha256(segBytes));
write('segments.json', {
  about: 'Spec 15 §8: "OSEG" 00 00 00 01, then batch frames in position order. The id is the hex SHA-256 of the file; the segment message carries it base64url as digest.',
  cases: [
    { name: 'two batches', file: b64u(segBytes), id: segId, digest: b64u(sha256(segBytes)), firstPos: 1042, lastPos: 1043, frames: 2,
      message: { t: 'segment', firstPos: 1042, lastPos: 1043, url: `/api/v1/n/0198f3c2-0000-7000-8000-0000000000e1/seg/${segId}`, bytes: segBytes.length, digest: b64u(sha256(segBytes)) } },
    { name: 'wrong magic', file: b64u(Buffer.concat([Buffer.from('OSEG\0\0\0\x02', 'latin1'), segBytes.subarray(8)])), valid: false, error: 'bad_request' },
    { name: 'positions out of order', file: b64u(Buffer.concat([Buffer.from('OSEG\0\0\0\x01', 'latin1'), frame(batchHeader(1043, 416, 416, b2), b2), frame(batchHeader(1042, 413, 415, deflated), deflated)])), valid: false, error: 'bad_request' },
  ],
});

// ---------- 6. Codes ----------
const ALPHA = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
write('codes.json', {
  about: 'Spec 15 §2.1: 6 digits and a check digit (Damm), with or without one space or dash after the third (shown 482 9167). A wrong check digit is not a code. Codes made before 24 December 2026 were 6 digits, and before 20 December 8 characters from the alphabet, any case; both still work. Normalised to upper case without the separator.',
  alphabet: ALPHA,
  cases: [
    { input: '482 9167', normal: '4829167', valid: true },
    { input: '482-9167', normal: '4829167', valid: true },
    { input: '4829167', normal: '4829167', valid: true },
    { input: '000 0000', normal: '0000000', valid: true },
    { input: '482 9166', valid: false, why: 'wrong check digit' },
    { input: '483 9167', valid: false, why: 'one digit wrong' },
    { input: '428 9167', valid: false, why: 'two digits swapped' },
    { input: '482 916', normal: '482916', valid: true },
    { input: '482-916', normal: '482916', valid: true },
    { input: '482916', normal: '482916', valid: true },
    { input: '48291', valid: false, why: 'five digits' },
    { input: '48291671', valid: false, why: 'eight digits, with a 1 that the old alphabet does not have' },
    { input: '48 2916', valid: false, why: 'the space is after the third digit' },
    { input: 'K7MP-Q2XH', normal: 'K7MPQ2XH', valid: true },
    { input: 'k7mpq2xh', normal: 'K7MPQ2XH', valid: true },
    { input: 'k7mp q2xh', normal: 'K7MPQ2XH', valid: true },
    { input: 'K7MP-Q2X0', valid: false, why: '0 is not in the alphabet' },
    { input: 'K7MP-Q2XI', valid: false, why: 'I is not in the alphabet' },
    { input: 'K7MPQ2X', valid: false, why: 'seven characters' },
    { input: 'K7M-PQ-2XH', valid: false, why: 'two separators' },
  ],
});

// ---------- 7. Times ----------
write('times.json', {
  about: 'Spec 15 §2.5: times are Unix milliseconds in a 64-bit integer (JSON number). Each must round-trip through the implementation and its database unchanged, and compare correctly.',
  cases: [
    { name: 'now', ms: T_NOW, iso: new Date(T_NOW).toISOString() },
    { name: 'last 32-bit second', ms: 2147483647000, iso: new Date(2147483647000).toISOString() },
    { name: 'one second past the 32-bit edge', ms: T_2038, iso: new Date(T_2038).toISOString() },
    { name: 'year 2100', ms: T_2100, iso: new Date(T_2100).toISOString() },
    { name: 'largest allowed (2^53 - 1)', ms: 9007199254740991, iso: null },
  ],
  order: [T_NOW, 2147483647000, T_2038, T_2100, 9007199254740991],
});

// ---------- 8. Messages (schema examples) ----------
const M = (schema, def, value, valid = true) => ({ schema, def, valid, value });
write('messages.json', {
  about: 'Example messages and bodies, each checked against its JSON Schema in server/packages/protocol/schemas/. Invalid ones must be refused.',
  cases: [
    M('http', 'wellKnown', { org: '0198f3c2-7b1e-7cc3-9f10-3d2a8c41e977', name: 'Riverside High School', kind: 'school', server: '1.0.0', protocol: { min: 1, max: 1 }, minApp: '1.1.0', state: 'active', movedTo: null, features: ['spaces', 'personal', 'deviceCodes'] }),
    M('http', 'tokenPayload', pl(T_2100)),
    M('http', 'lookupRequest', { code: 'K7MP-Q2XH' }),
    M('http', 'joinRequest', { code: 'K7MP-Q2XH', device, publicKey: b64u(key.publicKey), boxKey: null, name: 'Sam Lee', memberId: '204518', email: null, platform: 'windows', appVersion: '1.1.0' }),
    M('http', 'joinRequest', { device, publicKey: b64u(key.publicKey), name: 'Sam Lee', platform: 'windows', appVersion: '1.1.0' }, false),
    M('http', 'signinStartRequest', { device, publicKey: b64u(key.publicKey), platform: 'windows', appVersion: '1.1.0', label: 'Room 4 laptop', port: 49152 }),
    M('http', 'signinStartRequest', { device, publicKey: b64u(key.publicKey) }, false),
    M('http', 'signinPoll', { state: 'done', code: 'K7MPQ2XH4NTR', as: 'Amy Wong' }),
    M('http', 'signinPoll', { state: 'failed', reason: 'wrong_domain' }),
    M('http', 'signinPoll', { state: 'maybe' }, false),
    M('management', 'signinConfigPut', { provider: 'google', clientId: 'client-123.apps.example', domains: ['school.example'], required: false }),
    M('management', 'signinConfigPut', { provider: 'github', clientId: 'x', domains: [], required: false }, false),
    M('http', 'join', { request: '0198f3c2-0000-7000-8000-0000000000f1', state: 'pending' }),
    M('live', 'fromClient', { t: 'hello', have: 1041, epoch: 'e1', live: true }),
    M('live', 'fromClient', pushHeader),
    M('live', 'fromClient', { ...pushHeader, codec: 'gzip' }, false),
    M('live', 'fromServer', welcomeHeader),
    M('live', 'fromServer', { t: 'ack', ref: 77, pos: 4294967297 }),
    M('live', 'fromServer', { t: 'nack', ref: 77, error: 'seq_conflict', lastSeq: 412 }),
    M('live', 'fromServer', { t: 'pace', sendEvery: 6000 }),
    M('live', 'fromServer', { t: 'pace', sendEvery: 500 }),
    M('live', 'fromServer', { t: 'pace', sendEvery: 499 }, false),
    M('live', 'fromServer', { t: 'caughtUp', pos: 9007199254740992 }, false),
    M('management', 'erase', { what: 'everything', confirm: 'Sam Lee' }),
    M('management', 'erase', { what: 'everything' }, false),
    M('management', 'grant', { subject: 'space:0198f3c2-0000-7000-8000-0000000000d9:member', level: 'read' }),
    M('management', 'updatesPatch', { auto: true, time: '02:30' }),
    M('management', 'updatesPatch', { time: '24:00' }, false),
    M('archive', 'archive', { format: 1, org: '0198f3c2-7b1e-7cc3-9f10-3d2a8c41e977', server: '1.0.0', createdAt: T_2100 }),
    M('common', 'error', { error: 'seq_conflict', message: 'Expected seq 413', lastSeq: 412 }),
    M('common', 'error', { error: 'teapot', message: 'no' }, false),
  ],
});

console.log('wrote', fs.readdirSync(OUT).join(', '));
