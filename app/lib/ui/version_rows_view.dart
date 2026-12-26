/// **What differs in a section or group**, for *Earlier versions* (restore
/// plan, B and D; design board, Restore 3 and 4).
///
/// One row per page (a page with its subpages is one row) or per section,
/// the way the recycle bin shows things. Each says how it differs, in words,
/// and has its own **Restore** (none for *Moved since*: it stays where it is)
/// and an arrow that opens it as it was.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../sync/earlier_versions.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';

class VersionRowsView extends StatelessWidget {
  const VersionRowsView({
    super.key,
    required this.app,
    required this.rows,
    required this.restored,
    required this.enabled,
    required this.onRestore,
    required this.onUndo,
    required this.onOpen,
  });

  final AppState app;
  final List<RowDiff> rows;

  /// Rows restored in this window, whose button now says Undo.
  final Set<String> restored;

  /// False while something is being done, or when the notebook can't be
  /// changed.
  final bool enabled;

  final void Function(String rowId) onRestore;
  final void Function(String rowId) onUndo;
  final void Function(RowDiff row) onOpen;

  @override
  Widget build(BuildContext context) => ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        itemCount: rows.length,
        separatorBuilder: (_, __) =>
            Divider(height: 1, color: context.surfaces.border),
        itemBuilder: (context, i) => _row(context, rows[i]),
      );

  /// The line under a row's name: what it is now, or what is inside it.
  String _detail(L l, RowDiff r) => switch (r.change) {
        _ when restored.contains(r.id) => l.versionsRestored,
        VersionChange.moved => l.versionsNowIn(app.node(r.movedTo)?.title ?? ''),
        VersionChange.removed => l.versionsInBin,
        _ when r.kind == NodeKind.page && r.subpages > 0 =>
          l.versionsAndSubpages(r.subpages),
        _ when r.kind != NodeKind.page && r.inside > 0 =>
          l.versionsInsideDifferent(r.inside),
        _ => '',
      };

  static String _label(L l, VersionChange c) => switch (c) {
        VersionChange.changed => l.versionsChanged,
        VersionChange.removed => l.versionsRemoved,
        VersionChange.added => l.versionsAdded,
        VersionChange.moved => l.versionsMoved,
      };

  Widget _lead(BuildContext context, RowDiff r) {
    final grey = context.surfaces.textSecondary;
    return switch (r.kind) {
      NodeKind.page => Icon(
          r.subpages > 0 ? Icons.file_copy_outlined : Icons.description_outlined,
          size: OnoteIcon.md,
          color: grey),
      NodeKind.section => Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
              color: sectionColorIn(context, r.color),
              borderRadius: BorderRadius.circular(3))),
      NodeKind.sectionGroup => Icon(Icons.topic_outlined, size: OnoteIcon.md, color: grey),
    };
  }

  Widget _row(BuildContext context, RowDiff r) {
    final l = L.of(context);
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    final done = restored.contains(r.id);
    final detail = _detail(l, r);
    // A page added since has no earlier self to show.
    final canOpen = !(r.change == VersionChange.added && r.kind == NodeKind.page);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        SizedBox(width: 22, child: Center(child: _lead(context, r))),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(r.title.isEmpty ? l.navUntitled : r.title,
                overflow: TextOverflow.ellipsis,
                style: OnoteType.uiStrong),
            if (detail.isNotEmpty)
              Text(detail, style:
                  OnoteType.caption.copyWith(color: s.textSecondary)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
          decoration: BoxDecoration(
            border: Border.all(color: scheme.primary.withValues(alpha: .5)),
            borderRadius: OnoteRadius.smAll,
          ),
          child: Text(_label(l, r.change),
              style: OnoteType.caption.copyWith(
                      fontWeight: FontWeight.w600, color: scheme.primary)),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 84,
          child: r.change == VersionChange.moved
              ? null
              : TextButton(
                  onPressed: !enabled
                      ? null
                      : done
                          ? () => onUndo(r.id)
                          : () => onRestore(r.id),
                  child: Text(done ? l.navUndo : l.navRestore),
                ),
        ),
        IconButton(
          tooltip: l.versionsShow,
          icon: const Icon(Icons.chevron_right, size: OnoteIcon.md),
          onPressed: canOpen ? () => onOpen(r) : null,
        ),
      ]),
    );
  }
}
