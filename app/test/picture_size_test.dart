import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/picture_size.dart';

Uint8List _png(int w, int h) {
  final d = ByteData(33);
  for (final (i, v) in [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A].indexed) {
    d.setUint8(i, v);
  }
  d.setUint32(8, 13);
  for (final (i, c) in 'IHDR'.codeUnits.indexed) {
    d.setUint8(12 + i, c);
  }
  d.setUint32(16, w);
  d.setUint32(20, h);
  return d.buffer.asUint8List();
}

Uint8List _gif(int w, int h) {
  final d = ByteData(32);
  for (final (i, c) in 'GIF89a'.codeUnits.indexed) {
    d.setUint8(i, c);
  }
  d.setUint16(6, w, Endian.little);
  d.setUint16(8, h, Endian.little);
  return d.buffer.asUint8List();
}

Uint8List _jpeg(int w, int h) {
  final d = ByteData(40);
  d.setUint8(0, 0xFF);
  d.setUint8(1, 0xD8);
  // An APP0 piece first, then the frame.
  d.setUint8(2, 0xFF);
  d.setUint8(3, 0xE0);
  d.setUint16(4, 6);
  d.setUint8(10, 0xFF);
  d.setUint8(11, 0xC0);
  d.setUint16(12, 17);
  d.setUint8(14, 8);
  d.setUint16(15, h);
  d.setUint16(17, w);
  return d.buffer.asUint8List();
}

Uint8List _webpX(int w, int h) {
  final d = ByteData(40);
  for (final (i, c) in 'RIFF'.codeUnits.indexed) {
    d.setUint8(i, c);
  }
  for (final (i, c) in 'WEBPVP8X'.codeUnits.indexed) {
    d.setUint8(8 + i, c);
  }
  for (var i = 0; i < 3; i++) {
    d.setUint8(24 + i, ((w - 1) >> (8 * i)) & 0xFF);
    d.setUint8(27 + i, ((h - 1) >> (8 * i)) & 0xFF);
  }
  return d.buffer.asUint8List();
}

void main() {
  test('the size a picture says it is, for each kind', () {
    expect(pictureSize(_png(640, 480)), (w: 640, h: 480));
    expect(pictureSize(_gif(320, 200)), (w: 320, h: 200));
    expect(pictureSize(_jpeg(4000, 3000)), (w: 4000, h: 3000));
    expect(pictureSize(_webpX(1920, 1080)), (w: 1920, h: 1080));
  });

  test('a picture that says it is enormous is too big, an ordinary one is not', () {
    expect(pictureTooBig(_png(30000, 30000)), isTrue);
    expect(pictureTooBig(_png(0xFFFFFFFF, 0xFFFFFFFF)), isTrue);
    expect(pictureTooBig(_jpeg(60000, 60000)), isTrue);
    expect(pictureTooBig(_webpX(16000, 16000)), isFalse); // a 256 megapixel photo
    expect(pictureTooBig(_png(16320, 12240)), isFalse); // a 200 megapixel phone
    expect(pictureTooBig(_png(1920, 1080)), isFalse);
  });

  test('what is not known, or is cut short, is left to the decoder', () {
    expect(pictureTooBig(Uint8List(0)), isFalse);
    expect(pictureTooBig(Uint8List.fromList(List.filled(100, 7))), isFalse);
    expect(pictureTooBig(_png(0, 0)), isFalse);
    expect(pictureTooBig(Uint8List.fromList([0xFF, 0xD8, ...List.filled(60, 0xFF)])), isFalse);
  });
}
