/// **Choosing a page**: the notebook's pages under their sections, in the
/// order of the sidebar, with a box to search them. Used by Link, Insert ▸
/// Link and Insert ▸ Window, so a page looks the same wherever one is chosen.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'search_list.dart';

/// A page that can be chosen. [section] is null when nothing heads it, and
/// [here] marks the page that is open.
typedef PageChoice = ({
  String id,
  String title,
  String? section,
  int level,
  bool locked,
  bool here,
});

/// The open notebook's pages. The open page is left out unless [andThis].
List<PageChoice> pageChoices(AppState app, {bool andThis = false}) {
  String? section;
  final out = <PageChoice>[];
  for (final n in app.nodes) {
    if (n.kind == NodeKind.section) section = n.title;
    if (n.kind != NodeKind.page || (n.id == app.pageId && !andThis)) continue;
    out.add((
      id: n.id,
      title: n.title,
      section: section,
      level: n.level,
      locked: app.governingNode(n.id) != null,
      here: n.id == app.pageId,
    ));
  }
  return out;
}

/// What a page is called on screen: its title, or the name of one without.
String pageChoiceName(L l, PageChoice p) =>
    p.title.isEmpty ? l.defaultPageName : p.title;

/// Asks for a page, in a window of its own. Null when it is closed without.
Future<PageChoice?> showPagePicker(
        BuildContext context, List<PageChoice> pages) =>
    showOnoteDialog<PageChoice>(
        context: context,
        builder: (context) => SearchWindow(
            title: L.of(context).insertLinkToPage,
            list: PageList(
                pages: pages, onPick: (p) => Navigator.pop(context, p))));

class PageList extends StatelessWidget {
  const PageList(
      {super.key,
      required this.pages,
      required this.onPick,
      this.autofocus = true});

  final List<PageChoice> pages;
  final ValueChanged<PageChoice> onPick;
  final bool autofocus;

  /// The pages whose name holds [typed], still under their sections.
  List<SearchGroup<PageChoice>> _groups(L l, String typed) {
    final q = typed.toLowerCase();
    final groups = <SearchGroup<PageChoice>>[];
    String? under;
    for (final p in pages) {
      if (!pageChoiceName(l, p).toLowerCase().contains(q)) continue;
      final section = p.section;
      if (groups.isEmpty || section != under) {
        under = section;
        groups.add((
          section == null
              ? null
              : section.isEmpty
                  ? l.navBinKindSection
                  : section,
          []
        ));
      }
      groups.last.$2.add(p);
    }
    return groups;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return SearchList<PageChoice>(
      groups: (typed) => _groups(l, typed),
      hint: l.windowFindPage,
      noMatch: l.windowNoMatch,
      autofocus: autofocus,
      itemPadding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
      onPick: onPick,
      item: (context, p, _) => Padding(
        padding: EdgeInsets.only(left: p.level * 16),
        child: Row(children: [
          Icon(p.locked ? Icons.lock_outline : Icons.description_outlined,
              size: OnoteIcon.sm, color: context.surfaces.textSecondary),
          const SizedBox(width: OnoteSpace.x4),
          Expanded(
              child: Text(
                  p.here
                      ? l.windowThisPage(pageChoiceName(l, p))
                      : pageChoiceName(l, p),
                  style: OnoteType.ui,
                  overflow: TextOverflow.ellipsis)),
        ]),
      ),
    );
  }
}
