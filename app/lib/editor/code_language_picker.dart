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

import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import '../ui/onote_dialog.dart';
import '../ui/search_list.dart';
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

class CodeLanguagePicker extends StatelessWidget {
  const CodeLanguagePicker(
      {super.key, required this.current, this.recent = const []});

  /// The cell's language now, shown ticked.
  final String current;

  /// Ids picked lately, newest first.
  final List<String> recent;

  List<SearchGroup<CodeLanguage>> _groups(L l, String typed) => typed.isNotEmpty
      ? [(null, searchCodeLanguages(typed, l))]
      : [
          (
            l.codeGroupRecent,
            [
              for (final id in recent)
                if (languageFor(id).id == id) languageFor(id)
            ]
          ),
          for (final group in codeLanguageMenu)
            (codeGroupIn(l, group.title), group.languages),
        ];

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return SearchWindow(
      title: l.codeLanguage,
      list: SearchList<CodeLanguage>(
        groups: (typed) => _groups(l, typed),
        hint: l.codeSearch,
        noMatch: l.codeNoMatch,
        onPick: (language) => Navigator.pop(context, language.id),
        item: (context, language, _) {
          final ticked = language.id == current;
          return Row(children: [
            Expanded(
              child: Text(codeLanguageNameIn(l, language),
                  style: TextStyle(
                      fontWeight: ticked ? FontWeight.w700 : FontWeight.w400)),
            ),
            if (language.runnable) const RunsHereBadge(),
            if (ticked)
              const Padding(
                padding: EdgeInsets.only(left: 8),
                child: Icon(Icons.check, size: OnoteIcon.sm),
              ),
          ]);
        },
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
        borderRadius: BorderRadius.circular(OnoteRadius.full),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.play_arrow, size: OnoteIcon.mark, color: c),
        Text(L.of(context).runWarningRun,
            style: OnoteType.caption.copyWith(
                    fontWeight: FontWeight.w600, color: c)),
      ]),
    );
  }
}
