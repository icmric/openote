/// **The web viewer's first screens** (docs/server/27, mockups W3 and W4): ask to
/// read the shared notebook, wait to be let in, then open it. After that the
/// ordinary app takes over; the notebook arrives read only because the server
/// says so, not because this screen asks nicely.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerClient, ServerProblem;

enum _Step {
  loading,
  ask,
  passcode,
  waiting,
  declined,
  closed,
  offline,
  choose,
  nothing
}

/// A browser page coming back from Google or Microsoft: what it kept before it
/// went (`signin_trip.dart`), and the secret the server put in the address.
class ViewerReturn {
  const ViewerReturn(
      {required this.org,
      required this.device,
      required this.attempt,
      required this.secret,
      required this.remember});
  final String org, device, attempt, secret;
  final bool remember;
}

class ViewerGate extends StatefulWidget {
  const ViewerGate(
      {super.key,
      required this.app,
      required this.address,
      required this.code,
      this.token,
      required this.onOpen,
      this.returning,
      this.goToProvider,
      this.onOpenApp,
      this.onGetApp});

  final AppState app;

  /// Try the link in the Openote app, and go to where it is downloaded. Left out, no buttons.
  final VoidCallback? onOpenApp, onGetApp;

  /// The server's address: the page's own origin.
  final String address;
  final String code;

  /// The secret of a view link: viewing then needs no name and no asking.
  final String? token;

  /// Called once the notebook is here: [id] is its id in the app.
  ///
  /// [remember] is whether the person ticked *Remember this browser*.
  final void Function(String id, {required bool remember}) onOpen;

  /// Set when the page has just come back from the provider.
  final ViewerReturn? returning;

  /// Sends this page to the provider, keeping what it needs to be told apart
  /// when it comes back. Web only, so it is given by the entry point.
  final Future<void> Function(ServerSignIn signIn, {required bool remember})?
      goToProvider;

  @override
  State<ViewerGate> createState() => _ViewerGateState();
}

class _ViewerGateState extends State<ViewerGate> {
  _Step _step = _Step.loading;
  ServerLookup? _look;
  final _name = TextEditingController();
  final _pass = TextEditingController();
  String? _passError;
  bool _busy = false;
  bool _remember = false;

  @override
  void initState() {
    super.initState();
    if (widget.returning != null) {
      unawaited(_comeBack(widget.returning!));
    } else if (widget.code.isEmpty) {
      unawaited(_offer());
    } else {
      unawaited(_lookup());
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _pass.dispose();
    super.dispose();
  }

  void _go(_Step s) {
    if (mounted) setState(() => _step = s);
  }

  Future<void> _lookup() async {
    _go(_Step.loading);
    try {
      final look = await widget.app
          .lookupServerCode(widget.address, widget.code, token: widget.token);
      if (!mounted) return;
      _look = look;
      if (!look.isNotebook) return _go(_Step.closed);
      // A link with a passcode asks for it first: the passcode is the approval.
      if (widget.token != null && look.needsPasscode) {
        return _go(_Step.passcode);
      }
      // A view link needs no name and no asking: straight in.
      if (widget.token != null && look.needsApproval == false) {
        return await _join(widget.app.thisComputerName);
      }
      _go(_Step.ask);
    } on ServerProblem catch (e) {
      if (e.code == 'code_closed' && e.extra['reason'] == 'expired') {
        _problem = 'ended';
      }
      _go(e.code == 'offline' ? _Step.offline : _Step.closed);
    }
  }

  /// No link: when the server lets people in with an account, offer that.
  String? _provider;
  Future<void> _offer() async {
    _go(_Step.loading);
    try {
      final o = await ServerClient(widget.address).signinOptions();
      final p = o['provider'];
      if (p is String && (p == 'google' || p == 'microsoft')) {
        _provider = p;
        _go(_Step.choose);
      } else {
        _go(_Step.closed);
      }
    } on ServerProblem catch (e) {
      _go(e.code == 'offline' ? _Step.offline : _Step.closed);
    }
  }

  String? _problem;

  Future<void> _signIn() async {
    final go = widget.goToProvider;
    if (go == null || _busy) return;
    setState(() => _busy = true);
    try {
      final si = await widget.app.beginServerSignIn(widget.address);
      await go(si, remember: _remember);
    } on ServerProblem catch (e) {
      _go(e.code == 'offline' ? _Step.offline : _Step.closed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Back from the provider: ask the server for the one-use code, join with
  /// it (that is the approval), and open what is open to the web.
  Future<void> _comeBack(ViewerReturn r) async {
    _go(_Step.loading);
    _remember = r.remember;
    try {
      final si = await ServerAccount.resumeWebSignIn(
          address: widget.address,
          device: r.device,
          org: r.org,
          attempt: r.attempt,
          secret: r.secret);
      var wait = 0;
      while (mounted) {
        final a = await si.poll();
        if (a.state == 'failed') {
          _problem = a.reason;
          return _go(_Step.closed);
        }
        if (a.state == 'done' && a.code != null) {
          final joined = await widget.app.joinServer(
              address: widget.address, code: a.code!, name: a.as ?? '');
          if (joined.state != JoinState.approved) return _go(_Step.closed);
          await widget.app.watchServerJoin(joined);
          return _open();
        }
        await Future<void>.delayed(Duration(
            milliseconds: 600 +
                300 * (wait++ < 5 ? wait : 5))); // sleep-ok: poll the server
      }
    } on ServerProblem catch (e) {
      _go(e.code == 'offline' ? _Step.offline : _Step.closed);
    }
  }

  String _problemText(L l) => switch (_problem) {
        'wrong_domain' => l.serverSignInWrongDomain,
        'no_account' => l.serverSignInNoAccount,
        'not_verified' => l.serverSignInNotVerified,
        'cancelled' => l.serverSignInCancelled,
        'expired' => l.serverSignInExpired,
        'provider' => l.serverSignInProviderError,
        'ended' => l.viewerEnded,
        _ => l.viewerClosed,
      };

  String get _owner => _look?.approver ?? L.of(context).viewerAskOwner;

  Future<void> _ask() async {
    final name = _name.text.trim();
    if (name.isEmpty || _busy) return;
    await _join(name);
  }

  Future<void> _tryPasscode() async {
    if (_pass.text.trim().isEmpty || _busy) return;
    setState(() => _passError = null);
    await _join(widget.app.thisComputerName, passcode: _pass.text);
  }

  Future<void> _join(String name, {String? passcode}) async {
    setState(() => _busy = true);
    try {
      final a = await widget.app.joinServer(
          address: widget.address,
          code: widget.token == null ? widget.code : null,
          token: widget.token,
          passcode: passcode,
          name: name);
      if (a.state == JoinState.declined) return _go(_Step.declined);
      _go(a.state == JoinState.approved ? _Step.loading : _Step.waiting);
      final end = await widget.app.watchServerJoin(a);
      if (end == JoinState.approved) return _open();
      _go(_Step.declined);
    } on ServerProblem catch (e) {
      if (passcode != null && e.extra['reason'] == 'passcode') {
        setState(() => _passError = e.code == 'rate_limited'
            ? L.of(context).passcodeLocked
            : L.of(context).passcodeWrong);
        return _go(_Step.passcode);
      }
      if (e.code == 'code_closed' && e.extra['reason'] == 'expired') {
        _problem = 'ended';
      }
      _go(switch (e.code) {
        'offline' => _Step.offline,
        'forbidden' || 'code_closed' => _Step.closed,
        _ => _Step.closed,
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _open() {
    for (final n in widget.app.notebooks) {
      if (widget.app.serverNotebookId(n.id) != null) {
        widget.onOpen(n.id, remember: _remember);
        return;
      }
    }
    // Let in, but nothing opened to the web for this person.
    _go(widget.returning != null ? _Step.nothing : _Step.closed);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final t = Theme.of(context);
    final what = _look?.title ?? '';
    final Widget card = switch (_step) {
      _Step.loading => const Center(
          child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.4))),
      _Step.ask => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // A link that lets people in without asking does not say "ask".
            Text(
                _look?.needsApproval == false
                    ? l.viewerOpenTitle(what)
                    : l.viewerAskTitle(what),
                style: t.textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              controller: _name,
              autofocus: true,
              decoration: InputDecoration(labelText: l.viewerYourName),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _ask(),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 8),
            CheckboxListTile(
              value: _remember,
              onChanged:
                  _busy ? null : (v) => setState(() => _remember = v == true),
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l.viewerRemember),
              subtitle: Text(l.viewerRememberHint),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _name.text.trim().isEmpty || _busy ? null : _ask,
                child: Text(_look?.needsApproval == false
                    ? l.viewerOpen
                    : l.viewerAsk(_owner)),
              ),
            ),
          ],
        ),
      _Step.passcode => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.viewerOpenTitle(what), style: t.textTheme.titleLarge),
            const SizedBox(height: 16),
            TextField(
              controller: _pass,
              autofocus: true,
              decoration: InputDecoration(
                  labelText: l.passcodeLabel, errorText: _passError),
              textInputAction: TextInputAction.done,
              textCapitalization: TextCapitalization.characters,
              onSubmitted: (_) => _tryPasscode(),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed:
                    _pass.text.trim().isEmpty || _busy ? null : _tryPasscode,
                child: Text(l.viewerOpen),
              ),
            ),
          ],
        ),
      _Step.waiting => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.viewerWaitingTitle(_owner), style: t.textTheme.titleLarge),
            const SizedBox(height: 12),
            Text(l.viewerWaitingBody),
          ],
        ),
      _Step.declined => Text(l.viewerDeclined, style: t.textTheme.titleMedium),
      _Step.closed => Text(_problemText(l), style: t.textTheme.titleMedium),
      _Step.nothing => Text(l.viewerNothing, style: t.textTheme.titleMedium),
      _Step.choose => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.viewerSignInTitle, style: t.textTheme.titleLarge),
            const SizedBox(height: 12),
            CheckboxListTile(
              value: _remember,
              onChanged:
                  _busy ? null : (v) => setState(() => _remember = v == true),
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l.viewerRemember),
              subtitle: Text(l.viewerRememberHint),
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: _busy ? null : _signIn,
                child: Text(_provider == 'microsoft'
                    ? l.serverSignInMicrosoft
                    : l.serverSignInGoogle),
              ),
            ),
          ],
        ),
      _Step.offline => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l.viewerOffline),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: _lookup, child: Text(l.viewerTryAgain)),
          ],
        ),
    };
    final open = widget.onOpenApp, get = widget.onGetApp;
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              card,
              // For someone who has the app, or wants it: the viewer is the way in for those who do not.
              if (_step != _Step.loading && (open != null || get != null)) ...[
                const SizedBox(height: 24),
                Wrap(spacing: 8, children: [
                  if (open != null)
                    TextButton(onPressed: open, child: Text(l.viewerOpenApp)),
                  if (get != null)
                    TextButton(onPressed: get, child: Text(l.viewerGetApp)),
                ]),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
