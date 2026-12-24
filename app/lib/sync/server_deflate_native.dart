import 'dart:io' show ZLibDecoder, ZLibEncoder;
import 'dart:typed_data';

import 'server_wire.dart' show WireError;

/// Raw DEFLATE, as the batch codec `deflate` means it (spec 15 §7).
Uint8List rawDeflate(Uint8List raw) =>
    Uint8List.fromList(ZLibEncoder(raw: true, level: 6).convert(raw));

/// Inflates within [limit] bytes; refuses past it.
Uint8List rawInflateCapped(Uint8List body, int limit) {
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
    throw WireError('bad_request',
        'body does not inflate: $e'); // stays-english: a protocol error, not for the reader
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
