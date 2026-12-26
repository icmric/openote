/// **A list to search**: a box to type in over a list under headings, the same
/// wherever one of many is chosen (style guide §7a.3): a code language, a
/// diagram, a font, a page.
///
/// Typing narrows it to what matches, and Enter takes the first. Tab and the
/// arrow keys move through the rows, Up from the first goes back to the box,
/// and Enter or Space on a row picks it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';

/// Some of the list, and what is written above it.
typedef SearchGroup<T> = (String? heading, List<T> items);

class SearchList<T> extends StatefulWidget {
  const SearchList(
      {super.key,
      required this.groups,
      required this.item,
      required this.onPick,
      required this.hint,
      required this.noMatch,
      this.columns = 1,
      this.itemPadding = const EdgeInsets.fromLTRB(20, 8, 12, 8),
      this.autofocus = true});

  /// What to show for what was typed; empty when nothing is.
  final List<SearchGroup<T>> Function(String typed) groups;

  /// One item. The last argument is true for the one Enter would take.
  final Widget Function(BuildContext, T, bool top) item;
  final ValueChanged<T> onPick;

  /// In the empty box, and when nothing matches.
  final String hint, noMatch;

  /// How many items stand side by side.
  final int columns;
  final EdgeInsets itemPadding;

  /// Whether the box has the keyboard from the start.
  final bool autofocus;

  @override
  State<SearchList<T>> createState() => _SearchListState<T>();
}

class _SearchListState<T> extends State<SearchList<T>> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final List<FocusNode> _itemFocus = [];

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    for (final f in _itemFocus) {
      f.dispose();
    }
    super.dispose();
  }

  /// One per item, kept across rebuilds so focus is not lost while the list is
  /// being walked.
  FocusNode _nodeFor(int i) {
    while (_itemFocus.length <= i) {
      _itemFocus.add(FocusNode());
    }
    return _itemFocus[i];
  }

  KeyEventResult _onSearchKey(KeyEvent e, int count) {
    if (e is KeyUpEvent ||
        e.logicalKey != LogicalKeyboardKey.arrowDown ||
        count == 0) {
      return KeyEventResult.ignored;
    }
    _nodeFor(0).requestFocus();
    return KeyEventResult.handled;
  }

  /// Moves from item [i]. [rows] holds each row's first item and how many it
  /// has.
  KeyEventResult _onItemKey(int i, List<(int, int)> rows, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final row = rows.indexWhere((r) => i < r.$1 + r.$2);
    void to(int r) {
      if (r < 0) return _searchFocus.requestFocus();
      if (r >= rows.length) return;
      final (first, n) = rows[r];
      _nodeFor(first + (i - rows[row].$1).clamp(0, n - 1)).requestFocus();
    }

    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        to(row + 1);
      case LogicalKeyboardKey.arrowUp:
        to(row - 1);
      case LogicalKeyboardKey.arrowRight when widget.columns > 1:
        final (first, n) = rows.last;
        if (i + 1 < first + n) _nodeFor(i + 1).requestFocus();
      case LogicalKeyboardKey.arrowLeft when widget.columns > 1:
        i == 0 ? _searchFocus.requestFocus() : _nodeFor(i - 1).requestFocus();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final typed = _search.text.trim();
    final columns = widget.columns;
    final rows = <(int, int)>[];
    // Built as they come into view: a list of fonts is hundreds long.
    final lines = <Widget Function(BuildContext)>[];
    T? first;
    var count = 0;
    for (final (heading, items) in widget.groups(typed)) {
      if (heading != null && items.isNotEmpty) {
        lines.add((_) => _Heading(heading));
      }
      for (var at = 0; at < items.length; at += columns) {
        final some = items.skip(at).take(columns).toList();
        final start = count;
        if (start == 0) first = some.first;
        rows.add((start, some.length));
        lines.add((context) => columns == 1
            ? _item(context, some.single, start, rows, typed)
            : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final (j, x) in some.indexed)
                  Expanded(child: _item(context, x, start + j, rows, typed)),
                for (var j = some.length; j < columns; j++) const Spacer(),
              ]));
        count += some.length;
      }
    }

    return Column(children: [
      Focus(
        skipTraversal: true,
        onKeyEvent: (_, e) => _onSearchKey(e, count),
        child: TextField(
          controller: _search,
          focusNode: _searchFocus,
          autofocus: widget.autofocus,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: const Icon(Icons.search, size: OnoteIcon.md),
            hintText: widget.hint,
          ),
          onChanged: (_) => setState(() {}),
          onSubmitted: (_) => typed.isNotEmpty && count > 0
              ? widget.onPick(first as T)
              : _searchFocus.requestFocus(),
        ),
      ),
      const SizedBox(height: OnoteSpace.x4),
      Expanded(
        child: count == 0
            ? Center(
                child:
                    Text(widget.noMatch, style: OnoteType.ui.quiet(context)))
            : FocusTraversalGroup(
                child: ListView.builder(
                    padding: EdgeInsets.zero,
                    // A little further than is seen, so that scrolling fast
                    // does not wait for the rows it comes to.
                    scrollCacheExtent: const ScrollCacheExtent.pixels(900),
                    itemCount: lines.length,
                    itemBuilder: (context, i) => lines[i](context))),
      ),
    ]);
  }

  Widget _item(BuildContext context, T x, int i, List<(int, int)> rows,
      String typed) {
    // While searching, the one Enter would take looks ready to be taken.
    final top = typed.isNotEmpty && i == 0;
    return Focus(
      skipTraversal: true,
      onKeyEvent: (_, e) => _onItemKey(i, rows, e),
      child: Builder(
        builder: (context) => InkWell(
          focusNode: _nodeFor(i),
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: OnoteRadius.mdAll,
          // One reached by Tab or an arrow scrolls into view.
          onFocusChange: (on) {
            if (!on) return;
            for (final p in const [
              ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
              ScrollPositionAlignmentPolicy.keepVisibleAtStart,
            ]) {
              Scrollable.ensureVisible(context, alignmentPolicy: p);
            }
          },
          onTap: () => widget.onPick(x),
          child: Ink(
            decoration: BoxDecoration(
              color: top
                  ? Theme.of(context).colorScheme.primary.withValues(alpha: .08)
                  : null,
              borderRadius: OnoteRadius.mdAll,
            ),
            padding: widget.itemPadding,
            child: widget.item(context, x, top),
          ),
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 2),
        child: Text(text,
            style: OnoteType.caption.copyWith(
                fontWeight: FontWeight.w600,
                color: context.surfaces.textDisabled)),
      );
}

/// A [SearchList] in a window of its own, closed by *Cancel* or by picking.
class SearchWindow extends StatelessWidget {
  const SearchWindow(
      {super.key,
      required this.title,
      required this.list,
      this.width = 420});

  final String title;
  final Widget list;
  final double width;

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(title),
        contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        content: SizedBox(
          width: width,
          height: (MediaQuery.sizeOf(context).height * .7).clamp(240.0, 640.0),
          child: list,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(L.of(context).commonCancel)),
        ],
      );
}
