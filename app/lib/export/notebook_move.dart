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
  const NodeMoveOutcome({this.title, this.refusal});

  /// The moved section's or group's name.
  final String? title;
  final NodeMoveRefusal? refusal;
  bool get done => refusal == null;
}

const _octet = 'application/octet-stream';

/// What [b] says each of its blobs is, so the copy is stored as the original
/// was. A blob with no known kind is plain bytes, as a pasted one is.
Map<String, String> _blobMimes(Block b) {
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

/// Move [nodeId] (a section or a section group) into [toNb], at the end of its
/// sections, or inside [intoGroupId] when that is given.
Future<NodeMoveOutcome> moveNodeToNotebook(
  AppState app,
  String nodeId,
  String toNb, {
  String? intoGroupId,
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
      for (final e in _blobMimes(b).entries) {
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
  for (final e in blobs.entries) {
    final bytes = app.blobOf(fromNb, e.key);
    if (bytes == null) return refuse(NodeMoveRefusal.unreadable, title);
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
  var last = nowMs();
  for (final s in toTree) {
    if (s.kind != top.kind || s.parentId != intoGroupId) continue;
    final v = int.tryParse(s.position.replaceFirst('a', ''));
    if (v != null && v >= last) last = v + 1;
  }
  final position = 'a${last.toString().padLeft(15, '0')}';
  try {
    app.importBatch(toNb, () {
      for (final n in subtree) {
        final isTop = n.id == top.id;
        app.importNode(
            toNb,
            TreeNode(
              id: n.id,
              kind: n.kind,
              parentId: isTop
                  ? (top.kind == NodeKind.section ? intoGroupId : null)
                  : n.parentId,
              title: n.title,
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
  app.refresh();
  return NodeMoveOutcome(title: title);
}
