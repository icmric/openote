/// **Bring in a personal notebook from its share link.**
///
/// List the notebook's `.one` files, fetch them into a private temporary
/// folder, read each one, and hand the sections to the ordinary import as a
/// new notebook. The temporary folder is removed whatever happens.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../export/import_job.dart';
import '../export/onenote_import.dart' show parseOneStructured;
import '../state/app_state.dart';
import 'graph_problem.dart';
import 'link_browser.dart';
import 'share_files.dart';
import 'share_link.dart';

Map<String, dynamic> _parseOne(Uint8List bytes) => parseOneStructured(bytes);

/// Reads one `.one` file. A seam so a test needs no native core.
@visibleForTesting
Future<Map<String, dynamic>> Function(Uint8List bytes)? debugParseOne;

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

/// Read every downloaded `.one` under [dir] into the package JSON the writer
/// takes. Throws [ShareFilesException] when nothing at all could be read.
@visibleForTesting
Future<String> readSharedPackage(SharedNotebookFiles nb, Directory dir) async {
  final sections = <Map<String, dynamic>>[];
  final failed = <String>[];
  var versions = 0;
  var unlisted = 0;
  var farStrokes = 0;
  var binned = 0;
  for (final f in nb.files) {
    final path = p.joinAll([dir.path, ...f.path.split('/')]);
    final bytes = await File(path).readAsBytes();
    Map<String, dynamic> one;
    try {
      one = await (debugParseOne?.call(bytes) ?? compute(_parseOne, bytes));
    } on Object {
      failed.add(f.path);
      continue;
    }
    if (one['ok'] != true) {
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
    });
  }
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
  try {
    final nb = await session.open(link.url, onStage: onStage);
    await session.download(nb, dir, onProgress: (done, total) {
      onProgress?.call(done, total);
      onStage?.call(PublicLinkStage.downloading, done: done, total: total);
    });
    await session.close();
    final String json;
    try {
      json = await readSharedPackage(nb.asFiles, dir);
    } on ShareFilesException {
      throw ShareFilesException(GraphProblem.readFailed,
          // stays-english: technical detail, under Details (advanced)
          step: 'reading: no section could be read');
    }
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
