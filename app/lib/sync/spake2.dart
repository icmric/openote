/// **SPAKE2**: two devices that know the same few letters end up with the same
/// strong key, and anyone between them learns nothing they could test guesses
/// against later. One wrong guess costs one try, which the code counts.
///
/// This is the published protocol of Abdalla and Pointcheval over the Ed25519
/// group, byte for byte as the Python `spake2` package and Magic Wormhole speak
/// it. RFC 9382 is the same protocol with other fixed points and another
/// transcript, so the RFC's own test values do not apply here. It is checked against that separate implementation
/// (`test/spake2_test.dart`, vectors made by `tool/make_spake2_vectors.py`) and
/// not only against itself. Nothing here is Openote's own idea, and nothing
/// here should be: see docs/server/28-your-devices.md before changing a line.
///
/// Every value is used once and thrown away with the object. The arithmetic is
/// on [BigInt], which does not take the same time for every number; each run
/// has a fresh secret, so there is nothing to average over.
library;

import 'dart:convert';
import 'dart:math' show Random;
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

final BigInt _p = (BigInt.one << 255) - BigInt.from(19);
final BigInt _order = (BigInt.one << 252) +
    BigInt.parse('27742317777372353535851937790883648493');
final BigInt _d =
    (-BigInt.from(121665) * BigInt.from(121666).modInverse(_p)) % _p;
final BigInt _two = BigInt.two;

/// A point in extended coordinates (x = X/Z, y = Y/Z, T = XY/Z).
class _Point {
  const _Point(this.x, this.y, this.z, this.t);
  final BigInt x, y, z, t;

  static final zero = _Point(BigInt.zero, BigInt.one, BigInt.one, BigInt.zero);

  /// The complete addition law for this curve: right for every pair of points,
  /// a point and itself included, so there is one formula and no special case.
  _Point operator +(_Point o) {
    final a = ((y - x) * (o.y - o.x)) % _p;
    final b = ((y + x) * (o.y + o.x)) % _p;
    final c = (t * _two * _d % _p) * o.t % _p;
    final dd = z * _two * o.z % _p;
    final e = b - a, f = dd - c, g = dd + c, h = b + a;
    return _Point(e * f % _p, g * h % _p, f * g % _p, e * h % _p);
  }

  _Point operator -() => _Point((-x) % _p, y, z, (-t) % _p);

  /// Always the same number of steps, whatever [k] is.
  _Point times(BigInt k) {
    var out = zero;
    for (var i = 255; i >= 0; i--) {
      out = out + out;
      final more = out + this;
      if ((k >> i).isOdd) out = more;
    }
    return out;
  }

  bool get isZero => x == BigInt.zero && (y - z) % _p == BigInt.zero;

  Uint8List encode() {
    final zi = z.modInverse(_p);
    final ax = x * zi % _p, ay = y * zi % _p;
    return _toLittle(ay | ((ax & BigInt.one) << 255));
  }

  /// The point [b] names, or null when it is not one this group uses: off the
  /// curve, the zero point, or in one of the small subgroups an attacker sends
  /// to learn something about the secret.
  static _Point? decode(Uint8List b) {
    if (b.length != 32) return null;
    final raw = _fromLittle(b);
    final y = raw & ((BigInt.one << 255) - BigInt.one);
    if (y >= _p) return null;
    final u = (y * y - BigInt.one) % _p;
    final v = (_d * y * y + BigInt.one) % _p;
    final xx = u * v.modInverse(_p) % _p;
    var x = xx.modPow((_p + BigInt.from(3)) >> 3, _p);
    if ((x * x - xx) % _p != BigInt.zero) {
      x = x * _two.modPow((_p - BigInt.one) >> 2, _p) % _p;
    }
    if ((x * x - xx) % _p != BigInt.zero) return null;
    if (x == BigInt.zero && raw >> 255 == BigInt.one) return null;
    if ((x & BigInt.one) != raw >> 255) x = _p - x;
    final p = _Point(x, y, BigInt.one, x * y % _p);
    if (p.isZero || !p.times(_order).isZero) return null;
    return p;
  }
}

BigInt _fromLittle(List<int> b) {
  var n = BigInt.zero;
  for (final x in b.reversed) {
    n = (n << 8) | BigInt.from(x);
  }
  return n;
}

Uint8List _toLittle(BigInt n) {
  final out = Uint8List(32);
  final mask = BigInt.from(255);
  for (var i = 0; i < 32; i++) {
    out[i] = ((n >> (8 * i)) & mask).toInt();
  }
  return out;
}

Uint8List _hex(String h) => Uint8List.fromList([
      for (var i = 0; i < h.length; i += 2)
        int.parse(h.substring(i, i + 2), radix: 16)
    ]);

final _base = _Point.decode(
    _hex('5866666666666666666666666666666666666666666666666666666666666666'))!;

/// The two fixed points of the protocol, one for each side. Nobody knows how
/// either relates to the base point: they come out of a hash of "M" and "N".
final _m = _Point.decode(
    _hex('15cfd18e385952982b6a8f8c7854963b58e34388c8e6dae891db756481a02312'))!;
final _n = _Point.decode(
    _hex('f04f2e7eb734b2a8f8b472eaf9c3c632576ac64aea650b496a8a20ff00e583c3'))!;

/// RFC 5869 with SHA-256.
Uint8List hkdf(List<int> key, String info, int length,
    {List<int> salt = const []}) {
  final prk =
      Hmac(sha256, salt.isEmpty ? Uint8List(32) : salt).convert(key).bytes;
  final out = <int>[];
  var last = <int>[];
  for (var i = 1; out.length < length; i++) {
    last = Hmac(sha256, prk).convert([...last, ...utf8.encode(info), i]).bytes;
    out.addAll(last);
  }
  return Uint8List.fromList(out.sublist(0, length));
}

/// The message from the other device cannot be one this protocol sends.
class Spake2Refused implements Exception {
  const Spake2Refused();
}

/// One side of one exchange. Send [message], then [finish] once with what the
/// other side sent.
class Spake2 {
  /// [first] is the side the protocol calls A. Both sides give the same
  /// [idFirst] and [idSecond]: who each of them is meant to be. With another
  /// value on either side the keys differ, as they do for a wrong [password].
  Spake2(
      {required List<int> password,
      required this.first,
      required List<int> idFirst,
      required List<int> idSecond,
      BigInt? debugSecret})
      : _password = Uint8List.fromList(password),
        _idFirst = Uint8List.fromList(idFirst),
        _idSecond = Uint8List.fromList(idSecond),
        _secret = debugSecret ?? _randomScalar(),
        _w = _passwordScalar(password) {
    message = (_base.times(_secret!) + (first ? _m : _n).times(_w)).encode();
  }

  final bool first;
  final Uint8List _password, _idFirst, _idSecond;
  final BigInt _w;
  BigInt? _secret;

  /// What this side sends.
  late final Uint8List message;

  static BigInt _passwordScalar(List<int> password) {
    var n = BigInt.zero;
    for (final x in hkdf(password, 'SPAKE2 pw', 48)) {
      n = (n << 8) | BigInt.from(x);
    }
    return n % _order;
  }

  static BigInt _randomScalar() {
    final r = Random.secure();
    // 512 bits, so that taking the remainder favours no number.
    final n = _fromLittle([for (var i = 0; i < 64; i++) r.nextInt(256)]);
    return n % (_order - BigInt.one) + BigInt.one;
  }

  /// The shared key: 32 bytes, the same on both sides only if both knew the
  /// same password. Whether they did has still to be proved by the caller.
  Uint8List finish(Uint8List theirs) {
    final secret = _secret;
    if (secret == null) throw StateError('a SPAKE2 exchange is used once');
    _secret = null;
    final point = _Point.decode(theirs);
    if (point == null || sameBytes(theirs, message))
      throw const Spake2Refused();
    final k = (point + -((first ? _n : _m).times(_w))).times(secret);
    if (k.isZero) throw const Spake2Refused();
    List<int> h(List<int> b) => sha256.convert(b).bytes;
    return Uint8List.fromList(h([
      ...h(_password),
      ...h(_idFirst),
      ...h(_idSecond),
      ...(first ? message : theirs),
      ...(first ? theirs : message),
      ...k.encode(),
    ]));
  }
}

/// Whether two byte strings are the same, looking at every byte.
bool sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var diff = 0;
  for (var i = 0; i < a.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}
