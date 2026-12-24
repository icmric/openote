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
import 'server_tile.dart';
import 'servers_dialog.dart' show shownAddress;
import 'toast.dart';

/// Asks, moves, and says so. Does nothing when there is no "Just me" server.
Future<void> showMoveToServerDialog(
    BuildContext context, AppState app, String nb, String title) async {
  final servers = app.moveTargets();
  if (servers.isEmpty) return;
  final m = ScaffoldMessenger.maybeOf(context);
  final l = L.of(context);
  final moved = await showOnoteDialog<bool>(
    context: context,
    builder: (_) => MoveToServerDialog(
        title: title,
        targets: [
          for (final a in servers)
            MoveTarget(
                name: a.orgName,
                address: shownAddress(a.origin),
                move: (onProgress) =>
                    app.moveNotebookToServer(nb, a, onProgress: onProgress))
        ],
        leaves: app.moveToServerLeaves(nb)),
  );
  if (moved == true) {
    final held = app.serverHeldFilePage(nb);
    m?.showToast(SnackBar(
        content: Text(held == null
            ? l.serverMoved(title)
            : l.serverFileHeld(held.isEmpty ? l.navUntitled : held))));
  }
}

/// One server a notebook can be moved to.
class MoveTarget {
  const MoveTarget(
      {required this.name, required this.address, required this.move});

  /// The server's name, and its address (which tells two of the same name
  /// apart).
  final String name, address;

  /// Moves the notebook there; null when it moved, or the problem's code.
  final Future<String?> Function(void Function(int done, int all) onProgress)
      move;
}

class MoveToServerDialog extends StatefulWidget {
  const MoveToServerDialog(
      {super.key,
      required this.title,
      required this.targets,
      this.leaves,
      this.debugProgress});
  final String title;

  /// Where it can go. With more than one, the person chooses.
  final List<MoveTarget> targets;

  /// The cloud folder the notebook leaves on this device, by name, or null
  /// for one kept on this device only. The question then says that others
  /// need access shared again (owner, 18 December 2026).
  final String? leaves;

  /// For the screenshots: show the dialog part-way through.
  final double? debugProgress;

  @override
  State<MoveToServerDialog> createState() => _MoveToServerDialogState();
}

class _MoveToServerDialogState extends State<MoveToServerDialog> {
  bool _busy = false;

  /// The server chosen. With one to go to, it is that one; with several none
  /// is chosen until the person picks (no server is chosen for them).
  int? _chosen;
  double _progress = 0;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.targets.length == 1) _chosen = 0;
    if (widget.debugProgress != null) {
      _busy = true;
      _progress = widget.debugProgress!;
    }
  }

  Future<void> _move() async {
    final l = L.of(context);
    final at = _chosen;
    if (at == null) return;
    setState(() {
      _busy = true;
      _error = null;
      _progress = 0;
    });
    final code = await widget.targets[at].move((done, all) {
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
            if (widget.targets.length > 1) ...[
              Text(l.serverMoveChoose,
                  style: TextStyle(
                      fontSize: 13, height: 1.45, color: s.textSecondary)),
              const SizedBox(height: 10),
              ServerTiles(tiles: [
                for (var i = 0; i < widget.targets.length; i++)
                  ServerTile(
                      label: widget.targets[i].name,
                      address: widget.targets[i].address,
                      detail: widget.targets
                                  .where(
                                      (t) => t.name == widget.targets[i].name)
                                  .length >
                              1
                          ? widget.targets[i].address
                          : null,
                      selected: _chosen == i,
                      onTap: _busy ? null : () => setState(() => _chosen = i)),
              ]),
              const SizedBox(height: 10),
              const SizedBox(height: 4),
            ],
            if (_chosen != null)
              Text(l.serverMoveBody(widget.targets[_chosen!].name),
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
            onPressed: _busy || _chosen == null ? null : _move,
            child: Text(l.serverMoveConfirm)),
      ],
    );
  }
}
