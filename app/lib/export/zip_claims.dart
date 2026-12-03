import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../core/limited_inflate.dart';

/// Whether what a zip says about its own entries is believable.
///
/// Every size in a zip's headers is the sender's claim. Inflating an entry
/// allocates what it claims, so a file of a few kilobytes can ask for
/// gigabytes. Deflate cannot expand by more than about 1032 times, so an
/// entry that claims more than its own bytes could ever produce is lying, and
/// the whole file is refused before any entry is read (cluster 3 of the
/// issue sweep).
///
/// [maxEntry] and [maxTotal] are limits of ours for formats with a known
/// scale. They are not the defence; the ratio is.
bool zipClaimsFit(Archive archive,
    {int maxEntry = 1 << 33, int maxTotal = 1 << 34}) {
  const slack = 1024;
  var total = 0;
  for (final f in archive.files) {
    if (!f.isFile) continue;
    final held = f.rawContent?.length;
    if (f.size < 0 || f.size > maxEntry) return false;
    if (held != null && f.size > held * 1032 + slack) return false;
    total += f.size;
    if (total > maxTotal) return false;
  }
  return true;
}

/// The bytes of one entry, never more than the entry declared.
///
/// [zipClaimsFit] makes the declared size believable; this makes the stream
/// keep to it, because an entry can declare ten bytes and still hold a
/// gigabyte of deflate. Null when the entry cannot be read here (encrypted,
/// or a method this does not know). Throws a [FormatException] when it holds
/// more than it declared.
Uint8List? zipEntryBytes(ArchiveFile f) {
  final raw = f.rawContent;
  if (raw == null) return null;
  final Uint8List held;
  try {
    held = raw.getStream(decompress: false).toUint8List();
  } catch (_) {
    return null; // encrypted, or unreadable
  }
  return switch (f.compression) {
    CompressionType.none => Uint8List.fromList(held),
    CompressionType.deflate => inflateLimited(held, f.size, raw: true),
    _ => null,
  };
}
