/// Search across every notebook in the sidebar (issue #117).
///
/// The open notebook first, then the others in the sidebar's order. A hidden
/// notebook is not searched, and neither is anything behind a passcode: in a
/// notebook that is not open, whatever has one counts as locked, because an
/// unlock belongs to the notebook it was given in.
///
/// **Typing must never wait for it.** Reading a page's words out of its saved
/// form is the slow part, so it is done once per page, off the UI thread, and
/// kept until that page is saved again; after the first search the rest are a
/// walk over text already in memory.
library;

import '../core/off_thread.dart';
import '../model/models.dart';
import '../store/page_text.dart';
import '../store/repository.dart';
import 'app_state.dart';
import 'page_protection.dart';

/// One result. [match] is where the words are in [preview], for drawing them
/// bold; a page or section found by its name has no preview.
class SearchHit {
  const SearchHit(this.node,
      {this.preview = '',
      this.match = -1,
      this.matchLength = 0,
      this.kind = TextKind.text});
  final TreeNode node;
  final String preview;
  final int match;
  final int matchLength;
  final TextKind kind;
}

/// What one notebook had.
typedef NotebookHits = ({NotebookRef notebook, List<SearchHit> hits});

typedef _Page = ({
  int rev,
  int at,
  List<({PagePiece piece, String lower})> pieces
});

List<List<PagePiece>> _readPages(List<String> pages) =>
    [for (final p in pages) pageText(p)];

class NotebookSearch {
  NotebookSearch(this.app, this._repo);
  final AppState app;
  final Repository _repo;

  /// Per notebook, per page: its words, and which save of it they are from.
  final Map<String, Map<String, _Page>> _kept = {};

  /// Bumped by every search, so one that has been typed past stops.
  int _run = 0;

  /// More than this in one notebook is a word too common to look through.
  static const int perNotebook = 40;

  /// How much saved page to hand over at a time: enough to be worth the trip,
  /// little enough that reading it from the file does not hold up a frame.
  static const int _batchChars = 1500000;

  /// Is [q] long enough to look inside pages for? One letter finds
  /// everything; one Chinese character can be a whole word.
  static bool searchesInside(String q) =>
      q.length >= 2 || (q.isNotEmpty && q.codeUnitAt(0) > 0x2E80);

  void cancel() => _run++;

  /// Drop what is kept, for when the search box is closed.
  void forget() {
    cancel();
    _kept.clear();
  }

  /// Look for [query]. [onFound] is called as each notebook is finished, with
  /// everything found so far; the future ends true when all of them were
  /// searched, false when a later search took over.
  ///
  /// [tagNames] is each built-in tag's name on screen, so "Wichtig" finds what
  /// is stored as `important`.
  Future<bool> find(String query, Map<String, String> tagNames,
      void Function(List<NotebookHits>) onFound) async {
    final run = ++_run;
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    final open = app.notebookId;
    final order = [
      ...app.shownNotebooks.where((n) => n.id == open),
      ...app.shownNotebooks.where((n) => n.id != open),
    ];
    final found = <NotebookHits>[];
    for (final nb in order) {
      final hits = await _inNotebook(nb.id, q, tagNames, run);
      if (hits == null) return false;
      if (hits.isNotEmpty) found.add((notebook: nb, hits: hits));
      onFound([...found]);
    }
    return true;
  }

  Future<List<SearchHit>?> _inNotebook(
      String nb, String q, Map<String, String> tagNames, int run) async {
    final nodes = app.treeOf(nb);
    final visible = _visibleOf(nb, nodes);
    final hits = <SearchHit>[
      for (final n in visible)
        if (n.title.toLowerCase().contains(q)) SearchHit(n)
    ];
    if (hits.length >= perNotebook) return hits.sublist(0, perNotebook);
    if (!searchesInside(q)) return hits;
    final byName = {for (final h in hits) h.node.id};
    final pages = [
      for (final n in visible)
        if (n.kind == NodeKind.page && !byName.contains(n.id)) n
    ];
    try {
      if (!await _read(nb, [for (final p in pages) p.id], run)) return null;
    } catch (_) {
      // A notebook file that will not open now (held by a cloud drive, say)
      // is found by its names only, and the others are still searched.
      return run == _run ? hits : null;
    }
    final kept = _kept[nb] ?? const <String, _Page>{};
    for (final p in pages) {
      final hit = _inPage(p, kept[p.id], q, tagNames);
      if (hit == null) continue;
      hits.add(hit);
      if (hits.length >= perNotebook) break;
    }
    return hits;
  }

  /// The pages and sections of [nb] a search may name.
  List<TreeNode> _visibleOf(String nb, List<TreeNode> nodes) {
    final all = nodes.where((n) => n.kind != NodeKind.sectionGroup);
    if (nb == app.notebookId) {
      return [for (final n in all) if (!app.isLocked(n.id)) n];
    }
    final locked = app.protectedNodeIdsOf(nb);
    if (locked.isEmpty) return all.toList();
    final tree = ProtectionTree(nodes, locked.contains);
    return [for (final n in all) if (tree.governing(n.id) == null) n];
  }

  SearchHit? _inPage(
      TreeNode page, _Page? kept, String q, Map<String, String> tagNames) {
    if (kept == null) return null;
    for (final (:piece, :lower) in kept.pieces) {
      if (piece.kind == TextKind.tag) {
        final name = tagNames[piece.tag] ?? piece.tag ?? '';
        if (!name.toLowerCase().contains(q)) continue;
        return SearchHit(page,
            preview: previewAround(piece.text, 0, 0), kind: TextKind.tag);
      }
      final at = lower.indexOf(q);
      if (at < 0) continue;
      // An equation is drawn, so a short one is kept whole.
      final preview = piece.kind == TextKind.equation && piece.text.length < 160
          ? piece.text
          : previewAround(piece.text, at, q.length);
      return SearchHit(page,
          preview: preview,
          match: preview.toLowerCase().indexOf(q),
          matchLength: q.length,
          kind: piece.kind);
    }
    return null;
  }

  /// Bring the kept words of [ids] up to date. False when typed past.
  Future<bool> _read(String nb, List<String> ids, int run) async {
    final kept = _kept[nb] ??= {};
    final now = _repo.pageRevisions(nb);
    kept.removeWhere((id, _) => !now.containsKey(id));
    final stale = [
      for (final id in ids)
        if (now[id] case final r?
            when kept[id]?.rev != r.rev || kept[id]?.at != r.at)
          id
    ];
    var i = 0;
    while (i < stale.length) {
      final batch = <String>[], texts = <String>[];
      for (var chars = 0; i < stale.length && chars < _batchChars; i++) {
        final json = _repo.pageJson(nb, stale[i]);
        if (json == null) continue;
        batch.add(stale[i]);
        texts.add(json);
        chars += json.length;
      }
      final read = await _off(texts);
      if (run != _run) return false;
      for (var k = 0; k < batch.length; k++) {
        final r = now[batch[k]]!;
        kept[batch[k]] = (
          rev: r.rev,
          at: r.at,
          pieces: [
            for (final p in read[k]) (piece: p, lower: p.text.toLowerCase())
          ],
        );
      }
    }
    return run == _run;
  }

  /// Static, so what is sent to the other isolate is the texts and not this
  /// object with the whole app behind it.
  static Future<List<List<PagePiece>>> _off(List<String> texts) =>
      offThread(() => _readPages(texts));
}
