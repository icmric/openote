/// **Bring in a personal notebook from its share link.**
///
/// List the notebook's `.one` files, fetch them into a private temporary
/// folder, read each one, and hand the sections to the ordinary import as a
/// new notebook. The temporary folder is removed whatever happens.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../export/import_job.dart';
import '../export/onenote_import.dart' show parseOneStructured;
import '../state/app_state.dart';
import 'graph_problem.dart';
import 'link_browser.dart';
import 'onetoc.dart';
import 'share_files.dart';
import 'share_link.dart';

// Pictures stay as text here: the result is turned into JSON for the writer,
// which decodes them. Decoded bytes would become a list of numbers on the way.
Map<String, dynamic> _parseOne(Uint8List bytes) =>
    parseOneStructured(bytes, decodeImages: false);

/// Reads one `.one` file. A seam so a test needs no native core.
@visibleForTesting
Future<Map<String, dynamic>> Function(Uint8List bytes)? debugParseOne;

/// One downloaded `.one` read into its section, or null when it could not be.
Future<Map<String, dynamic>?> _readSection(File file) async {
  try {
    final bytes = await file.readAsBytes();
    final one =
        await (debugParseOne?.call(bytes) ?? compute(_parseOne, bytes));
    return one['ok'] == true ? one : null;
  } on Object {
    return null;
  }
}

/// Lets only [limit] things run at once: each section read holds a whole file
/// and its result, so a large notebook must not read them all together.
class _Gate {
  _Gate(this.limit);
  final int limit;
  int _running = 0;
  final _waiting = <Completer<void>>[];

  Future<T> run<T>(Future<T> Function() job) async {
    if (_running >= limit) {
      final c = Completer<void>();
      _waiting.add(c);
      await c.future;
    }
    _running++;
    try {
      return await job();
    } finally {
      _running--;
      if (_waiting.isNotEmpty) _waiting.removeAt(0).complete();
    }
  }
}

/// Returns the job, or null when another import is running. Throws
/// [ShareFilesException] with the plain reason.
Future<ImportJob?> importSharedPersonalNotebook(
  AppState app,
  ShareFilesClient client,
  ParsedShareLink link, {
  void Function(int done, int total)? onProgress,
}) async {
  final nb = await client.list(link);
  final dir = Directory.systemTemp.createTempSync('onote_share_');
  try {
    await client.download(nb, dir, onProgress: onProgress);
    final json = await readSharedPackage(nb, dir);
    return ImportJob.startFromParsed(app, nb.name, json);
  } finally {
    try {
      dir.deleteSync(recursive: true);
    } on Object {
      // best effort; it is in the system temporary folder
    }
  }
}

/// Put [sections] in the order OneNote shows them, and give each the colour
/// OneNote gave it, from the tables of contents downloaded beside the files.
///
/// The sections of the notebook folder come first, then the groups. Sections
/// are ordered by their number in their own folder's table of contents, and
/// what a table does not name keeps the listing's order, after what it does.
///
/// **Groups keep the listing's order.** The notebook folder's table of contents
/// numbers them too, but those numbers are not the order OneNote shows: a real
/// notebook had its second group numbered last (owner, 30 Dec 2026). The
/// listing's order was right. With no table of contents at all nothing changes.
void _orderByToc(List<Map<String, dynamic>> sections, Directory dir) {
  final tocs = <String, Map<String, TocEntry>>{};
  Map<String, TocEntry> tocOf(String folder) => tocs.putIfAbsent(folder, () {
        try {
          final f = File(p.joinAll(
              [dir.path, if (folder.isNotEmpty) ...folder.split('/'), kTocName]));
          if (!f.existsSync() || f.lengthSync() > 1024 * 1024) return const {};
          return readToc(f.readAsBytesSync());
        } on Object {
          return const {};
        }
      });
  const none = 1 << 30;
  // Each group's place: where the listing first showed it. The notebook folder
  // itself is before them all.
  final groups = <String, int>{'': 0};
  final keyed = <(int, int, int, Map<String, dynamic>)>[];
  var anyToc = false;
  for (var i = 0; i < sections.length; i++) {
    final s = sections[i];
    final path = s.remove('_file') as String;
    final slash = path.lastIndexOf('/');
    final folder = slash < 0 ? '' : path.substring(0, slash);
    final toc = tocOf(folder);
    if (toc.isNotEmpty) anyToc = true;
    final entry = toc[path.substring(slash + 1)];
    if (entry?.colorRgb != null) {
      s['color'] =
          '#${entry!.colorRgb!.toRadixString(16).padLeft(6, '0').toUpperCase()}';
    }
    keyed.add((
      groups.putIfAbsent(folder, () => groups.length),
      entry?.order ?? none,
      i,
      s
    ));
  }
  if (!anyToc) return;
  keyed.sort((a, b) {
    final c = a.$1.compareTo(b.$1);
    if (c != 0) return c;
    final d = a.$2.compareTo(b.$2);
    return d != 0 ? d : a.$3.compareTo(b.$3);
  });
  sections
    ..clear()
    ..addAll([for (final k in keyed) k.$4]);
}

/// Read every downloaded `.one` under [dir] into the package JSON the writer
/// takes. Throws [ShareFilesException] when nothing at all could be read.
@visibleForTesting
Future<String> readSharedPackage(SharedNotebookFiles nb, Directory dir,
    {Map<String, Future<Map<String, dynamic>?>>? parsed,
    void Function(int done, int total)? onProgress}) async {
  final sections = <Map<String, dynamic>>[];
  final failed = <String>[];
  var versions = 0;
  var unlisted = 0;
  var farStrokes = 0;
  var binned = 0;
  var seen = 0;
  for (final f in nb.files) {
    onProgress?.call(seen++, nb.files.length);
    // A file read while the others were still coming is already done.
    final one = await (parsed?[f.path] ??
        _readSection(File(p.joinAll([dir.path, ...f.path.split('/')]))));
    if (one == null) {
      failed.add(f.path);
      continue;
    }
    versions += (one['skipped_versions'] as num?)?.toInt() ?? 0;
    unlisted += (one['skipped_unlisted'] as num?)?.toInt() ?? 0;
    binned += (one['binned_pages'] as num?)?.toInt() ?? 0;
    farStrokes += (one['skipped_far_strokes'] as num?)?.toInt() ?? 0;
    final norm = f.path;
    final slash = norm.lastIndexOf('/');
    final file = slash < 0 ? norm : norm.substring(slash + 1);
    final stem = file.toLowerCase().endsWith('.one')
        ? file.substring(0, file.length - 4)
        : file;
    sections.add({
      'name': stem.isEmpty ? file : stem,
      if (slash > 0) 'group': norm.substring(0, slash),
      'section': one,
      // Not part of the package: used by [_orderByToc] and removed there.
      '_file': norm,
    });
  }
  _orderByToc(sections, dir);
  if (sections.isEmpty) {
    throw ShareFilesException(GraphProblem.readFailed);
  }
  if (versions > 0 || unlisted > 0 || farStrokes > 0 ||
      binned > 0) {
    // Counts only, for the log: older versions of pages and deleted pages that
    // the online files still hold are left out, or sent to the recycle bin.
    // stays-english: technical detail for the log
    debugPrint('[openote/import] online files: left out $versions older '
        'versions and $unlisted unlisted copies, $binned unlisted pages sent to '
        'the recycle bin and $farStrokes far-off strokes');
  }
  return jsonEncode({'ok': true, 'sections': sections, 'failed': failed});
}

/// **Bring in a notebook from a public link, with no sign-in.**
///
/// Opens the link in a hidden browser window, lists the notebook, fetches its
/// `.one` files into a private temporary folder, reads them and hands the
/// sections to the ordinary import. The window, its private profile and the
/// folder are removed whatever happens. Returns the job and how many items the
/// link did not show; the job is null when another import is running.
Future<({ImportJob? job, int hidden})> importPublicLinkNotebook(
  AppState app,
  PublicLinkSession session,
  ParsedShareLink link, {
  void Function(int done, int total)? onProgress,
  PublicLinkStageCallback? onStage,
}) async {
  final dir = Directory.systemTemp.createTempSync('onote_share_');
  final clock = Stopwatch()..start();
  try {
    final nb = await session.open(link.url, onStage: onStage);
    final openedMs = clock.elapsedMilliseconds;
    // Each file is read the moment it has arrived, two at a time, while the
    // next ones are still coming: the reading no longer waits for the last
    // download.
    final parsed = <String, Future<Map<String, dynamic>?>>{};
    final gate = _Gate(2);
    final totalBytes = nb.files.fold<int>(0, (a, f) => a + f.size);
    var filesDone = 0;
    var bytes = 0;
    void say() => onStage?.call(PublicLinkStage.downloading,
        done: filesDone,
        total: nb.files.length,
        bytes: bytes,
        totalBytes: totalBytes);
    say();
    await session.download(nb, dir, onProgress: (done, total) {
      filesDone = done;
      onProgress?.call(done, total);
      say();
    }, onBytes: (b) {
      bytes = b;
      say();
    }, onFile: (f, file) {
      parsed[f.path] = gate.run(() => _readSection(file));
    });
    await session.close();
    final downloadedMs = clock.elapsedMilliseconds;
    final String json;
    try {
      json = await readSharedPackage(nb.asFiles, dir,
          parsed: parsed,
          onProgress: (done, total) => onStage
              ?.call(PublicLinkStage.reading, done: done, total: total));
    } on ShareFilesException {
      throw ShareFilesException(GraphProblem.readFailed,
          // stays-english: technical detail, under Details (advanced)
          step: 'reading: no section could be read');
    }
    // Counts and times only, to see where a slow import spends its time.
    // stays-english: technical detail for the log
    debugPrint('[openote/import] link timings: opened ${openedMs ~/ 1000} s, '
        'downloaded ${bytes ~/ 1048576} MB by ${downloadedMs ~/ 1000} s, '
        'read by ${clock.elapsedMilliseconds ~/ 1000} s, '
        '${nb.files.length} sections');
    final job = ImportJob.startFromParsed(app, nb.name, json);
    return (job: job, hidden: nb.hiddenItems);
  } finally {
    await session.close();
    try {
      dir.deleteSync(recursive: true);
    } on Object {
      // best effort; it is in the system temporary folder
    }
  }
}
