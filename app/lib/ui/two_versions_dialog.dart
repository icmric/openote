/// **Choose what to keep** (owner, 3 December; sync-core-progress.md
/// "Conflict copies are merged, not ignored").
///
/// Opened from the status bar's *Choose a version*, shown while two devices
/// have left one box with two versions that cannot be put together. One
/// group of choice cards per box: *Keep both* (the default, so the primary
/// button never loses anything), *This version* and each other version, each
/// with a preview of the box. *Later* closes it and the link stays.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/version_choices.dart';
import '../theme/tokens.dart';
import 'choice_card.dart';
import 'onote_dialog.dart';

Future<void> showTwoVersionsDialog(BuildContext context, AppState app) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => TwoVersionsDialog(app: app),
    );

/// What one box's preview line says: its words, or what kind of box it is.
String versionPreview(Map<String, dynamic>? box, L l) {
  if (box == null) return l.twoVersionsRemoved;
  final c = box['content'];
  if (c is Map) {
    for (final k in const ['text', 'code', 'latex', 'question', 'name']) {
      final v = c[k];
      if (v is String && v.trim().isNotEmpty) {
        final one = v.trim().replaceAll(RegExp(r'\s+'), ' ');
        return one.length > 140 ? '${one.substring(0, 140)}…' : one;
      }
    }
  }
  return switch (box['type']) {
    'ink' => l.twoVersionsDrawing,
    'image' => l.insertPicture,
    'table' => l.insertTable,
    'math' => l.insertEquation,
    'code' => l.insertCode,
    'file' => l.insertFile,
    'board' => l.insertBoard,
    'shape' || 'connector' => l.insertFlowchart,
    'graph' => l.mathGraph,
    _ => l.twoVersionsBox,
  };
}

class TwoVersionsDialog extends StatefulWidget {
  const TwoVersionsDialog({super.key, required this.app});
  final AppState app;

  @override
  State<TwoVersionsDialog> createState() => _TwoVersionsDialogState();
}

/// A box's choice: keep both, keep the current version, or keep another.
const int _both = -2, _current = -1;

class _TwoVersionsDialogState extends State<TwoVersionsDialog> {
  late final List<BoxVersions> _boxes = widget.app.versionChoices;
  late final Map<BoxVersions, int> _choice = {
    for (final c in _boxes) c: _both
  };
  bool _busy = false;

  Future<void> _keep() async {
    final nb = widget.app.notebookId;
    if (nb == null) return;
    setState(() => _busy = true);
    await widget.app.keepVersions(
      nb,
      both: {
        for (final e in _choice.entries)
          if (e.value == _both) e.key
      },
      keep: {
        for (final e in _choice.entries)
          if (e.value != _both)
            e.key: e.value == _current ? e.key.current : e.key.others[e.value]
      },
    );
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    String titleOf(String pageId) =>
        widget.app.nodes.where((n) => n.id == pageId).firstOrNull?.title ?? '';
    return AlertDialog(
      icon: Icon(Icons.call_split, color: s.warning),
      title: Text(l.twoVersionsTitle),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: DialogScrollBody(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.twoVersionsBody),
              for (final c in _boxes) ...[
                const SizedBox(height: OnoteSpace.x4),
                Text(l.twoVersionsOnPage(titleOf(c.pageId)),
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: OnoteSpace.x2),
                RadioGroup<int>(
                  groupValue: _choice[c],
                  onChanged: (v) {
                    if (v != null && !_busy) setState(() => _choice[c] = v);
                  },
                  child: Column(children: [
                    ChoiceCard<int>(
                      value: _both,
                      selected: _choice[c] == _both,
                      title: l.twoVersionsKeepBoth,
                      line: l.twoVersionsKeepBothLine,
                    ),
                    ChoiceCard<int>(
                      value: _current,
                      selected: _choice[c] == _current,
                      title: l.twoVersionsCurrent,
                      line: versionPreview(c.current, l),
                    ),
                    for (var i = 0; i < c.others.length; i++)
                      ChoiceCard<int>(
                        value: i,
                        selected: _choice[c] == i,
                        title: l.twoVersionsOther,
                        line: versionPreview(c.others[i], l),
                      ),
                  ]),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l.twoVersionsLater)),
        FilledButton(
            onPressed: _busy ? null : _keep, child: Text(l.twoVersionsKeep)),
      ],
    );
  }
}
