/// **Send for review**: a person sends a page of their own to one lead of their team to look at. It is the same
/// hand-in, decision and changes-needed loop a class uses, with nothing handed out first.
library;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';
import 'toast.dart';

/// Asks who reviews the page and sends it. True when it was sent.
Future<bool> showSendForReview(
  BuildContext context, {
  required AppState app,
  required ServerAccount? account,
  required String spaceId,
  @visibleForTesting List<({String id, String name})>? leads,
  required String nb,
  required String page,
  required String title,
}) async {
  final done = await showOnoteDialog<bool>(
      context: context,
      builder: (_) => _Review(app, account, spaceId, nb, page, title, leads));
  return done == true;
}

class _Review extends StatefulWidget {
  const _Review(this.app, this.account, this.space, this.nb, this.page, this.title, this.preset);
  final AppState app;
  final ServerAccount? account;
  final List<({String id, String name})>? preset;
  final String space, nb, page, title;

  @override
  State<_Review> createState() => _ReviewState();
}

class _ReviewState extends State<_Review> {
  List<({String id, String name})>? _leads;
  String? _chosen;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _leads = widget.preset;
    if (widget.preset == null) _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.account!
          .manage('GET', '/api/v1/spaces/${widget.space}/members');
      final items = (r['items'] as List? ?? const []).whereType<Map>();
      if (!mounted) return;
      setState(() => _leads = [
            for (final m in items)
              if (m['spaceRole'] == 'lead')
                (id: m['person'] as String, name: m['name'] as String)
          ]);
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    }
  }

  Future<void> _go() async {
    final l = L.of(context);
    final m = ScaffoldMessenger.maybeOf(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    final account = widget.account;
    if (account == null) return;
    final ok = await widget.app.sendForReview(
        nb: widget.nb,
        page: widget.page,
        title: widget.title,
        spaceId: widget.space,
        reviewer: _chosen!,
        account: account);
    if (!mounted) return;
    if (ok) {
      m?.showToast(SnackBar(content: Text(l.reviewDone)));
      Navigator.pop(context, true);
    } else {
      setState(() {
        _busy = false;
        _error = l.reviewFailed;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final leads = _leads;
    return AlertDialog(
      title: Text(l.reviewSendTitle),
      content: DialogBody(width: 400, error: _error, children: [
        DialogHeading(l.reviewWho),
        if (leads != null && leads.isEmpty)
          Text(l.reviewNoOne,
              style: OnoteType.ui.copyWith(color: context.surfaces.textSecondary)),
        for (final p in leads ?? const <({String id, String name})>[])
          ListTile(
            dense: true,
            mouseCursor: SystemMouseCursors.click,
            selected: _chosen == p.id,
            title: Text(p.name),
            trailing: _chosen == p.id ? const Icon(Icons.check, size: OnoteIcon.sm) : null,
            onTap: _busy ? null : () => setState(() => _chosen = p.id),
          ),
      ]),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _busy || _chosen == null ? null : _go,
            child: Text(l.reviewSend)),
      ],
    );
  }
}
