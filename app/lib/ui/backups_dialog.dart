/// **Opening a backup** (restore plan, step B; design board, Restore 6).
///
/// For a notebook whose folder is lost or damaged. A backup folder holds
/// `<Name>.onotebook/<date>/` copies; each opens as a new notebook named with
/// its date, so it never takes the place of one that is open, and the backup
/// itself is only read.
library;

import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;

import '../l10n/l10n.dart';
import '../l10n/version_words.dart';
import '../l10n/study_words.dart' show shortDateIn;
import '../state/app_state.dart';
import '../sync/mirrors.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'toast.dart';

/// The notebook's name, from its backup folder's name.
String backupNotebookName(String holder) {
  final name = p.basename(holder);
  return name.toLowerCase().endsWith('.onotebook')
      ? name.substring(0, name.length - '.onotebook'.length)
      : name;
}

/// The list of dated copies in [holder], newest first, each with its own
/// *Restore*: the date is the choice and the button beside it is the action
/// (owner, 1 Dec 2026: "Open" read as if it would restore over the notebook,
/// and picking a version should take few words, if any).
class BackupCopiesList extends StatefulWidget {
  const BackupCopiesList(
      {super.key, required this.app, required this.holder, this.dense = false});
  final AppState app;
  final String holder;

  /// Inside another window: no heading of its own.
  final bool dense;

  @override
  State<BackupCopiesList> createState() => _BackupCopiesListState();
}

class _BackupCopiesListState extends State<BackupCopiesList> {
  String? _opening;

  Future<void> _open(({DateTime at, String path}) c) async {
    final l = L.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = backupNotebookName(widget.holder);
    final title = l.versionsCopyName(name, shortDateIn(l, c.at, DateTime.now()));
    setState(() => _opening = c.path);
    final ref = await widget.app.openBackupAsNewNotebook(c.path, title);
    if (!mounted) return;
    setState(() => _opening = null);
    messenger.showToast(SnackBar(
      content: Text(ref == null ? l.backupNoNotebook : l.copyArrived(ref.title)),
      action: ref == null
          ? null
          : SnackBarAction(
              label: l.commonOpen,
              onPressed: () => widget.app.selectNotebook(ref.id)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final copies = datedCopiesIn(widget.holder);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (widget.dense)
        Padding(
          padding: const EdgeInsets.only(top: 6, bottom: 2),
          child: Text(widget.holder,
              style: TextStyle(fontSize: 11, color: s.textSecondary)),
        ),
      for (final c in copies)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Expanded(
              child: Text(
                  versionWhen(l, c.at),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            ),
            if (_opening == c.path)
              const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2))
            else
              OutlinedButton.icon(
                onPressed: _opening != null ? null : () => _open(c),
                icon: const Icon(Icons.restore, size: 16),
                label: Text(l.navRestore),
              ),
          ]),
        ),
    ]);
  }
}

/// The window for one backup folder of one notebook: its dates, each with
/// *Restore*, under one line saying what restoring does.
Future<void> showBackupsOf(BuildContext context, AppState app, String holder) =>
    showOnoteDialog<void>(
      context: context,
      builder: (ctx) {
        final l = L.of(ctx);
        final s = ctx.surfaces;
        return AlertDialog(
          title: Text(l.backupRestoreTitle(backupNotebookName(holder))),
          content: SizedBox(
            width: 460,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 440),
              child: ListView(shrinkWrap: true, children: [
                Text(l.backupRestoreNote,
                    style: TextStyle(fontSize: 12, color: s.textSecondary)),
                const SizedBox(height: 8),
                BackupCopiesList(app: app, holder: holder),
              ]),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx), child: Text(l.commonClose)),
          ],
        );
      },
    );

/// *Restore a backup*, from the notebooks menu: straight to the dates when
/// only one notebook has backups, otherwise which notebook first. A notebook
/// deleted for good is listed too, by the name its backups were kept under.
Future<void> showRestoreBackup(BuildContext context, AppState app) async {
  final holders = app.backupFoldersWithCopies();
  if (holders.length == 1) return showBackupsOf(context, app, holders.single);
  final picked = await showOnoteDialog<String>(
    context: context,
    builder: (ctx) {
      final l = L.of(ctx);
      final s = ctx.surfaces;
      return AlertDialog(
        title: Text(l.backupPickNotebook),
        content: SizedBox(
          width: 420,
          child: holders.isEmpty
              ? Text(l.backupNone,
                  style: TextStyle(fontSize: 13, color: s.textSecondary))
              : ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 440),
                  child: ListView(shrinkWrap: true, children: [
                    for (final h in holders)
                      ListTile(
                        dense: true,
                        mouseCursor: SystemMouseCursors.click,
                        leading: const Icon(Icons.history, size: 20),
                        title: Text(backupNotebookName(h),
                            overflow: TextOverflow.ellipsis),
                        trailing: const Icon(Icons.chevron_right, size: 18),
                        onTap: () => Navigator.pop(ctx, h),
                      ),
                  ]),
                ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l.commonCancel)),
        ],
      );
    },
  );
  if (picked == null || !context.mounted) return;
  await showBackupsOf(context, app, picked);
}
