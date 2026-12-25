/// **Add device** (style guide §7j-4; docs/server/28): the one window for
/// adding a device of the person's own, wherever it is opened from.
///
/// The code, then **Is this your device?** once a device has typed it, then
/// what else that device could be added to. On a server too old for this it
/// shows that server's own one-time code instead.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../state/own_devices_state.dart';
import '../sync/device_pairing.dart';
import '../sync/own_devices.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'compact_choice.dart';
import 'device_line.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';
import 'servers_dialog.dart' show shownAddress;

Future<void> showAddDeviceDialog(BuildContext context, AppState app,
        {ServerAccount? account}) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => AddDeviceDialog(app: app, account: account),
    );

/// For the screenshots and tests: a step, without asking any server.
typedef AddDeviceDebug = ({
  String code,
  bool waits,
  DeviceCard? found,
  bool done,
  String? signIn
});

class AddDeviceDialog extends StatefulWidget {
  const AddDeviceDialog(
      {super.key, required this.app, this.account, this.debug});
  final AppState app;

  /// The server the device is added on; chosen in the window when there are
  /// several and none was given.
  final ServerAccount? account;
  final AddDeviceDebug? debug;

  @override
  State<AddDeviceDialog> createState() => _AddDeviceDialogState();
}

class _AddDeviceDialogState extends State<AddDeviceDialog> {
  late final List<ServerAccount> _servers;
  ServerAccount? _a;
  DevicePairing? _pairing;

  /// The code shown, and who is signed out for the new device.
  String? _code;
  String? _replaces;

  /// Waiting for a device to type it. Not so for an older server's code,
  /// which the server takes by itself.
  bool _waits = false;
  NewDevice? _found;
  bool _done = false;
  bool _gone = false;
  bool _busy = false;
  String? _error;
  String? _signIn;

  OwnDevicesState get _own => widget.app.ownDevices;

  @override
  void initState() {
    super.initState();
    _servers = [
      for (final a in widget.app.serverAccounts())
        if (a.state == JoinState.approved) a
    ]..sort((a, b) => OwnDevicesState.nameOf(a)
        .toLowerCase()
        .compareTo(OwnDevicesState.nameOf(b).toLowerCase()));
    final open = widget.app.notebookId;
    _a = widget.account ??
        (open == null ? null : widget.app.serverAccountOf(open)) ??
        _servers.firstOrNull;
    final d = widget.debug;
    if (d != null) {
      _code = d.code;
      _waits = d.waits;
      _signIn = d.signIn;
      _done = d.done;
      final f = d.found;
      if (f != null) _found = (card: f, key: null);
    } else {
      unawaited(_start());
    }
  }

  @override
  void dispose() {
    if (!_done) unawaited(_pairing?.close());
    super.dispose();
  }

  Future<void> _start() async {
    final a = _a;
    if (a == null) return;
    unawaited(_pairing?.close());
    setState(() {
      _pairing = null;
      _code = null;
      _replaces = null;
      _waits = false;
      _gone = false;
      _error = null;
      _signIn = null;
    });
    unawaited(ServerAccount.signInProvider(a.origin).then((p) {
      if (mounted && _a == a) setState(() => _signIn = p);
    }));
    try {
      final DevicePairing p;
      try {
        p = await _own.open(a);
      } on ServerProblem catch (e) {
        if (e.code != 'not_found') rethrow;
        // An older server: its own code, which it knows and checks itself.
        final c = await a.addDeviceCode();
        if (mounted && _a == a) {
          setState(() {
            _code = c.code;
            _replaces = c.replaces;
          });
        }
        return;
      }
      if (!mounted || _a != a) return unawaited(p.close());
      setState(() {
        _pairing = p;
        _code = p.code.shown;
        _replaces = p.replaces?.label;
        _waits = true;
      });
      final found = await p.wait();
      if (!mounted || _pairing != p) return;
      setState(() {
        _found = found;
        _gone = found == null;
      });
    } on ServerProblem catch (e) {
      if (mounted && _a == a) {
        setState(() {
          _code = null;
          _error = serverProblemText(L.of(context), e);
        });
      }
    }
  }

  Future<void> _accept() async {
    final p = _pairing, f = _found;
    if (p == null || f == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await _own.accept(p, f);
      if (mounted) setState(() => _done = true);
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _danger(String text) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(text,
            style: const TextStyle(
                fontSize: 12, height: 1.4, color: OnoteColors.danger)),
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final a = _a;
    final found = _found;
    final prose = TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary);
    final small = TextStyle(fontSize: 12, height: 1.4, color: s.textSecondary);
    final server = a == null ? '' : OwnDevicesState.nameOf(a);

    Widget line({required bool solid}) => DeviceLine(
          (
            name: widget.app.thisDeviceName,
            platform: _own.platform,
            detail: l.serverThisDevice
          ),
          (
            name: found!.card.name,
            platform: found.card.platform,
            detail: solid ? l.yourDevice : platformName(found.card.platform)
          ),
          solid: solid,
        );

    final String title;
    final List<Widget> body, actions;
    if (_done) {
      title = l.addDeviceDone(found!.card.name);
      final own = _own.list.byLink(found.card.link);
      final more = own == null
          ? const <ServerAccount>[]
          : [
              for (final x in _servers)
                if (_own.isOffered(own, x.org) || _own.canOffer(own).contains(x))
                  x
            ];
      body = [
        line(solid: true),
        const SizedBox(height: 16),
        Text(l.addDeviceDoneBody(server), style: prose),
        if (more.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(l.addDeviceOthers,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: s.textSecondary)),
          const SizedBox(height: 4),
          for (final x in more)
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 40),
              child: Row(children: [
                Icon(Icons.dns_outlined,
                    size: OnoteIcon.md, color: s.textSecondary),
                const SizedBox(width: 10),
                Expanded(
                    child: Text(OwnDevicesState.nameOf(x),
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600))),
                if (_own.isOffered(own!, x.org))
                  Text(l.addDeviceOffered, style: small)
                else
                  OutlinedButton(
                      onPressed: () => setState(() => _own.offer(own, x)),
                      child: Text(l.planSubscribeButton)),
              ]),
            ),
        ],
      ];
      actions = [
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ];
    } else if (found != null) {
      title = l.addDeviceIsYours;
      body = [
        line(solid: false),
        const SizedBox(height: 16),
        Text(
            a?.isAdmin == true
                ? l.addDeviceActsAdmin(server)
                : l.addDeviceActs(server),
            style: const TextStyle(fontSize: 13, height: 1.45)),
        if (_replaces != null && (found.key != null || widget.debug != null)) ...[
          const SizedBox(height: 6),
          Text(l.addDeviceReplaces(_replaces!), style: small),
        ],
        const SizedBox(height: 12),
        ShieldNote(l.addDeviceAsked),
        if (_error != null) _danger(_error!),
      ];
      actions = [
        // Leaving this window says no: only the other button lets it in.
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(l.addDeviceNotMine)),
        FilledButton(
            onPressed: _busy ? null : _accept, child: Text(l.addDeviceMine)),
      ];
    } else {
      title = l.serversAddDevice;
      final code = _gone ? null : _code;
      body = [
        Text(_waits || _code == null ? l.addDeviceHow : l.addDeviceBody,
            style: prose),
        const SizedBox(height: 16),
        if (_servers.length > 1 && a != null)
          Center(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.dns_outlined,
                  size: OnoteIcon.sm, color: s.textSecondary),
              const SizedBox(width: 8),
              Flexible(
                child: compactChoice<String>(
                    context, [for (final x in _servers) x.org], a.org, (org) {
                  if (org == _a?.org) return;
                  _a = _servers.firstWhere((x) => x.org == org);
                  if (widget.debug == null) unawaited(_start());
                },
                    (org) => OwnDevicesState.nameOf(
                        _servers.firstWhere((x) => x.org == org))),
              ),
            ]),
          ),
        if (_servers.length > 1) const SizedBox(height: 10),
        if (code == null && _error == null && !_gone)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          ),
        if (code != null) ...[
          Center(
            child: SelectableText(a == null ? '' : shownAddress(a.origin),
                textAlign: TextAlign.center,
                style: OnoteType.mono.copyWith(fontSize: 16)),
          ),
          const SizedBox(height: 4),
          Center(
            child: SelectableText(code,
                textAlign: TextAlign.center,
                style: OnoteType.mono.copyWith(
                    fontSize: 34,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 6),
          Center(
              child: Text(l.addDeviceExpiry,
                  textAlign: TextAlign.center, style: small)),
          if (_replaces != null) ...[
            const SizedBox(height: 4),
            Text(l.addDeviceReplaces(_replaces!),
                textAlign: TextAlign.center, style: small),
          ],
          const SizedBox(height: 14),
          ShieldNote(l.addDeviceOnlyYours),
          if (_waits) ...[
            const SizedBox(height: 14),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2,
                      // Still for the screenshot.
                      value: widget.debug == null ? null : 0.7)),
              const SizedBox(width: 10),
              Flexible(child: Text(l.addDeviceWaiting, style: small)),
            ]),
          ],
          if (_signIn != null) ...[
            const SizedBox(height: 14),
            Text(
                l.addDeviceAccount(_signIn == 'microsoft'
                    ? l.serverSignInMicrosoft
                    : l.serverSignInGoogle),
                style: small),
          ],
        ],
        if (_gone) Text(l.addDeviceGone, style: small),
        if (_error != null) _danger(_error!),
      ];
      actions = _gone
          ? [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.commonCancel)),
              FilledButton(onPressed: _start, child: Text(l.shareNewCode)),
            ]
          : _waits || _code == null
              ? [
                  TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l.commonCancel)),
                ]
              : [
                  FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(l.commonDone)),
                ];
    }
    return AlertDialog(
      title: Text(title),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: body),
        ),
      ),
      actions: actions,
    );
  }
}

/// What a device runs, by its maker's own name.
String platformName(String? platform) => switch (platform) {
      'windows' => 'Windows', // stays-english: names of systems
      'macos' => 'macOS',
      'linux' => 'Linux', // stays-english: as above
      'android' => 'Android', // stays-english: as above
      'ios' => 'iOS',
      _ => '',
    };
