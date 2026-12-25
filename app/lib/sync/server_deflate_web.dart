import 'dart:typed_data';

import 'package:archive/archive.dart' show Deflate;

/// Raw DEFLATE for a browser build (no `dart:io`). A viewer only reads, so
/// this is here to keep the codec complete, not for speed.
Uint8List rawDeflate(Uint8List raw) =>
    Uint8List.fromList(Deflate(raw, level: 6).getBytes());
