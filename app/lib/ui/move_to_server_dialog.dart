/// **Move to my server**: a notebook kept on this device, or in a cloud
/// folder, starts syncing through the person's "Just me" server, and stays
/// here too (style guide §7k; docs/server/14 §3.4).
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';
import 'toast.dart';

/// Asks, moves, and says so. Does nothing when there is no "Just me" server.
Future<void> showMoveToServerDialog(
    BuildContext context, AppState app, String nb, String title) async {
  final servers = app.personalServers();
  if (servers.isEmpty) return;
  final m = ScaffoldMessenger.maybeOf(context);
  final l = L.of(context);
  final moved = await showOnoteDialog<bool>(
    context: context,
    builder: (_) => MoveToServerDialog(
        title: title,
        orgName: servers.first.orgName,
        leaves: app.moveToServerLeaves(nb),
        move: (onProgress) => app.moveNotebookToServer(nb, servers.first,
            onProgress: onProgress)),
  );
  if (moved == true) {
    final held = app.serverHeldFilePage(nb);
    m?.showToast(SnackBar(
        content: Text(held == null
            ? l.serverMoved(title)
            : l.serverFileHeld(held.isEmpty ? l.navUntitled : held))));
  }
}

class MoveToServerDialog extends StatefulWidget {
  const MoveToServerDialog(
      {super.key,
      required this.title,
      required this.orgName,
      required this.move,
      this.leaves,
      this.debugProgress});
  final String title;

  /// The server's name.
  final String orgName;

  /// The cloud folder the notebook leaves on this device, by name, or null
  /// for one kept on this device only. The question then says that others
  /// need access shared again (owner, 18 December 2026).
  final String? leaves;

  /// Moves the notebook; null when it moved, or the problem's code.
  final Future<String?> Function(void Function(int done, int all) onProgress)
      move;

  /// For the screenshots: show the dialog part-way through.
  final double? debugProgress;

  @override
  State<MoveToServerDialog> createState() => _MoveToServerDialogState();
}

class _MoveToServerDialogState extends State<MoveToServerDialog> {
  bool _busy = false;
  double _progress = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.debugProgress != null) {
      _busy = true;
      _progress = widget.debugProgress!;
    }
  }

  Future<void> _move() async {
    final l = L.of(context);
    setState(() {
      _busy = true;
      _error = null;
      _progress = 0;
    });
    final code = await widget.move((done, all) {
      if (mounted && all > 0) setState(() => _progress = done / all);
    });
    if (!mounted) return;
    if (code == null) {
      Navigator.pop(context, true);
      return;
    }
    setState(() {
      _busy = false;
      _error = '${l.serverMoveFailed} '
          '${serverProblemText(l, ServerProblem(code))}';
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    return AlertDialog(
      title: Text(l.serverMoveTitle(widget.title)),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.serverMoveBody(widget.orgName),
                style: TextStyle(
                    fontSize: 13, height: 1.45, color: s.textSecondary)),
            if (widget.leaves case final folder?) ...[
              const SizedBox(height: 10),
              Text(l.serverMoveLeaves(folder),
                  style: TextStyle(
                      fontSize: 13, height: 1.45, color: s.textSecondary)),
            ],
            if (_busy) ...[
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: OnoteRadius.smAll,
                child: LinearProgressIndicator(
                    value: _progress,
                    minHeight: 4,
                    backgroundColor: s.border,
                    color: Theme.of(context).colorScheme.primary),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!,
                  style: const TextStyle(
                      fontSize: 12, height: 1.4, color: OnoteColors.danger)),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _busy ? null : _move, child: Text(l.serverMoveConfirm)),
      ],
    );
  }
}
