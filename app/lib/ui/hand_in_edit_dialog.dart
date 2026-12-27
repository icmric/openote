/// What a box said when it was handed in, and what it says now (feedback design, 25 Dec 2026). Opens from the label
/// on a box that was edited after hand-in.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/handin_diff.dart' show HandInChangeKind;
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/section_palette.dart' show sectionColorIn;
import '../theme/tokens.dart';
import 'onote_dialog.dart';

String _words(Block? b) => b == null
    ? ''
    : (b.content['text'] ?? b.content['latex'] ?? b.type.name).toString();

Future<void> showHandInEdit(
    BuildContext context, AppState app, String blockId) {
  final shown = handInShownFor(app.pageId);
  final was = shown?.view.submitted.where((b) => b.id == blockId).firstOrNull;
  final now = shown?.now[blockId];
  final l = L.of(context);
  return showOnoteDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
            title: Text(l.handoutEditedLate),
            content: DialogBody(width: 420, children: [
              Text(l.handoutWasLabel, style: OnoteType.caption.quiet(context)),
              const SizedBox(height: 2),
              SelectableText(_words(was), style: OnoteType.ui),
              const SizedBox(height: 12),
              Text(l.handoutNowLabel, style: OnoteType.caption.quiet(context)),
              const SizedBox(height: 2),
              if (now == null)
                Text(l.handoutNowGone, style: OnoteType.ui)
              else
                SelectableText(_words(now), style: OnoteType.ui),
            ]),
            actions: [
              FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.commonDone)),
            ],
          ));
}

/// The one small mark in the page header when a page is shown as handed in: how many things changed since. Pressing it
/// lists them. Brass like the words it counts, and the number is in the words as well, never colour alone.
class HandInChip extends StatelessWidget {
  const HandInChip({super.key, required this.app});
  final AppState app;

  @override
  Widget build(BuildContext context) {
    final shown = handInShownFor(app.pageId);
    if (shown == null || shown.view.changes.isEmpty) return const SizedBox.shrink();
    final l = L.of(context);
    final brass = sectionColorIn(context, 'brass');
    return InkWell(
      mouseCursor: SystemMouseCursors.click,
      borderRadius: BorderRadius.circular(10),
      onTap: () => showHandInChanges(context, app),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 1),
        decoration: BoxDecoration(
          color: brass.withValues(alpha: .22),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: brass),
        ),
        child: Text('${l.handoutEditedLate} · ${shown.view.changes.length}',
            style: OnoteType.caption.copyWith(color: context.surfaces.textPrimary)),
      ),
    );
  }
}

/// Every change since hand-in, one line each.
Future<void> showHandInChanges(BuildContext context, AppState app) {
  final shown = handInShownFor(app.pageId);
  if (shown == null) return Future.value();
  final l = L.of(context);
  final list = app.handInList(shown.view, shown.nb, shown.page);
  String word(HandInChangeKind k) => switch (k) {
        HandInChangeKind.added => l.handoutAdded,
        HandInChangeKind.edited => l.handoutEdited,
        HandInChangeKind.removed => l.handoutNowGone,
      };
  return showOnoteDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
            title: Text(l.handoutEditedLate),
            content: DialogBody(width: 420, children: [
              for (final c in list)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(word(c.kind), style: OnoteType.caption.quiet(context)),
                    const SizedBox(width: 8),
                    Expanded(child: Text(c.preview, style: OnoteType.ui)),
                  ]),
                ),
            ]),
            actions: [
              FilledButton(
                  onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
            ],
          ));
}

/// The label on a box done after a hand-in: the word as well as the colour, so the mark never rests on colour alone.
/// On a box edited after hand-in it opens what it said and what it says now. Drawn the same on the editing page and
/// the read-only page.
class HandInTag extends StatelessWidget {
  const HandInTag({
    super.key,
    required this.app,
    required this.blockId,
    required this.fill,
    required this.edge,
    required this.added,
  });
  final AppState app;
  final String blockId;
  final Color fill;
  final Color edge;
  final bool added;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final tag = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: edge),
      ),
      child: Text(added ? l.handoutLateMark : l.handoutEditedLate,
          style: OnoteType.caption.copyWith(color: context.surfaces.textPrimary)),
    );
    if (added) return IgnorePointer(child: tag);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showHandInEdit(context, app, blockId),
        child: tag,
      ),
    );
  }
}
