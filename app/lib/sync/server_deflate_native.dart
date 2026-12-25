import 'dart:io' show ZLibEncoder;
import 'dart:typed_data';

/// Raw DEFLATE, as the batch codec `deflate` means it (spec 15 §7).
Uint8List rawDeflate(Uint8List raw) =>
    Uint8List.fromList(ZLibEncoder(raw: true, level: 6).convert(raw));
