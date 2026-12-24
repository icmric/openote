// Checks docs/specs/vectors/15/ against the rules of spec 15, independently of generate.mjs.
// Run: node server/tools/vectors/check.mjs   (schemas: python3 server/tools/vectors/check_schemas.py)
import crypto from 'node:crypto';
import zlib from 'node:zlib';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const here = path.dirname(fileURLToPath(import.meta.url));
const DIR = path.resolve(here, '../../../docs/specs/vectors/15');
const load = (n) => JSON.parse(fs.readFileSync(path.join(DIR, n), 'utf8'));
const unb = (s) => Buffer.from(s, 'base64url');
const sha = (b) => crypto.createHash('sha256').update(b).digest();
let failures = 0, passes = 0;
const expect = (ok, what) => { if (ok) passes++; else { failures++; console.error('FAIL', what); } };

// Signatures: verify with the public key only.
const sig = load('signatures.json');
const spki = Buffer.concat([Buffer.from('302a300506032b6570032100', 'hex'), unb(sig.publicKey)]);
const pub = crypto.createPublicKey({ key: spki, format: 'der', type: 'spki' });
function serverAccepts(c) {
  const parsed = Object.fromEntries(c.header.split(',').map((kv) => [kv.slice(0, kv.indexOf('=')), kv.slice(kv.indexOf('=') + 1)]));
  const t = Number(parsed.t);
  if (!Number.isSafeInteger(t)) return false;
  if (Math.abs((c.serverTime ?? t) - t) > 60000) return false;
  const text = `openote-req-v1\n${c.checkOrigin ?? sig.origin}\n${c.method}\n${c.path}\n${t}\n${sha(Buffer.from(c.body, 'utf8')).toString('hex')}`;
  return crypto.verify(null, Buffer.from(text), pub, unb(parsed.s));
}
for (const c of sig.requests) expect(serverAccepts(c) === c.valid, `signature: ${c.name}`);
expect(crypto.verify(null, Buffer.from(`openote-session-v1\n${sig.origin}\n${sig.session.nonce}`), pub, unb(sig.session.signature)), 'session signature');
const seedKey = crypto.createPrivateKey({ key: Buffer.concat([Buffer.from('302e020100300506032b657004220420', 'hex'), Buffer.from(sig.seed, 'hex')]), format: 'der', type: 'pkcs8' });
const derived = crypto.createPublicKey(seedKey).export({ format: 'der', type: 'spki' }).subarray(12);
expect(derived.toString('base64url') === sig.publicKey, 'public key comes from the seed');
expect(sig.publicKey === '11qYAYKxCrfVS_7TyWQHOg7hcvPapiMlrwIaaPcHURo', 'RFC 8032 test 1 public key');

// Tokens.
const tok = load('tokens.json');
function tokenAccepted(c) {
  const parts = c.token.split('.');
  if (parts.length !== 3 || parts[0] !== 'v1') return false;
  let payload; try { payload = JSON.parse(unb(parts[1]).toString('utf8')); } catch { return false; }
  const k = tok.keys[payload.k]; if (!k) return false;
  const mac = crypto.createHmac('sha256', unb(k)).update(`v1.${parts[1]}`).digest();
  if (!crypto.timingSafeEqual(mac, unb(parts[2]).length === 32 ? unb(parts[2]) : Buffer.alloc(32))) return false;
  if (payload.exp - payload.iat > 3600000) return false;
  if (c.now >= payload.exp) return false;
  if (payload.g < c.orgGeneration) return false;
  return true;
}
for (const c of tok.cases) expect(tokenAccepted(c) === c.valid, `token: ${c.name}`);

// Batches.
const bat = load('batches.json');
for (const c of bat.cases) {
  const body = unb(c.body);
  expect(sha(body).toString('base64url') === c.digest, `batch digest: ${c.name}`);
  const lines = (c.codec === 'jsonl+deflate' ? zlib.inflateRawSync(body) : body).toString('utf8');
  if (c.inflated) expect(lines === unb(c.inflated).toString('utf8'), `batch inflates: ${c.name}`);
  const seqs = lines.trimEnd().split('\n').map((l) => JSON.parse(l).seq);
  expect(seqs[0] === c.firstSeq && seqs.at(-1) === c.lastSeq && seqs.every((s, i) => i === 0 || s === seqs[i - 1] + 1), `batch seqs contiguous: ${c.name}`);
}

// Frames: uint32 BE header length, header, then `size` body bytes. Frames may follow each other.
const err = (code) => Object.assign(new Error(code), { code });
function readFrames(buf) {
  const out = []; let at = 0;
  while (at < buf.length) {
    if (buf.length - at < 4) throw err('bad_request');
    const h = buf.readUInt32BE(at);
    if (h > 16384) throw err('too_large');
    if (at + 4 + h > buf.length) throw err('bad_request');
    let header; try { header = JSON.parse(buf.subarray(at + 4, at + 4 + h).toString('utf8')); } catch { throw err('bad_request'); }
    at += 4 + h;
    const size = header.size ?? 0;
    if (!Number.isSafeInteger(size) || size < 0 || at + size > buf.length) throw err('bad_request');
    if ((header.t === 'push' || header.t === 'batch') !== (size > 0)) throw err('bad_request');
    out.push({ header, body: buf.subarray(at, at + size) });
    at += size;
  }
  return out;
}
const fr = load('frames.json');
for (const c of fr.cases) {
  const buf = unb(c.frame);
  if (c.valid === false) {
    let code = null; try { readFrames(buf); } catch (e) { code = e.code; }
    expect(code === c.error, `frame refused: ${c.name}`);
    continue;
  }
  const frames = readFrames(buf);
  if (c.stream) {
    expect(JSON.stringify(frames.map((f) => f.header)) === JSON.stringify(c.headers), `stream headers: ${c.name}`);
    continue;
  }
  expect(frames.length === 1 && JSON.stringify(frames[0].header) === JSON.stringify(c.header) && buf.readUInt32BE(0) === c.headerLength, `frame header: ${c.name}`);
  expect(frames[0].body.toString('base64url') === c.body, `frame body: ${c.name}`);
  if (c.header.t === 'push') expect(sha(frames[0].body).toString('base64url') === c.header.digest, `push digest: ${c.name}`);
}

// Segments: magic, then batch frames in position order.
function readSegment(buf) {
  if (buf.length < 8 || buf.subarray(0, 8).toString('latin1') !== 'OSEG\0\0\0\x01') throw err('bad_request');
  const frames = readFrames(buf.subarray(8));
  frames.forEach((f, i) => {
    if (f.header.t !== 'batch') throw err('bad_request');
    if (i > 0 && f.header.pos <= frames[i - 1].header.pos) throw err('bad_request');
  });
  return frames;
}
const seg = load('segments.json');
for (const c of seg.cases) {
  const buf = unb(c.file);
  if (c.valid === false) {
    let code = null; try { readSegment(buf); } catch (e) { code = e.code; }
    expect(code === c.error, `segment refused: ${c.name}`);
    continue;
  }
  expect(sha(buf).toString('hex') === c.id && sha(buf).toString('base64url') === c.digest && c.message.digest === c.digest && c.message.bytes === buf.length, `segment id and digest: ${c.name}`);
  const b = readSegment(buf);
  expect(b.length === c.frames && b[0].header.pos === c.firstPos && b.at(-1).header.pos === c.lastPos, `segment frames: ${c.name}`);
  expect(b.every((f) => zlib.inflateRawSync(f.body).toString('utf8').endsWith('\n')), `segment bodies inflate: ${c.name}`);
}

// Codes.
const codes = load('codes.json');
const re = new RegExp(`^(\\d{3}[- ]?\\d{3,4}|[${codes.alphabet}]{4}[- ]?[${codes.alphabet}]{4})$`);
// Damm's check digit, worked out here on its own from the quasigroup rather than from the server's code.
const Q10 = [[0,3,1,7,5,9,8,6,4,2],[7,0,9,2,1,5,4,8,6,3],[4,2,0,6,8,7,1,3,5,9],[1,7,5,0,9,8,3,4,2,6],[6,1,2,3,0,4,5,9,7,8],[3,6,7,4,2,0,9,5,8,1],[5,8,6,9,7,2,0,1,3,4],[8,9,4,5,3,6,2,0,1,7],[9,4,3,8,6,1,7,2,0,5],[2,5,8,1,4,3,6,7,9,0]];
for (const c of codes.cases) {
  const up = c.input.toUpperCase();
  const digits = up.replace(/[- ]/, '');
  const ok = re.test(up) && (digits.length !== 7 || [...digits].reduce((r, d) => Q10[r][d], 0) === 0);
  expect(ok === c.valid && (!ok || up.replace(/[- ]/, '') === c.normal), `code: ${c.input}`);
}

// Times: exact in a double, ISO matches, order holds, and a 32-bit seconds field would have broken.
const times = load('times.json');
for (const c of times.cases) {
  expect(Number.isSafeInteger(c.ms) && (c.iso === null || new Date(c.ms).toISOString() === c.iso), `time: ${c.name}`);
  expect(JSON.parse(JSON.stringify({ t: c.ms })).t === c.ms && BigInt(c.ms).toString() === String(c.ms), `time round-trips: ${c.name}`);
}
expect(times.order.every((t, i) => i === 0 || t > times.order[i - 1]), 'times in order');
expect(((2147483648000 / 1000) | 0) < 0, 'a 32-bit seconds field would wrap (why §2.5 exists)');

console.log(`${passes} passed, ${failures} failed`);
process.exit(failures ? 1 : 0);
