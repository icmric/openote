import 'dart:typed_data';

/// More pixels than this is not a picture anybody took: a 200 megapixel
/// camera makes 200, and a screenshot of four screens about 33.
const int kPictureMostPixels = 300 * 1000 * 1000;

/// The size a picture says it is, read from its own first bytes without
/// decoding anything. Null for a kind that is not known here, or a header that
/// is cut short or says nothing sensible.
({int w, int h})? pictureSize(Uint8List b) {
  if (b.length < 24) return null;
  final d = ByteData.sublistView(b);
  // PNG: the IHDR piece comes first.
  if (b[0] == 0x89 && b[1] == 0x50 && b[2] == 0x4E && b[3] == 0x47) {
    return _sized(d.getUint32(16), d.getUint32(20));
  }
  // GIF.
  if (b[0] == 0x47 && b[1] == 0x49 && b[2] == 0x46) {
    return _sized(d.getUint16(6, Endian.little), d.getUint16(8, Endian.little));
  }
  // BMP.
  if (b[0] == 0x42 && b[1] == 0x4D && b.length >= 26) {
    return _sized(d.getInt32(18, Endian.little).abs(), d.getInt32(22, Endian.little).abs());
  }
  // WebP.
  if (_tag(b, 0, 'RIFF') && _tag(b, 8, 'WEBP') && b.length >= 30) {
    if (_tag(b, 12, 'VP8X')) {
      return _sized(_u24(b, 24) + 1, _u24(b, 27) + 1);
    }
    if (_tag(b, 12, 'VP8L') && b[20] == 0x2F) {
      final bits = d.getUint32(21, Endian.little);
      return _sized((bits & 0x3FFF) + 1, ((bits >> 14) & 0x3FFF) + 1);
    }
    if (_tag(b, 12, 'VP8 ')) {
      return _sized(d.getUint16(26, Endian.little) & 0x3FFF, d.getUint16(28, Endian.little) & 0x3FFF);
    }
    return null;
  }
  // JPEG: the first start-of-frame piece.
  if (b[0] == 0xFF && b[1] == 0xD8) {
    var at = 2;
    while (at + 9 < b.length) {
      if (b[at] != 0xFF) {
        at++;
        continue;
      }
      final m = b[at + 1];
      if (m == 0xFF) {
        at++;
        continue;
      }
      if (m == 0xD8 || m == 0x01 || (m >= 0xD0 && m <= 0xD7)) {
        at += 2;
        continue;
      }
      final len = d.getUint16(at + 2);
      if (m >= 0xC0 && m <= 0xCF && m != 0xC4 && m != 0xC8 && m != 0xCC) {
        return _sized(d.getUint16(at + 7), d.getUint16(at + 5));
      }
      at += 2 + len;
    }
  }
  return null;
}

bool _tag(Uint8List b, int at, String t) {
  for (var i = 0; i < t.length; i++) {
    if (b[at + i] != t.codeUnitAt(i)) return false;
  }
  return true;
}

int _u24(Uint8List b, int at) => b[at] | b[at + 1] << 8 | b[at + 2] << 16;

({int w, int h})? _sized(int w, int h) => w <= 0 || h <= 0 ? null : (w: w, h: h);

/// Whether the picture in [bytes] says it is bigger than anything should be
/// drawn at: a few thousand bytes of PNG can stand for gigabytes of pixels,
/// and the decoder gives them all. What it does not say, or is not known, is
/// left to the decoder.
bool pictureTooBig(Uint8List bytes) {
  final s = pictureSize(bytes);
  // Divided, not multiplied: two numbers of four billion overflow a product.
  return s != null && s.w > kPictureMostPixels ~/ s.h;
}
