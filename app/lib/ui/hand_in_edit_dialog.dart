/// What a box said when it was handed in, and what it says now (feedback design, 25 Dec 2026). Opens from the label
/// on a box that was edited after hand-in.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/models.dart';
import '../state/app_state.dart';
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
