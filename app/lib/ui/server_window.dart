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
import '../theme/tokens.dart';
import '../state/own_devices_state.dart' show OwnDevicesState;
import 'compact_choice.dart';
import 'onote_dialog.dart';
import 'server_activity_dialog.dart';
import 'server_calls.dart';
import 'server_notebooks.dart';
import 'server_people_dialog.dart' show showServerPeopleDialog;
import 'server_signin_dialog.dart' show showServerSignInDialog;
import 'server_backups_dialog.dart' show ArchiveCopies, showServerBackupsDialog;
import 'server_updates_dialog.dart' show showServerUpdatesDialog;
import 'setup_server_dialog.dart' show showSetupServerDialog;
import 'servers_dialog.dart' show serverRoleName, shownAddress;
import 'your_devices_dialog.dart' show showYourDevicesDialog;

Future<void> showServerWindow(
        BuildContext context, AppState app, ServerAccount account) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServerWindow(app: app, account: account),
    );

/// What the window shows, read from the server.
@visibleForTesting
class ServerListing {
  const ServerListing(
      {required this.mine,
      required this.toJoin,
      this.othersMayAdd,
      this.shareGb,
      this.devicesUsed = 0,
      this.maxDevices,
      this.maxEditable = false,
      this.selfAddSetting});
  final List<ServerNotebook> mine;
  final List<ServerNotebook> toJoin;

  /// How many devices this person uses here, and how many one person may (an
  /// admin can change that when [maxEditable]). A web browser is not counted.
  final int devicesUsed;
  final int? maxDevices;
  final bool maxEditable;

  /// Whether people may add their own devices, for an admin; null for others.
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

class _ServerWindowState extends State<ServerWindow>
    with ServerCalls {
  ServerListing? _list;

  /// The sign-in the server offers (`google` or `microsoft`), when it does:
  /// anyone then gets the Account sign-in button to link their own account.
  String? _signIn;

  ServerAccount get _a => widget.account;

  @override
  void initState() {
    super.initState();
    _list = widget.debugListing;
    if (_list == null) {
      run(_load);
      ServerAccount.signInProvider(_a.origin).then((p) {
        if (mounted) setState(() => _signIn = p);
      });
    }
  }

  Future<void> _load() async {
    final l = await _read();
    if (mounted) setState(() => _list = l);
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
    return ServerListing(
        mine: notebooks.mine,
        toJoin: notebooks.toJoin,
        othersMayAdd: othersMayAdd,
        shareGb: shareGb,
        devicesUsed: (mineDevices['items'] as List? ?? const [])
            .where((d) => d is Map && d['platform'] != 'web')
            .length,
        maxDevices: mineDevices['max'] as int?,
        maxEditable: _a.isAdmin,
        selfAddSetting: selfAddSetting);
  }

  /// Does something here, then shows how things stand after it.
  Future<void> _act(String key, Future<void> Function() work) =>
      run(key: key, () async {
        await work();
        await _load();
      });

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

  Widget _row(ServerNotebook n) => ServerNotebookRow(n,
      onGet: isBusy(n.id)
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
      content: DialogBody(
        width: 560,
        loading: list == null && error == null,
        error: error,
        children: [
          if (list != null) ...[
            DialogHeading(l.serverNotebooksHere),
            if (list.mine.isEmpty)
              Text(l.serverNoNotebooks,
                  style: TextStyle(fontSize: 12, color: s.textSecondary)),
            ...list.mine.map(_row),
            if (list.toJoin.isNotEmpty) ...[
              DialogHeading(l.serverNotebooksToJoin),
              ...list.toJoin.map(_row),
            ],
            DialogHeading(l.serverYourName),
            Row(children: [
              Expanded(
                  child: Text(_a.name.isEmpty ? '–' : _a.name,
                      style: const TextStyle(fontSize: 13))),
              TextButton(
                  onPressed: isBusy('name') ? null : _renameMe,
                  child: Text(l.navMenuRename)),
            ]),
            DialogHeading(l.serverYourDevices),
            Row(children: [
              Expanded(
                child: list.maxDevices == null
                    ? const SizedBox.shrink()
                    : Text(
                        l.serverDevicesUsed(
                            list.devicesUsed, list.maxDevices!),
                        style: OnoteType.ui),
              ),
              if (list.maxDevices != null && list.maxEditable)
                Tooltip(
                  message: l.serverDevicesMaxTip,
                  child: compactChoice<int>(
                      context,
                      const [2, 3, 5, 10, 15, 20],
                      list.maxDevices!,
                      (v) => _setting('devices.max', v),
                      (v) => l.serverDevicesEach(v)),
                ),
              TextButton(
                  onPressed: () async {
                    await showYourDevicesDialog(context, widget.app);
                    if (mounted) await run(_load);
                  },
                  child: Text(l.commonOpen)),
            ]),
            if (OwnDevicesState.crossServer)
              DialogSwitch(
                title: l.yourDevicesHide,
                hint: l.yourDevicesHideHint,
                value: widget.app.ownDevices.isHidden(_a.org),
                onChanged: (v) => setState(
                    () => widget.app.ownDevices.setHidden(_a.org, v)),
              ),
            if (list.selfAddSetting != null)
              DialogSwitch(
                title: l.serverDevicesSelfAdd,
                hint: l.serverDevicesSelfAddHint,
                value: list.selfAddSetting!,
                onChanged: isBusy('settings')
                    ? null
                    : (v) => _setting('devices.selfAdd', v),
              ),
            if (list.othersMayAdd != null) ...[
              const SizedBox(height: 12),
              DialogSwitch(
                title: l.serverOthersMayAdd,
                hint: l.serverOthersMayAddHint,
                value: list.othersMayAdd!,
                onChanged: isBusy('settings')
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
        ],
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
                        updateName: workerNameOfAddress(_a.origin))),
                child: Text(l.serverUpdatesButton)),
          ),
        if (_a.isAdmin)
          Tooltip(
            message: l.serverBackupsTip,
            child: TextButton(
                onPressed: () => showServerBackupsDialog(context, _a,
                    copies: ArchiveCopies(
                        current: () => widget.app.archiveAuto(_a.org),
                        start: (folder) =>
                            widget.app.startArchiveCopies(_a, folder),
                        stop: () => widget.app.stopArchiveCopies(_a.org))),
                child: Text(l.serverBackupsHeading)),
          ),
        if (_a.isAdmin || _signIn != null)
          Tooltip(
            message: l.serverSignInButtonTip,
            child: TextButton(
                onPressed: () => showServerSignInDialog(context, _a),
                child: Text(l.serverSignInButton)),
          ),
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}
