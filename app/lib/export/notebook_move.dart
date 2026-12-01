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

  /// A picture, drawing, video or file could not be read, so the section would
  /// have arrived with a hole in it.
  unreadable,

  /// The copy could not be checked afterwards. The original is untouched.
  failed,
}

class NodeMoveOutcome {
  const NodeMoveOutcome({this.title, this.refusal, this.missing = 0});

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
  NodeMoveOutcome refuse(NodeMoveRefusal r, [String? title]) =>
      NodeMoveOutcome(title: title, refusal: r);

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
              level: n.level,
              createdAt: n.createdAt,
            ));
      }
      for (final pg in pages) {
        final d = data[pg.id]!;
        app.importPage(toNb, pg.id, carried(d.blocks), d.props);
      }
    });
    // Checked from the other notebook's own file, not from what was written.
    final landed = {for (final n in app.importNodes(toNb)) n.id};
    var ok = subtree.every((n) => landed.contains(n.id));
    for (final pg in pages) {
      if (!ok) break;
      ok = app.readPageOf(toNb, pg.id).blocks.length == data[pg.id]!.blocks.length;
    }
    if (!ok) throw StateError('the copy does not match');
  } catch (_) {
    // Take the copy back out; the original has not been touched.
    for (final n in subtree.reversed) {
      try {
        app.importPurgeNode(toNb, n.id);
      } catch (_) {}
    }
    app.forgetTrees();
    return refuse(NodeMoveRefusal.failed, title);
  }

  // ── Only now does the original go, to its own recycle bin. ────────────
  if (fromNb == app.notebookId) {
    await app.deleteNode(top.id, record: false);
  } else {
    await app.deleteNodeIn(fromNb, top.id);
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
