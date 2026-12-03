// An ink blob is untrusted bytes: it arrives from other devices, from imports
// and from notebooks someone sends. A few of those bytes must not be able to
// ask for a gigabyte (cluster 3 of the issue sweep).
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/ink/ink_codec.dart';

List<int> uvar(int n) {
  final out = <int>[];
  var v = n;
  while (v >= 0x80) {
    out.add((v & 0x7F) | 0x80);
    v >>= 7;
  }
  out.add(v);
  return out;
}

/// `OIS1`, version 1, stored (not deflated), then [payload].
Uint8List blob(List<int> payload) =>
    Uint8List.fromList([0x4F, 0x49, 0x53, 0x31, 1, 0, ...payload]);

void decode(Uint8List b) =>
    InkCodec.decode(b, originX: 0, originY: 0);

void main() {
  // flags, scale, then the field under test.
  final head = [0, ...uvar(64)];
  final bounds = [0, 0, 0, 0];

  test('a stroke count larger than the blob is refused, not allocated', () {
    expect(() => decode(blob([...head, ...uvar(1 << 40), ...bounds])),
        throwsFormatException);
  });

  test('a brush count larger than the blob is refused', () {
    expect(
        () => decode(
            blob([...head, ...uvar(0), ...bounds, ...uvar(1 << 40)])),
        throwsFormatException);
  });

  test('a colour name longer than the blob is refused', () {
    expect(
        () => decode(blob([
              ...head, ...uvar(1), ...bounds, //
              ...uvar(1), 0, 2, ...uvar(1 << 40), //
            ])),
        throwsFormatException);
  });

  test('a stroke longer than the blob is refused', () {
    // One brush (pen, default colour, size 1, opacity 255), one stroke that
    // claims 2^40 points.
    expect(
        () => decode(blob([
              ...head, ...uvar(1), ...bounds, //
              ...uvar(1), 0, 0, ...uvar(64), 255, //
              ...uvar(0), // base time
              0, ...uvar(0), ...uvar(0), ...uvar(1 << 40),
            ])),
        throwsFormatException);
  });

  test('a stroke naming a brush that does not exist is refused', () {
    expect(
        () => decode(blob([
              ...head, ...uvar(1), ...bounds, //
              ...uvar(1), 0, 0, ...uvar(64), 255, //
              ...uvar(0),
              0, ...uvar(5), ...uvar(0), ...uvar(0),
            ])),
        throwsFormatException);
  });

  test('an honest blob still round-trips', () {
    final b = blob([
      ...head, ...uvar(1), ...bounds, //
      ...uvar(1), 0, 0, ...uvar(64), 255, //
      ...uvar(0),
      0, ...uvar(0), ...uvar(0), ...uvar(2), //
      2, 2, // x deltas (zigzag): +1, +1
      4, 4, // y deltas
    ]);
    final strokes = InkCodec.decode(b, originX: 0, originY: 0);
    expect(strokes.single.x.length, 2);
  });
}
