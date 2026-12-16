/// The code cell's language picker: a search box over the grouped list, with
/// the languages picked lately at the top.
///
/// The owner, when the list was about to pass thirty: *"keep the current list
/// but add the search and recents? Clicking enter while searching should
/// select the top result, I should also be able to traverse the list with tab
/// and the arrow keys."* So with nothing typed it is the same grouped list as
/// before, under **Recent**; typing narrows it to one list, best match first,
/// and Enter takes that first row. Tab and the arrow keys move through the
/// rows, and Enter or Space on a row picks it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import '../ui/onote_dialog.dart';
import 'code_languages.dart';

/// Opens the picker. Returns the chosen language's id, or null.
Future<String?> showCodeLanguagePicker(
  BuildContext context, {
  required String current,
  List<String> recent = const [],
}) =>
    showOnoteDialog<String>(
      context: context,
      builder: (_) => CodeLanguagePicker(current: current, recent: recent),
    );

/// The languages [query] finds, best first: a name or other spelling that is
/// exactly the query, then one that starts with it, then one that holds it.
/// Within each, the menu's own order. An empty query finds nothing; the
/// grouped list is shown then instead.
List<CodeLanguage> searchCodeLanguages(String query, L l) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  int rank(CodeLanguage lang) {
    final names = [
      codeLanguageNameIn(l, lang).toLowerCase(),
      lang.name.toLowerCase(),
      lang.id,
      ...lang.aliases,
    ];
    if (names.contains(q)) return 0;
    if (names.any((n) => n.startsWith(q))) return 1;
    // A later word of the name: "text" finds Plain text.
    if (names.any((n) => n.split(' ').skip(1).any((w) => w.startsWith(q)))) {
      return 2;
    }
    if (names.any((n) => n.contains(q))) return 3;
    return -1;
  }

  final ranked = <(int, int, CodeLanguage)>[];
  for (var i = 0; i < codeLanguages.length; i++) {
    final r = rank(codeLanguages[i]);
    if (r >= 0) ranked.add((r, i, codeLanguages[i]));
  }
  ranked.sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
  return [for (final r in ranked) r.$3];
}

class CodeLanguagePicker extends StatefulWidget {
  const CodeLanguagePicker(
      {super.key, required this.current, this.recent = const []});

  /// The cell's language now, shown ticked.
  final String current;

  /// Ids picked lately, newest first.
  final List<String> recent;

  @override
  State<CodeLanguagePicker> createState() => _CodeLanguagePickerState();
}

/// One line of the list: a heading, or a language.
typedef _Row = ({String? heading, CodeLanguage? language});

class _CodeLanguagePickerState extends State<CodeLanguagePicker> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final List<FocusNode> _rowFocus = [];

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    for (final f in _rowFocus) {
      f.dispose();
    }
    super.dispose();
  }

  List<_Row> _rows(L l) {
    final q = _search.text;
    if (q.trim().isNotEmpty) {
      return [
        for (final lang in searchCodeLanguages(q, l))
          (heading: null, language: lang)
      ];
    }
    final recent = [
      for (final id in widget.recent)
        if (languageFor(id).id == id) languageFor(id)
    ];
    return [
      if (recent.isNotEmpty) ...[
        (heading: l.codeGroupRecent, language: null),
        for (final lang in recent) (heading: null, language: lang),
      ],
      for (final group in codeLanguageMenu) ...[
        (heading: codeGroupIn(l, group.title), language: null),
        for (final lang in group.languages) (heading: null, language: lang),
      ],
    ];
  }

  /// One focus node per language row, kept across rebuilds so focus is not
  /// lost while the list is being walked.
  FocusNode _nodeFor(int i) {
    while (_rowFocus.length <= i) {
      _rowFocus.add(FocusNode());
    }
    return _rowFocus[i];
  }

  void _pick(CodeLanguage lang) => Navigator.pop(context, lang.id);

  KeyEventResult _onSearchKey(FocusNode _, KeyEvent e, List<CodeLanguage> langs) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.arrowDown && langs.isNotEmpty) {
      _nodeFor(0).requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  KeyEventResult _onRowKey(int i, int count, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    if (e.logicalKey == LogicalKeyboardKey.arrowDown) {
      if (i + 1 < count) _nodeFor(i + 1).requestFocus();
      return KeyEventResult.handled;
    }
    if (e.logicalKey == LogicalKeyboardKey.arrowUp) {
      if (i == 0) {
        _searchFocus.requestFocus();
      } else {
        _nodeFor(i - 1).requestFocus();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final rows = _rows(l);
    final langs = [
      for (final r in rows)
        if (r.language != null) r.language!
    ];
    final searching = _search.text.trim().isNotEmpty;
    final height = MediaQuery.sizeOf(context).height * .6;

    final children = <Widget>[];
    var n = 0;
    for (final r in rows) {
      if (r.heading != null) {
        children.add(_Heading(r.heading!));
        continue;
      }
      final i = n++;
      children.add(_LanguageRow(
        language: r.language!,
        current: r.language!.id == widget.current,
        // While searching, the row Enter would take looks ready to be taken.
        top: searching && i == 0,
        focusNode: _nodeFor(i),
        onKey: (e) => _onRowKey(i, langs.length, e),
        onPick: () => _pick(r.language!),
      ));
    }

    return AlertDialog(
      title: Text(l.codeLanguage),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      content: SizedBox(
        width: 360,
        height: height.clamp(240, 520).toDouble(),
        child: Column(children: [
          Focus(
            onKeyEvent: (node, e) => _onSearchKey(node, e, langs),
            child: TextField(
              controller: _search,
              focusNode: _searchFocus,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search, size: 18),
                hintText: l.codeSearch,
              ),
              onChanged: (_) => setState(() {}),
              // Enter takes the top result, as the owner asked.
              onSubmitted: (_) {
                if (searching && langs.isNotEmpty) {
                  _pick(langs.first);
                } else {
                  _searchFocus.requestFocus();
                }
              },
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: langs.isEmpty
                ? Center(
                    child: Text(l.codeNoMatch,
                        style: TextStyle(color: context.surfaces.textSecondary)))
                : FocusTraversalGroup(
                    child: ListView(padding: EdgeInsets.zero, children: children),
                  ),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
      ],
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
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.surfaces.textDisabled)),
      );
}

class _LanguageRow extends StatefulWidget {
  const _LanguageRow({
    required this.language,
    required this.current,
    required this.top,
    required this.focusNode,
    required this.onKey,
    required this.onPick,
  });
  final CodeLanguage language;
  final bool current;
  final bool top;
  final FocusNode focusNode;
  final KeyEventResult Function(KeyEvent) onKey;
  final VoidCallback onPick;

  @override
  State<_LanguageRow> createState() => _LanguageRowState();
}

class _LanguageRowState extends State<_LanguageRow> {
  @override
  void initState() {
    super.initState();
    widget.focusNode.addListener(_onFocus);
  }

  @override
  void didUpdateWidget(_LanguageRow old) {
    super.didUpdateWidget(old);
    if (old.focusNode != widget.focusNode) {
      old.focusNode.removeListener(_onFocus);
      widget.focusNode.addListener(_onFocus);
    }
  }

  @override
  void dispose() {
    widget.focusNode.removeListener(_onFocus);
    super.dispose();
  }

  /// A row reached by Tab or an arrow scrolls into view.
  void _onFocus() {
    if (widget.focusNode.hasFocus) {
      Scrollable.ensureVisible(context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtEnd);
      Scrollable.ensureVisible(context,
          alignmentPolicy: ScrollPositionAlignmentPolicy.keepVisibleAtStart);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Focus(
      onKeyEvent: (_, e) => widget.onKey(e),
      skipTraversal: true,
      child: InkWell(
        focusNode: widget.focusNode,
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: BorderRadius.circular(6),
        onTap: widget.onPick,
        child: Ink(
          decoration: BoxDecoration(
            color: widget.top ? scheme.primary.withValues(alpha: .08) : null,
            borderRadius: BorderRadius.circular(6),
          ),
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 8),
          child: Row(children: [
            Expanded(
              child: Text(codeLanguageNameIn(l, widget.language),
                  style: TextStyle(
                      fontWeight:
                          widget.current ? FontWeight.w700 : FontWeight.w400)),
            ),
            if (widget.language.runnable) const RunsHereBadge(),
            if (widget.current)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.check, size: 16),
              ),
          ]),
        ),
      ),
    );
  }
}

/// The mark on the languages that actually execute here. Plain words and
/// the same play arrow as the Run button, so the promise the menu makes is
/// the button the block will grow.
class RunsHereBadge extends StatelessWidget {
  const RunsHereBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 1, 7, 1),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.play_arrow, size: 11, color: c),
        Text(L.of(context).runWarningRun,
            style:
                TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: c)),
      ]),
    );
  }
}
