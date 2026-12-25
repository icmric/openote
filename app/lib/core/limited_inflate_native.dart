import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'limited_inflate.dart' show InflatedTooLarge;

/// [data] inflated, or [InflatedTooLarge] once it would exceed [maxBytes].
/// [raw] is a bare deflate stream (a zip entry); otherwise zlib.
Uint8List inflateLimited(List<int> data, int maxBytes, {bool raw = false}) {
  final bytes = data is Uint8List ? data : Uint8List.fromList(data);
  final out = _Capped(maxBytes);
  final conv = ZLibDecoder(raw: raw).startChunkedConversion(out);
  // In slices, so a small file that would unpack into something enormous is
  // stopped near the limit rather than after all of it has been inflated.
  const slice = 64 * 1024;
  for (var i = 0; i < bytes.length; i += slice) {
    conv.add(Uint8List.sublistView(bytes, i, min(i + slice, bytes.length)));
  }
  conv.close();
  return out.bytes.takeBytes();
}

/// Refuses the piece that would take it past [max].
class _Capped implements Sink<List<int>> {
  _Capped(this.max);
  final int max;
  final bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> piece) {
    if (bytes.length + piece.length > max) throw const InflatedTooLarge();
    bytes.add(piece);
  }

  @override
  void close() {}
}
