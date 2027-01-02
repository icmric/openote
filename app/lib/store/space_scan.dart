/// What is in a notebook's `blobs/` folder, by kind, for *Files and space* and
/// *Largest files*.
///
/// **Read-only, and it says what it can prove.** A blob's name is its hash and
/// says nothing about what it holds, so the kind comes from the first bytes of
/// the file. A file this cannot place is [SpaceKind.other], never guessed to be
/// something it is not, and nothing here deletes or changes a file.
///
/// No Flutter imports, so the scan can run off the main isolate.
library;

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

/// What a stored file is, as far as its first bytes say.
enum SpaceKind {
  /// Pen strokes, in the binary form (`OIS1`, `ink/ink_codec.dart`).
  drawing,
  picture,
  pdf,
  other,
}

/// One file in `blobs/`.
class BlobEntry {
  const BlobEntry(this.hash, this.bytes, this.kind);

  /// The bare 64-character hash, without a suffix.
  final String hash;
  final int bytes;
  final SpaceKind kind;
}

/// The kind a file's opening bytes name. Pure, so it is tested without a disk.
SpaceKind kindOfBlobHead(List<int> head) {
  bool starts(List<int> magic) {
    if (head.length < magic.length) return false;
    for (var i = 0; i < magic.length; i++) {
      if (head[i] != magic[i]) return false;
    }
    return true;
  }

  // `OIS1`, the ink codec's own magic.
  if (starts(const [0x4F, 0x49, 0x53, 0x31])) return SpaceKind.drawing;
  if (starts(const [0x25, 0x50, 0x44, 0x46])) return SpaceKind.pdf; // %PDF
  if (starts(const [0x89, 0x50, 0x4E, 0x47])) return SpaceKind.picture; // PNG
  if (starts(const [0xFF, 0xD8, 0xFF])) return SpaceKind.picture; // JPEG
  if (starts(const [0x47, 0x49, 0x46, 0x38])) return SpaceKind.picture; // GIF
  if (starts(const [0x42, 0x4D])) return SpaceKind.picture; // BMP
  // WEBP is `RIFF....WEBP`.
  if (starts(const [0x52, 0x49, 0x46, 0x46]) &&
      head.length >= 12 &&
      head[8] == 0x57 &&
      head[9] == 0x45 &&
      head[10] == 0x42 &&
      head[11] == 0x50) {
    return SpaceKind.picture;
  }
  // SVG and the vector pictures the app stores as text.
  if (head.length >= 5 &&
      String.fromCharCodes(head.take(5)).toLowerCase() == '<?xml') {
    return SpaceKind.picture;
  }
  if (head.length >= 4 &&
      String.fromCharCodes(head.take(4)).toLowerCase() == '<svg') {
    return SpaceKind.picture;
  }
  return SpaceKind.other;
}

/// The hash a blob file name stands for, or null for anything else in the
/// folder (a temporary file, a stray download).
String? hashOfBlobFileName(String name) {
  final bare = name.endsWith('.blob') ? name.substring(0, name.length - 5) : name;
  return RegExp(r'^[0-9a-f]{64}$').hasMatch(bare) ? bare : null;
}

/// Every blob in [blobsDir], with its size and kind. An unreadable file counts
/// as [SpaceKind.other] at the size the folder reports, so the total always
/// adds up to what is on disk.
List<BlobEntry> scanBlobsFolder(String blobsDir) {
  final dir = Directory(blobsDir);
  if (!dir.existsSync()) return const [];
  final out = <BlobEntry>[];
  try {
    for (final e in dir.listSync(followLinks: false)) {
      if (e is! File) continue;
      final hash = hashOfBlobFileName(p.basename(e.path));
      if (hash == null) continue;
      int bytes;
      try {
        bytes = e.lengthSync();
      } catch (_) {
        continue; // vanished mid-walk
      }
      var kind = SpaceKind.other;
      try {
        final f = e.openSync();
        try {
          kind = kindOfBlobHead(f.readSync(12));
        } finally {
          f.closeSync();
        }
      } catch (_) {/* keep other */}
      out.add(BlobEntry(hash, bytes, kind));
    }
  } catch (_) {/* unreadable; report what was counted */}
  return out;
}

/// What a notebook folder's blobs add up to, by kind.
class SpaceTotals {
  const SpaceTotals({
    this.drawingBytes = 0,
    this.pictureBytes = 0,
    this.pdfBytes = 0,
    this.otherBytes = 0,
  });

  final int drawingBytes, pictureBytes, pdfBytes, otherBytes;

  /// Pictures, PDFs and every other file: what the person added.
  int get addedBytes => pictureBytes + pdfBytes + otherBytes;

  factory SpaceTotals.of(Iterable<BlobEntry> entries) {
    var d = 0, pic = 0, pdf = 0, o = 0;
    for (final e in entries) {
      switch (e.kind) {
        case SpaceKind.drawing:
          d += e.bytes;
        case SpaceKind.picture:
          pic += e.bytes;
        case SpaceKind.pdf:
          pdf += e.bytes;
        case SpaceKind.other:
          o += e.bytes;
      }
    }
    return SpaceTotals(
        drawingBytes: d, pictureBytes: pic, pdfBytes: pdf, otherBytes: o);
  }
}


/// Which page each of [hashes] was saved on, read from the notebook's op logs
/// (`ops/*.oplog`, one JSON object a line).
///
/// A hash is attributed only when every line that names it says the same page;
/// a line this cannot read (another format, encrypted) attributes nothing, and
/// the file stays unattributed. Read-only, no Flutter imports, so it can run
/// off the main isolate.
Map<String, String> pagesOfSavedHashes(String opsDir, Set<String> hashes) {
  final seen = <String, String?>{};
  if (hashes.isEmpty) return const {};
  final dir = Directory(opsDir);
  if (!dir.existsSync()) return const {};
  final hex = RegExp(r'[0-9a-f]{64}');
  for (final f in dir.listSync(followLinks: false)) {
    if (f is! File || !f.path.endsWith('.oplog')) continue;
    List<String> lines;
    try {
      lines = f.readAsLinesSync();
    } catch (_) {
      continue;
    }
    for (final line in lines) {
      final named = [
        for (final m in hex.allMatches(line))
          if (hashes.contains(m.group(0))) m.group(0)!
      ];
      if (named.isEmpty) continue;
      String? page;
      try {
        final j = jsonDecode(line);
        final d = j is Map ? j['d'] : null;
        final id = d is Map ? d['pageId'] : null;
        if (id is String && id.isNotEmpty) page = id;
      } catch (_) {}
      for (final h in named) {
        if (!seen.containsKey(h)) {
          seen[h] = page;
        } else if (seen[h] != page) {
          seen[h] = null; // two answers: say nothing
        }
      }
    }
  }
  return {
    for (final e in seen.entries)
      if (e.value != null) e.key: e.value!
  };
}
