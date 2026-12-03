/// The pull's per-page step (sync-core-rework.md D3, S3).
///
/// A pull folds other devices' ops into the replay, then brings each page whose
/// container copy is behind up to date. For each page, in ONE turn of the event
/// loop, so no save can land between the parts:
///
///  1. if it is the open page and the editor has unsaved edits, record them
///     first (`SyncRecorder.recordEdit`, before = what the editor was given):
///     the edit is in the log, merged with the other device's, before the page
///     is rewritten (#62, finding C);
///  2. write the replay's copy into the container, and mark the page written
///     through;
///  3. if it is the open page, hand the editor that copy, which now holds the
///     user's edit too.
///
/// The chunking between pages stays, for the frame budget. Saves no longer
/// wait for the pull: what a save records depends only on what the editor was
/// given, never on where the pull is.
library;

import 'sync_recorder.dart';

/// What the pipeline needs from the app for one pull, as callbacks so it can
/// be driven by `AppState` and by the multi-device harness alike.
class PageWriteThrough {
  PageWriteThrough({
    required this.recorder,
    required this.write,
    required this.openPage,
    required this.recordOpenEdits,
    required this.receiveOpen,
  });

  final SyncRecorder recorder;

  /// Write the replay's copy of a page into the container. False when the
  /// page cannot be written (no node row for it): it is then not behind any
  /// more either, because there is no copy to bring up to date.
  final bool Function(String pageId) write;

  /// The page open in the editor of this notebook now, or null.
  final String? Function() openPage;

  /// Record the editor's unsaved edits of the open page, if it has any.
  /// False when they could not be recorded: the page is then left as it is,
  /// behind, so the editor keeps the edits and the next save tries again.
  final bool Function() recordOpenEdits;

  /// Hand the editor the container's (new) copy of the open page.
  final void Function(String pageId) receiveOpen;

  /// Pages written so far, for the caller's report.
  int written = 0;

  /// Pages that could not be written (no node row).
  int orphans = 0;

  /// One slice of pages. Synchronous on purpose: see the library comment.
  void slice(Iterable<String> pages) {
    for (final pageId in pages) {
      final open = openPage() == pageId;
      if (open && !recordOpenEdits()) continue;
      if (write(pageId)) {
        written++;
      } else {
        orphans++;
      }
      recorder.wroteThrough([pageId]);
      if (open) receiveOpen(pageId);
    }
  }
}
