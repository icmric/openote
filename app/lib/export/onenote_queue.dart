/// **Several OneNote notebooks ticked at once** (v1.0.3, owner 1 Dec): brought
/// in one at a time, and merged into one new notebook only when that was
/// chosen. *"There should be an option to merge them into a single notebook
/// (then to be able to name it too), but it shouldnt always merge them."*
///
/// ## Why each comes in as its own notebook first, even when merging
///
/// The importer clears a new notebook's starter section by removing every
/// section that was there before it began, which is right for a notebook it
/// has just made and would wipe the first notebook's sections if a second were
/// written into the same one. And what an import that stops partway has done is
/// recorded per Openote notebook, so *Continue* knows where to carry on. Both
/// stay exactly as they are by importing each notebook on its own, then
/// running the merge (`notebook_merge.dart`), which already moves everything
/// whole, checks before it starts, and has one undo.
///
/// ## One at a time
///
/// OneNote slows down an import that asks too fast, and a large notebook is
/// already asked to wait. Two side by side would only make both slower.
///
/// ## When one does not finish
///
/// The queue stops there. Nothing is merged: the ones that came in stay as
/// their own notebooks, and the one that stopped keeps its *Continue*. A merge
/// that left one notebook out would be a surprise; this one is said in words.
library;

import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;

import '../onenote/graph_auth.dart';
import '../onenote/graph_client.dart';
import '../state/app_state.dart';
import 'import_job.dart';
import 'notebook_merge.dart';

/// What happened to a queue of OneNote notebooks.
class OneNoteQueueResult {
  const OneNoteQueueResult({
    required this.imported,
    this.stoppedAt,
    this.merge,
  });

  /// The Openote notebooks that came in whole, in order.
  final List<String> imported;

  /// The OneNote notebook that did not finish, when one did not.
  final String? stoppedAt;

  /// The merge, when one was asked for and ran.
  final MergeOutcome? merge;
}

/// Bring [notebooks] in from OneNote, one after another, and merge them into
/// a new notebook called [mergeInto] when it is given.
Future<OneNoteQueueResult> importOneNoteNotebooks(
  AppState app, {
  required GraphAuth auth,
  required List<GraphNotebook> notebooks,
  String? mergeInto,
  @visibleForTesting
  Future<ImportJob?> Function(GraphNotebook nb, int index, int total)? start,
}) async {
  final begin = start ??
      (nb, i, total) => app.importFromOneNoteCloud(
          auth: auth, notebook: nb, queueIndex: i, queueTotal: total);
  final imported = <String>[];
  for (var i = 0; i < notebooks.length; i++) {
    final nb = notebooks[i];
    final job = await begin(nb, i, notebooks.length);
    if (job == null) {
      return OneNoteQueueResult(imported: imported, stoppedAt: nb.name);
    }
    await _finished(job);
    final id = job.notebookId;
    // A stopped import, or one with a page it could not read, ends "done"
    // with pages kept and a record of what is still to come. That is not
    // finished: the queue stops, and its Continue stays with that notebook.
    if (job.state != ImportJobState.done ||
        id == null ||
        app.unfinishedImportFor(id) != null) {
      return OneNoteQueueResult(imported: imported, stoppedAt: nb.name);
    }
    imported.add(id);
  }

  final name = mergeInto?.trim();
  if (name == null || name.isEmpty || imported.length < 2) {
    return OneNoteQueueResult(imported: imported);
  }
  // The last card points at a notebook the merge is about to put in the
  // recycle bin, so it goes; the caller says what happened instead.
  ImportJob.current?.dismiss();
  final merge = await mergeNotebooks(app, sources: imported, newTitle: name);
  final target = merge.targetId;
  if (target != null && app.notebooks.any((n) => n.id == target)) {
    await app.selectNotebook(target);
  }
  return OneNoteQueueResult(imported: imported, merge: merge);
}

Future<void> _finished(ImportJob job) {
  if (job.isFinished) return Future.value();
  final done = Completer<void>();
  void check() {
    if (job.isFinished && !done.isCompleted) {
      job.removeListener(check);
      done.complete();
    }
  }

  job.addListener(check);
  return done.future;
}
