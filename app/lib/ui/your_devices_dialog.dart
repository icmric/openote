/// **Your devices**, from Settings ▸ Connections (style guide §7j-4;
/// docs/server/28): every device that is the person's own and the servers each
/// is on, **Add device**, **Remove device**, and the servers their other
/// devices are on that this one could join.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../l10n/planner_words.dart' show dateIn;
import '../state/app_state.dart';
import '../state/own_devices_state.dart';
import '../sync/server_account.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'add_device_dialog.dart';
import 'device_line.dart';
import 'onote_dialog.dart';
import 'server_calls.dart';
import 'servers_dialog.dart' show showServersDialog;

Future<void> showYourDevicesDialog(BuildContext context, AppState app) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => YourDevicesDialog(app: app),
    );

class YourDevicesDialog extends StatefulWidget {
  const YourDevicesDialog({super.key, required this.app});
  final AppState app;

  @override
  State<YourDevicesDialog> createState() => _YourDevicesDialogState();
}

class _YourDevicesDialogState extends State<YourDevicesDialog>
    with ServerCalls {
  OwnDevicesState get _own => widget.app.ownDevices;

  @override
  void initState() {
    super.initState();
    unawaited(_own.refresh());
    _own.poke();
  }

  Future<void> _want(String org) => run(() => _own.want(org));

  /// Signs a device out of one server and leaves it on the others.
  Future<void> _signOut(DeviceEntry d, ServerAccount a) async {
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.yourDevicesSignOutTitle(d.name, OwnDevicesState.nameOf(a)),
        body: l.serverSignOutBody,
        confirm: l.serverSignOut);
    if (!ok || !mounted) return;
    await run(() async {
      if (!await _own.signOutOf(d, a)) throw ServerProblem('offline');
    });
  }

  Widget _device(DeviceEntry d) {
    final l = L.of(context);
    final servers = d.servers.values.toList()..sort();
    final own = d.own;
    return DialogRow(d.name,
      icon: deviceIcon(d.platform),
      lines: [
        if (d.here) l.serverThisDevice,
        [
          if (d.platform == 'web') l.deviceBrowser,
          ...servers,
          if (d.addedBy != null) l.yourDevicesAddedBy(d.addedBy!),
          if (d.lastSeen != null) l.serverLastSeen(dateIn(l, d.lastSeen!)),
        ].join(' · '),
      ],
      actions: [
        if (!d.here)
          MenuAnchor(
              menuChildren: [
                if (own != null)
                  for (final a in _own.canOffer(own))
                    MenuItemButton(
                      leadingIcon: const Icon(Icons.add, size: OnoteIcon.sm),
                      onPressed: _own.isOffered(own, a.org)
                          ? null
                          : () => _own.offer(own, a),
                      child:
                          Text(l.yourDevicesAddTo(OwnDevicesState.nameOf(a))),
                    ),
                for (final a in _own.canSignOutOf(d))
                  MenuItemButton(
                    leadingIcon: const Icon(Icons.logout, size: OnoteIcon.sm),
                    onPressed: isBusy() ? null : () => _signOut(d, a),
                    child: Text(
                        l.yourDevicesSignOut(OwnDevicesState.nameOf(a))),
                  ),
                MenuItemButton(
                  leadingIcon: Icon(Icons.phonelink_erase_outlined,
                      size: OnoteIcon.sm, color: context.surfaces.danger),
                  onPressed: () => removeOwnDevice(context, widget.app, d),
                  child: Text(l.yourDevicesRemove,
                      style: TextStyle(color: context.surfaces.danger)),
                ),
              ],
              builder: (context, menu, _) => IconButton(
                icon: const Icon(Icons.more_vert, size: OnoteIcon.md),
                tooltip: l.yourDevicesMenu(d.name),
                visualDensity: VisualDensity.compact,
                onPressed: () => menu.isOpen ? menu.close() : menu.open(),
              ),
            ),
      ],
    );
  }

  Widget _other(OtherServer o) {
    final l = L.of(context);
    final on = o.on.join(', ');
    return DialogRow(o.name,
      icon: Icons.dns_outlined,
      lines: [
        switch (o.state) {
          null => l.yourDevicesOn(on),
          WantState.asked => l.yourDevicesAllow(on),
          WantState.joining => l.yourDevicesJoining,
          WantState.refused => l.yourDevicesRefused,
          WantState.off => l.yourDevicesOff,
          WantState.notThere => l.yourDevicesNotThere,
          WantState.signedOut => l.yourDevicesSignedOut,
          WantState.failed => l.yourDevicesFailed,
        }
      ],
      actions: [
        if (o.state == WantState.asked)
          TextButton(
              onPressed: () => _own.cancelWant(o.org),
              child: Text(l.commonCancel))
        else if (o.state != WantState.joining)
          OutlinedButton(
              onPressed: () => _want(o.org),
              child: Text(o.state == null ? l.serverJoinButton : l.cfTryAgain)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: _own, builder: (context, _) => _build(context));

  Widget _build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final others = _own.otherServers();
    final elsewhere = _own.asSomeoneElse();
    final accounts = widget.app.serverAccounts();
    final any = accounts.any((a) => a.state == JoinState.approved);
    return AlertDialog(
      title: Text(l.serverYourDevices),
      content: DialogBody(
        width: 520,
        stretch: true,
        children: [
          for (final d in _own.entries()) _device(d),
          if (!any) ...[
            const SizedBox(height: 8),
            Text(l.yourDevicesEmpty,
                style: TextStyle(
                    fontSize: 13, height: 1.45, color: s.textSecondary)),
          ],
          if (others.isNotEmpty || elsewhere.isNotEmpty)
            DialogHeading(l.yourDevicesAlso),
          for (final o in others) _other(o),
          for (final a in accounts)
            if (elsewhere.contains(a.org))
              DialogRow(OwnDevicesState.nameOf(a),
                  icon: Icons.dns_outlined,
                  lines: [l.yourDevicesElse(a.name)]),
          if (error != null) DialogError(error!),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerLeft,
            child: any
                ? FilledButton.tonalIcon(
                    onPressed: () =>
                        showAddDeviceDialog(context, widget.app),
                    icon: const Icon(Icons.add, size: OnoteIcon.sm),
                    label: Text(l.serversAddDevice))
                : OutlinedButton.icon(
                    onPressed: () {
                      final nav = Navigator.of(context);
                      nav.pop();
                      showServersDialog(nav.context, widget.app);
                    },
                    icon:
                        const Icon(Icons.dns_outlined, size: OnoteIcon.sm),
                    label: Text(l.settingsServers)),
          ),
        ],
      ),
      actions: [
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}

/// **Remove device**: asks, does it on every server, and says how each went.
Future<void> removeOwnDevice(
    BuildContext context, AppState app, DeviceEntry d) async {
  final also = await showOnoteDialog<List<DeviceEntry>>(
      context: context,
      builder: (_) =>
          RemoveDeviceDialog(d, added: app.ownDevices.addedByIt(d)));
  if (also == null || !context.mounted) return;
  await showOnoteDialog<void>(
      context: context,
      builder: (_) => RemovedDeviceDialog(
          name: d.name,
          servers: {
            ...d.servers,
            for (final x in also) ...x.servers,
            for (final a in app.serverAccounts())
              a.org: OwnDevicesState.nameOf(a),
          },
          remove: () async {
            final all = <String, SignedOut>{};
            for (final x in [d, ...also]) {
              for (final r in (await app.ownDevices.remove(x)).entries) {
                // The worst of them is what is said.
                final was = all[r.key];
                if (was == null || was == SignedOut.yes) all[r.key] = r.value;
              }
            }
            return all;
          }));
}

@visibleForTesting
class RemoveDeviceDialog extends StatefulWidget {
  const RemoveDeviceDialog(this.device, {super.key, this.added = const []});
  final DeviceEntry device;
  final List<DeviceEntry> added;

  @override
  State<RemoveDeviceDialog> createState() => _RemoveDeviceDialogState();
}

class _RemoveDeviceDialogState extends State<RemoveDeviceDialog> {
  final _also = <String>{};

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final d = widget.device;
    final servers = (d.servers.values.toList()..sort()).join(', ');
    return AlertDialog(
      title: Text(l.yourDevicesRemoveTitle(d.name)),
      content: DialogBody(
        width: 440,
        children: [
          if (servers.isNotEmpty)
            Text(l.yourDevicesRemoveBody(servers),
                style: const TextStyle(fontSize: 13, height: 1.45)),
          if (widget.added.isNotEmpty) const SizedBox(height: 8),
          for (final x in widget.added)
            CheckboxListTile(
              value: _also.contains(x.device),
              dense: true,
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              title: Text(l.yourDevicesRemoveAlso(x.name),
                  style: const TextStyle(fontSize: 13)),
              onChanged: (v) => setState(() => v == true
                  ? _also.add(x.device)
                  : _also.remove(x.device)),
            ),
          const SizedBox(height: 12),
          Text(l.yourDevicesRemoveNotes,
              style: TextStyle(
                  fontSize: 13, height: 1.45, color: s.textSecondary)),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
        FilledButton(
            style:
                FilledButton.styleFrom(backgroundColor: OnoteColors.danger),
            onPressed: () => Navigator.pop(context, [
                  for (final x in widget.added)
                    if (_also.contains(x.device)) x
                ]),
            child: Text(l.shareRemove)),
      ],
    );
  }
}

@visibleForTesting
class RemovedDeviceDialog extends StatefulWidget {
  const RemovedDeviceDialog(
      {super.key,
      required this.name,
      required this.servers,
      required this.remove});
  final String name;
  final Map<String, String> servers;
  final Future<Map<String, SignedOut>> Function() remove;

  @override
  State<RemovedDeviceDialog> createState() => _RemovedDeviceDialogState();
}

class _RemovedDeviceDialogState extends State<RemovedDeviceDialog> {
  Map<String, SignedOut>? _how;

  @override
  void initState() {
    super.initState();
    widget.remove().then((r) {
      if (mounted) setState(() => _how = r);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final how = _how;
    return AlertDialog(
      title: Text(how == null
          ? l.yourDevicesRemove
          : l.yourDevicesRemoved(widget.name)),
      content: DialogBody(
        width: 440,
        children: [
          if (how == null)
            const Padding(
              padding: EdgeInsets.all(16),
              child: WorkingRing(),
            )
          else
            for (final r in how.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  r.value == SignedOut.yes
                      ? Icon(Icons.check_circle,
                          size: OnoteIcon.md, color: context.surfaces.success)
                      : const Icon(Icons.error_outline,
                          size: OnoteIcon.md, color: OnoteColors.warning),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.servers[r.key] ?? '',
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                          Text(
                              switch (r.value) {
                                SignedOut.yes => l.yourDevicesOut,
                                SignedOut.away => l.yourDevicesAway,
                                SignedOut.notHere => l.yourDevicesNotHere,
                              },
                              style: TextStyle(
                                  fontSize: 11, color: s.textSecondary)),
                        ]),
                  ),
                ]),
              ),
        ],
      ),
      actions: [
        FilledButton(
            onPressed: how == null ? null : () => Navigator.pop(context),
            child: Text(l.commonDone)),
      ],
    );
  }
}
