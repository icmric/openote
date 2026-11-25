/// **One way to export** (v1.0.3 S12, `docs/planning/export.md`): what to
/// export ([ExportScope] and the node it starts from), in which format
/// ([ExportFormat]), written by one function the dialog, the right-click menus
/// and the notebook manager all call.
///
/// What every export promises, and this file keeps:
///
/// - **A copy as it is now**, not linked to the original. The open page's
///   latest keystrokes are saved first.
/// - **Export only reads.** Nothing in the notebook changes.
/// - **No half-written file.** Everything is written to a temporary file
///   beside the destination and renamed into place only when complete; a
///   failure or a cancel removes the temporary file.
/// - **A page behind a passcode that is not unlocked now is left out**, and
///   the outcome says how many were. Fail safe: an export is a way out of the
///   notebook, and a locked page must not leave by it.
///
/// It exports from the notebook that is open, because that is the one whose
/// pages and pictures the app can read.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

import '../core/ids.dart';
import '../ink/ink_storage.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../store/media_store.dart';
import 'import_sink.dart';
import 'markdown_export.dart';
import 'md_common.dart';
import 'pdf_vector_export.dart';

/// What is exported, from the node it starts at.
enum ExportScope {
  /// One page.
  page,

  /// A page and its subpages, together: the page group a page heads or is
  /// under (owner, 25 Nov).
  pageGroup,

  /// A section's pages, in order.
  section,

  /// A section group: its sections in order, and any groups inside it.
  group,

  /// The whole notebook.
  notebook,
}

/// The formats, in the order the dialog offers them. PDF is the default.
enum ExportFormat {
  pdf,
  markdown,
  openote;

  /// The file extension, without the dot.
  String get extension => switch (this) {
        ExportFormat.pdf => 'pdf',
        ExportFormat.markdown => 'zip',
        ExportFormat.openote => openoteCopyExtension,
      };
}

/// The extension of an **Openote file**: one file of pages and the pictures
/// and files they use, which opens as a new notebook. Not a `.onote` and not a
/// `.onotebook`: it carries no device registry and no history, so it says
/// nothing about who wrote it and is safe to email.
const openoteCopyExtension = 'openote';

/// The format line inside an Openote file. A later version that changes the
/// shape changes the number, and an older Openote refuses it in words rather
/// than misreading it.
const openoteCopyFormat = 'openote-copy/1';

/// What an export would take: the pages in reading order, and the folders
/// (sections and groups) they sit in.
class ExportPlan {
  ExportPlan({
    required this.scope,
    required this.title,
    required this.pages,
    required this.nodes,
    required this.locked,
  });

  final ExportScope scope;

  /// The name of the thing exported: the page, section, group or notebook.
  final String title;

  /// Every page to write, in the order the navigator shows them.
  final List<TreeNode> pages;

  /// The groups and sections the pages are in, top first, for the formats
  /// that keep the structure. Their `parentId` may name a node outside the
  /// plan; whatever reads this treats such a node as a top one.
  final List<TreeNode> nodes;

  /// How many pages were left out because they are behind a passcode that is
  /// not unlocked now.
  final int locked;

  bool get isEmpty => pages.isEmpty;
}

/// The page group [pageId] heads or sits under: its top page and every
/// subpage below it, in order. Null when the page has no subpages and is not
/// one, so the dialog offers the choice only where it means something.
List<TreeNode>? pageGroupOf(AppState app, String pageId) {
  final page = app.nodes.where((n) => n.id == pageId).firstOrNull;
  final section = page?.parentId;
  if (page == null || section == null) return null;
  final pages = app.pagesOf(section);
  var i = pages.indexWhere((x) => x.id == pageId);
  if (i < 0) return null;
  while (i > 0 && pages[i].level > 0) {
    i--;
  }
  final out = [pages[i]];
  for (var j = i + 1; j < pages.length && pages[j].level > pages[i].level; j++) {
    out.add(pages[j]);
  }
  return out.length > 1 ? out : null;
}

/// The plan for exporting [scope] from [nodeId] (ignored for a notebook).
/// Empty, never null, when there is nothing to export.
ExportPlan planExport(AppState app, ExportScope scope, String? nodeId) {
  final byId = {for (final n in app.nodes) n.id: n};
  final start = nodeId == null ? null : byId[nodeId];
  List<TreeNode> children(String? parent, NodeKind kind) => [
        for (final n in app.nodes)
          if (n.parentId == parent && n.kind == kind) n
      ];

  final pages = <TreeNode>[];
  final nodes = <TreeNode>[];
  // Groups first, then the sections loose beside them: the navigator's order.
  void walkContainer(String? parent) {
    for (final g in children(parent, NodeKind.sectionGroup)) {
      nodes.add(g);
      walkContainer(g.id);
    }
    for (final s in children(parent, NodeKind.section)) {
      nodes.add(s);
      pages.addAll(app.pagesOf(s.id));
    }
  }

  String title;
  switch (scope) {
    case ExportScope.page:
      title = start?.title ?? '';
      if (start != null && start.kind == NodeKind.page) {
        pages.add(start);
        if (byId[start.parentId] case final s?) nodes.add(s);
      }
    case ExportScope.pageGroup:
      title = start?.title ?? '';
      final group = start == null ? null : pageGroupOf(app, start.id);
      if (group != null) {
        title = group.first.title;
        pages.addAll(group);
        if (byId[group.first.parentId] case final s?) nodes.add(s);
      }
    case ExportScope.section:
      title = start?.title ?? '';
      if (start != null && start.kind == NodeKind.section) {
        nodes.add(start);
        pages.addAll(app.pagesOf(start.id));
      }
    case ExportScope.group:
      title = start?.title ?? '';
      if (start != null && start.kind == NodeKind.sectionGroup) {
        nodes.add(start);
        walkContainer(start.id);
      }
    case ExportScope.notebook:
      title = app.notebooks
              .where((n) => n.id == app.notebookId)
              .firstOrNull
              ?.title ??
          '';
      walkContainer(null);
  }
  final open = [
    for (final pg in pages)
      if (!app.isLocked(pg.id)) pg
  ];
  return ExportPlan(
    scope: scope,
    title: title.trim().isEmpty ? 'Openote' : title.trim(),
    pages: open,
    nodes: nodes,
    locked: pages.length - open.length,
  );
}

/// How an export ended.
class ExportOutcome {
  const ExportOutcome({
    required this.path,
    required this.pages,
    this.locked = 0,
    this.missingFiles = 0,
    this.cancelled = false,
  });

  /// Where it was written; null when nothing was.
  final String? path;
  final int pages;

  /// Pages left out because they are locked.
  final int locked;

  /// Pictures or files the pages use whose bytes are not on this device yet
  /// (a notebook still arriving from a cloud folder), so the copy lacks them.
  final int missingFiles;
  final bool cancelled;
}

/// Thrown by [runExport] when it is told to stop.
class ExportCancelled implements Exception {
  const ExportCancelled();
}

/// Write [plan] as [format] to [destination], through a temporary file that
/// is renamed into place only once it is whole.
///
/// [onProgress] gets (pages done, pages in all). [isCancelled] is asked
/// between pages; a cancelled export leaves nothing behind.
Future<ExportOutcome> runExport(
  AppState app,
  ExportPlan plan,
  ExportFormat format,
  String destination, {
  void Function(int done, int total)? onProgress,
  bool Function()? isCancelled,
}) async {
  // The open page's last keystrokes may still be on the save debounce.
  await app.flushSave();
  final part = File('$destination.part');
  var missing = 0;
  void step(int done) {
    if (isCancelled?.call() ?? false) throw const ExportCancelled();
    onProgress?.call(done, plan.pages.length);
  }

  try {
    if (await part.exists()) await part.delete();
    switch (format) {
      case ExportFormat.pdf:
        final bytes = await buildPagesPdf(
            app, [for (final pg in plan.pages) pg.id],
            title: plan.title, onPage: step);
        await part.writeAsBytes(bytes, flush: true);
      case ExportFormat.markdown:
        missing = await _writeMarkdownZip(app, plan, part.path, step);
      case ExportFormat.openote:
        missing = await _writeOpenoteCopy(app, plan, part.path, step);
    }
    if (isCancelled?.call() ?? false) throw const ExportCancelled();
    final dest = File(destination);
    if (await dest.exists()) await dest.delete();
    await part.rename(destination);
    return ExportOutcome(
        path: destination,
        pages: plan.pages.length,
        locked: plan.locked,
        missingFiles: missing);
  } on ExportCancelled {
    await _remove(part);
    return ExportOutcome(
        path: null, pages: 0, locked: plan.locked, cancelled: true);
  } catch (_) {
    await _remove(part);
    rethrow;
  }
}

Future<void> _remove(File f) async {
  try {
    if (await f.exists()) await f.delete();
  } catch (_) {}
}

/// The folder path of [page] inside an export, from the plan's top: the
/// groups and section above it, as safe names.
List<String> _foldersOf(ExportPlan plan, TreeNode page) {
  if (plan.scope == ExportScope.page ||
      plan.scope == ExportScope.pageGroup ||
      plan.scope == ExportScope.section) {
    return const [];
  }
  final byId = {for (final n in plan.nodes) n.id: n};
  final out = <String>[];
  var cur = byId[page.parentId];
  while (cur != null) {
    // A group export's own group is the zip itself, not a folder in it.
    if (plan.scope == ExportScope.group && cur.id == plan.nodes.first.id) break;
    out.insert(0, safeFilename(cur.title));
    cur = byId[cur.parentId];
  }
  return out;
}

/// **Markdown, in a zip**: one `.md` per page in folders for the sections and
/// groups, with the pictures and videos in one `assets/` at the top. Returns
/// how many files the pages use that were not on this device.
Future<int> _writeMarkdownZip(AppState app, ExportPlan plan, String path,
    void Function(int done) step) async {
  final zip = ZipFileEncoder()..create(path);
  var missing = 0;
  try {
    final assets = <String, String>{};
    final media = <String, String>{};
    final used = <String>{};
    for (var i = 0; i < plan.pages.length; i++) {
      final pg = plan.pages[i];
      final data = app.readPage(pg.id);
      final blocks = app.pageId == pg.id ? app.blocks : data.blocks;
      final folders = _foldersOf(plan, pg);
      var md = pageMarkdownOf(app, pg.title, blocks,
          assetsOut: assets, mediaOut: media);
      // Links are written relative to the top; a page in a folder reaches
      // them one level up per folder.
      if (folders.isNotEmpty) {
        md = md.replaceAll('](assets/', '](${'../' * folders.length}assets/');
      }
      final base = safeFilename(pg.title, fallback: 'page');
      var name = p.posix.joinAll([...folders, '$base.md']);
      for (var n = 2; !used.add(name.toLowerCase()); n++) {
        name = p.posix.joinAll([...folders, '$base ($n).md']);
      }
      zip.addArchiveFile(ArchiveFile.string(name, md));
      step(i + 1);
    }
    for (final e in assets.entries) {
      final bytes = app.blob(e.key);
      if (bytes == null) {
        missing++;
        continue;
      }
      zip.addArchiveFile(ArchiveFile.bytes(e.value, bytes));
    }
    final ref = app.currentNotebook;
    for (final e in media.entries) {
      final src = MediaStore.resolve(ref, e.key);
      if (src == null) {
        missing++;
        continue;
      }
      await zip.addFile(src, e.value);
    }
  } finally {
    await zip.close();
  }
  return missing;
}

/// [_blobsOf] and [_mediaOf] for the other code that carries a page's
/// content from one notebook to another (`notebook_move.dart`).
Set<String> blobsOfBlock(Block b) => _blobsOf(b);
Set<String> mediaOfBlock(Block b) => _mediaOf(b);

final _blobRe = RegExp(r'sha256:([0-9a-fA-F]{64})');

/// Every blob [b] names: pictures, a PDF behind slides, handwriting, and any
/// picture written into its text.
Set<String> _blobsOf(Block b) {
  final out = <String>{};
  for (final key in const ['blob', 'pdf']) {
    final v = b.content[key];
    if (v is String && v.isNotEmpty) {
      out.add(v.replaceFirst('sha256:', '').toLowerCase());
    }
  }
  for (final r in InkStorage.refsOf(b.content)) {
    out.add(r.replaceFirst('sha256:', '').toLowerCase());
  }
  for (final m in _blobRe.allMatches(jsonEncode(b.content))) {
    out.add(m.group(1)!.toLowerCase());
  }
  return out;
}

/// Every copied-in video or file [b] names.
Set<String> _mediaOf(Block b) {
  final out = <String>{};
  void scan(Object? v) {
    if (v is Map) {
      final m = v['media'];
      if (m is String && MediaStore.isValidName(m)) out.add(m);
      v.values.forEach(scan);
    } else if (v is List) {
      v.forEach(scan);
    }
  }

  scan(b.content);
  return out;
}

/// **The Openote file**: a zip with `copy.json` (the structure and every
/// page, as Openote stores them), `blobs/<hash>` and `media/<name>`. Ids are
/// the original ones; [importOpenoteCopy] mints fresh ones on arrival.
Future<int> _writeOpenoteCopy(AppState app, ExportPlan plan, String path,
    void Function(int done) step) async {
  final zip = ZipFileEncoder()..create(path);
  var missing = 0;
  try {
    final blobs = <String>{};
    final media = <String>{};
    final pages = <String, Object?>{};
    for (var i = 0; i < plan.pages.length; i++) {
      final pg = plan.pages[i];
      final data = app.readPage(pg.id);
      final blocks = app.pageId == pg.id ? app.blocks : data.blocks;
      final props = app.pageId == pg.id ? app.pageProps : data.props;
      for (final b in blocks) {
        blobs.addAll(_blobsOf(b));
        media.addAll(_mediaOf(b));
      }
      pages[pg.id] = {
        'props': props.toJson(),
        'blocks': [for (final b in blocks) b.toJson()],
      };
      step(i + 1);
    }
    final inPlan = {for (final n in [...plan.nodes, ...plan.pages]) n.id};
    zip.addArchiveFile(ArchiveFile.string(
        'copy.json',
        jsonEncode({
          'format': openoteCopyFormat,
          'title': plan.title,
          'scope': plan.scope.name,
          'nodes': [
            for (final n in [...plan.nodes, ...plan.pages])
              {
                'id': n.id,
                'kind': nodeKindWire(n.kind),
                // A parent outside the copy makes this one a top node.
                'parentId': inPlan.contains(n.parentId) ? n.parentId : null,
                'title': n.title,
                'position': n.position,
                'level': n.level,
                if (n.color != null) 'color': n.color,
              }
          ],
          'pages': pages,
        })));
    for (final h in blobs) {
      final bytes = app.blob(h);
      if (bytes == null) {
        missing++;
        continue;
      }
      zip.addArchiveFile(ArchiveFile.bytes('blobs/$h', bytes));
    }
    final ref = app.currentNotebook;
    for (final m in media) {
      final src = MediaStore.resolve(ref, m);
      if (src == null) {
        missing++;
        continue;
      }
      await zip.addFile(src, 'media/$m');
    }
  } finally {
    await zip.close();
  }
  return missing;
}

/// Why an Openote file could not be opened. Each is said in words by the
/// caller.
enum CopyRefusal { unreadable, newer, empty }

/// What [importOpenoteCopy] did: the new notebook, or why there is none.
class CopyArrival {
  const CopyArrival({this.notebookId, this.pages = 0, this.refusal});
  final String? notebookId;
  final int pages;
  final CopyRefusal? refusal;
}

/// Open an Openote file as a **new notebook**, named after what was
/// exported, with every id minted fresh.
///
/// Fresh ids are what stop a copy colliding with the original if it ever
/// travels back. References inside the copy (a link to another page in it, a
/// card's place) follow the new ids; references to anything outside it are
/// left as they were, which shows as a missing page rather than a link that
/// silently went somewhere else.
///
/// Everything is read and checked before the notebook is made, so a file that
/// is damaged or from a newer Openote makes nothing.
Future<CopyArrival> importOpenoteCopy(AppState app, String path) async {
  final Archive archive;
  final Map<String, dynamic> copy;
  try {
    archive = ZipDecoder().decodeBytes(await File(path).readAsBytes());
    final json = archive.findFile('copy.json')?.readBytes();
    if (json == null) return const CopyArrival(refusal: CopyRefusal.unreadable);
    copy = (jsonDecode(utf8.decode(json)) as Map).cast<String, dynamic>();
  } catch (_) {
    return const CopyArrival(refusal: CopyRefusal.unreadable);
  }
  final format = copy['format'];
  if (format is! String || !format.startsWith('openote-copy/')) {
    return const CopyArrival(refusal: CopyRefusal.unreadable);
  }
  if (format != openoteCopyFormat) {
    return const CopyArrival(refusal: CopyRefusal.newer);
  }
  final rawNodes = (copy['nodes'] as List?)?.whereType<Map>().toList() ?? [];
  final rawPages = (copy['pages'] as Map?)?.cast<String, dynamic>() ?? {};
  final pageCount =
      rawNodes.where((n) => n['kind'] == nodeKindWire(NodeKind.page)).length;
  if (pageCount == 0) return const CopyArrival(refusal: CopyRefusal.empty);

  // New ids for every node and every block, decided up front so a page can
  // point at one written after it.
  final ids = <String, String>{};
  for (final n in rawNodes) {
    final id = n['id'];
    if (id is String) ids[id] = newId();
  }
  for (final pg in rawPages.values) {
    for (final b in ((pg as Map?)?['blocks'] as List?) ?? const []) {
      final id = (b as Map?)?['id'];
      if (id is String) ids[id] = newId();
    }
  }

  final title = (copy['title'] as String?)?.trim();
  await app.createNotebook(title == null || title.isEmpty ? 'Openote' : title);
  final nb = app.notebookId!;
  final sink = AppStateImportSink(app, nb);
  final seeded = sink.nodes();

  // Videos and files first: they arrive under new names, which the pages
  // below are rewritten to.
  final ref = app.currentNotebook;
  for (final f in archive.files) {
    if (!f.isFile || !f.name.startsWith('media/')) continue;
    final old = f.name.substring('media/'.length);
    if (!MediaStore.isValidName(old)) continue;
    final bytes = f.readBytes();
    if (bytes == null) continue;
    final tmp = File(p.join(Directory.systemTemp.path, 'onote_arrive_$old'));
    try {
      await tmp.writeAsBytes(bytes);
      ids[old] = await MediaStore.add(ref, tmp);
    } finally {
      await _remove(tmp);
    }
  }

  String rewrite(String json) {
    // Ids are UUIDs and media names carry one, so a plain replacement cannot
    // hit anything that is not the id itself.
    for (final e in ids.entries) {
      if (json.contains(e.key)) json = json.replaceAll(e.key, e.value);
    }
    return json;
  }

  sink.batch(() {
    for (final f in archive.files) {
      if (!f.isFile || !f.name.startsWith('blobs/')) continue;
      final bytes = f.readBytes();
      if (bytes != null) sink.blob(Uint8List.fromList(bytes), 'application/octet-stream');
    }
    for (final n in rawNodes) {
      final kind = NodeKind.values
          .where((k) => nodeKindWire(k) == n['kind'])
          .firstOrNull;
      final id = ids[n['id']];
      if (kind == null || id == null) continue;
      sink.node(TreeNode(
        id: id,
        kind: kind,
        parentId: ids[n['parentId']],
        title: n['title'] as String? ?? '',
        position: n['position'] as String? ?? 'a0',
        level: (n['level'] as num?)?.toInt() ?? 0,
        color: n['color'] as String?,
      ));
    }
    for (final e in rawPages.entries) {
      final id = ids[e.key];
      if (id == null) continue;
      final pg = (jsonDecode(rewrite(jsonEncode(e.value))) as Map)
          .cast<String, dynamic>();
      sink.page(
        id,
        [
          for (final b in (pg['blocks'] as List? ?? const []))
            Block.fromJson((b as Map).cast<String, dynamic>())
        ],
        PageProps.fromJson((pg['props'] as Map?)?.cast<String, dynamic>()),
      );
    }
    // The section a new notebook starts with goes: the copy has its own.
    for (final n in seeded.where((n) => n.kind == NodeKind.section)) {
      sink.purgeNode(n.id);
    }
  });
  app.reloadNodes();
  final first = app.nodes.where((n) => n.kind == NodeKind.page).firstOrNull;
  if (first != null) {
    final section = first.parentId;
    if (section != null) app.activeSectionId = section;
    await app.selectPage(first.id);
  } else {
    app.refresh();
  }
  return CopyArrival(notebookId: nb, pages: pageCount);
}
