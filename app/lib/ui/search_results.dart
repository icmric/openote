/// What the sidebar's search box found (issue #117), for the desktop sidebar
/// and the narrow one alike.
///
/// Grouped by notebook, the open one first. Each result wears its page's own
/// icon, and a small mark says when the words were in an equation, a tag, code
/// or a file, so there is nothing to choose before typing.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../l10n/labels.dart';
import '../math/math_view.dart';
import '../model/models.dart';
import '../model/tags.dart';
import '../state/app_state.dart';
import '../state/notebook_search.dart';
import '../store/page_text.dart';
import '../theme/tokens.dart';
import 'item_marks.dart';

class SearchResults extends StatefulWidget {
  const SearchResults(
      {super.key,
      required this.app,
      required this.query,
      required this.onPicked,
      this.touch = false});
  final AppState app;
  final String query;

  /// A result was opened: the search box empties.
  final VoidCallback onPicked;

  /// Taller rows, for a finger.
  final bool touch;

  @override
  State<SearchResults> createState() => _SearchResultsState();
}

class _SearchResultsState extends State<SearchResults> {
  AppState get app => widget.app;
  Timer? _wait;
  List<NotebookHits> _found = const [];
  bool _done = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _search();
  }

  @override
  void didUpdateWidget(SearchResults old) {
    super.didUpdateWidget(old);
    if (old.query != widget.query) _search();
  }

  @override
  void dispose() {
    _wait?.cancel();
    app.search.cancel();
    super.dispose();
  }

  void _search() {
    _wait?.cancel();
    app.search.cancel();
    final l = L.of(context);
    final tags = {for (final k in TagKind.values) k.key: k.label(l)};
    _done = false;
    _wait = Timer(const Duration(milliseconds: 150), () async {
      var latest = const <NotebookHits>[];
      final finished = await app.search.find(widget.query, tags, (found) {
        latest = found;
        // Until something new is found, what the last letter found stays up,
        // rather than the list blinking empty on every key.
        if (mounted && found.isNotEmpty) setState(() => _found = found);
      });
      if (!mounted || !finished) return;
      setState(() {
        _found = latest;
        _done = true;
      });
    });
  }

  Future<void> _open(NotebookRef nb, TreeNode n) async {
    widget.onPicked();
    n.kind == NodeKind.page
        ? await app.openPageIn(nb.id, n.id)
        : await app.openSectionIn(nb.id, n.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    // Locked since it was found: it goes, as it would from a new search.
    final groups = [
      for (final g in _found)
        (
          notebook: g.notebook,
          hits: [
            for (final h in g.hits)
              if (g.notebook.id != app.notebookId || !app.isLocked(h.node.id))
                h
          ]
        )
    ];
    if (groups.every((g) => g.hits.isEmpty)) {
      if (!_done) return const SizedBox.shrink();
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(l.navNoMatches(widget.query.trim()),
              textAlign: TextAlign.center,
              style: OnoteType.small.copyWith(color: s.textSecondary)),
        ),
      );
    }
    final inset = widget.touch ? 16.0 : 12.0;
    final rows = <Widget Function(BuildContext)>[
      for (final g in groups)
        if (g.hits.isNotEmpty) ...[
          (context) => Padding(
                padding: EdgeInsets.fromLTRB(inset, 10, inset, 4),
                child: Row(children: [
                  NotebookMark(app: app, notebookId: g.notebook.id, size: OnoteIcon.sm),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(g.notebook.title,
                        overflow: TextOverflow.ellipsis,
                        style: OnoteType.small.copyWith(
                                fontWeight: FontWeight.w600,
                                color: s.textSecondary)),
                  ),
                ]),
              ),
          for (final h in g.hits)
            (context) => _HitRow(
                  app: app,
                  notebookId: g.notebook.id,
                  hit: h,
                  touch: widget.touch,
                  onTap: () => _open(g.notebook, h.node),
                ),
        ]
    ];
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: rows.length,
      itemBuilder: (context, i) => rows[i](context),
    );
  }
}

class _HitRow extends StatelessWidget {
  const _HitRow(
      {required this.app,
      required this.notebookId,
      required this.hit,
      required this.touch,
      required this.onTap});
  final AppState app;
  final String notebookId;
  final SearchHit hit;
  final bool touch;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final n = hit.node;
    final isPage = n.kind == NodeKind.page;
    // Where a page found by its name is; one found by its words shows those.
    final under = !isPage || hit.preview.isNotEmpty
        ? null
        : app
            .treeOf(notebookId)
            .where((t) => t.id == n.parentId)
            .firstOrNull
            ?.title;
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
            horizontal: touch ? 16 : 12, vertical: touch ? 9 : 5),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: isPage ? PageMark(page: n) : SectionMark(section: n),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n.title.isEmpty ? l.navUntitled : n.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: touch ? OnoteType.touch : OnoteType.ui),
                if (under != null)
                  Text(under,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          OnoteType.caption.copyWith(color: s.textSecondary)),
                if (hit.preview.isNotEmpty) _preview(context),
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _preview(BuildContext context) {
    final s = context.surfaces;
    final style = OnoteType.caption.copyWith(color: s.textSecondary);
    final mark = switch (hit.kind) {
      TextKind.text => null,
      TextKind.equation => Icons.functions,
      TextKind.tag => Icons.sell_outlined,
      TextKind.code => Icons.code,
      TextKind.file => Icons.attach_file,
    };
    final at = hit.match, end = at + hit.matchLength;
    final Widget words;
    if (hit.kind == TextKind.equation && !hit.preview.contains('…')) {
      // The equation itself, not the code it is stored as.
      words = SizedBox(
        height: 20,
        child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: OnoteMath(hit.preview, textStyle: style, compact: true)),
      );
    } else if (at < 0 || end > hit.preview.length) {
      words = Text(hit.preview,
          maxLines: 2, overflow: TextOverflow.ellipsis, style: style);
    } else {
      words = Text.rich(
          TextSpan(children: [
            TextSpan(text: hit.preview.substring(0, at)),
            TextSpan(
                text: hit.preview.substring(at, end),
                style: TextStyle(
                    fontWeight: FontWeight.w700, color: s.textPrimary)),
            TextSpan(text: hit.preview.substring(end)),
          ]),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: style);
    }
    if (mark == null) return words;
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(top: 2, right: 4),
        child: Icon(mark, size: OnoteIcon.mark, color: s.textSecondary),
      ),
      Expanded(child: words),
    ]);
  }
}
