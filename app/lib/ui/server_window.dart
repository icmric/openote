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
import '../state/own_devices_state.dart' show OwnDevicesState;
import 'add_device_dialog.dart' show showAddDeviceDialog;
import 'compact_choice.dart';
import 'onote_dialog.dart';
import 'server_activity_dialog.dart';
import 'server_notebooks.dart';
import 'server_people_dialog.dart' show showServerPeopleDialog;
import 'server_signin_dialog.dart' show showServerSignInDialog;
import 'server_updates_dialog.dart' show ArchiveCopies, showServerUpdatesDialog;
import 'setup_server_dialog.dart' show showSetupServerDialog;
import 'servers_dialog.dart' show serverRoleName, shownAddress;

Future<void> showServerWindow(
        BuildContext context, AppState app, ServerAccount account) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerWindow(app: app, account: account),
    );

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
      this.maxEditable = false,
      this.selfAdd = true,
      this.selfAddSetting});
  final List<ServerNotebook> mine;
  final List<ServerNotebook> toJoin;

  /// This person's devices, and how many one person may use (an admin can
  /// change that when [maxEditable]).
  final List<ServerDevice> devices;
  final int? maxDevices;
  final bool maxEditable;

  /// Whether this person may make an Add a device code here, and (for an
  /// admin) the server's setting behind it.
  final bool selfAdd;
  final bool? selfAddSetting;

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
    final notebooks = await readServerNotebooks(widget.app, _a);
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
    bool? selfAddSetting;
    if (_a.isAdmin) {
      final s = await _a.manage('GET', '/api/v1/org/settings');
      final v = (s['devices.selfAdd'] as Map?)?['value'];
      if (v is bool) selfAddSetting = v;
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
    return ServerListing(
        mine: notebooks.mine,
        toJoin: notebooks.toJoin,
        othersMayAdd: othersMayAdd,
        shareGb: shareGb,
        devices: devices,
        maxDevices: mineDevices['max'] as int?,
        maxEditable: _a.isAdmin,
        selfAdd: mineDevices['selfAdd'] != false,
        selfAddSetting: selfAddSetting);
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

  /// One server setting, changed by an admin.
  Future<void> _setting(String key, Object value) => _act('settings', () {
        // stays-english: an HTTP method, never shown
        return _a.manage('PATCH', '/api/v1/org/settings', body: {key: value});
      });

  /// The person's own name on this server, changed from here.
  Future<void> _renameMe() async {
    final l = L.of(context);
    final v = await promptForText(context,
        title: l.serverYourName, okLabel: l.navMenuRename, hintText: _a.name);
    if (v == null || !mounted) return;
    await _act('name', () => _a.renameMe(v));
  }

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

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 4),
        child: Text(text,
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: context.surfaces.textSecondary)),
      );

  Widget _row(ServerNotebook n) => ServerNotebookRow(n,
      onGet: _busy.contains(n.id)
          ? null
          : () =>
              _act(n.id, () => getServerNotebook(context, widget.app, _a, n)));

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
                ...list.mine.map(_row),
                if (list.toJoin.isNotEmpty) ...[
                  _heading(l.serverNotebooksToJoin),
                  ...list.toJoin.map(_row),
                ],
                _heading(l.serverYourName),
                Row(children: [
                  Expanded(
                      child: Text(_a.name.isEmpty ? '–' : _a.name,
                          style: const TextStyle(fontSize: 13))),
                  TextButton(
                      onPressed: _busy.contains('name') ? null : _renameMe,
                      child: Text(l.navMenuRename)),
                ]),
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
                if (OwnDevicesState.crossServer)
                  SwitchListTile(
                    value: widget.app.ownDevices.isHidden(_a.org),
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.yourDevicesHide,
                        style: const TextStyle(fontSize: 13)),
                    subtitle: Text(l.yourDevicesHideHint,
                        style: TextStyle(fontSize: 11, color: s.textSecondary)),
                    onChanged: (v) => setState(
                        () => widget.app.ownDevices.setHidden(_a.org, v)),
                  ),
                if (list.selfAddSetting != null)
                  SwitchListTile(
                    value: list.selfAddSetting!,
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(l.serverDevicesSelfAdd,
                        style: const TextStyle(fontSize: 13)),
                    subtitle: Text(l.serverDevicesSelfAddHint,
                        style: TextStyle(fontSize: 11, color: s.textSecondary)),
                    onChanged: _busy.contains('settings')
                        ? null
                        : (v) => _setting('devices.selfAdd', v),
                  ),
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
        if (_list?.selfAdd != false)
          TextButton(
              onPressed: () async {
                await showAddDeviceDialog(context, widget.app, account: _a);
                if (mounted) await _load();
              },
              child: Text(l.serversAddDevice)),
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}
