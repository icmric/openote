/// Opening a link to a file or folder on this device: always asked first, and
/// never a program (`core/file_link.dart` says why).
library;

import 'package:flutter/material.dart';

import '../core/file_link.dart';
import '../l10n/l10n.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'toast.dart';

Future<void> openFileLink(BuildContext context, String url) async {
  final l = L.of(context);
  final link = FileLink.supported ? FileLink.parse(url) : null;
  void say(String text) =>
      ScaffoldMessenger.of(context).showToast(SnackBar(content: Text(text)));

  if (link == null) {
    final name = FileLink.nameElsewhere(url);
    return say(name == null ? l.linkCantOpen : l.fileLinkMissing(name));
  }
  switch (link.look()) {
    case FileLinkState.runs:
      return say(l.fileLinkRuns);
    case FileLinkState.missing:
      return say(l.fileLinkMissing(link.name));
    case FileLinkState.file:
    case FileLinkState.folder:
  }
  final go = await showOnoteDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(l.fileLinkTitle(link.name)),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Text(l.fileLinkFrom(link.folder),
            style: OnoteType.ui.copyWith(color: ctx.surfaces.textSecondary)),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l.commonOpen)),
      ],
    ),
  );
  if (go != true) return;
  final ok = await link.open();
  if (!ok && context.mounted) say(l.linkOpenFailed);
}
