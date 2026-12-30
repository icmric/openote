/// Whether a folder's files are really on this device, asked without reading
/// them (reading a cloud drive's online-only file makes the drive download it).
///
/// Only Windows can say, through the `O` (offline) and `U` (unpinned) marks
/// that `attrib` shows for a file a cloud drive keeps online only. Anywhere
/// else the answer is "not known", and a caller that needs a yes treats it as a
/// no.
library;

import 'dart:io';

/// True when every file line of `attrib` [output] is free of the offline and
/// unpinned marks. Lines it cannot read make the answer false.
bool attribSaysAllLocal(String output) {
  final line = RegExp(r'^\s*([A-Z ]{0,13}?)\s*[A-Za-z]:\\');
  var seen = 0;
  for (final raw in output.split('\n')) {
    if (raw.trim().isEmpty) continue;
    final m = line.firstMatch(raw);
    if (m == null) return false;
    seen++;
    final flags = m.group(1) ?? '';
    if (flags.contains('O') || flags.contains('U')) return false;
  }
  return seen > 0;
}

/// Whether every file directly in [dir] is on this device. `null` when this
/// platform cannot say.
Future<bool?> filesAllOnDevice(String dir) async {
  if (!Platform.isWindows) return null;
  try {
    final r = await Process.run('attrib', ['$dir\\*']);
    if (r.exitCode != 0) return null;
    return attribSaysAllLocal('${r.stdout}');
  } catch (_) {
    return null;
  }
}
