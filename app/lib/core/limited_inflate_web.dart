import 'dart:typed_data';

import 'package:archive/archive.dart' show Inflate, ZLibDecoder;

/// The browser's inflate cannot be stopped part way, so the limit is checked
/// on the result. The browser build only reads a demo notebook.
Uint8List inflateLimited(List<int> data, int maxBytes, {bool raw = false}) {
  final out = raw
      ? Inflate(data).getBytes()
      : const ZLibDecoder().decodeBytes(data);
  if (out.length > maxBytes) {
    // stays-english: a technical line, caught and never shown
    throw const FormatException('inflated data is larger than allowed');
  }
  return Uint8List.fromList(out);
}
