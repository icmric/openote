import 'dart:typed_data';

import 'package:archive/archive.dart' show Deflate, Inflate;

import 'server_wire.dart' show WireError;

/// Raw DEFLATE for a browser build (no `dart:io`). A viewer only reads, so
/// this is here to keep the codec complete, not for speed.
Uint8List rawDeflate(Uint8List raw) =>
    Uint8List.fromList(Deflate(raw, level: 6).getBytes());

/// A browser cannot stop inflating part way, so the limit is checked on the
/// result (the same as the rest of the web build, core/limited_inflate_web).
Uint8List rawInflateCapped(Uint8List body, int limit) {
  final Uint8List out;
  try {
    out = Uint8List.fromList(Inflate(body).getBytes());
  } catch (e) {
    throw WireError('bad_request',
        'body does not inflate: $e'); // stays-english: a protocol error, not for the reader
  }
  if (out.length > limit) {
    throw const WireError('too_large', 'batch over 64 MiB');
  }
  return out;
}
