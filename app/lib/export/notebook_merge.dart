/// **Merging notebooks** (v1.0.3, owner 1 Dec): every section and group of one
/// or more notebooks moved into another, each old notebook arriving as one
/// group named after it, and the emptied old notebooks sent to the recycle bin.
///
/// *"Yes move them, dont copy and then result with the combined one and all the
/// individual notebooks."* So this is the section move of `notebook_move.dart`
/// run over every top-level section and group, in order, with three things it
/// does not do on its own:
///
///  * **Everything is checked before anything moves.** Every picture, drawing,
///    video and file of every chosen notebook is read, and there must be room
///    on the device. A problem in the last notebook means nothing moved at all.
///  * **One undo step for the lot** ([AppState.pushMergeUndo]): the old
///    notebooks come back from the recycle bin with their sections, the groups
///    the merge made go, and a notebook it made goes too.
///  * **Stopping is clean.** Each section moves whole or not at all; a cancel
///    lands between sections. A notebook left only partly emptied stays where
///    it is with the rest of its sections. Only an emptied one is binned.
///
/// Ids are kept by the move, so flashcard progress, passcodes and links
/// between pages that moved together keep working. The originals wait in each
/// old notebook's own recycle bin, inside that notebook, for thirty days.
/// Plan: `docs/planning/notebook-merge.md`.
library;

import 'package:flutter/foundation.dart' show kIsWeb;

import '../model/models.dart';
import '../state/app_state.dart';
import '../store/free_space.dart';
import '../store/media_store.dart';
import 'export_request.dart' show mediaOfBlock;
import 'import_job.dart';
import 'notebook_move.dart';

/// Why a merge did not start, or why it stopped. Each is said in words by the
/// caller.
enum MergeRefusal {
  /// No notebook was ticked, or a ticked one has gone.
  nothingChosen,

  /// A notebook involved is shown without being changed (written by a newer
  /// Openote).
  readOnly,

  /// A notebook involved is still coming in from OneNote, or stopped partway:
  /// its *Continue* would write into a notebook the merge had emptied.
  importing,

  /// A picture, drawing, video or file could not be read. Nothing moved.
  unreadable,

  /// Not enough room on the device. Nothing moved.
  noRoom,

  /// The room left could not be measured, which is treated as not enough.
  cannotMeasure,

  /// A section could not be moved. What moved before it stays moved.
  failed,
}

/// Why [nb] cannot be part of a merge at all, or null when it can. Asked by
/// the dialog before the click, so the row is greyed with its reason.
MergeRefusal? whyNotMergeable(AppState app, String nb) {
  if (app.notebookIsReadOnly(nb)) return MergeRefusal.readOnly;
  if (app.unfinishedImportFor(nb) != null) return MergeRefusal.importing;
  final job = ImportJob.current;
  if (job != null && !job.isFinished && job.notebookId == nb) {
    return MergeRefusal.importing;
  }
  return null;
}

/// Where a merge is, for the progress bar.
class MergeProgress {
  const MergeProgress({
    required this.notebook,
    required this.done,
    required this.total,
  });

  /// The notebook whose sections are moving now.
  final String notebook;

  /// Its sections and groups moved so far, and how many it has.
  final int done;
  final int total;
}

class MergeOutcome {
  const MergeOutcome({
    this.targetId,
    this.targetTitle = '',
    this.merged = const [],
    this.left = const [],
    this.refusal,
    this.problemNotebook,
    this.problemPageId,
    this.problemNotebookId,
    this.neededBytes = 0,
    this.cancelled = false,
    this.missing = 0,
  });

  final String? targetId;
  final String targetTitle;

  /// The notebooks emptied into the target (and now in the recycle bin).
  final List<String> merged;

  /// The notebooks only partly moved, by a cancel or a failure. They stay.
  final List<String> left;

  final MergeRefusal? refusal;

  /// The notebook (and page) a refusal is about, when it is about one.
  final String? problemNotebook;
  final String? problemNotebookId;
  final String? problemPageId;

  /// For [MergeRefusal.noRoom]: about how much room the merge needs.
  final int neededBytes;

  final bool cancelled;

  /// Pictures that were already gone before the merge, and still are.
  final int missing;

  /// Nothing moved at all.
  bool get nothingMoved => merged.isEmpty && left.isEmpty;
}

/// A page title within [nb], for saying where a problem is.
String pageTitleIn(AppState app, String nb, String pageId) =>
    app.treeOf(nb).where((n) => n.id == pageId).firstOrNull?.title ?? '';

/// The top-level sections and groups of [nb], in the order the sidebar shows.
List<TreeNode> _topLevel(AppState app, String nb) {
  final top = [
    for (final n in app.importNodes(nb))
      if (n.parentId == null &&
          (n.kind == NodeKind.section || n.kind == NodeKind.sectionGroup))
        n
  ]..sort((a, b) => a.position.compareTo(b.position));
  return top;
}

/// [title], or *title (2)*, *(3)*… so it is not one of [taken].
String _freeName(String title, Set<String> taken) {
  if (!taken.contains(title)) return title;
  for (var i = 2;; i++) {
    final t = '$title ($i)';
    if (!taken.contains(t)) return t;
  }
}

/// Merge [sources] into the notebook [intoId], or into a new notebook called
/// [newTitle] when [intoId] is null.
///
/// [asGroups] (the default the owner chose) puts each old notebook under a
/// group named after it; false puts its sections and groups straight in, a
/// name already there getting *(2)*.
Future<MergeOutcome> mergeNotebooks(
  AppState app, {
  required List<String> sources,
  String? intoId,
  String? newTitle,
  bool asGroups = true,
  void Function(MergeProgress)? onProgress,
  bool Function()? shouldCancel,
}) async {
  MergeOutcome refuse(MergeRefusal r,
          {String? nb, String? pageId, int needed = 0}) =>
      MergeOutcome(
        refusal: r,
        problemNotebookId: nb,
        problemNotebook: nb == null
            ? null
            : app.notebooks.where((n) => n.id == nb).firstOrNull?.title,
        problemPageId: pageId,
        neededBytes: needed,
      );

  // ── Who takes part. ──────────────────────────────────────────────────
  final refs = {for (final n in app.notebooks) n.id: n};
  final chosen = [
    for (final id in sources)
      if (id != intoId && refs.containsKey(id)) id
  ];
  if (chosen.isEmpty) return refuse(MergeRefusal.nothingChosen);
  if (intoId == null && (newTitle == null || newTitle.trim().isEmpty)) {
    return refuse(MergeRefusal.nothingChosen);
  }
  if (intoId != null && !refs.containsKey(intoId)) {
    return refuse(MergeRefusal.nothingChosen);
  }
  for (final nb in [...chosen, if (intoId != null) intoId]) {
    final why = whyNotMergeable(app, nb);
    if (why != null) return refuse(why, nb: nb);
  }

  // What is typed on the open page is written before anything is read.
  await app.flushSave();

  // ── Read everything first. ───────────────────────────────────────────
  // The same reads the move makes, done for every notebook before the first
  // one moves, so a picture that cannot be read in the last notebook stops the
  // merge before anything has changed.
  var needed = 0;
  for (final nb in chosen) {
    final ref = refs[nb]!;
    final seen = <String>{};
    for (final pg
        in app.importNodes(nb).where((n) => n.kind == NodeKind.page)) {
      final open = nb == app.notebookId && app.pageId == pg.id;
      final blocks = open ? app.blocks : app.readPageOf(nb, pg.id).blocks;
      for (final b in blocks) {
        for (final h in blobMimesOf(b).keys) {
          if (!seen.add(h)) continue;
          final bytes = app.blobOf(nb, h);
          if (bytes == null) {
            // A picture that was already gone moves as the words naming it.
            if (app.pictureGoneForGood(nb, h)) continue;
            return refuse(MergeRefusal.unreadable, nb: nb, pageId: pg.id);
          }
          needed += bytes.length;
        }
        for (final m in mediaOfBlock(b)) {
          if (!seen.add('media:$m')) continue;
          final f = MediaStore.resolve(ref, m);
          if (f == null) {
            return refuse(MergeRefusal.unreadable, nb: nb, pageId: pg.id);
          }
          try {
            needed += f.lengthSync();
          } catch (_) {
            return refuse(MergeRefusal.unreadable, nb: nb, pageId: pg.id);
          }
        }
      }
    }
  }

  // ── Room on the device. ──────────────────────────────────────────────
  // The copies are written before the originals go to the recycle bin, and
  // the bin keeps them, so the whole of it is needed again, plus room for the
  // pages themselves and the history. "Could not measure" is "no" (see
  // FreeSpace). Not asked on the web, which has no disk to measure.
  if (!kIsWeb) {
    final where = intoId != null ? refs[intoId]!.logDirPath : app.workspacePath;
    final want = needed + needed ~/ 10 + (64 << 20);
    final free = FreeSpace.bytesFor(where);
    if (free == null) return refuse(MergeRefusal.cannotMeasure);
    if (free < want) return refuse(MergeRefusal.noRoom, needed: want);
  }

  // ── The notebook it all goes into. ───────────────────────────────────
  String target;
  String? created;
  final starter = <String>[];
  if (intoId != null) {
    target = intoId;
  } else {
    final colour = app.nextNotebookColour;
    final ref = await app.importCreateNotebook(newTitle!.trim());
    app.setNotebookColour(ref.id, colour);
    target = created = ref.id;
    // The starter section a new notebook is given goes once something real
    // has arrived, and not before: a merge that moved nothing must not leave
    // a notebook with nothing in it at all.
    starter.addAll([
      for (final n in app.importNodes(target))
        if (n.parentId == null) n.id
    ]);
  }
  final targetTitle =
      app.notebooks.where((n) => n.id == target).firstOrNull?.title ?? '';

  // ── Move. ────────────────────────────────────────────────────────────
  final moves = <List<String>>[];
  final groups = <List<String>>[];
  final binned = <List<Object>>[];
  final merged = <String>[];
  final left = <String>[];
  MergeRefusal? stoppedBy;
  String? stoppedAt;
  var cancelled = false;
  var missing = 0;

  final taken = {
    for (final n in app.importNodes(target))
      if (n.parentId == null && !starter.contains(n.id)) n.title
  };
  var groupStamp = nowMs();

  for (final nb in chosen) {
    if (stoppedBy != null || cancelled) break;
    final ref = refs[nb]!;
    final tops = _topLevel(app, nb);
    String? groupId;
    if (asGroups && tops.isNotEmpty) {
      final title = _freeName(ref.title, taken);
      taken.add(title);
      final g = app.importNode(
          target,
          TreeNode(
            kind: NodeKind.sectionGroup,
            title: title,
            position: 'a${(groupStamp++).toString().padLeft(15, '0')}',
          ));
      groupId = g.id;
      groups.add([target, g.id]);
    }
    var done = 0;
    var movedHere = 0;
    onProgress
        ?.call(MergeProgress(notebook: ref.title, done: 0, total: tops.length));
    for (final top in tops) {
      if (shouldCancel?.call() ?? false) {
        cancelled = true;
        break;
      }
      String? titleAs;
      if (!asGroups) {
        titleAs = _freeName(top.title, taken);
        taken.add(titleAs);
        if (titleAs == top.title) titleAs = null;
      }
      final r = await moveNodeToNotebook(app, top.id, target,
          intoGroupId: groupId, titleAs: titleAs, recordUndo: false);
      if (!r.done) {
        stoppedBy = MergeRefusal.failed;
        stoppedAt = top.title;
        break;
      }
      moves.add([nb, target, top.id]);
      missing += r.missing;
      movedHere++;
      done++;
      onProgress?.call(
          MergeProgress(notebook: ref.title, done: done, total: tops.length));
    }
    // A group nothing arrived in is not left behind.
    if (groupId != null && movedHere == 0) {
      app.importPurgeNode(target, groupId);
      groups.removeLast();
    }
    // Emptied: to the recycle bin with it. Part-full: it stays where it is.
    final rest = _topLevel(app, nb);
    if (rest.isEmpty) {
      final wasOpen = nb == app.notebookId;
      // The open one: over to where its sections went, not to whichever
      // notebook happens to be first.
      if (wasOpen) await app.selectNotebook(target);
      if (await app.deleteNotebook(nb)) {
        binned.add([nb, wasOpen]);
        merged.add(ref.title);
      }
    } else if (movedHere > 0) {
      left.add(ref.title);
    }
  }

  // The starter section goes once something real is in the new notebook.
  if (moves.isNotEmpty) {
    for (final id in starter) {
      app.importPurgeNode(target, id);
    }
  } else if (created != null && binned.isEmpty) {
    // Nothing arrived: the new notebook was never anybody's, so it goes again.
    await app.deleteNotebook(created);
    app.forgetTrees();
    app.refresh();
    return MergeOutcome(
      refusal: stoppedBy,
      problemNotebook: stoppedAt,
      cancelled: cancelled,
    );
  }

  app.forgetTrees();
  app.setNotebookUnfolded(target, true);
  if (moves.isNotEmpty || binned.isNotEmpty) {
    app.pushMergeUndo(
        moves: moves, groups: groups, binned: binned, created: created);
  }
  app.refresh();
  return MergeOutcome(
    targetId: target,
    targetTitle: targetTitle,
    merged: merged,
    left: left,
    refusal: stoppedBy,
    problemNotebook: stoppedAt,
    cancelled: cancelled,
    missing: missing,
  );
}
