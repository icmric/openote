/// **What the sidebar can show** — the shape a notebook's tree must keep.
///
/// The sidebar (`ui/sidebar.dart`, `_sectionsColumn` and `_otherTree`) draws
/// groups at the top level only, sections at the top level or inside one of
/// those groups, and each section's pages. Anything else is in the notebook's
/// file but on no screen: a group inside a group, a section inside one, and
/// every page under them.
///
/// Found by the owner (1 Dec): a merge put each old notebook's own groups
/// inside the group named after it, and they vanished from the sidebar while
/// every check said they had arrived, because the checks looked at the file
/// and not at what can be seen. Anything that changes the tree's shape in bulk
/// checks against this before it calls itself done.
library;

import 'models.dart';

/// The ids in [tree] (live nodes) that the sidebar cannot show.
Set<String> hiddenInSidebar(List<TreeNode> tree) {
  final byId = {for (final n in tree) n.id: n};
  final memo = <String, bool>{};
  bool topGroup(String? id) {
    final g = id == null ? null : byId[id];
    return g != null && g.kind == NodeKind.sectionGroup && g.parentId == null;
  }

  bool shown(TreeNode n) => memo[n.id] ??= switch (n.kind) {
        NodeKind.sectionGroup => n.parentId == null,
        NodeKind.section => n.parentId == null || topGroup(n.parentId),
        NodeKind.page => () {
            final s = n.parentId == null ? null : byId[n.parentId];
            return s != null && s.kind == NodeKind.section && shown(s);
          }(),
      };
  return {
    for (final n in tree)
      if (!shown(n)) n.id
  };
}
