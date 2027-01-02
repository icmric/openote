/// **Manage in a browser**, on a server's *Server* page (docs/server/31, style
/// guide §7h-3): the switch, *Open*, and the browsers signed in now, each with
/// *Sign out*. Nothing is shown for a server that cannot do it.
library;

import 'package:flutter/material.dart';

import '../core/platform_open.dart';
import '../l10n/l10n.dart';
import '../l10n/planner_words.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../viewer/viewer_mode.dart';
import 'onote_dialog.dart';
import 'server_calls.dart';
import 'server_window_pages.dart' show rowButton;
import 'servers_dialog.dart' show shownAddress;

class ServerBrowserSection extends StatefulWidget {
  const ServerBrowserSection(
      {super.key, required this.account, this.debugAnswer});
  final ServerAccount account;

  /// For the screenshots: show this instead of asking the server.
  final Map<String, dynamic>? debugAnswer;

  @override
  State<ServerBrowserSection> createState() => _ServerBrowserSectionState();
}

class _ServerBrowserSectionState extends State<ServerBrowserSection>
    with ServerCalls {
  /// What `GET /api/v1/org/panels` said; null until it has, and on a server
  /// too old to know it.
  Map<String, dynamic>? _p;

  ServerAccount get _a => widget.account;

  @override
  void initState() {
    super.initState();
    _p = widget.debugAnswer;
    if (_p == null) _read().catchError((_) {});
  }

  Future<void> _read() async {
    final p = await _a.manage('GET', '/api/v1/org/panels');
    if (mounted) setState(() => _p = p);
  }

  Future<void> _turn(bool on) => run(() async {
        // stays-english: an HTTP method, never shown
        await _a.manage('PATCH', '/api/v1/org/settings',
            body: {'panel.allowed': on});
        await _read();
      });

  /// The link signs one browser in, once, within a minute, so it is made when
  /// pressed and goes nowhere but to the browser.
  Future<void> _open() => run(() async {
        final link = (await _a.manage('POST', '/api/v1/me/panel'))['link'];
        if (link is! String ||
            !link.startsWith('${_a.origin}/manage#') ||
            !await PlatformOpen.url(link)) {
          throw ServerProblem('bad_answer');
        }
      });

  Future<void> _signOut(Map b) => run(() async {
        await _a.manage('DELETE',
            '/api/v1/org/people/${b['person']}/devices/${b['device']}',
            body: {'confirm': b['name']});
        await _read();
      });

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final p = _p;
    if (p == null || p['can'] != true) return const SizedBox.shrink();
    final on = p['allowed'] == true;
    final items = [
      for (final b in (p['items'] as List? ?? const []))
        if (b is Map) b
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!inServerPanel)
        DialogSwitch(
          title: l.serverWebTitle,
          hint: l.serverWebHint('${shownAddress(_a.origin)}/manage'),
          value: on,
          onChanged: isBusy() ? null : _turn,
        ),
      if (on && !inServerPanel)
        Align(
          alignment: Alignment.centerLeft,
          child: rowButton(l.commonOpen, isBusy() ? null : _open,
              tip: l.serverWebOpenTip),
        ),
      if (items.isNotEmpty) ...[
        DialogHeading(l.serverWebSignedIn),
        for (final b in items)
          DialogRow('${b['name']}', icon: Icons.language, lines: [
            [
              if (b['this'] == true) l.serverWebThis else '${b['label']}',
              if (b['lastSeen'] is int)
                l.serverLastSeen(dateTimeIn(l,
                    DateTime.fromMillisecondsSinceEpoch(b['lastSeen'] as int))),
            ].join(' · ')
          ], actions: [
            if (b['this'] != true)
              OutlinedButton(
                  onPressed: isBusy() ? null : () => _signOut(b),
                  child: Text(l.serverSignOut)),
          ]),
      ],
      if (error case final e?) DialogError(e),
    ]);
  }
}
