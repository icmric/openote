/// **Moving a section, or a section group, to another notebook** (v1.0.3, S11
/// stage 2): drag it from one notebook in the navigator onto another.
///
/// The order of work is the safety. Everything the section holds is copied into
/// the other notebook first — its pages, every picture and drawing, every video
/// and file — and only when all of it has been read and the copy checked is the
/// original sent to *its* notebook's recycle bin. A picture that cannot be read
/// stops the move before a single page is written, so nothing can be left
/// half-moved, and nothing is ever deleted that has not arrived.
///
/// Ids are kept. A flashcard's progress is held against its block's id, so a
/// card that kept its id keeps the days it has already been learned for; a link
/// between two pages that both moved still points at the right one. (A link to
/// a page left behind shows as a missing page, as it does in an exported copy.)
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;

import '../ink/ink_codec.dart' show inkMimeType;
import '../ink/ink_storage.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../store/media_store.dart';
import 'export_request.dart' show blobsOfBlock, mediaOfBlock;

/// Why a move did not happen. Each is said in words by the caller.
enum NodeMoveRefusal {
  /// It is not a section or group, or it has gone.
  notFound,

  /// Dropped on the notebook it is already in.
  sameNotebook,

  /// One of the notebooks is shown without being changed (written by a newer
  /// Openote).
  readOnly,

  /// The other notebook already holds something with the same id.
  alreadyThere,

  /// The other notebook's recycle bin holds an earlier copy of it (left by
  /// undoing a move or a merge) that has been changed since. Writing over it
  /// would lose those changes, so nothing is moved.
  changedCopyInBin,

  /// A picture, drawing, video or file could not be read, so the section would
  /// have arrived with a hole in it.
  unreadable,

  /// The copy could not be checked afterwards. The original is untouched.
  failed,
}

class NodeMoveOutcome {
  const NodeMoveOutcome(
      {this.title, this.refusal, this.missing = 0, this.detail});

  /// What went wrong, for the debug log only (never shown as a message).
  final String? detail;

  /// The moved section's or group's name.
  final String? title;
  final NodeMoveRefusal? refusal;

  /// Pictures that were already gone before the move
  /// ([AppState.pictureGoneForGood]). Their names moved with the words; there
  /// were no bytes to move.
  final int missing;
  bool get done => refusal == null;
}

const _octet = 'application/octet-stream';

/// What [b] says each of its blobs is, so the copy is stored as the original
/// was. A blob with no known kind is plain bytes, as a pasted one is.
Map<String, String> blobMimesOf(Block b) {
  final out = <String, String>{};
  String bare(Object? h) => '$h'.replaceFirst('sha256:', '').toLowerCase();
  final mime = b.content['mime'];
  final blob = b.content['blob'];
  if (blob is String && blob.isNotEmpty) {
    out[bare(blob)] = mime is String ? mime : _octet;
  }
  final pdf = b.content['pdf'];
  if (pdf is String && pdf.isNotEmpty) out[bare(pdf)] = 'application/pdf';
  for (final r in InkStorage.refsOf(b.content)) {
    out[bare(r)] = inkMimeType;
  }
  for (final h in blobsOfBlock(b)) {
    out.putIfAbsent(h, () => _octet);
  }
  return out;
}

String _padPos(int v) => 'a${v.toString().padLeft(15, '0')}';

int? _posNum(String s) => int.tryParse(s.replaceFirst('a', ''));

/// A position that sorts just before or just after [sibling] among [siblings]
/// (the other nodes of the same kind under the same parent), or null when
/// there is no room: two neighbours side by side, or nothing below the first.
/// The caller then spaces the siblings out and asks again.
String? _positionBeside(List<TreeNode> siblings, TreeNode sibling, bool after) {
  final ordered = [...siblings]..sort((a, b) => a.position.compareTo(b.position));
  final i = ordered.indexWhere((n) => n.id == sibling.id);
  final here = _posNum(sibling.position);
  if (here == null) return null;
  if (after) {
    final next = i + 1 < ordered.length ? ordered[i + 1] : null;
    if (next == null) return _padPos(here + 1);
    final n = _posNum(next.position);
    return n != null && n - here >= 2 ? _padPos((here + n) ~/ 2) : null;
  }
  final prev = i > 0 ? ordered[i - 1] : null;
  if (prev == null) return here >= 1 ? _padPos(here - 1) : null;
  final p = _posNum(prev.position);
  return p != null && here - p >= 2 ? _padPos((p + here) ~/ 2) : null;
}

/// Whether the earlier copy of page [pageId] in [toNb]'s recycle bin holds
/// anything [incoming] (the page as it is about to arrive from [fromNb]) does
/// not: a box only the copy has, or a box that differs.
///
/// **Why "holds anything", not "is identical"** (owner, 1 Dec). Undoing a move
/// or a merge leaves the copy in the other notebook's bin. The page it came
/// from usually changes afterwards (boxes are added), and a copy that is an
/// older subset of what is arriving holds nothing to lose. Only boxes the copy
/// alone has, or changed, are someone's work.
///
/// Videos and files are compared by their bytes, not by their stored names:
/// every copy gets a fresh name for the same file.
bool binnedCopyHoldsChanges(AppState app, String fromNb, String toNb,
    String pageId, List<Block> incoming) {
  final fromRef = app.notebooks.where((n) => n.id == fromNb).firstOrNull;
  final toRef = app.notebooks.where((n) => n.id == toNb).firstOrNull;
  if (fromRef == null || toRef == null) return true;
  final arriving = {for (final b in incoming) b.id: b};
  for (final old in app.readPageOf(toNb, pageId).blocks) {
    final now = arriving[old.id];
    if (now == null) return true; // a box only the copy has
    final a = <String>[], b = <String>[];
    String plain(Block x, List<String> names) {
      final m = x.toJson();
      Object? walk(Object? v) {
        if (v is Map) {
          return {
            for (final e in v.entries)
              e.key: e.key == 'media' && e.value is String
                  ? (names..add(e.value as String)).length.toString()
                  : walk(e.value)
          };
        }
        if (v is List) return [for (final i in v) walk(i)];
        return v;
      }

      return jsonEncode(walk(m));
    }

    if (plain(old, a) != plain(now, b)) return true;
    for (var i = 0; i < a.length; i++) {
      if (!_sameFile(MediaStore.resolve(toRef, a[i]),
          MediaStore.resolve(fromRef, b[i]))) {
        return true;
      }
    }
  }
  return false;
}

/// Whether a page read back from the other notebook holds what was written:
/// the same boxes, and the same number of pen strokes, counted on both sides
/// in the form a page is read for working (one block per loose stroke).
/// Drawings are counted by strokes rather than blocks, since how strokes are
/// split into blocks is the store's business, not the page's.
bool sameContent(List<Block> wrote, List<Block> got) {
  Set<String> boxes(List<Block> l) => {
        for (final b in l)
          if (b.type != BlockType.ink) b.id
      };
  // Both sides are pages read for working: each block's own stroke list.
  int strokes(List<Block> l) => l
      .where((b) => b.type == BlockType.ink)
      .fold(0, (n, b) => n + InkStorage.strokesOf(b.content).length);
  final a = boxes(wrote), c = boxes(got);
  return a.length == c.length &&
      a.containsAll(c) &&
      strokes(wrote) == strokes(got);
}

/// Whether two files hold the same bytes. A missing one is not the same.
bool _sameFile(File? x, File? y) {
  if (x == null || y == null) return false;
  try {
    if (x.lengthSync() != y.lengthSync()) return false;
    final rx = x.openSync(), ry = y.openSync();
    try {
      while (true) {
        final cx = rx.readSync(1 << 16), cy = ry.readSync(1 << 16);
        if (cx.length != cy.length) return false;
        if (cx.isEmpty) return true;
        for (var i = 0; i < cx.length; i++) {
          if (cx[i] != cy[i]) return false;
        }
      }
    } finally {
      rx.closeSync();
      ry.closeSync();
    }
  } catch (_) {
    return false;
  }
}

/// Move [nodeId] (a section or a section group) into [toNb], at the end of its
/// sections, inside [intoGroupId] when that is given, or just before or after
/// the section [besideId] (a section, in whatever group it sits).
///
/// [titleAs] names it differently on arrival (a merge's *(2)*), and
/// [recordUndo] false leaves the undo step to a caller that moves several
/// things as one (a merge, `notebook_merge.dart`).
Future<NodeMoveOutcome> moveNodeToNotebook(
  AppState app,
  String nodeId,
  String toNb, {
  String? intoGroupId,
  String? besideId,
  bool after = true,
  String? titleAs,
  bool recordUndo = true,
}) async {
  // **A second go before giving up** (owner, 6 Dec: dragging a section to
  // another notebook "errors on the first try and works on a retry"). What
  // stops a first try is something that is gone a moment later: a file a
  // cloud drive is still fetching, a notebook file another process held for a
  // moment. Both refusals below leave everything exactly where it was (the
  // copy is taken back out, the original is never touched until the copy has
  // been checked), so trying again is as safe as the person trying again, and
  // it saves them the drag. Only these two are tried again; the rest are
  // answers, not hiccups.
  late NodeMoveOutcome r;
  for (var attempt = 0; attempt < _moveAttempts; attempt++) {
    if (attempt > 0) {
      await Future<void>.delayed(moveRetryDelay * attempt);
    }
    try {
      r = await _moveNodeOnce(app, nodeId, toNb,
          intoGroupId: intoGroupId,
          besideId: besideId,
          after: after,
          titleAs: titleAs,
          recordUndo: recordUndo);
    } catch (e, st) {
      // Anything unforeseen is a move that did not happen, said in words,
      // never an exception thrown at the drag.
      debugPrint('[openote/move] $nodeId -> $toNb: $e\n$st');
      r = NodeMoveOutcome(
          refusal: NodeMoveRefusal.failed, detail: e.toString());
    }
    final again = r.refusal == NodeMoveRefusal.unreadable ||
        r.refusal == NodeMoveRefusal.failed;
    if (!again) break;
    debugPrint('[openote/move] attempt ${attempt + 1} of $_moveAttempts '
        'stopped (${r.refusal}): ${r.detail ?? ''}');
  }
  return r;
}

const _moveAttempts = 3;

/// How long a move waits before its second try (and twice that before the
/// third). Tests set it to zero.
Duration moveRetryDelay = const Duration(milliseconds: 600);

Future<NodeMoveOutcome> _moveNodeOnce(
  AppState app,
  String nodeId,
  String toNb, {
  String? intoGroupId,
  String? besideId,
  bool after = true,
  String? titleAs,
  bool recordUndo = true,
}) async {
  NodeMoveOutcome refuse(NodeMoveRefusal r, [String? title, String? why]) =>
      NodeMoveOutcome(title: title, refusal: r, detail: why);

  final fromNb = app.notebookOfNode(nodeId);
  if (fromNb == null) return refuse(NodeMoveRefusal.notFound);
  if (fromNb == toNb) return refuse(NodeMoveRefusal.sameNotebook);
  if (app.notebookIsReadOnly(fromNb) || app.notebookIsReadOnly(toNb)) {
    return refuse(NodeMoveRefusal.readOnly);
  }
  // What is typed on the open page is written before it is read back.
  await app.flushSave();

  final fromTree = app.treeOf(fromNb);
  final top = fromTree.where((n) => n.id == nodeId).firstOrNull;
  if (top == null ||
      (top.kind != NodeKind.section && top.kind != NodeKind.sectionGroup)) {
    return refuse(NodeMoveRefusal.notFound);
  }
  final title = top.title;

  // The node and everything under it, parents before children.
  final subtree = <TreeNode>[top];
  for (var i = 0; i < subtree.length; i++) {
    subtree.addAll(fromTree.where((n) => n.parentId == subtree[i].id));
  }
  final pages = subtree.where((n) => n.kind == NodeKind.page).toList();

  final toTree = app.importNodes(toNb);
  final beside = besideId == null || top.kind != NodeKind.section
      ? null
      : toTree
          .where((n) => n.id == besideId && n.kind == NodeKind.section)
          .firstOrNull;
  // A group always goes to the top: the sidebar shows one level of groups, so
  // a group inside a group would be in the file and on no screen
  // (`model/tree_shape.dart`).
  final parentId = beside != null
      ? beside.parentId
      : (top.kind == NodeKind.section ? intoGroupId : null);
  final there = {for (final n in toTree) n.id};
  if (subtree.any((n) => there.contains(n.id))) {
    return refuse(NodeMoveRefusal.alreadyThere, title);
  }
  if (intoGroupId != null &&
      !toTree.any(
          (n) => n.id == intoGroupId && n.kind == NodeKind.sectionGroup)) {
    return refuse(NodeMoveRefusal.notFound, title);
  }

  final fromRef = app.notebooks.where((n) => n.id == fromNb).firstOrNull;
  final toRef = app.notebooks.where((n) => n.id == toNb).firstOrNull;
  if (fromRef == null || toRef == null) {
    return refuse(NodeMoveRefusal.notFound, title);
  }

  // ── Read everything first. ────────────────────────────────────────────
  final data = <String, PageData>{};
  final blobs = <String, String>{}; // hash -> mime
  final media = <String>{};
  for (final pg in pages) {
    final open = fromNb == app.notebookId && app.pageId == pg.id;
    final d = open ? PageData(app.blocks, app.pageProps) : app.readPageOf(fromNb, pg.id);
    data[pg.id] = d;
    for (final b in d.blocks) {
      for (final e in blobMimesOf(b).entries) {
        blobs.putIfAbsent(e.key, () => e.value);
      }
      media.addAll(mediaOfBlock(b));
    }
  }
  // **An earlier copy in the other notebook's recycle bin.** Undoing a move
  // or a merge sends the copy to that bin under the same ids, so moving the
  // same thing again meets rows that already exist, marked deleted. Written
  // over, they stayed deleted, the check found nothing, and the move stopped
  // (owner, 1 Dec: merge, undo, merge again). A copy that is exactly what is
  // arriving is a leftover and is cleared first; one that was changed after
  // it arrived is the only place those changes exist, so it stops the move.
  final binnedThere = app.nodeIdsIn(toNb).intersection({
    for (final n in subtree) n.id
  });

  if (binnedThere.isNotEmpty) {
    for (final pg in pages) {
      if (!binnedThere.contains(pg.id)) continue;
      if (binnedCopyHoldsChanges(app, fromNb, toNb, pg.id, data[pg.id]!.blocks)) {
        return refuse(NodeMoveRefusal.changedCopyInBin, title);
      }
    }
    for (final n in subtree.reversed) {
      if (binnedThere.contains(n.id)) app.importPurgeNode(toNb, n.id);
    }
    app.forgetTrees(toNb);
  }

  // Every video and file must be there before any is copied.
  final mediaFiles = <String, File>{};
  for (final m in media) {
    final f = MediaStore.resolve(fromRef, m);
    if (f == null) return refuse(NodeMoveRefusal.unreadable, title);
    mediaFiles[m] = f;
  }
  // Pictures: read and carried over one at a time. A missing one stops here,
  // before a node or page has been written; the ones already carried are
  // content-addressed bytes that nothing refers to, which are tidied away later
  // like any other unused picture.
  var missing = 0;
  for (final e in blobs.entries) {
    final bytes = app.blobOf(fromNb, e.key);
    if (bytes == null) {
      // Already gone, before this move: nothing here can lose it.
      if (app.pictureGoneForGood(fromNb, e.key)) {
        missing++;
        continue;
      }
      return refuse(NodeMoveRefusal.unreadable, title);
    }
    // Content-addressed, so a picture the other notebook already holds is
    // written again as the same bytes under the same name.
    app.importBlob(toNb, Uint8List.fromList(bytes), e.value);
  }
  final renamed = <String, String>{};
  try {
    for (final e in mediaFiles.entries) {
      renamed[e.key] = await MediaStore.add(toRef, e.value);
    }
  } catch (_) {
    for (final name in renamed.values) {
      try {
        MediaStore.resolve(toRef, name)?.deleteSync();
      } catch (_) {}
    }
    return refuse(NodeMoveRefusal.unreadable, title);
  }

  List<Block> carried(List<Block> blocks) {
    if (renamed.isEmpty) return blocks;
    var json = jsonEncode([for (final b in blocks) b.toJson()]);
    for (final e in renamed.entries) {
      json = json.replaceAll(e.key, e.value);
    }
    return [
      for (final b in (jsonDecode(json) as List))
        Block.fromJson((b as Map).cast<String, dynamic>())
    ];
  }

  // ── Write the copy. ───────────────────────────────────────────────────
  String position;
  // Neighbours spaced out when there was no room beside the one chosen; they
  // are written with the copy, in the same transaction.
  final respaced = <TreeNode>[];
  if (beside != null) {
    final siblings = [
      for (final s in toTree)
        if (s.kind == top.kind && s.parentId == parentId) s
    ];
    var found = _positionBeside(siblings, beside, after);
    if (found == null) {
      siblings.sort((a, b) => a.position.compareTo(b.position));
      for (var k = 0; k < siblings.length; k++) {
        siblings[k].position = _padPos(1000 * (k + 1));
      }
      respaced.addAll(siblings);
      found = _positionBeside(siblings, beside, after) ??
          _padPos(1000 * (siblings.length + 1));
    }
    position = found;
  } else {
    var last = nowMs();
    for (final s in toTree) {
      if (s.kind != top.kind || s.parentId != parentId) continue;
      final v = int.tryParse(s.position.replaceFirst('a', ''));
      if (v != null && v >= last) last = v + 1;
    }
    position = 'a${last.toString().padLeft(15, '0')}';
  }
  try {
    app.importBatch(toNb, () {
      for (final n in respaced) {
        app.importNode(toNb, n);
      }
      for (final n in subtree) {
        final isTop = n.id == top.id;
        app.importNode(
            toNb,
            TreeNode(
              id: n.id,
              kind: n.kind,
              parentId: isTop ? parentId : n.parentId,
              title: isTop ? (titleAs ?? n.title) : n.title,
              position: isTop ? position : n.position,
              color: n.color,
              icon: n.icon,
              divider: n.divider,
              level: n.level,
              createdAt: n.createdAt,
            ));
      }
      for (final pg in pages) {
        final d = data[pg.id]!;
        // Back into the form a page is SAVED in, the way every import does
        // (`AppStateImportSink.page`). A page read for working comes back
        // with each stroke of a loose drawing as its own block, each still
        // naming the whole drawing; written like that, each one opened as the
        // whole drawing again and every stroke arrived twice (found by the
        // check below, on the owner's test page, 1 Dec).
        app.importPage(
            toNb,
            pg.id,
            InkStorage.persistAll(carried(d.blocks),
                (bytes) => app.importBlob(toNb, bytes, inkMimeType)),
            d.props);
      }
    });
    // Checked from the other notebook's own file, not from what was written.
    final landed = {for (final n in app.importNodes(toNb)) n.id};
    var ok = subtree.every((n) => landed.contains(n.id));
    for (final pg in pages) {
      if (!ok) break;
      ok = sameContent(
          carried(data[pg.id]!.blocks), app.readPageOf(toNb, pg.id).blocks);
    }
    if (!ok) throw StateError('the copy does not match');
  } catch (e) {
    // Take the copy back out; the original has not been touched.
    for (final n in subtree.reversed) {
      try {
        app.importPurgeNode(toNb, n.id);
      } catch (_) {}
    }
    app.forgetTrees();
    return refuse(NodeMoveRefusal.failed, title, '$e');
  }

  // ── Only now does the original go, to its own recycle bin. ────────────
  try {
    if (fromNb == app.notebookId) {
      await app.deleteNode(top.id, record: false);
    } else {
      await app.deleteNodeIn(fromNb, top.id);
    }
  } catch (e) {
    // The original could not be sent away, so the copy must not stay: two
    // live sections with one id, one in each notebook, is the one outcome
    // worse than nothing moving.
    for (final n in subtree.reversed) {
      try {
        app.importPurgeNode(toNb, n.id);
      } catch (_) {}
    }
    app.forgetTrees();
    return refuse(NodeMoveRefusal.failed, title, '$e');
  }
  app.forgetTrees();
  if (toNb == app.notebookId) app.reloadNodes();
  app.setNotebookUnfolded(toNb, true);
  // Ctrl+Z takes it back: the original comes out of its recycle bin and the
  // copy goes into the other notebook's.
  if (recordUndo) app.pushMoveUndo(fromNb: fromNb, toNb: toNb, nodeId: top.id);
  app.refresh();
  return NodeMoveOutcome(title: title, missing: missing);
}
