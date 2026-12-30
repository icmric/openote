/// **A notebook folder's table of contents** (`Open Notebook.onetoc2`).
///
/// A notebook that comes from a link is a folder of `.one` files. What the
/// files do not say is which section comes first and what colour it wears:
/// OneNote keeps both in the `Open Notebook.onetoc2` file that sits in the
/// notebook folder and in each section group's folder.
///
/// Each section or group in it is a short list of properties. Three matter
/// here: the file or folder name, an order number among its neighbours, and a
/// colour (a Windows colour value, or all ones for "none chosen").
///
/// This reads only those three, by looking for the name property and reading
/// the property list around it. It never trusts a length the file merely
/// claims, and it gives back nothing it is not sure of: a file that does not
/// fit leaves the order and colours unknown, and the import carries on as
/// before.
library;

import 'dart:typed_data';

/// What the table of contents says about one section or group.
class TocEntry {
  const TocEntry({required this.order, this.colorRgb});

  /// Position among its neighbours; smaller comes first.
  final int order;

  /// `0xRRGGBB`, or null when no colour was chosen.
  final int? colorRgb;
}

/// The file name of a table of contents.
const String kTocName = 'Open Notebook.onetoc2'; // stays-english: a file name OneNote writes, never shown

const int _pidName = 0x1C001D6B; // file or folder name (UTF-16, a length first)
const int _pidOrder = 0x14001CB9; // order among its neighbours (u32)
const int _pidColor = 0x14001CBE; // colour (u32, 0x00BBGGRR; all ones = none)

/// The entries of one table of contents, by file or folder name.
///
/// A name can occur more than once, because OneNote leaves the entries of
/// things that were deleted. The last one in the file wins.
Map<String, TocEntry> readToc(Uint8List d) {
  final out = <String, TocEntry>{};
  final bd = ByteData.sublistView(d);
  final nameBytes = Uint8List(4)
    ..buffer.asByteData().setUint32(0, _pidName, Endian.little);
  var at = 0;
  while (at + 4 <= d.length) {
    var i = -1;
    for (var k = at; k + 4 <= d.length; k++) {
      if (d[k] == nameBytes[0] &&
          d[k + 1] == nameBytes[1] &&
          d[k + 2] == nameBytes[2] &&
          d[k + 3] == nameBytes[3]) {
        i = k;
        break;
      }
    }
    if (i < 0) break;
    at = i + 1;
    final found = _entryAround(d, bd, i);
    if (found != null) out[found.$1] = found.$2;
  }
  return out;
}

/// The property list that holds the name property at [nameAt], if there is one.
(String, TocEntry)? _entryAround(Uint8List d, ByteData bd, int nameAt) {
  for (var back = 0; back < 40; back++) {
    final start = nameAt - 4 * back;
    if (start < 2) return null;
    final count = bd.getUint16(start - 2, Endian.little);
    if (count < 1 || count > 40 || back >= count) continue;
    if (start + 4 * count > d.length) continue;
    final pids = [
      for (var k = 0; k < count; k++) bd.getUint32(start + 4 * k, Endian.little)
    ];
    if (pids.indexOf(_pidName) != back) continue;
    // Only the plain kinds: nothing, a flag, 1, 2, 4 or 8 bytes, or bytes with
    // a length first. Anything else means this is not the list.
    final types = [for (final p in pids) (p >> 26) & 0x1F];
    if (types.any((t) => t < 1 || t > 7)) continue;
    var p = start + 4 * count;
    String? name;
    int? order;
    int? color;
    var ok = true;
    for (var k = 0; k < count && ok; k++) {
      final t = types[k];
      final int n;
      switch (t) {
        case 1 || 2:
          n = 0;
        case 3:
          n = 1;
        case 4:
          n = 2;
        case 5:
          n = 4;
        case 6:
          n = 8;
        default:
          if (p + 4 > d.length) {
            ok = false;
            continue;
          }
          final len = bd.getUint32(p, Endian.little);
          if (len > 4096 || p + 4 + len > d.length) {
            ok = false;
            continue;
          }
          n = 4 + len;
      }
      if (p + n > d.length) {
        ok = false;
        break;
      }
      if (pids[k] == _pidName) {
        final len = bd.getUint32(p, Endian.little);
        if (len.isOdd) {
          ok = false;
          break;
        }
        final units = [
          for (var j = 0; j < len; j += 2) bd.getUint16(p + 4 + j, Endian.little)
        ];
        while (units.isNotEmpty && units.last == 0) {
          units.removeLast();
        }
        name = String.fromCharCodes(units);
      } else if (pids[k] == _pidOrder && t == 5) {
        order = bd.getUint32(p, Endian.little);
      } else if (pids[k] == _pidColor && t == 5) {
        final v = bd.getUint32(p, Endian.little);
        if (v != 0xFFFFFFFF && v <= 0xFFFFFF) {
          // 0x00BBGGRR to 0xRRGGBB
          color = ((v & 0xFF) << 16) | (v & 0xFF00) | ((v >> 16) & 0xFF);
        }
      }
      p += n;
    }
    if (!ok || name == null || name.isEmpty || order == null) continue;
    return (name, TocEntry(order: order, colorRgb: color));
  }
  return null;
}
