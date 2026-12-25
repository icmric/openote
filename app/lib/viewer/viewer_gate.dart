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
import '../sync/server_client.dart' show ServerProblem;

enum _Step { loading, ask, waiting, declined, closed, offline }

class ViewerGate extends StatefulWidget {
  const ViewerGate(
      {super.key,
      required this.app,
      required this.address,
      required this.code,
      required this.onOpen});

  final AppState app;

  /// The server's address: the page's own origin.
  final String address;
  final String code;

  /// Called once the notebook is here: [id] is its id in the app.
  ///
  /// [remember] is whether the person ticked *Remember this browser*.
  final void Function(String id, {required bool remember}) onOpen;

  @override
  State<ViewerGate> createState() => _ViewerGateState();
}

class _ViewerGateState extends State<ViewerGate> {
  _Step _step = _Step.loading;
  ServerLookup? _look;
  final _name = TextEditingController();
  bool _busy = false;
  bool _remember = false;

  @override
  void initState() {
    super.initState();
    unawaited(_lookup());
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _go(_Step s) {
    if (mounted) setState(() => _step = s);
  }

  Future<void> _lookup() async {
    _go(_Step.loading);
    try {
      final look =
          await widget.app.lookupServerCode(widget.address, widget.code);
      if (!mounted) return;
      _look = look;
      _go(look.isNotebook ? _Step.ask : _Step.closed);
    } on ServerProblem catch (e) {
      _go(e.code == 'offline' ? _Step.offline : _Step.closed);
    }
  }

  String get _owner => _look?.approver ?? L.of(context).viewerAskOwner;

  Future<void> _ask() async {
    final name = _name.text.trim();
    if (name.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final a = await widget.app
          .joinServer(address: widget.address, code: widget.code, name: name);
      if (a.state == JoinState.declined) return _go(_Step.declined);
      _go(a.state == JoinState.approved ? _Step.loading : _Step.waiting);
      final end = await widget.app.watchServerJoin(a);
      if (end == JoinState.approved) return _open();
      _go(_Step.declined);
    } on ServerProblem catch (e) {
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
    // Let in, but nothing opened to the web: the same answer as a closed link.
    _go(_Step.closed);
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
            Text(l.viewerAskTitle(what), style: t.textTheme.titleLarge),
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
                child: Text(l.viewerAsk(_owner)),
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
      _Step.closed => Text(l.viewerClosed, style: t.textTheme.titleMedium),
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
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(padding: const EdgeInsets.all(24), child: card),
        ),
      ),
    );
  }
}
