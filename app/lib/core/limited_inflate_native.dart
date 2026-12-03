import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// [data] inflated, or a [FormatException] once it would exceed [maxBytes].
/// [raw] is a bare deflate stream (a zip entry); otherwise zlib.
Uint8List inflateLimited(List<int> data, int maxBytes, {bool raw = false}) {
  final out = BytesBuilder(copy: false);
  final sink = _Capped(out, maxBytes);
  final conv = ZLibDecoder(raw: raw).startChunkedConversion(sink);
  conv.add(data);
  conv.close();
  return out.takeBytes();
}

class _Capped extends ByteConversionSinkBase {
  _Capped(this.out, this.max);
  final BytesBuilder out;
  final int max;

  @override
  void add(List<int> chunk) {
    if (out.length + chunk.length > max) {
      // stays-english: a technical line, caught and never shown
      throw const FormatException('inflated data is larger than allowed');
    }
    out.add(chunk);
  }

  @override
  void close() {}
}
