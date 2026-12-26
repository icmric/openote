// Copying a whole section between notebooks, and the held student work a class import leaves for each student's own
// device to collect (Eric, 26 Dec 2026). Fail safe: this only ever adds sections and pages. It never changes or
// removes anything that is already there.
part of '../app_state.dart';

extension AppClassSplit on AppState {
  /// Copies section [sectionId] of [from], with every page in order and each page's sub-page level, into [to].
  /// The new section is called [title] (the old name when null). Returns the new section's id, or null when the
  /// source is not on this device or [to] is read-only.
  Future<String?> copySectionAcross({
    required String from,
    required String sectionId,
    required String to,
    String? title,
  }) async {
    if (notebookIsReadOnly(to)) return null;
    final all = _repo.loadNodes(from);
    final source =
        all.where((n) => n.id == sectionId && n.kind == NodeKind.section).firstOrNull;
    if (source == null) return null;
    final section = _putNode(
        to,
        TreeNode(
            kind: NodeKind.section,
            title: title ?? source.title,
            color: source.color,
            icon: source.icon,
            position: _nextPosition()));
    final pages = all
        .where((n) => n.parentId == sectionId && n.kind == NodeKind.page)
        .toList()
      ..sort((a, b) => a.position.compareTo(b.position));
    for (final p in pages) {
      _copyPageInto(
          from: from, source: p, to: to, sectionId: section.id, keepLevel: true);
    }
    if (to == notebookId) reloadNodes();
    return section.id;
  }

  /// The sections of [group] in [nb], whichever way they are nested inside it, in order.
  List<TreeNode> sectionsInGroup(String nb, String group) {
    final all = _repo.loadNodes(nb);
    final out = <TreeNode>[];
    void walk(String parent) {
      final kids = all.where((n) => n.parentId == parent).toList()
        ..sort((a, b) => a.position.compareTo(b.position));
      for (final k in kids) {
        if (k.kind == NodeKind.section) out.add(k);
        if (k.kind == NodeKind.sectionGroup) walk(k.id);
      }
    }
    walk(group);
    return out;
  }
}
