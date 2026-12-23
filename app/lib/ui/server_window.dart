/// **A server**: opened from Settings ▸ Connections ▸ Servers (docs/server/14
/// §3.6, 07 §3).
///
/// The server's notebooks for this person, wherever they are: the ones they
/// can open, each **On this device** or with **Add to this device**, and the
/// ones anyone on the server can find, with **Join** or **Ask to join**. A
/// notebook is brought onto a device only when asked for here, or when this
/// device joins it (owner, 19 Dec 2026). On a "Just me" server its owner
/// also sees **Let others add their own notebooks**. The actions: **Add a
/// device**, and for admins **Updates**.
///
/// Everything shown is what the server answered just now; nothing is guessed.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/cloudflare_setup.dart' show workerNameOfAddress;
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'compact_choice.dart';
import 'onote_dialog.dart';
import 'server_activity_dialog.dart';
import 'server_people_dialog.dart' show showServerPeopleDialog;
import 'server_signin_dialog.dart' show showServerSignInDialog;
import 'server_updates_dialog.dart' show ArchiveCopies, showServerUpdatesDialog;
import 'setup_server_dialog.dart' show showSetupServerDialog;
import 'servers_dialog.dart' show AddDeviceDialog, serverRoleName, shownAddress;
import 'toast.dart';

Future<void> showServerWindow(
        BuildContext context, AppState app, ServerAccount account) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerWindow(app: app, account: account),
    );

/// One notebook as the window lists it.
@visibleForTesting
class ServerNotebook {
  const ServerNotebook(
      {required this.id,
      required this.title,
      this.owner,
      this.level,
      this.here = false,
      this.joinLevel,
      this.open = false,
      this.waiting = false});

  final String id;
  final String title;
  final String? owner;

  /// What this person has of it (`read`, `write`, `manage`), null when they
  /// can only find it.
  final String? level;
  final bool here;

  /// For one they can find: what joining gives, whether anyone is let in at
  /// once ([open]), and whether they asked and wait for the owner.
  final String? joinLevel;
  final bool open;
  final bool waiting;
}

/// One of this person's devices on the server.
@visibleForTesting
class ServerDevice {
  const ServerDevice(
      {required this.id,
      required this.label,
      this.lastSeen,
      this.here = false});
  final String id;
  final String label;
  final DateTime? lastSeen;

  /// This device.
  final bool here;
}

/// What the window shows, read from the server.
@visibleForTesting
class ServerListing {
  const ServerListing(
      {required this.mine,
      required this.toJoin,
      this.othersMayAdd,
      this.shareGb,
      this.devices = const [],
      this.maxDevices,
      this.maxEditable = false});
  final List<ServerNotebook> mine;
  final List<ServerNotebook> toJoin;

  /// This person's devices, and how many one person may use (an admin can
  /// change that when [maxEditable]).
  final List<ServerDevice> devices;
  final int? maxDevices;
  final bool maxEditable;

  /// The owner's setting on a "Just me" server; null when this person does
  /// not manage it.
  final bool? othersMayAdd;

  /// The space each person shared with may use, in gigabytes (admin of a Just me server), or null.
  final int? shareGb;
}

class ServerWindow extends StatefulWidget {
  const ServerWindow(
      {super.key, required this.app, required this.account, this.debugListing});
  final AppState app;
  final ServerAccount account;

  /// For the screenshots: show this instead of asking the server.
  final ServerListing? debugListing;

  @override
  State<ServerWindow> createState() => _ServerWindowState();
}

class _ServerWindowState extends State<ServerWindow> {
  ServerListing? _list;
  String? _error;
  final _busy = <String>{};

  /// The sign-in the server offers (`google` or `microsoft`), when it does:
  /// anyone then gets the Account sign-in button to link their own account.
  String? _signIn;

  ServerAccount get _a => widget.account;

  @override
  void initState() {
    super.initState();
    _list = widget.debugListing;
    if (_list == null) {
      _load();
      ServerAccount.signInProvider(_a.origin).then((p) {
        if (mounted) setState(() => _signIn = p);
      });
    }
  }

  Future<void> _load() async {
    try {
      final l = await _read();
      if (mounted) {
        setState(() {
          _list = l;
          _error = null;
        });
      }
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    }
  }

  Future<ServerListing> _read() async {
    final session = await _a.ensureSession(again: true);
    final found = await _a.discoverable();
    final mine = <ServerNotebook>[];
    for (final n in session.notebooks) {
      final id = n['id'];
      if (id is! String || n['state'] == 'deleted') continue;
      final f = found.where((x) => x['id'] == id).firstOrNull;
      mine.add(ServerNotebook(
          id: id,
          title: n['title'] as String? ?? '',
          owner: f?['owner'] as String?,
          level: n['level'] as String? ?? 'read',
          here: widget.app.hasServerNotebook(_a, id)));
    }
    final toJoin = [
      for (final x in found)
        if (x['have'] == null)
          ServerNotebook(
              id: x['id'] as String,
              title: x['title'] as String? ?? '',
              owner: x['owner'] as String?,
              joinLevel: x['level'] as String? ?? 'read',
              open: x['mode'] == 'open',
              waiting: x['waiting'] == true)
    ];
    bool? othersMayAdd;
    int? shareGb;
    if (_a.kind == 'personal' && _a.isAdmin) {
      final s = await _a.manage('GET', '/api/v1/org/settings');
      final v = (s['personal.othersMayAdd'] as Map?)?['value'];
      if (v is bool) othersMayAdd = v;
      final m = (s['storage.limit.member'] as Map?)?['value'];
      // Whole gigabytes, as the server counts them; a server that has no limit shows no choice.
      if (m is int && m >= 1000000000) shareGb = (m / 1000000000).round();
    }
    final mineDevices = await _a.manage('GET', '/api/v1/me/devices');
    final devices = [
      for (final d in (mineDevices['items'] as List? ?? const []))
        if (d is Map && d['id'] is String)
          ServerDevice(
              id: d['id'] as String,
              label: d['label'] as String? ?? '',
              lastSeen: d['lastSeen'] is int
                  ? DateTime.fromMillisecondsSinceEpoch(d['lastSeen'] as int)
                  : null,
              here: d['this'] == true)
    ]..sort((a, b) => a.here == b.here
        ? (b.lastSeen ?? DateTime(0)).compareTo(a.lastSeen ?? DateTime(0))
        : (a.here ? -1 : 1));
    int byTitle(ServerNotebook x, ServerNotebook y) =>
        x.title.toLowerCase().compareTo(y.title.toLowerCase());
    return ServerListing(
        mine: mine..sort(byTitle),
        toJoin: toJoin..sort(byTitle),
        othersMayAdd: othersMayAdd,
        shareGb: shareGb,
        devices: devices,
        maxDevices: mineDevices['max'] as int?,
        maxEditable: _a.isAdmin);
  }

  Future<void> _act(String key, Future<void> Function() work) async {
    setState(() {
      _busy.add(key);
      _error = null;
    });
    try {
      await work();
      await _load();
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    } finally {
      if (mounted) setState(() => _busy.remove(key));
    }
  }

  Future<void> _add(ServerNotebook n) {
    final m = ScaffoldMessenger.maybeOf(context);
    final l = L.of(context);
    return _act(n.id, () async {
      if (await widget.app.addServerNotebook(_a, n.id)) {
        m?.showToast(SnackBar(content: Text(l.serverAddedToDevice(n.title))));
      }
    });
  }

  Future<void> _join(ServerNotebook n) {
    final m = ScaffoldMessenger.maybeOf(context);
    final l = L.of(context);
    return _act(n.id, () async {
      if (await _a.joinDiscoverable(n.id)) {
        if (await widget.app.addServerNotebook(_a, n.id)) {
          m?.showToast(SnackBar(content: Text(l.serverJoined(n.title))));
        }
      } else {
        // The app keeps asking, and brings it in when its owner lets them in.
        widget.app.watchServerJoin(_a).ignore();
      }
    });
  }

  /// One server setting, changed by an admin.
  Future<void> _setting(String key, Object value) => _act('settings', () {
        // stays-english: an HTTP method, never shown
        return _a.manage('PATCH', '/api/v1/org/settings', body: {key: value});
      });

  Future<void> _signOut(ServerDevice d) async {
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.serverSignOutTitle(d.label),
        body: l.serverSignOutBody,
        confirm: l.serverSignOut);
    if (!ok || !mounted) return;
    // stays-english: an HTTP method, never shown
    await _act(d.id, () => _a.manage('DELETE', '/api/v1/me/devices/${d.id}'));
  }

  Widget _device(L l, ServerDevice d) {
    final s = context.surfaces;
    final m = MaterialLocalizations.of(context);
    final seen = d.lastSeen;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 40),
      child: Row(children: [
        Icon(Icons.devices_outlined,
            size: OnoteIcon.md, color: s.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.label,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text(
                d.here
                    ? l.serverThisDevice
                    : seen == null
                        ? ''
                        : l.serverLastSeen(m.formatMediumDate(seen)),
                style: TextStyle(fontSize: 11, color: s.textSecondary)),
          ]),
        ),
        if (!d.here)
          TextButton(
              onPressed: _busy.contains(d.id) ? null : () => _signOut(d),
              child: Text(l.serverSignOut)),
      ]),
    );
  }

  String _levelName(L l, String level) => switch (level) {
        'manage' => l.shareOwner,
        'write' => l.serverCanEdit,
        _ => l.serverCanView,
      };

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: Text(text,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.surfaces.textSecondary)),
      );

  Widget _row(ServerNotebook n, {required List<String> line, Widget? end}) {
    final s = context.surfaces;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(children: [
        Icon(Icons.book_outlined, size: OnoteIcon.md, color: s.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(n.title,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text(line.join(' · '),
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: s.textSecondary)),
          ]),
        ),
        if (end != null) ...[const SizedBox(width: 8), end],
      ]),
    );
  }

  Widget _mine(L l, ServerNotebook n) {
    final s = context.surfaces;
    return _row(n,
        line: [
          if (n.owner != null && n.level != 'manage') n.owner!,
          _levelName(l, n.level ?? 'read'),
        ],
        end: n.here
            ? Text(l.serverOnThisDevice,
                style: TextStyle(fontSize: 12, color: s.textSecondary))
            : OutlinedButton(
                onPressed: _busy.contains(n.id) ? null : () => _add(n),
                child: Text(l.serverAddToDevice)));
  }

  Widget _findable(L l, ServerNotebook n) {
    final s = context.surfaces;
    final owner = n.owner;
    return _row(n,
        line: [
          if (owner != null) owner,
          _levelName(l, n.joinLevel ?? 'read'),
        ],
        end: n.waiting
            ? Text(l.serverWaitingFor(owner ?? l.serverWaiting),
                style: TextStyle(fontSize: 12, color: s.textSecondary))
            : OutlinedButton(
                onPressed: _busy.contains(n.id) ? null : () => _join(n),
                child: Text(n.open ? l.serverJoinNow : l.serverAsk)));
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final list = _list;
    final name = _a.orgName.isEmpty ? shownAddress(_a.origin) : _a.orgName;
    return AlertDialog(
      title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(name),
        Text(
            [
              shownAddress(_a.origin),
              if (serverRoleName(l, _a) != null) serverRoleName(l, _a)!,
            ].join(' · '),
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.normal,
                color: s.textSecondary)),
      ]),
      content: SizedBox(
        width: 560,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (list == null && _error == null)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                      child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))),
                ),
              if (list != null) ...[
                _heading(l.serverNotebooksHere),
                if (list.mine.isEmpty)
                  Text(l.serverNoNotebooks,
                      style: TextStyle(fontSize: 12, color: s.textSecondary)),
                ...list.mine.map((n) => _mine(l, n)),
                if (list.toJoin.isNotEmpty) ...[
                  _heading(l.serverNotebooksToJoin),
                  ...list.toJoin.map((n) => _findable(l, n)),
                ],
                if (list.devices.isNotEmpty) ...[
                  _heading(l.serverYourDevices),
                  ...list.devices.map((d) => _device(l, d)),
                  if (list.maxDevices != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Row(children: [
                        Expanded(
                          child: Text(
                              l.serverDevicesUsed(
                                  list.devices.length, list.maxDevices!),
                              style: TextStyle(
                                  fontSize: 12, color: s.textSecondary)),
                        ),
                        if (list.maxEditable)
                          Tooltip(
                            message: l.serverDevicesMaxTip,
                            child: compactChoice<int>(
                                context,
                                const [2, 3, 5, 10, 15, 20],
                                list.maxDevices!,
                                (v) => _setting('devices.max', v),
                                (v) => l.serverDevicesEach(v)),
                          ),
                      ]),
                    ),
                ],
                if (list.othersMayAdd != null) ...[
                  const SizedBox(height: 12),
                  SwitchListTile(
                    value: list.othersMayAdd!,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.serverOthersMayAdd,
                        style: const TextStyle(fontSize: 13)),
                    subtitle: Text(l.serverOthersMayAddHint,
                        style: TextStyle(fontSize: 11, color: s.textSecondary)),
                    onChanged: _busy.contains('settings')
                        ? null
                        : (v) => _setting('personal.othersMayAdd', v),
                  ),
                ],
                if (list.shareGb != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(children: [
                      Expanded(
                        child: Text(l.serverShareSpace,
                            style: const TextStyle(fontSize: 13)),
                      ),
                      Tooltip(
                        message: l.serverShareSpaceTip,
                        child: compactChoice<int>(
                            context,
                            ({1, 2, 5, 10, 20, 50, 100, list.shareGb!}.toList()
                              ..sort()),
                            list.shareGb!,
                            (v) => _setting(
                                'storage.limit.member', v * 1000000000),
                            (v) => l.serverSpaceEach(v)),
                      ),
                    ]),
                  ),
              ],
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!,
                      style: const TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: OnoteColors.danger)),
                ),
            ],
          ),
        ),
      ),
      actions: [
        if (_a.isAdmin)
          Tooltip(
            message: l.serverPeopleTip,
            child: TextButton(
                onPressed: () => showServerPeopleDialog(context, _a),
                child: Text(l.sharePeople)),
          ),
        if (_a.isAdmin)
          Tooltip(
            message: l.serverActivityTip,
            child: TextButton(
                onPressed: () => showServerActivityDialog(context, _a),
                child: Text(l.serverActivityButton)),
          ),
        if (_a.isAdmin)
          Tooltip(
            message: l.serverUpdatesTip,
            child: TextButton(
                onPressed: () => showServerUpdatesDialog(context, _a,
                    onSetUpAgain: () => showSetupServerDialog(
                        context, widget.app,
                        updateName: workerNameOfAddress(_a.origin)),
                    copies: ArchiveCopies(
                        current: () => widget.app.archiveAuto(_a.org),
                        start: (folder) =>
                            widget.app.startArchiveCopies(_a, folder),
                        stop: () => widget.app.stopArchiveCopies(_a.org))),
                child: Text(l.serverUpdatesButton)),
          ),
        if (_a.isAdmin || _signIn != null)
          Tooltip(
            message: l.serverSignInButtonTip,
            child: TextButton(
                onPressed: () => showServerSignInDialog(context, _a),
                child: Text(l.serverSignInButton)),
          ),
        TextButton(
            onPressed: () => showOnoteDialog<void>(
                context: context,
                builder: (_) =>
                    AddDeviceDialog(origin: _a.origin, ask: _a.addDeviceCode)),
            child: Text(l.serversAddDevice)),
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}
