/// Which pages the files in a notebook belong to, biggest first.
///
/// The answer to "what is in my 100 MB of files?": every blob in `blobs/` is
/// placed on the page that shows it, in the recycle bin, or in one of two
/// groups no page shows. Pure: the caller reads the folder ([scanBlobsFolder])
/// and the container's `blob_refs` and `nodes`, so it is tested without either.
///
/// **A reference that is not there is not proof of an unused file.** The
/// container's `blob_refs` is a projection and a locked page may not have
/// filled it, so a file no page names is listed as *not on any page*, and
/// nothing may delete one on this list's say-so alone.
library;

import 'space_scan.dart';

/// A page, section or group as the list needs it.
class SpaceNode {
  const SpaceNode(
      {required this.id,
      required this.kind,
      required this.title,
      this.parentId,
      this.deleted = false});

  final String id;

  /// `page`, `section` or `section_group`.
  final String kind;
  final String title;
  final String? parentId;
  final bool deleted;
}

enum LargestGroup {
  /// A page that is in the notebook.
  page,

  /// Pages in the recycle bin, together.
  recycleBin,

  /// Saves of a drawing that no page shows any more.
  earlierDrawings,

  /// Any other file no page shows.
  unused,
}

/// One line of the list.
class LargestRow {
  LargestRow({
    required this.group,
    this.pageId,
    this.title = '',
    this.section = '',
  });

  final LargestGroup group;
  final String? pageId;
  final String title;

  /// The section the page is in, for the second line.
  final String section;

  final Map<SpaceKind, int> bytesByKind = {};
  final Map<SpaceKind, int> countByKind = {};

  /// The files in this row, biggest first.
  final List<BlobEntry> files = [];

  /// Pages in the row (more than one only in the recycle bin).
  int pages = 0;

  /// For a page row: the box that shows each file, by hash.
  final Map<String, String> boxOf = {};

  /// For a page row: earlier saves of its drawings (also in [files]).
  final List<BlobEntry> earlierHere = [];

  /// For the recycle bin row: each page in it and what it holds.
  final List<BinPage> binPages = [];

  int get bytes => bytesByKind.values.fold(0, (a, b) => a + b);
  int get count => countByKind.values.fold(0, (a, b) => a + b);

  void _add(BlobEntry e) {
    bytesByKind[e.kind] = (bytesByKind[e.kind] ?? 0) + e.bytes;
    countByKind[e.kind] = (countByKind[e.kind] ?? 0) + 1;
    files.add(e);
  }
}

/// A page in the recycle bin, for the bin row's fold-out.
class BinPage {
  BinPage(this.pageId, this.title);
  final String pageId;
  final String title;
  int bytes = 0;
}

/// [refs] maps a blob hash to the pages that show it. [nodes] is the notebook's
/// tree. Rows come back biggest first, with empty ones left out.
List<LargestRow> buildLargestFiles({
  required List<BlobEntry> entries,
  required Map<String, Set<String>> refs,
  required Map<String, SpaceNode> nodes,

  /// The box that shows a file, by `pageId` then hash (see
  /// `AppStoredFiles.boxesOfFiles`). Empty when unknown.
  Map<String, Map<String, String>> boxes = const {},

  /// The page a drawing no page shows was last saved on, by hash.
  Map<String, String> earlierPage = const {},
}) {
  bool binned(String id) {
    var at = nodes[id];
    var guard = 0;
    while (at != null && guard++ < 64) {
      if (at.deleted) return true;
      at = at.parentId == null ? null : nodes[at.parentId];
    }
    return false;
  }

  String sectionOf(String id) {
    var at = nodes[id]?.parentId == null ? null : nodes[nodes[id]!.parentId];
    var guard = 0;
    while (at != null && guard++ < 64) {
      if (at.kind == 'section') return at.title;
      at = at.parentId == null ? null : nodes[at.parentId];
    }
    return '';
  }

  final pageRows = <String, LargestRow>{};
  final bin = LargestRow(group: LargestGroup.recycleBin);
  final earlier = LargestRow(group: LargestGroup.earlierDrawings);
  final unused = LargestRow(group: LargestGroup.unused);
  final binPages = <String>{};
  final binSize = <String, int>{};

  for (final e in entries) {
    final owners = (refs[e.hash] ?? const <String>{})
        .where(nodes.containsKey)
        .toList()
      ..sort();
    if (owners.isEmpty) {
      final home = e.kind == SpaceKind.drawing ? earlierPage[e.hash] : null;
      if (home != null && nodes.containsKey(home)) {
        if (binned(home)) {
          bin._add(e);
          binPages.add(home);
          binSize[home] = (binSize[home] ?? 0) + e.bytes;
        } else {
          final row = pageRows.putIfAbsent(
              home,
              () => LargestRow(
                  group: LargestGroup.page,
                  pageId: home,
                  title: nodes[home]!.title,
                  section: sectionOf(home))
                ..pages = 1);
          row._add(e);
          row.earlierHere.add(e);
        }
        continue;
      }
      (e.kind == SpaceKind.drawing ? earlier : unused)._add(e);
      continue;
    }
    // A file two pages show is counted once, on the first page that is in the
    // notebook; only if every page showing it is in the bin is it the bin's.
    final live = owners.where((id) => !binned(id)).toList();
    if (live.isEmpty) {
      bin._add(e);
      binPages.addAll(owners);
      for (final o in owners) {
        binSize[o] = (binSize[o] ?? 0) + e.bytes;
      }
      continue;
    }
    final id = live.first;
    final n = nodes[id]!;
    final row = pageRows.putIfAbsent(
        id,
        () => LargestRow(
            group: LargestGroup.page,
            pageId: id,
            title: n.title,
            section: sectionOf(id))
          ..pages = 1);
    row._add(e);
    final box = boxes[id]?[e.hash];
    if (box != null) row.boxOf[e.hash] = box;
  }
  bin.pages = binPages.length;
  for (final id in binPages) {
    bin.binPages.add(BinPage(id, nodes[id]?.title ?? '')
      ..bytes = binSize[id] ?? 0);
  }
  bin.binPages.sort((a, b) => b.bytes.compareTo(a.bytes));

  final out = <LargestRow>[
    ...pageRows.values,
    if (bin.files.isNotEmpty) bin,
    if (earlier.files.isNotEmpty) earlier,
    if (unused.files.isNotEmpty) unused,
  ];
  for (final r in out) {
    r.files.sort((a, b) => b.bytes.compareTo(a.bytes));
  }
  out.sort((a, b) => b.bytes.compareTo(a.bytes));
  return out;
}
