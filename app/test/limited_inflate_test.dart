// Inflating bytes someone else sent must stop at a ceiling, not at the end of
// memory (cluster 3 of the issue sweep, ink blobs and zip entries).
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/limited_inflate.dart';
import 'package:openote/ink/ink_codec.dart';

void main() {
  final zeros = Uint8List(4 << 20); // 4 MiB, a few KiB deflated
  final z = ZLibEncoder().encode(zeros);

  test('output under the ceiling comes back whole', () {
    expect(inflateLimited(z, 8 << 20).length, zeros.length);
  });

  test('output over the ceiling throws', () {
    expect(() => inflateLimited(z, 1 << 20), throwsFormatException);
  });

  test('a raw deflate stream is handled the same way', () {
    final raw = ZLibCodec(raw: true).encode(zeros);
    expect(inflateLimited(raw, 8 << 20, raw: true).length, zeros.length);
    expect(() => inflateLimited(raw, 1 << 20, raw: true), throwsFormatException);
  });

  test('an ink blob that inflates past the ceiling is refused', () {
    final payload = Uint8List(1 << 20);
    final blob = Uint8List.fromList(
        [0x4F, 0x49, 0x53, 0x31, 1, 1, ...ZLibEncoder().encode(payload)]);
    final old = InkCodec.maxPayloadBytes;
    addTearDown(() => InkCodec.maxPayloadBytes = old);
    InkCodec.maxPayloadBytes = 1 << 16;
    expect(() => InkCodec.decodeHeader(blob), throwsFormatException);
    expect(() => InkCodec.decode(blob, originX: 0, originY: 0),
        throwsFormatException);
  });
}
