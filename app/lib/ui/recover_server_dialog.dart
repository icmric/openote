/// **Use a recovery code**: getting back into a server when no device is left
/// (docs/server/05 §7). The address and the recovery code, then the NEW
/// recovery code that replaces it (shown to be kept before anything else
/// happens, because the old one stops working at once), then this device
/// joins as the owner or a new admin. Reached from Servers and from Join.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart' show ServerAccount;
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_setup.dart';
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'keep_code.dart';
import 'onote_dialog.dart';
import 'servers_dialog.dart' show ServerErrorNote;

/// Returns the account this device joined, or null when it was closed first.
Future<ServerAccount?> showRecoverServerDialog(
        BuildContext context, AppState app,
        {String? address}) =>
    showOnoteDialog<ServerAccount>(
        context: context,
        // The new recovery code is shown once: a stray click must not lose it.
        barrierDismissible: false,
        builder: (_) => RecoverServerDialog(app: app, address: address));

class RecoverServerDialog extends StatefulWidget {
  const RecoverServerDialog(
      {super.key, required this.app, this.address, this.debugNew});
  final AppState app;

  /// For the screenshots: open on the step that shows this new code.
  final String? debugNew;
  final String? address;

  @override
  State<RecoverServerDialog> createState() => _RecoverServerDialogState();
}

class _RecoverServerDialogState extends State<RecoverServerDialog> {
  final _address = TextEditingController();
  final _code = TextEditingController();
  final _you = TextEditingController();
  bool _busy = false, _saved = false;
  String? _error, _errorCode;

  /// What the server gave: the sign-in code for this device and the new
  /// recovery code. Kept here until this device is in, so a connection that
  /// drops after the old code was used up never loses the way in.
  ({String address, String code, String recoveryCode})? _got;

  @override
  void initState() {
    super.initState();
    _address.text = widget.address ?? '';
    _you.text = widget.app.serverPersonName;
    final shown = widget.debugNew;
    if (shown != null) {
      // stays-english: a made-up address for the screenshots
      _got = (address: 'https://notes.example.org', code: '', recoveryCode: shown);
    }
  }

  @override
  void dispose() {
    for (final c in [_address, _code, _you]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _run(Future<void> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
      _errorCode = null;
    });
    try {
      await f();
    } on ServerProblem catch (e) {
      if (mounted) {
        setState(() {
          _errorCode = e.code;
          _error = e.code == 'bad_recovery_code'
              ? L.of(context).serverErrRecoveryCode
              : serverProblemText(L.of(context), e);
        });
      }
    } on Object {
      if (mounted) setState(() => _error = L.of(context).serverErrOffline);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _recover() => _run(() async {
        final r = await ServerSetup.recover(_address.text, _code.text);
        if (mounted) setState(() => _got = r);
      });

  Future<void> _join() => _run(() async {
        final g = _got!;
        // The new code is kept (ticked as saved): no repeat of the recovery
        // is needed any more.
        RecoveryRetry.done(_code.text);
        final a = await widget.app.joinServer(
            address: g.address, code: g.code, name: _you.text.trim());
        await widget.app.addServerNotebooks(a, joined: true);
        if (mounted) Navigator.pop(context, a);
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose =
        OnoteType.ui.copyWith(height: 1.45, color: s.textSecondary);
    final got = _got;
    final error = ServerErrorNote(
        app: widget.app,
        error: _error,
        code: _errorCode,
        address: _address.text,
        busy: _busy,
        onForgot: () => setState(() {
              _error = null;
              _errorCode = null;
            }));
    if (got != null) {
      return AlertDialog(
        title: Text(l.serverRecoveryTitle),
        content: DialogBody(width: 460, children: [
          Text(l.serverRecoveryNewBody, style: prose),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
            decoration: BoxDecoration(
                color: s.chrome2,
                border: Border.all(color: s.border),
                borderRadius: OnoteRadius.mdAll),
            child: SelectableText(got.recoveryCode,
                textAlign: TextAlign.center,
                style: OnoteType.mono.copyWith(
                    fontSize: 17,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          Center(
            child: KeepCodeButtons(
                code: got.recoveryCode,
                fileName: l.serverRecoveryFile,
                text: '${l.serverRecoveryFile}: ${got.recoveryCode}\r\n'
                    '${l.serverAddress}: ${got.address}\r\n',
                onSaved: () => setState(() => _saved = true)),
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _saved,
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l.serverRecoverySaved, style: OnoteType.ui),
            onChanged: _busy ? null : (v) => setState(() => _saved = v == true),
          ),
          error,
        ]),
        actions: [
          FilledButton(
              onPressed: _busy || !_saved ? null : _join,
              child: Text(l.commonNext)),
        ],
      );
    }
    final ready = _address.text.trim().isNotEmpty &&
        normaliseRecoveryCode(_code.text) != null &&
        _you.text.trim().isNotEmpty;
    return AlertDialog(
      title: Text(l.serverRecoverUse),
      content: DialogBody(width: 460, children: [
        Text(l.serverRecoverBody, style: prose),
        const SizedBox(height: 16),
        TextField(
          controller: _address,
          enabled: !_busy,
          autofocus: widget.address == null,
          keyboardType: TextInputType.url,
          autocorrect: false,
          decoration:
              InputDecoration(isDense: true, labelText: l.serverAddress),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _code,
          enabled: !_busy,
          autofocus: widget.address != null,
          autocorrect: false,
          enableSuggestions: false,
          style: OnoteType.mono.copyWith(fontSize: 13),
          decoration: InputDecoration(
              isDense: true, labelText: l.serverRecoveryTitle),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _you,
          enabled: !_busy,
          decoration:
              InputDecoration(isDense: true, labelText: l.serverYourName),
          onChanged: (_) => setState(() {}),
        ),
        error,
      ]),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _busy || !ready ? null : _recover,
            child: Text(l.serverRecoverGo)),
      ],
    );
  }
}
