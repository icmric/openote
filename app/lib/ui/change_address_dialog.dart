/// **Change address** (docs/server/05 §8.2a): the server moved. The device
/// carries on at the new address only once the server there has proved it
/// is the same organisation; until then nothing is sent and nothing changes.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'server_calls.dart';
import 'toast.dart';

/// True when the address was changed.
Future<bool> showChangeAddressDialog(
        BuildContext context, AppState app, ServerAccount account) async =>
    await showOnoteDialog<bool>(
        context: context,
        builder: (_) => ChangeAddressDialog(app: app, account: account)) ??
    false;

class ChangeAddressDialog extends StatefulWidget {
  const ChangeAddressDialog(
      {super.key, required this.app, required this.account});
  final AppState app;
  final ServerAccount account;

  @override
  State<ChangeAddressDialog> createState() => _ChangeAddressDialogState();
}

class _ChangeAddressDialogState extends State<ChangeAddressDialog>
    with ServerCalls {
  final _address = TextEditingController();

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _run() => run(() async {
        await widget.app.changeServerAddress(widget.account, _address.text);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showToast(
            SnackBar(content: Text(L.of(context).serverAddressDone)));
        Navigator.pop(context, true);
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    return AlertDialog(
      title: Text(l.serversChangeAddress),
      content: DialogBody(
        width: 440,
        error: error,
        children: [
          Text(l.serverAddressBody,
              style: TextStyle(
                  fontSize: 13, height: 1.45, color: s.textSecondary)),
          const SizedBox(height: 16),
          TextField(
            controller: _address,
            enabled: !isBusy(),
            autofocus: true,
            keyboardType: TextInputType.url,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(
                isDense: true, labelText: l.serverAddressField),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: isBusy() ? null : () => Navigator.pop(context, false),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: isBusy() || _address.text.trim().isEmpty ? null : _run,
            child: Text(l.serverAddressRun)),
      ],
    );
  }
}
