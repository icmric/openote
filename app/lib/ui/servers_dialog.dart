/// **Servers**: the servers this device has joined, from Settings ▸
/// Connections (style guide §7j; docs/server/15 B1, B2).
///
/// Each one with its name, address and what this device is there, and two
/// actions: **Add a device**, a 15-minute code for the person's next device,
/// and **Forget**, which signs this device out and keeps every notebook here
/// as an ordinary notebook. Nothing in either is guessed: the code is what the
/// server answers, and Forget says exactly what it does before it does it.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/server_account.dart';
import '../sync/server_bridge.dart' show ServerLinkState;
import '../sync/server_client.dart' show ServerProblem;
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show serverProblemText, showJoinServerDialog;
import 'onote_dialog.dart';
import 'change_address_dialog.dart';
import 'server_window.dart' show showServerWindow;
import 'setup_server_dialog.dart' show showSetupServerDialog;
import 'sync_dot.dart';
import 'toast.dart';

Future<void> showServersDialog(BuildContext context, AppState app) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ServersDialog(app: app),
    );

/// The address as people type it: no `https://`.
String shownAddress(String origin) =>
    origin.replaceFirst(RegExp(r'^https?://'), '');

/// What this person is on [a]'s server, in that kind of server's words, or
/// null before this device has signed in there.
String? serverRoleName(L l, ServerAccount a) => switch ((a.kind, a.role)) {
      (_, null) => null,
      ('personal', 'admin') => l.serverRoleOwner,
      ('personal', _) => l.serverRoleGuest,
      (_, 'admin') => l.serverRoleAdmin,
      (_, 'lead') => l.serverRoleLead,
      _ => l.serverRoleMember,
    };

/// Forget [account] on this device, after asking. True when it was forgotten.
Future<bool> forgetServer(
    BuildContext context, AppState app, ServerAccount account) async {
  final l = L.of(context);
  final m = ScaffoldMessenger.maybeOf(context);
  final name =
      account.orgName.isEmpty ? shownAddress(account.origin) : account.orgName;
  final ok = await confirmAction(context,
      title: l.serversForgetTitle(name),
      body: l.serversForgetBody,
      confirm: l.serversForget,
      danger: true);
  if (!ok) return false;
  await app.forgetServer(account);
  m?.showToast(SnackBar(content: Text(l.serversForgotten(name))));
  return true;
}

class ServersDialog extends StatefulWidget {
  const ServersDialog({super.key, required this.app});
  final AppState app;

  @override
  State<ServersDialog> createState() => _ServersDialogState();
}

class _ServersDialogState extends State<ServersDialog> {
  @override
  void initState() {
    super.initState();
    // Sign in to each joined server once, quietly, so an admin's actions
    // show for a server this device joined before roles were kept.
    for (final a in widget.app.serverAccounts()) {
      if (a.state != JoinState.approved || a.role != null) continue;
      a.ensureSession().then((_) {
        if (mounted) setState(() {});
      }, onError: (Object _) {});
    }
  }

  String _kindName(L l, String kind) => switch (kind) {
        'personal' => l.serverKindJustMe,
        _ => l.serverKindOrganisation,
      };

  Widget _server(ServerAccount a) {
    final l = L.of(context);
    final s = context.surfaces;
    final joined = a.state == JoinState.approved;
    final line = [
      shownAddress(a.origin),
      _kindName(l, a.kind),
      if (joined && a.name.isNotEmpty) l.serversJoinedAs(a.name),
      if (joined && serverRoleName(l, a) != null) serverRoleName(l, a)!,
    ].join(' · ');
    // Said plainly, with the same dot as the notebook list (mockup A7). Only
    // the open notebook keeps a connection, so a server none of whose
    // notebooks is open says when it syncs instead of guessing.
    final link = widget.app.serverAccountLinkState(a);
    final (SyncState dot, String status) = a.state == JoinState.pending
        ? (SyncState.connecting, l.serverWaiting)
        : switch (link) {
            ServerLinkState.connected => (SyncState.synced, l.serversConnected),
            ServerLinkState.connecting => (
                SyncState.connecting,
                l.serverConnecting
              ),
            ServerLinkState.offline || ServerLinkState.stopped => (
                SyncState.serverTrouble,
                l.serverNotConnected
              ),
            _ => (SyncState.local, l.serversWhenOpen),
          };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: s.chrome2,
        border: Border.all(color: s.border),
        borderRadius: BorderRadius.circular(8),
      ),
      child: LayoutBuilder(builder: (context, box) {
        // On a phone the three buttons do not fit beside the words: they go
        // on a row of their own beneath.
        final narrow = box.maxWidth < 440;
        final buttons = <Widget>[
          if (joined)
            Tooltip(
              message: l.serverOpenTip,
              child: OutlinedButton(
                  onPressed: () => showServerWindow(context, widget.app, a),
                  child: Text(l.commonOpen)),
            ),
          TextButton(
              onPressed: () async {
                if (await forgetServer(context, widget.app, a) && mounted) {
                  setState(() {});
                }
              },
              child: Text(l.serversForget)),
        ];
        final words = Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(a.orgName.isEmpty ? shownAddress(a.origin) : a.orgName,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text(line, style: TextStyle(fontSize: 11, color: s.textSecondary)),
            const SizedBox(height: 4),
            Row(children: [
              SyncStateDot(state: dot),
              const SizedBox(width: 6),
              Expanded(
                child: Text(status,
                    style: TextStyle(fontSize: 11, color: s.textSecondary)),
              ),
            ]),
            if (joined)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                    onPressed: () async {
                      if (await showChangeAddressDialog(
                              context, widget.app, a) &&
                          mounted) {
                        setState(() {});
                      }
                    },
                    child: Text(l.serversChangeAddress)),
              ),
          ]),
        );
        final icon = Icon(Icons.dns_outlined,
            size: OnoteIcon.md, color: s.textSecondary);
        if (narrow) {
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(children: [icon, const SizedBox(width: 10), words]),
                const SizedBox(height: 6),
                Wrap(spacing: 4, runSpacing: 4, children: buttons),
              ]);
        }
        return Row(children: [
          icon,
          const SizedBox(width: 10),
          words,
          for (final b in buttons) ...[const SizedBox(width: 4), b],
        ]);
      }),
    );
  }

  /// No server yet: say so, and offer the two ways to get one right here
  /// rather than naming a menu to find them in.
  Widget _empty(L l) {
    final s = context.surfaces;
    final app = widget.app;
    void then(Future<void> Function(BuildContext) open) {
      final nav = Navigator.of(context);
      nav.pop();
      open(nav.context);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 20),
      decoration: BoxDecoration(
        color: s.chrome2,
        border: Border.all(color: s.border),
        borderRadius: OnoteRadius.mdAll,
      ),
      child: Column(children: [
        Icon(Icons.dns_outlined, size: 28, color: s.textSecondary),
        const SizedBox(height: 10),
        Text(l.serversEmptyTitle,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
        const SizedBox(height: 4),
        Text(l.serversEmptyBody,
            textAlign: TextAlign.center,
            style:
                TextStyle(fontSize: 13, height: 1.45, color: s.textSecondary)),
        const SizedBox(height: 16),
        Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                  onPressed: () => then((c) => showJoinServerDialog(c, app)),
                  icon: const Icon(Icons.vpn_key_outlined, size: OnoteIcon.sm),
                  label: Text(l.serverJoinTitle)),
              OutlinedButton.icon(
                  onPressed: () => then((c) => showSetupServerDialog(c, app)),
                  icon: const Icon(Icons.dns_outlined, size: OnoteIcon.sm),
                  label: Text(l.serverSetupTitle)),
            ]),
        const SizedBox(height: 8),
        TextButton.icon(
            onPressed: () =>
                then((c) => showSetupServerDialog(c, app, finish: true)),
            icon: const Icon(Icons.key_outlined, size: OnoteIcon.sm),
            label: Text(l.serverFinishTitle)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final servers = widget.app.serverAccounts()
      ..sort((a, b) => a.orgName.compareTo(b.orgName));
    return AlertDialog(
      title: Text(l.settingsServers),
      content: SizedBox(
        width: 520,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children:
                servers.isEmpty ? [_empty(l)] : servers.map(_server).toList(),
          ),
        ),
      ),
      actions: [
        if (servers.isNotEmpty)
          TextButton.icon(
              onPressed: () {
                final nav = Navigator.of(context);
                nav.pop();
                showSetupServerDialog(nav.context, widget.app, finish: true);
              },
              icon: const Icon(Icons.key_outlined, size: OnoteIcon.sm),
              label: Text(l.serverFinishTitle)),
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}

/// **Add a device** (mockup A8): the address and a one-time code, large, for
/// the person's next device. Asked of the server when the dialog opens.
typedef DeviceCode = ({String code, DateTime? expires, String? replaces});

class AddDeviceDialog extends StatefulWidget {
  const AddDeviceDialog(
      {super.key,
      required this.origin,
      required this.ask,
      this.signIn,
      this.debugCode});

  /// The sign-in the server offers (`google` or `microsoft`), when it does:
  /// the new device can use it instead of the code. One way to add a device,
  /// so it is said here and not in a second place.
  final String? signIn;

  /// The server's address.
  final String origin;

  /// Asks the server for the code ([ServerAccount.addDeviceCode]).
  final Future<DeviceCode> Function() ask;

  /// For the screenshots and tests: show this instead of asking the server.
  final DeviceCode? debugCode;

  @override
  State<AddDeviceDialog> createState() => _AddDeviceDialogState();
}

class _AddDeviceDialogState extends State<AddDeviceDialog> {
  DeviceCode? _made;
  String? _error;

  @override
  void initState() {
    super.initState();
    _made = widget.debugCode;
    if (_made == null) _ask();
  }

  Future<void> _ask() async {
    try {
      final c = await widget.ask();
      if (mounted) setState(() => _made = c);
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final made = _made;
    final small = TextStyle(fontSize: 12, height: 1.4, color: s.textSecondary);
    return AlertDialog(
      title: Text(l.serversAddDevice),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(l.addDeviceBody,
                  style: TextStyle(
                      fontSize: 13, height: 1.45, color: s.textSecondary)),
            ),
            const SizedBox(height: 16),
            if (made == null && _error == null)
              const Padding(
                padding: EdgeInsets.all(16),
                child: SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2)),
              ),
            if (made != null) ...[
              SelectableText(shownAddress(widget.origin),
                  textAlign: TextAlign.center,
                  style: OnoteType.mono.copyWith(fontSize: 16)),
              const SizedBox(height: 4),
              SelectableText(made.code,
                  textAlign: TextAlign.center,
                  style: OnoteType.mono.copyWith(
                      fontSize: 34,
                      letterSpacing: 3,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text(l.addDeviceExpiry,
                  textAlign: TextAlign.center, style: small),
              if (made.replaces != null) ...[
                const SizedBox(height: 4),
                Text(l.addDeviceReplaces(made.replaces!),
                    textAlign: TextAlign.center, style: small),
              ],
            ],
            if (widget.signIn != null) ...[
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    l.addDeviceAccount(widget.signIn == 'microsoft'
                        ? l.serverSignInMicrosoft
                        : l.serverSignInGoogle),
                    style: small),
              ),
            ],
            if (_error != null)
              Text(_error!,
                  style: const TextStyle(
                      fontSize: 12, height: 1.4, color: OnoteColors.danger)),
          ],
        ),
      ),
      actions: [
        FilledButton(
            onPressed: () => Navigator.pop(context), child: Text(l.commonDone)),
      ],
    );
  }
}
