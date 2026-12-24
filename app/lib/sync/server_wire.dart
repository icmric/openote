/// **The Openote Server's wire format**, as the app reads and writes it
/// (spec 15; docs/server/13-app-sync-plan.md §3).
///
/// Pure functions and small value classes with no I/O, so every rule here is
/// checked against the same test vectors the server passes
/// (`docs/specs/vectors/15/`). Nothing in this file talks to a network or a
/// disk.
library;

import 'dart:convert';
import 'dart:io' show ZLibDecoder, ZLibEncoder;
import 'dart:typed_data';

import 'package:crypto/crypto.dart' as c;
import 'package:pinenacl/ed25519.dart' show Signature, SigningKey, VerifyKey;

// ── Limits (spec 15 §2.2) ───────────────────────────────────────────────────

abstract final class WireLimits {
  static const frameHeader = 16 * 1024;
  static const batchBody = 1024 * 1024;
  static const opsPerBatch = 10000;
  static const inflated = 64 * 1024 * 1024;
  static const refsPerBatch = 1000;
  static const missingIds = 1000;
  static const singleUpload = 50 * 1024 * 1024;
  static const uploadPart = 8 * 1024 * 1024;
  static const deviceDoc = 64 * 1024;
}

/// Something on the wire is not what the spec allows. [code] is the spec's
/// error name (`bad_request`, `too_large`, `digest_mismatch`).
class WireError implements Exception {
  const WireError(this.code, this.detail);
  final String code;
  final String detail;
  @override
  // stays-english: a note for the log and Details, not a message
  String toString() => 'WireError($code): $detail';
}

// ── base64url, no padding (spec 15 §2.1) ────────────────────────────────────

String b64url(List<int> bytes) =>
    base64Url.encode(bytes).replaceAll('=', '');

Uint8List unb64url(String s) {
  final pad = (4 - s.length % 4) % 4;
  return base64Url.decode(s + '=' * pad);
}

Uint8List sha256Bytes(List<int> bytes) =>
    Uint8List.fromList(c.sha256.convert(bytes).bytes);

// ── Frames (spec 15 §6.1) ───────────────────────────────────────────────────

class Frame {
  Frame(this.header, [Uint8List? body]) : body = body ?? Uint8List(0);
  final Map<String, dynamic> header;
  final Uint8List body;
  String get type => header['t'] as String? ?? '';
}

/// One frame: the header with `size` set to the body's length when there is a
/// body (a batch), then the body.
Uint8List encodeFrame(Map<String, dynamic> header, [Uint8List? body]) {
  final h = {...header};
  if (body != null) h['size'] = body.length;
  final hb = utf8.encode(jsonEncode(h));
  if (hb.length > WireLimits.frameHeader) {
    throw const WireError('too_large', 'frame header over 16 KiB');
  }
  final out = Uint8List(4 + hb.length + (body?.length ?? 0));
  ByteData.sublistView(out).setUint32(0, hb.length);
  out.setRange(4, 4 + hb.length, hb);
  if (body != null) out.setRange(4 + hb.length, out.length, body);
  return out;
}

/// Every frame in [bytes], which hold frames back to back with nothing
/// between (a stream or a segment's tail). Throws [WireError] on anything that
/// does not add up exactly.
List<Frame> decodeFrames(Uint8List bytes, {int from = 0}) {
  final out = <Frame>[];
  final view = ByteData.sublistView(bytes);
  var at = from;
  while (at < bytes.length) {
    if (bytes.length - at < 4) {
      throw const WireError('bad_request', 'frame cut short');
    }
    final h = view.getUint32(at);
    if (h > WireLimits.frameHeader) {
      throw const WireError('too_large', 'frame header over 16 KiB');
    }
    if (at + 4 + h > bytes.length) {
      throw const WireError('bad_request', 'header length past the end');
    }
    final Object? header;
    try {
      header = jsonDecode(utf8.decode(bytes.sublist(at + 4, at + 4 + h)));
    } catch (_) {
      throw const WireError('bad_request', 'header is not JSON');
    }
    if (header is! Map<String, dynamic>) {
      throw const WireError('bad_request', 'header is not an object');
    }
    final size = header['size'] ?? 0;
    if (size is! int || size < 0) {
      throw const WireError('bad_request', 'size is not a length');
    }
    final start = at + 4 + h;
    if (start + size > bytes.length) {
      throw const WireError('bad_request', 'size says more bytes than there are');
    }
    out.add(Frame(header, Uint8List.sublistView(bytes, start, start + size)));
    at = start + size;
  }
  return out;
}

// ── Batches (spec 15 §7.1) ──────────────────────────────────────────────────

const codecJsonl = 'jsonl';
const codecDeflate = 'jsonl+deflate';

/// A batch body ready to send.
class EncodedBatch {
  EncodedBatch(this.body, this.codec)
      : digest = b64url(sha256Bytes(body));
  final Uint8List body;
  final String codec;

  /// SHA-256 of the body as sent, base64url.
  final String digest;
}

/// The lines, each followed by `\n`, raw DEFLATE (the spec's SHOULD).
EncodedBatch encodeBatch(List<String> lines, {bool deflate = true}) {
  final text = StringBuffer();
  for (final l in lines) {
    if (l.contains('\n')) {
      throw const WireError('bad_request', 'a log line holds a newline');
    }
    text
      ..write(l)
      ..write('\n');
  }
  final raw = Uint8List.fromList(utf8.encode(text.toString()));
  if (!deflate) return EncodedBatch(raw, codecJsonl);
  return EncodedBatch(
      Uint8List.fromList(ZLibEncoder(raw: true, level: 6).convert(raw)),
      codecDeflate);
}

/// The lines of a received batch body. Inflates within [limit] bytes and
/// refuses past it (a small body can inflate to gigabytes). A torn last line
/// cannot happen here (the body ends with `\n`); a body that does not is
/// refused rather than guessed at.
List<String> decodeBatch(String codec, Uint8List body,
    {int limit = WireLimits.inflated}) {
  final Uint8List raw;
  switch (codec) {
    case codecJsonl:
      raw = body;
    case codecDeflate:
      raw = _inflate(body, limit);
    default:
      throw WireError('bad_request', 'codec $codec is not known');
  }
  if (raw.length > limit) {
    throw const WireError('too_large', 'batch over 64 MiB');
  }
  // A batch holds at least one op. Nothing at all is also what a cut-short
  // DEFLATE stream can inflate to, so it is refused, not read as empty.
  if (raw.isEmpty) throw const WireError('bad_request', 'empty batch');
  if (raw.last != 0x0a) {
    throw const WireError('bad_request', 'batch does not end with a newline');
  }
  final text = utf8.decode(raw);
  final lines = text.split('\n');
  lines.removeLast(); // after the final '\n'
  return lines;
}

Uint8List _inflate(Uint8List body, int limit) {
  final sink = _Capped(limit);
  final conv = ZLibDecoder(raw: true).startChunkedConversion(sink);
  try {
    // In slices, so a bomb is stopped near the limit rather than after it has
    // all been inflated.
    for (var i = 0; i < body.length; i += 64 * 1024) {
      conv.add(Uint8List.sublistView(
          body, i, i + 64 * 1024 > body.length ? body.length : i + 64 * 1024));
    }
    conv.close();
  } on WireError {
    rethrow;
  } catch (e) {
    throw WireError('bad_request', 'body does not inflate: $e');
  }
  return sink.bytes();
}

class _Capped implements Sink<List<int>> {
  _Capped(this.limit);
  final int limit;
  final BytesBuilder _b = BytesBuilder(copy: false);
  @override
  void add(List<int> data) {
    if (_b.length + data.length > limit) {
      throw const WireError('too_large', 'batch over 64 MiB');
    }
    _b.add(data);
  }

  @override
  void close() {}
  Uint8List bytes() => _b.takeBytes();
}

// ── Segments (spec 15 §8) ───────────────────────────────────────────────────

const _segMagic = [0x4f, 0x53, 0x45, 0x47, 0x00, 0x00, 0x00, 0x01];

/// The batch frames of a segment file, after checking its SHA-256 against
/// [digest] (base64url, from the `segment` message), its magic, and that
/// positions only go up.
List<Frame> decodeSegment(Uint8List file, String digest) {
  if (b64url(sha256Bytes(file)) != digest) {
    throw const WireError('digest_mismatch', 'segment does not match its digest');
  }
  if (file.length < 8) throw const WireError('bad_request', 'not a segment');
  for (var i = 0; i < 8; i++) {
    if (file[i] != _segMagic[i]) {
      throw const WireError('bad_request', 'wrong magic');
    }
  }
  final frames = decodeFrames(file, from: 8);
  var last = -1;
  for (final f in frames) {
    final pos = f.header['pos'];
    if (f.type != 'batch' || pos is! int || pos <= last) {
      throw const WireError('bad_request', 'positions out of order');
    }
    last = pos;
  }
  return frames;
}

// ── Keys and signatures (spec 15 §3, §4.3) ──────────────────────────────────

/// This device's Ed25519 key on one server. The seed is what is kept, in the
/// operating system's credential store and nowhere else.
class DeviceKey {
  DeviceKey._(this._key);
  factory DeviceKey.generate() => DeviceKey._(SigningKey.generate());
  factory DeviceKey.fromSeed(Uint8List seed) =>
      DeviceKey._(SigningKey.fromSeed(seed));

  final SigningKey _key;

  Uint8List get seed => Uint8List.fromList(_key.seed);
  Uint8List get publicKey =>
      Uint8List.fromList(_key.verifyKey);

  Uint8List sign(List<int> message) => Uint8List.fromList(
      _key.sign(Uint8List.fromList(message)).signature);

  static bool verify(Uint8List publicKey, List<int> message, Uint8List sig) {
    try {
      return VerifyKey(publicKey).verify(
          signature: Signature(sig), message: Uint8List.fromList(message));
    } catch (_) {
      return false;
    }
  }
}

/// The text a signed request signs (spec 15 §3.2).
String signedRequestText(String origin, String method, String pathAndQuery,
        int time, List<int> body) =>
    'openote-req-v1\n$origin\n${method.toUpperCase()}\n$pathAndQuery\n$time\n'
    '${c.sha256.convert(body)}';

/// The `Openote-Signature` header for one request.
String signatureHeader(DeviceKey key, String device, String origin,
    String method, String pathAndQuery, int time, List<int> body) {
  final s = key.sign(utf8.encode(
      signedRequestText(origin, method, pathAndQuery, time, body)));
  return 't=$time,d=$device,s=${b64url(s)}';
}

/// The text signed to start a session (spec 15 §4.3).
String sessionText(String origin, String nonce) =>
    'openote-session-v1\n$origin\n$nonce';

/// When a session token runs out, from its own payload (spec 15 §4.3), or
/// null when it cannot be read. The app never checks the MAC (it has no key);
/// this only says when to get a new one.
int? tokenExpires(String token) {
  final parts = token.split('.');
  if (parts.length != 3 || parts[0] != 'v1') return null;
  try {
    final j = jsonDecode(utf8.decode(unb64url(parts[1])));
    final exp = j is Map ? j['exp'] : null;
    return exp is int ? exp : null;
  } catch (_) {
    return null;
  }
}

// ── Addresses (spec 15 §2.1, §2.3) ──────────────────────────────────────────

/// A server address as the person typed it, made into an origin
/// (`https://host[:port]`), or null when it is not one the app may use.
///
/// **Plain http only for this device or a private network**, the same rule
/// the server's LAN test mode follows. Anything else must be https, and a
/// public http address is refused rather than tried: a session token sent in
/// the clear is a session anyone on the way can use.
String? serverOrigin(String typed) {
  var t = typed.trim();
  if (t.isEmpty) return null;
  if (!t.contains('://')) t = 'https://$t';
  final Uri u;
  try {
    u = Uri.parse(t);
  } catch (_) {
    return null;
  }
  if (u.host.isEmpty || u.userInfo.isNotEmpty) return null;
  final host = u.host.toLowerCase();
  if (u.scheme == 'http') {
    if (!plainHttpAllowed(host)) return null;
  } else if (u.scheme != 'https') {
    return null;
  }
  final standard = (u.scheme == 'https' && u.port == 443) ||
      (u.scheme == 'http' && u.port == 80);
  return '${u.scheme}://$host${u.hasPort && !standard ? ':${u.port}' : ''}';
}

bool plainHttpAllowed(String host) {
  if (host == 'localhost' || host.endsWith('.local')) return true;
  // A whole dotted-quad address, so `10.example.com` is not taken for one.
  final m = RegExp(r'^(\d{1,3})\.(\d{1,3})\.(\d{1,3})\.(\d{1,3})$')
      .firstMatch(host);
  if (m == null) return false;
  final p = [for (var i = 1; i <= 4; i++) int.parse(m.group(i)!)];
  if (p.any((n) => n > 255)) return false;
  return p[0] == 127 ||
      p[0] == 10 ||
      (p[0] == 192 && p[1] == 168) ||
      (p[0] == 172 && p[1] >= 16 && p[1] <= 31);
}

/// Damm's check digit (spec 15 §2.1): one wrong digit, or two neighbours
/// swapped, never passes, so a typing mistake is caught here without asking
/// the server, where it would count as a guess.
bool codeDigitsPass(String digits) {
  const table = [
    '0317598642', '7092154863', '4206871359', '1750983426', '6123045978', //
    '3674209581', '5869720134', '8945362017', '9438617205', '2581436790',
  ];
  var row = 0;
  for (final d in digits.codeUnits) {
    row = table[row].codeUnitAt(d - 48) - 48;
  }
  return row == 0;
}

/// Short codes: six digits and a check digit (`482 9167`), the six digits
/// from before it, or eight characters; any case, one `-` or space ignored
/// (spec 15 §2.1). Null also when the check digit is wrong.
String? normaliseCode(String typed) {
  final up = typed.trim().toUpperCase();
  if (!RegExp(r'^(\d{3}[- ]?\d{3,4}|[A-Z0-9]{4}[- ]?[A-Z0-9]{4})$').hasMatch(up)) {
    return null;
  }
  final t = up.replaceFirst(RegExp(r'[- ]'), '');
  if (t.length == 6) return t;
  if (t.length == 7) return codeDigitsPass(t) ? t : null;
  return RegExp(r'^[ABCDEFGHJKMNPQRSTUVWXYZ23456789]{8}$').hasMatch(t)
      ? t
      : null;
}
