/// **The web page that manages a server** (`/manage`, docs/server/31): sign in
/// with the link the app's *Open* made, or with a code from *Add device*, then
/// the server's own window, filling the page. It opens no notebook.
///
/// The key it signs with is made for one sign-in and lives in this tab's
/// memory. Closing or reloading the page signs it out, and so does half an
/// hour without use.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:uuid/uuid.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/passkeys.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart';
import '../theme/tokens.dart';
import '../ui/join_server_dialog.dart' show serverProblemText;
import '../ui/onote_dialog.dart';
import '../ui/server_window.dart';
import 'panel_passkeys.dart';

/// How long the page may go untouched before it signs out. The server ends it
/// after the same time without a request.
const kPanelIdle = Duration(minutes: 30);

class PanelGate extends StatefulWidget {
  const PanelGate(
      {super.key,
      required this.app,
      required this.address,
      this.token,
      this.browser,
      this.passkeys,
      this.clientFor});
  final AppState app;

  /// The server's address: the page's own origin.
  final String address;

  /// The one-time secret from the app's *Open*.
  final String? token;

  /// The browser's name, for the list of signed-in browsers.
  final String? browser;

  /// The browser's passkeys; null where it has none.
  final Passkeys? passkeys;
  final ServerClient Function(String origin)? clientFor;

  @override
  State<PanelGate> createState() => _PanelGateState();
}

class _PanelGateState extends State<PanelGate> {
  ServerAccount? _account;
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;

  /// Said above the code box: signed out just now.
  bool _ended = false;
  DateTime _touched = DateTime.now();
  Timer? _idle;

  @override
  void initState() {
    super.initState();
    HardwareKeyboard.instance.addHandler(_key);
    if (widget.token != null) {
      _busy = true;
      // After the first frame, which the words need.
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _signIn(token: widget.token));
    }
  }

  @override
  void dispose() {
    HardwareKeyboard.instance.removeHandler(_key);
    _idle?.cancel();
    _code.dispose();
    super.dispose();
  }

  bool _key(KeyEvent _) {
    _touch();
    return false;
  }

  void _touch([Object? _]) => _touched = DateTime.now();

  late final Passkeys? _passkeys = switch (widget.passkeys) {
    final p? => PromptedPasskeys(p, _press),
    null => null,
  };

  Future<bool> _press({required bool adding}) async {
    if (!mounted) return false;
    final l = L.of(context);
    final what = adding ? l.passkeyAdd : l.passkeyUse;
    return confirmAction(context,
        title: what, body: l.passkeyPress, confirm: what);
  }

  /// The first big change: a passkey is added on the spot.
  Future<bool> _offer(ServerAccount a) async {
    if (!mounted || _account != a) return false;
    final l = L.of(context);
    if (!await confirmAction(context,
        title: l.passkeyAdd, body: l.passkeyOffer, confirm: l.passkeyAdd)) {
      return false;
    }
    await a.addPasskey(widget.browser);
    return true;
  }

  Future<void> _signIn({String? token, bool passkey = false}) async {
    final l = L.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final a = await ServerAccount.join(
          workspace: widget.app.workspacePath,
          address: widget.address,
          code: token == null && !passkey ? _code.text : null,
          passkeys: passkey ? _passkeys : null,
          token: token,
          // stays-english: the server keeps the person's own name, not this.
          name: widget.browser ?? 'Browser',
          label: widget.browser,
          // Every sign-in is a device of its own.
          device: const Uuid().v4(),
          panel: true,
          clientFor: widget.clientFor);
      await a.ensureSession();
      if (!mounted) return;
      a.onSignedOut = (_) => _end(a);
      a.passkeys = _passkeys;
      a.offerPasskey = () => _offer(a);
      _code.clear();
      _touch();
      _idle?.cancel();
      _idle = Timer.periodic(const Duration(seconds: 30), (_) {
        if (DateTime.now().difference(_touched) >= kPanelIdle) _signOut();
      });
      setState(() {
        _account = a;
        _ended = false;
      });
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = _words(l, e, link: token != null));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _words(L l, ServerProblem e, {required bool link}) =>
      switch (e.extra['reason']) {
        'panel_off' => l.panelOff,
        'not_admin' => l.panelNotAdmin,
        'passkey' => l.passkeyUnknown,
        _ => switch (e.code) {
            'passkey_not_used' => l.passkeySignInNot,
            'not_found' ||
            'code_closed' ||
            'bad_code' =>
              link ? l.panelLinkUsed : l.panelCodeWrong,
            _ => serverProblemText(l, e),
          },
      };

  /// Back to the sign-in, with nothing of the last one kept.
  void _end(ServerAccount a) {
    if (!mounted || _account != a) return;
    _idle?.cancel();
    a.forget();
    // Anything open on top of the window belongs to the sign-in that ended.
    Navigator.of(context).popUntil((r) => r.isFirst);
    setState(() {
      _account = null;
      _ended = true;
    });
  }

  Future<void> _signOut() async {
    final a = _account;
    if (a == null) return;
    a.onSignedOut = null;
    // The page is signed out whatever the server answers: it ends by itself
    // there after half an hour.
    final told = a
        .manage('DELETE', '/api/v1/me/panel')
        .then<void>((_) {}, onError: (_) {});
    await told.timeout(const Duration(seconds: 5), onTimeout: () {});
    _end(a);
  }

  Widget _form(L l) {
    final t = Theme.of(context);
    if (_busy && widget.token != null && _error == null && !_ended) {
      return const WorkingRing(size: 22);
    }
    final ready = !_busy && _code.text.trim().isNotEmpty;
    return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.panelTitle, style: t.textTheme.titleLarge),
          if (_ended) ...[
            const SizedBox(height: 8),
            Text(l.panelEnded, style: OnoteType.ui.quiet(context)),
          ],
          const SizedBox(height: 16),
          TextField(
            controller: _code,
            autofocus: true,
            decoration: InputDecoration(labelText: l.panelCode),
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            onChanged: (_) => setState(() {}),
            onSubmitted: (_) => ready ? _signIn() : null,
          ),
          if (_error case final e?) DialogError(e),
          const SizedBox(height: 16),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            if (widget.passkeys != null) ...[
              Flexible(
                child: OutlinedButton(
                    onPressed: _busy ? null : () => _signIn(passkey: true),
                    child: Text(l.passkeyUse)),
              ),
              const SizedBox(width: 8),
            ],
            FilledButton(
                onPressed: ready ? _signIn : null,
                child: Text(l.serverOffsiteSignIn)),
          ]),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final a = _account;
    return Listener(
      onPointerDown: _touch,
      onPointerHover: _touch,
      onPointerSignal: _touch,
      child: a != null
          ? ServerWindow(
              key: ValueKey(a.device),
              app: widget.app,
              account: a,
              onSignOut: _signOut)
          : Scaffold(
              body: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: _form(L.of(context))),
                ),
              ),
            ),
    );
  }
}
