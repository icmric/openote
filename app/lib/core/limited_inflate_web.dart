import 'dart:typed_data';

import 'package:archive/archive.dart' show Inflate, ZLibDecoder;

import 'limited_inflate.dart' show InflatedTooLarge;

/// The browser's inflate cannot be stopped part way, so the limit is checked
/// on the result. The browser build only reads a demo notebook.
Uint8List inflateLimited(List<int> data, int maxBytes, {bool raw = false}) {
  final out = raw
      ? Inflate(data).getBytes()
      : const ZLibDecoder().decodeBytes(data);
  if (out.length > maxBytes) throw const InflatedTooLarge();
  return Uint8List.fromList(out);
}
