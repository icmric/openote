/// **Manage in a browser**, on a server's *Server* page (docs/server/31, style
/// guide §7h-3): the switch, *Open*, and the browsers signed in now, each with
/// *Sign out*, and the passkeys. On *Account* the same with only the person's
/// own, which is where the web page adds a passkey. Nothing is shown for a
/// server that cannot do it.
library;

import 'package:flutter/material.dart';

import '../core/platform_open.dart';
import '../l10n/l10n.dart';
import '../l10n/planner_words.dart';
import '../sync/passkeys.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../viewer/viewer_mode.dart';
import 'onote_dialog.dart';
import 'server_calls.dart';
import 'server_window_pages.dart' show PageRow, rowButton;
import 'servers_dialog.dart' show shownAddress;

class ServerBrowserSection extends StatefulWidget {
  const ServerBrowserSection(
      {super.key, required this.account, this.own = false, this.debugAnswer});
  final ServerAccount account;

  /// On *Account*: only this person's. Else everyone's, for an admin.
  final bool own;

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

  Future<void> _addPasskey() => run(() async {
        final keys = _a.passkeys!;
        final mine = _rows('items')
            .where((b) => b['this'] == true)
            .map((b) => b['label'])
            .firstOrNull;
        final Map<String, String> made;
        try {
          made = await keys
              .make(await _a.manage('POST', '/api/v1/me/passkeys/start'));
        } on PasskeyNotUsed {
          throw ServerProblem('passkey_not_used');
        }
        try {
          await _a.manage('POST', '/api/v1/me/passkeys',
              body: {...made, 'label': mine});
        } on ServerProblem catch (e) {
          if (e.extra['reason'] == 'passkey_required' &&
              (e.extra['passkeys'] as List? ?? const []).isEmpty) {
            throw ServerProblem('passkey_needs_code');
          }
          rethrow;
        }
        await _read();
      });

  Future<void> _removePasskey(Map k) => run(() async {
        await _a.manage(
            'DELETE', '/api/v1/org/people/${k['person']}/passkeys/${k['id']}',
            body: {'confirm': k['name']});
        await _read();
      });

  /// The rows of [key] to show: everyone's, or this person's own.
  List<Map> _rows(String key) => [
        for (final b in (_p?[key] as List? ?? const []))
          if (b is Map &&
              (!widget.own || b['person'] == _a.session?.person['id']))
            b
      ];

  /// What is known of a row, on one line.
  String _line(L l, String? what, Object? at) => [
        if (what != null) what,
        if (at is int)
          l.serverLastSeen(
              dateTimeIn(l, DateTime.fromMillisecondsSinceEpoch(at))),
      ].join(' · ');

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final p = _p;
    if (p == null || p['can'] != true) return const SizedBox.shrink();
    final on = p['allowed'] == true;
    final browsers = _rows('items');
    final passkeys = _rows('passkeys');
    final adds = inServerPanel && widget.own && _a.passkeys != null;
    final open = rowButton(l.commonOpen, isBusy() ? null : _open,
        tip: l.serverWebOpenTip);
    final hint = l.serverWebHint('${shownAddress(_a.origin)}/manage');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!inServerPanel && !widget.own) ...[
        DialogSwitch(
          title: l.serverWebTitle,
          hint: hint,
          value: on,
          onChanged: isBusy() ? null : _turn,
        ),
        if (on) Align(alignment: Alignment.centerLeft, child: open),
      ] else if (!inServerPanel && on)
        PageRow(l.serverWebTitle, hint: hint, action: open),
      if (browsers.isNotEmpty) ...[
        DialogHeading(l.serverWebSignedIn),
        for (final b in browsers)
          DialogRow(widget.own ? '${b['label']}' : '${b['name']}',
              icon: Icons.language,
              lines: [
                _line(
                    l,
                    b['this'] == true
                        ? l.serverWebThis
                        : widget.own
                            ? null
                            : '${b['label']}',
                    b['lastSeen'])
              ],
              actions: [
                if (b['this'] != true)
                  OutlinedButton(
                      onPressed: isBusy() ? null : () => _signOut(b),
                      child: Text(l.serverSignOut)),
              ]),
      ],
      if (passkeys.isNotEmpty || adds) DialogHeading(l.passkeysTitle),
      for (final k in passkeys)
        DialogRow(widget.own ? '${k['label']}' : '${k['name']}',
            icon: Icons.key_outlined,
            lines: [
              _line(l, widget.own ? null : '${k['label']}', k['lastUsed'])
            ],
            actions: [
              OutlinedButton(
                  onPressed: isBusy() ? null : () => _removePasskey(k),
                  child: Text(l.shareRemove)),
            ]),
      if (adds)
        Align(
          alignment: Alignment.centerLeft,
          child: rowButton(l.passkeyAdd, isBusy() ? null : _addPasskey,
              tip: l.passkeyAddTip),
        ),
      if (error case final e?) DialogError(e),
    ]);
  }
}
