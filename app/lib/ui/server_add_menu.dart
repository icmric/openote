/// **Add a server**: the one door to every way of getting a server, and the
/// small window behind *Recover a server* (style guide §7h-4).
///
/// Three rows, in plain words: *Make my own*, *Join with a code or link* and
/// *Recover a server*. Nothing else in the app names these ways separately, so
/// a person never has to know the difference between a recovery code, a setup
/// code and a server that is waiting for its setup.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show showJoinServerDialog;
import 'onote_dialog.dart';
import 'recover_server_dialog.dart' show showRecoverServerDialog;
import 'setup_server_dialog.dart' show showSetupServerDialog;

/// The *Add a server* button and its menu. [closeFirst] closes the window this
/// sits in before the chosen window opens, so two windows never stack.
class ServersAddMenu extends StatelessWidget {
  const ServersAddMenu({super.key, required this.app, this.closeFirst = true});
  final AppState app;
  final bool closeFirst;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    void then(Future<void> Function(BuildContext) open) {
      final nav = Navigator.of(context);
      if (closeFirst) nav.pop();
      open(nav.context);
    }

    Widget item(IconData icon, String name, String line, VoidCallback run) =>
        MenuItemButton(
          leadingIcon: Icon(icon, size: OnoteIcon.sm),
          onPressed: run,
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name),
                Text(line,
                    style: OnoteType.caption.copyWith(
                        color: context.surfaces.textSecondary)),
              ]),
        );

    return MenuAnchor(
      builder: (context, controller, _) => FilledButton.tonalIcon(
        onPressed: () =>
            controller.isOpen ? controller.close() : controller.open(),
        icon: const Icon(Icons.add, size: OnoteIcon.md),
        label: Text(l.serversAddButton),
      ),
      menuChildren: [
        item(Icons.dns_outlined, l.serversMakeOwn, l.serversMakeOwnHint,
            () => then((c) => showSetupServerDialog(c, app))),
        item(Icons.vpn_key_outlined, l.serverJoinTitle, l.serversJoinHint,
            () => then((c) => showJoinServerDialog(c, app))),
        item(Icons.restore, l.serversRecover, l.serversRecoverHint,
            () => then((c) => showRecoverChoiceDialog(c, app))),
      ],
    );
  }
}

/// *Recover a server*: what do you have? A recovery code gets a person back
/// into their server. A server that is running and waiting for its setup
/// code is finished, or has an archive put on it.
Future<void> showRecoverChoiceDialog(BuildContext context, AppState app,
        {String? address}) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => _RecoverChoiceDialog(app: app, address: address),
    );

class _RecoverChoiceDialog extends StatelessWidget {
  const _RecoverChoiceDialog({required this.app, this.address});
  final AppState app;
  final String? address;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    void then(Future<void> Function(BuildContext) open) {
      final nav = Navigator.of(context);
      nav.pop();
      open(nav.context);
    }

    return AlertDialog(
      title: Text(l.serversRecover),
      content: DialogBody(
        width: 480,
        stretch: true,
        children: [
          DialogRow(l.serversRecoverCodeTitle,
              icon: Icons.key_outlined,
              lines: [l.serversRecoverCodeHint],
              actions: [
                OutlinedButton(
                    onPressed: () =>
                        then((c) =>
                        showRecoverServerDialog(c, app, address: address)),
                    child: Text(l.commonNext)),
              ]),
          const SizedBox(height: 8),
          DialogRow(l.serversRecoverWaitingTitle,
              icon: Icons.dns_outlined,
              lines: [l.serversRecoverWaitingHint],
              actions: [
                OutlinedButton(
                    onPressed: () => then(
                        (c) => showSetupServerDialog(c, app, finish: true)),
                    child: Text(l.commonNext)),
              ]),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
      ],
    );
  }
}
