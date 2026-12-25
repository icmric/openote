/// **Hand out** (design 25 December 2026): a team lead hands a page of the
/// team's material out. Each member's own device makes its own copy in My work,
/// so nobody ever sees anyone else's.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';
import 'toast.dart';

/// Asks who gets the page and hands it out. True when it was handed out.
Future<bool> showHandOutDialog(
  BuildContext context, {
  required ServerAccount account,
  required String spaceId,
  required String notebook,
  required String page,
  required String title,
}) async {
  final done = await showOnoteDialog<bool>(
      context: context,
      builder: (_) => _HandOut(account, spaceId, notebook, page, title));
  return done == true;
}

class _HandOut extends StatefulWidget {
  const _HandOut(this.account, this.space, this.notebook, this.page, this.title);
  final ServerAccount account;
  final String space, notebook, page, title;

  @override
  State<_HandOut> createState() => _HandOutState();
}

class _HandOutState extends State<_HandOut> {
  bool _everyone = true;
  bool _handIn = true;
  bool _lock = false;
  bool _busy = false;
  String? _error;
  List<({String id, String name})> _members = const [];
  final _chosen = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.account
          .manage('GET', '/api/v1/spaces/${widget.space}/members');
      final items = (r['items'] as List? ?? const []).whereType<Map>();
      if (!mounted) return;
      setState(() => _members = [
            for (final m in items)
              if (m['spaceRole'] == 'member')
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
    try {
      await widget.account
          .manage('POST', '/api/v1/spaces/${widget.space}/handouts', body: {
        'notebook': widget.notebook,
        'page': widget.page,
        'title': widget.title,
        'audience': _everyone ? null : _chosen.toList(),
        'handIn': _handIn,
        'lock': _handIn && _lock,
      });
      m?.showToast(SnackBar(content: Text(l.handoutDone)));
      if (mounted) Navigator.pop(context, true);
    } on ServerProblem catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = serverProblemText(l, e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final ready = _everyone || _chosen.isNotEmpty;
    return AlertDialog(
      title: Text(l.handoutTitle),
      content: DialogBody(width: 400, error: _error, children: [
        DialogHeading(l.handoutWho),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: true, label: Text(l.handoutEveryone)),
            ButtonSegment(value: false, label: Text(l.handoutChosen)),
          ],
          selected: {_everyone},
          onSelectionChanged:
              _busy ? null : (s) => setState(() => _everyone = s.first),
        ),
        if (!_everyone)
          for (final p in _members)
            CheckboxListTile(
              dense: true,
              mouseCursor: SystemMouseCursors.click,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(p.name),
              value: _chosen.contains(p.id),
              onChanged: _busy
                  ? null
                  : (v) => setState(
                      () => v == true ? _chosen.add(p.id) : _chosen.remove(p.id)),
            ),
        DialogSwitch(
          title: l.handoutHandIn,
          value: _handIn,
          onChanged: _busy ? null : (v) => setState(() => _handIn = v),
        ),
        if (_handIn)
          DialogSwitch(
            title: l.handoutLock,
            value: _lock,
            onChanged: _busy ? null : (v) => setState(() => _lock = v),
          ),
      ]),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context, false),
            child: Text(l.commonCancel)),
        FilledButton(
            onPressed: _busy || !ready ? null : _go,
            child: Text(l.navMenuHandOut)),
      ],
    );
  }
}
