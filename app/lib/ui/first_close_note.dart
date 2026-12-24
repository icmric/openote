/// Shown once, the first time the window is closed with *Keep running when I
/// close the window* on: Openote is still there, and how to stop that.
library;

import 'package:flutter/material.dart';

import '../core/background_run.dart' show FirstClose;
import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';

Future<FirstClose?> showFirstCloseNote(BuildContext context) =>
    showOnoteDialog<FirstClose>(
      context: context,
      builder: (ctx) {
        final l = L.of(ctx);
        return AlertDialog(
          // Where the reminders are, and where Windows puts such things.
          alignment: Alignment.bottomRight,
          title: Text(l.backgroundTitle),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(l.backgroundBody,
                style:
                    OnoteType.ui.copyWith(color: ctx.surfaces.textSecondary)),
          ),
          actions: [
            OutlinedButton(
                onPressed: () =>
                    Navigator.pop(ctx, FirstClose.closeCompletely),
                child: Text(l.backgroundCloseCompletely)),
            FilledButton(
                autofocus: true,
                onPressed: () => Navigator.pop(ctx, FirstClose.keepRunning),
                child: Text(l.commonOk)),
          ],
        );
      },
    );
