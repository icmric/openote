/// **The lead's board of hand-outs** (design 25 December 2026), inside a team's
/// page: what was handed out, how many members have handed it in, and each
/// member's state. A member whose device has not collected the copy yet shows
/// as *waiting*, never as *not started*. Hand-in is a status, not a lock.
library;

import 'package:flutter/material.dart';

import '../model/handin_diff.dart' show HandInChangeKind;
import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';

class HandoutBoard extends StatefulWidget {
  const HandoutBoard(
      {super.key,
      required this.app,
      required this.account,
      required this.spaceId});
  final AppState app;
  final ServerAccount account;
  final String spaceId;

  @override
  State<HandoutBoard> createState() => _HandoutBoardState();
}

class _HandoutBoardState extends State<HandoutBoard> {
  List<Map<String, dynamic>>? _items;
  String? _error;
  final _open = <String>{};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final l = L.of(context);
    try {
      final r = await widget.account
          .manage('GET', '/api/v1/spaces/${widget.spaceId}/handouts');
      if (!mounted) return;
      setState(() {
        _error = null;
        _items = [
          for (final x in (r['items'] as List? ?? const []))
            if (x is Map) x.cast<String, dynamic>()
        ];
      });
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(l, e));
    }
  }

  Future<void> _do(String method, String path) async {
    final l = L.of(context);
    try {
      await widget.account.manage(method, path);
      await _load();
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(l, e));
    }
  }

  /// Everyone who has handed this hand-out in, in the order the lead sees them.
  List<Map<String, dynamic>> _handedIn(String handout) {
    final h = (_items ?? const []).where((x) => x['id'] == handout).firstOrNull;
    return [
      for (final x in (h?['people'] as List? ?? const []))
        if (x is Map && x['submissions'] is List && (x['submissions'] as List).isNotEmpty)
          x.cast<String, dynamic>()
    ];
  }

  /// Opens one member's hand-in as it was handed in, with marking beside it, and a way on to the next member. If
  /// marking cannot be opened the page is still there to read.
  Future<void> _markPage(Map<String, dynamic> p, String handout, List<Map<String, dynamic>> queue) async {
    final app = widget.app;
    final key = '${widget.account.org}/${widget.spaceId}';
    final nb = app.memberNotebookOf(key, p['name'] as String);
    final page = p['page'];
    if (nb == null || page is! String) return;
    final view = await app.handedInViewOf(nb, page, widget.account, p);
    if (view == null) return;
    final subs = p['submissions'] as List;
    final n = subs.last is Map ? ((subs.last as Map)['n'] as num?)?.toInt() ?? 1 : 1;
    await app.showHandedInPage(nb, page, view);
    final i = queue.indexWhere((x) => x['person'] == p['person']);
    await app.openMarking(widget.account, widget.spaceId, p['person'] as String, nb, page, n,
        handout: handout,
        who: p['name'] as String,
        place: i < 0 ? null : (at: i + 1, of: queue.length),
        next: i >= 0 && i + 1 < queue.length
            ? () => _markPage(queue[i + 1], handout, queue)
            : null);
  }

  /// What this member added or changed after handing in, set against the kept copy of the page as handed in.
  Future<void> _review(Map<String, dynamic> p, String handout) async {
    final l = L.of(context);
    final key = '${widget.account.org}/${widget.spaceId}';
    final nb = widget.app.memberNotebookOf(key, p['name'] as String);
    final page = p['page'] as String;
    final view = nb == null
        ? null
        : await widget.app.handedInViewOf(nb, page, widget.account, p);
    if (!mounted) return;
    final late = view == null ? null : widget.app.handInList(view, nb!, page);
    String kindWord(HandInChangeKind k) => switch (k) {
          HandInChangeKind.added => l.handoutAdded,
          HandInChangeKind.edited => l.handoutEdited,
          HandInChangeKind.removed => l.handoutNowGone,
        };
    await showOnoteDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
              title: Text('${p['name']}: ${l.handoutAfterHandIn}'),
              content: DialogBody(width: 400, children: [
                if (late == null)
                  Text(l.handoutNotOnDevice, style: OnoteType.ui)
                else if (late.isEmpty)
                  Text(l.handoutNothingLater, style: OnoteType.ui)
                else
                  for (final w in late)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 3),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(kindWord(w.kind), style: OnoteType.caption.quiet(context)),
                        const SizedBox(width: 8),
                        Expanded(child: Text(w.preview, style: OnoteType.ui)),
                      ]),
                    ),
              ]),
              actions: [
                if (view != null)
                  OutlinedButton(
                      onPressed: () async {
                        // The window and this list close, so the page is what is left to look at.
                        Navigator.of(this.context).popUntil((r) => r.isFirst);
                        await _markPage(p, handout, _handedIn(handout));
                      },
                      child: Text(l.handoutShowOnPage)),
                FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l.commonDone)),
              ],
            ));
  }

  String _label(L l, String state) => switch (state) {
        'collected' => l.handoutStateNotStarted,
        'working' => l.handoutStateWorking,
        'handed_in' => l.handoutStateHandedIn,
        'changed' => l.handoutStateChanged,
        'returned' => l.handoutStateReturned,
        _ => l.handoutStateWaiting,
      };

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final items = _items;
    if (items != null && items.isEmpty && _error == null) {
      return const SizedBox.shrink();
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      DialogHeading(l.handoutsHeading),
      if (items == null && _error == null) const DialogLoading(),
      for (final h in items ?? const <Map<String, dynamic>>[]) ...[
        Builder(builder: (context) {
          final people = [
            for (final p in (h['people'] as List? ?? const []))
              if (p is Map) p.cast<String, dynamic>()
          ];
          final done = people
              .where((p) => p['state'] == 'handed_in' || p['state'] == 'changed')
              .length;
          final id = h['id'] as String;
          final shut = !_open.contains(id);
          return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            InkWell(
              mouseCursor: SystemMouseCursors.click,
              onTap: () => setState(() => shut ? _open.add(id) : _open.remove(id)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Icon(shut ? Icons.chevron_right : Icons.expand_more,
                      size: OnoteIcon.sm, color: s.textSecondary),
                  const SizedBox(width: 4),
                  Expanded(
                      child: Text(h['title'] as String, style: OnoteType.uiStrong)),
                  if (h['handIn'] == true)
                    Text(l.handoutProgress(done, people.length),
                        style: OnoteType.caption.quiet(context)),
                ]),
              ),
            ),
            if (!shut) ...[
              for (final p in people)
                Padding(
                  padding: const EdgeInsets.only(left: 28, bottom: 2),
                  child: Row(children: [
                    Expanded(child: Text(p['name'] as String, style: OnoteType.ui)),
                    Text(_label(l, p['state'] as String),
                        style: OnoteType.caption.quiet(context)),
                    if (p['snapshot'] is Map && p['page'] is String)
                      TextButton(
                          onPressed: () => _review(p, id),
                          child: Text(l.handoutReview)),
                    if (p['state'] == 'handed_in' || p['state'] == 'changed')
                      TextButton(
                          onPressed: () => _do('PUT',
                              '/api/v1/handouts/$id/people/${p['person']}'),
                          child: Text(l.handoutReturn)),
                  ]),
                ),
              Padding(
                padding: const EdgeInsets.only(left: 28, top: 4),
                child: Wrap(spacing: 8, children: [
                  OutlinedButton(
                      onPressed: () => _do('POST', '/api/v1/handouts/$id/update'),
                      child: Text(l.handoutUpdateCopies)),
                  TextButton(
                      onPressed: () => _do('DELETE', '/api/v1/handouts/$id'),
                      child: Text(l.handoutStop)),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 28, top: 4),
                child: Text(l.handoutUpdateNote,
                    style: OnoteType.caption.quiet(context)),
              ),
            ],
          ]);
        }),
      ],
      if (_error case final e?) DialogError(e),
    ]);
  }
}
