/// **Set up a server**: a new Openote Server, set up from the app (style
/// guide §7j; docs/server/14 §3.5).
///
/// Three steps in one dialog, like Join with a code: the address and the
/// setup code, then what the server is (Just me, School or Business), its
/// name and the person's, then the recovery code, shown once. Then this
/// device joins as the server's first admin, and a last step says what to do
/// next (docs/server/15 B4).
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_setup.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'choice_card.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'notebook_manager.dart' show showNotebookManager;
import 'onote_dialog.dart';
import 'servers_dialog.dart' show forgetServer;

Future<void> showSetupServerDialog(BuildContext context, AppState app,
    {ScaffoldMessengerState? messenger}) async {
  await showOnoteDialog<void>(
    context: context,
    builder: (_) => SetupServerDialog(app: app),
  );
}

enum _Step { code, about, recovery, ready }

class SetupServerDialog extends StatefulWidget {
  const SetupServerDialog(
      {super.key, required this.app, this.debugStep, this.debugRecovery});
  final AppState app;

  /// For the screenshots: open on this step (2, 3 or 4), with this code.
  final int? debugStep;
  final String? debugRecovery;

  @override
  State<SetupServerDialog> createState() => _SetupServerDialogState();
}

class _SetupServerDialogState extends State<SetupServerDialog> {
  final _address = TextEditingController();
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _you = TextEditingController();
  var _step = _Step.code;
  var _kind = ServerKind.personal;
  late final String _recovery = widget.debugRecovery ?? newRecoveryCode();
  ServerSetup? _setup;
  bool _saved = false;
  bool _busy = false;
  String? _error;
  String? _errorCode;

  @override
  void initState() {
    super.initState();
    _step = switch (widget.debugStep) {
      2 => _Step.about,
      3 => _Step.recovery,
      4 => _Step.ready,
      _ => _Step.code,
    };
  }

  @override
  void dispose() {
    for (final c in [_address, _code, _name, _you]) {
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
          _error = serverProblemText(L.of(context), e);
          _errorCode = e.code;
        });
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _check() => _run(() async {
        final s = await ServerSetup.at(_address.text);
        // A server waiting to be set up is never one this device joined: an
        // account at this address is an older server there, and joining the
        // new one would be refused after setup, with its code lost. Said now,
        // with Forget beside it (docs/server/15 B1).
        if (widget.app.serverAccountAt(_address.text) != null) {
          throw ServerProblem('wrong_server');
        }
        await s.checkCode(_code.text);
        if (!mounted) return;
        setState(() {
          _setup = s;
          _step = _Step.about;
        });
      });

  /// The server's language for its own pages, from the app's.
  String _locale() {
    final code = Localizations.localeOf(context).languageCode;
    return const ['de', 'es', 'fr', 'it', 'pt', 'zh'].contains(code)
        ? code
        : 'en-AU';
  }

  Future<void> _finish() => _run(() async {
        final s = _setup!;
        final done = await s.finish(
            code: _code.text,
            kind: _kind,
            name: _name.text,
            adminName: _you.text,
            recoveryCode: _recovery,
            locale: _locale());
        // This device is the server's first admin: it joins as any device
        // does, with the sign-in code the server made for it.
        final a = await widget.app.joinServer(
            address: done.address, code: done.code, name: _you.text.trim());
        await widget.app.addServerNotebooks(a);
        if (mounted) setState(() => _step = _Step.ready);
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final old = _errorCode == 'wrong_server'
        ? widget.app.serverAccountAt(_address.text)
        : null;
    final error = _error == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_error!,
                      style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: OnoteColors.danger)),
                  if (old != null)
                    TextButton(
                        onPressed: _busy
                            ? null
                            : () async {
                                if (await forgetServer(
                                        context, widget.app, old) &&
                                    mounted) {
                                  setState(() {
                                    _error = null;
                                    _errorCode = null;
                                  });
                                }
                              },
                        child: Text(l.serversForgetOld)),
                ]),
          );

    final String title;
    final List<Widget> body;
    final List<Widget> actions;
    switch (_step) {
      case _Step.code:
        title = l.serverSetupTitle;
        body = [
          Text(l.serverSetupBody, style: prose),
          const SizedBox(height: 16),
          TextField(
            controller: _address,
            enabled: !_busy,
            autofocus: true,
            style: OnoteType.mono.copyWith(fontSize: 13),
            decoration:
                InputDecoration(isDense: true, labelText: l.serverAddress),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            enabled: !_busy,
            style: OnoteType.mono.copyWith(fontSize: 13),
            decoration:
                InputDecoration(isDense: true, labelText: l.serverSetupCode),
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => _busy ? null : _check(),
          ),
          error,
        ];
        actions = [
          TextButton(
              onPressed: _busy ? null : () => Navigator.pop(context),
              child: Text(l.commonCancel)),
          FilledButton(
              onPressed: _busy ||
                      _address.text.trim().isEmpty ||
                      _code.text.trim().isEmpty
                  ? null
                  : _check,
              child: Text(l.commonNext)),
        ];
      case _Step.about:
        title = l.serverSetupAbout;
        body = [
          RadioGroup<ServerKind>(
            groupValue: _kind,
            onChanged: (v) {
              if (v != null && !_busy) setState(() => _kind = v);
            },
            child: Column(children: [
              for (final (k, name, line) in [
                (
                  ServerKind.personal,
                  l.serverKindJustMe,
                  l.serverKindJustMeHint
                ),
                (ServerKind.school, l.serverKindSchool, l.serverKindSchoolHint),
                (
                  ServerKind.business,
                  l.serverKindBusiness,
                  l.serverKindBusinessHint
                ),
              ])
                ChoiceCard<ServerKind>(
                    value: k, selected: _kind == k, title: name, line: line),
            ]),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _name,
            enabled: !_busy,
            autofocus: true,
            decoration: InputDecoration(
                isDense: true,
                labelText: l.serverSetupName,
                helperText: l.serverSetupNameHelp),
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
        ];
        actions = [
          TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _step = _Step.code;
                        _error = null;
                      }),
              child: Text(l.commonBack)),
          FilledButton(
              onPressed:
                  _busy || _name.text.trim().isEmpty || _you.text.trim().isEmpty
                      ? null
                      : () => setState(() {
                            _step = _Step.recovery;
                            _error = null;
                          }),
              child: Text(l.commonNext)),
        ];
      case _Step.recovery:
        title = l.serverRecoveryTitle;
        body = [
          Text(l.serverRecoveryBody, style: prose),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
              child: SelectableText(_recovery,
                  style:
                      OnoteType.mono.copyWith(fontSize: 16, letterSpacing: 1)),
            ),
            TextButton.icon(
                onPressed: () =>
                    Clipboard.setData(ClipboardData(text: _recovery)),
                icon: const Icon(Icons.copy, size: OnoteIcon.sm),
                label: Text(l.commonCopy)),
          ]),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _saved,
            dense: true,
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: Text(l.serverRecoverySaved,
                style: const TextStyle(fontSize: 13)),
            onChanged: _busy ? null : (v) => setState(() => _saved = v == true),
          ),
          error,
        ];
        actions = [
          TextButton(
              onPressed: _busy
                  ? null
                  : () => setState(() {
                        _step = _Step.about;
                        _error = null;
                      }),
              child: Text(l.commonBack)),
          FilledButton(
              onPressed: _busy || !_saved ? null : _finish,
              child: Text(l.serverSetupFinish)),
        ];
      case _Step.ready:
        // Not only a toast: what to do next, said once (docs/server/15 B4).
        final name = _name.text.trim();
        title = l.serverSetupDone(name.isEmpty ? l.serverHeading : name);
        body = [
          Text(
              _kind == ServerKind.personal
                  ? l.serverReadyPersonal
                  : l.serverReadyOrg,
              style: prose),
        ];
        actions = [
          OutlinedButton(
              onPressed: () {
                final app = widget.app;
                final nav = Navigator.of(context);
                nav.pop();
                showNotebookManager(nav.context, app, focusId: app.notebookId);
              },
              child: Text(l.serverReadyOpen)),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonDone)),
        ];
    }

    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: body,
          ),
        ),
      ),
      actions: actions,
    );
  }
}
