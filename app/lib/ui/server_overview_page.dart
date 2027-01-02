/// **Overview**: an admin's first page of a server's window (style guide
/// §7h-3). One sentence, then what needs them with one button each, then what
/// is well, then two plain numbers. Everything is what the server answered
/// just now: a part that could not be read says nothing, never "all well".
library;

import 'package:flutter/material.dart';

import '../l10n/formats.dart';
import '../l10n/l10n.dart';
import '../l10n/planner_words.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'server_window_pages.dart';

/// What the page read: each part null when it could not be read.
class OverviewFacts {
  const OverviewFacts({this.updates, this.backups, this.people, this.morePeople = false});
  final Map<String, dynamic>? updates;
  final Map<String, dynamic>? backups;
  final int? people;
  final bool morePeople;
}

class ServerOverviewPage extends StatefulWidget {
  const ServerOverviewPage({super.key, required this.host, this.debugFacts});
  final ServerPageHost host;

  /// For the screenshots: show this instead of asking the server.
  final OverviewFacts? debugFacts;

  @override
  State<ServerOverviewPage> createState() => _ServerOverviewPageState();
}

class _ServerOverviewPageState extends State<ServerOverviewPage> {
  OverviewFacts? _f;

  @override
  void initState() {
    super.initState();
    _f = widget.debugFacts;
    if (_f == null) _read();
  }

  Future<Map<String, dynamic>?> _get(String path) async {
    try {
      return await widget.host.account.manage('GET', path);
    } on ServerProblem {
      return null;
    }
  }

  Future<void> _read() async {
    final got = await Future.wait([
      _get('/api/v1/org/updates'),
      _get('/api/v1/org/backups'),
      _get('/api/v1/org/people'),
    ]);
    final people = got[2];
    if (!mounted) return;
    setState(() => _f = OverviewFacts(
        updates: got[0],
        backups: got[1],
        people: people == null ? null : (people['items'] as List? ?? const []).length,
        morePeople: people?['next'] != null));
  }

  String _when(L l, int ms) =>
      dateTimeIn(l, DateTime.fromMillisecondsSinceEpoch(ms));

  /// The names of the notebooks someone asked for, or null if none is known.
  String? get _askedFor {
    final list = widget.host.listing;
    final names = {
      for (final x in list?.asked ?? const <NotebookAsk>[])
        ...?list?.mine.where((n) => n.id == x.notebook).map((n) => n.title)
    }.join(', ');
    return names.isEmpty ? null : names;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final f = _f;
    final host = widget.host;
    if (f == null) return const DialogLoading();

    final needs = <Widget>[];
    final good = <Widget>[];

    for (final page in ServerWindowPage.values) {
      final waiting = host.listing?.waitingOn(page) ?? 0;
      if (waiting == 0) continue;
      needs.add(PageRow(l.serverWaitingStrip(waiting),
          // Which notebooks, so that two such rows are not the same words.
          hint: page == ServerWindowPage.notebooks ? _askedFor : null,
          action: rowButton(l.serverWaitingOpen, () => host.openPage(page))));
    }

    final version = f.updates?['version'] as String?;
    final ready = (f.updates?['available'] as Map?)?['version'] as String?;
    final phase = (f.updates?['state'] as Map?)?['phase'] as String?;
    final installing = const {'queued', 'downloading', 'installing'}.contains(phase);
    if (ready != null && !installing) {
      needs.add(PageRow(l.serverOverviewUpdateReady,
          hint: l.serverUpdatesReady(ready),
          action: _go(l.commonOpen, ServerWindowPage.server)));
    } else if (version != null && version.isNotEmpty) {
      good.add(_plain(l.serverUpdatesVersion(version)));
    }

    final b = f.backups;
    if (b != null && b['supported'] == true) {
      final last = b['last'] as Map?;
      // A new server has made no backup yet. That is no fault until the
      // first one is due (the server says when, in the owner's time zone).
      final due = (b['firstDue'] as num?)?.toInt();
      final waitingFor = due != null &&
          DateTime.now().millisecondsSinceEpoch <
              due + const Duration(minutes: 30).inMilliseconds;
      if (last == null && waitingFor) {
        good.add(_plain(l.serverBackupFirst(
            clockIn(l, DateTime.fromMillisecondsSinceEpoch(due)))));
      } else if (last == null) {
        needs.add(PageRow(l.serverBackupNone,
            action: _go(l.commonOpen, ServerWindowPage.server)));
      } else if (last['ok'] != true) {
        needs.add(PageRow(l.serverBackupFailed(_when(l, last['at'] as int)),
            action: _go(l.commonOpen, ServerWindowPage.server)));
      } else {
        good.add(_plain(l.serverBackupWorked(_when(l, last['at'] as int),
            formatBytes(l, (last['bytes'] as num?)?.toInt() ?? 0))));
      }
    }

    // "All well" is said only when both things that can go wrong were read.
    final read = f.updates != null && f.backups != null;
    final title = needs.isNotEmpty
        ? l.serverOverviewNeeds(needs.length)
        : (read ? l.serverOverviewAllWell : l.serverHeading);

    return DialogScrollBody(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: OnoteType.uiStrong.copyWith(fontSize: 15)),
        const SizedBox(height: 4),
        ...needs,
        if (good.isNotEmpty) ...[DialogHeading(l.serverOverviewWell), ...good],
        if (f.people != null) ...[
          const SizedBox(height: 12),
          _Number(
              f.morePeople ? '${f.people}+' : '${f.people}',
              l.serverOverviewPeople(f.people!)),
        ],
      ]),
    );
  }

  Widget _plain(String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Text(text, style: OnoteType.ui));

  Widget _go(String label, ServerWindowPage page) =>
      rowButton(label, () => widget.host.openPage(page));
}

class _Number extends StatelessWidget {
  const _Number(this.value, this.label);
  final String value, label;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
          color: s.chrome2, borderRadius: OnoteRadius.mdAll),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Text(value, style: OnoteType.uiStrong.copyWith(fontSize: 18)),
        const SizedBox(width: 8),
        Text(label, style: OnoteType.caption.quiet(context)),
      ]),
    );
  }
}
