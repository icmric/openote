/// **Servers**: the servers this device has joined, from Settings ▸
/// Connections (style guide §7j; docs/server/15 B1, B2).
///
/// Each one with its name, address and what this device is there, and
/// **Forget**, which signs this device out and keeps every notebook here as an
/// ordinary notebook, and says exactly what it does before it does it.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../sync/pending_server.dart';
import '../sync/server_account.dart';
import '../sync/server_bridge.dart' show ServerLinkState;
import '../theme/tokens.dart';
import 'join_server_dialog.dart' show showJoinServerDialog;
import 'onote_dialog.dart';
import 'change_address_dialog.dart';
import 'server_window.dart' show showServerWindow;
import 'recover_server_dialog.dart' show showRecoverServerDialog;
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

/// What went wrong while joining or setting up a server. When the address now
/// answers as another organisation, the old one, which a redeploy replaced, can
/// be forgotten from here (docs/server/15 B1). Nothing when [error] is null.
class ServerErrorNote extends StatelessWidget {
  const ServerErrorNote(
      {super.key,
      required this.app,
      required this.error,
      required this.code,
      required this.address,
      required this.busy,
      required this.onForgot});

  final AppState app;
  final String? error;

  /// The server's own name for the problem, such as `wrong_server`.
  final String? code;
  final String address;
  final bool busy;
  final VoidCallback onForgot;

  @override
  Widget build(BuildContext context) {
    final error = this.error;
    if (error == null) return const SizedBox.shrink();
    final old = code == 'wrong_server' ? app.serverAccountAt(address) : null;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(error, style: OnoteType.small.danger(context)),
        if (old != null)
          TextButton(
              onPressed: busy
                  ? null
                  : () async {
                      if (await forgetServer(context, app, old) &&
                          context.mounted) {
                        onForgot();
                      }
                    },
              child: Text(L.of(context).serversForgetOld)),
      ]),
    );
  }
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
        'personal' => l.serverKindPersonal,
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
        borderRadius: OnoteRadius.lgAll,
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
                style: OnoteType.uiStrong),
            Text(line, style:
                OnoteType.caption.copyWith(color: s.textSecondary)),
            const SizedBox(height: 4),
            Row(children: [
              SyncStateDot(state: dot),
              const SizedBox(width: 6),
              Expanded(
                child: Text(status,
                    style: OnoteType.caption.copyWith(color: s.textSecondary)),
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

  /// A setup that stopped part way: kept on this device, and carried on from
  /// where it stopped with one press.
  Widget _notFinished(PendingServer p) {
    final l = L.of(context);
    final s = context.surfaces;
    final nav = Navigator.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: s.chrome2,
        border: Border.all(color: s.border),
        borderRadius: OnoteRadius.lgAll,
      ),
      child: LayoutBuilder(builder: (context, box) {
        final narrow = box.maxWidth < 440;
        final buttons = <Widget>[
          OutlinedButton(
              onPressed: () {
                nav.pop();
                showSetupServerDialog(nav.context, widget.app, resume: p);
              },
              child: Text(l.serverContinue)),
          TextButton(
              onPressed: () => _removeNotFinished(p),
              child: Text(l.serverNotFinishedRemove)),
        ];
        final words = Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.serverName,
                overflow: TextOverflow.ellipsis, style: OnoteType.uiStrong),
            Text(
                [
                  l.serverNotFinished,
                  if (p.origin != null) shownAddress(p.origin!),
                ].join(' · '),
                style: OnoteType.caption.copyWith(color: s.textSecondary)),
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

  /// Takes it off the list only; anything made in the hosting account stays.
  Future<void> _removeNotFinished(PendingServer p) async {
    final l = L.of(context);
    final ok = await showOnoteDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(l.serverNotFinishedRemoveTitle),
        content: Text(l.serverNotFinishedRemoveBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(l.commonCancel)),
          OutlinedButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(l.serverNotFinishedRemove)),
        ],
      ),
    );
    if (ok == true) {
      await widget.app.removePendingServer(p.id);
      if (mounted) setState(() {});
    }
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
            style: OnoteType.uiStrong),
        const SizedBox(height: 4),
        Text(l.serversEmptyBody,
            textAlign: TextAlign.center,
            style: OnoteType.ui.copyWith(height: 1.45, color: s.textSecondary)),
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
        const SizedBox(height: 8),
        Wrap(spacing: 4, alignment: WrapAlignment.center, children: [
          TextButton.icon(
              onPressed: () =>
                  then((c) => showSetupServerDialog(c, app, finish: true)),
              icon: const Icon(Icons.key_outlined, size: OnoteIcon.sm),
              label: Text(l.serverFinishTitle)),
          TextButton.icon(
              onPressed: () => then((c) => showRecoverServerDialog(c, app)),
              icon: const Icon(Icons.restore, size: OnoteIcon.sm),
              label: Text(l.serverRecoverUse)),
        ]),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final servers = widget.app.serverAccounts()
      ..sort((a, b) => a.orgName.compareTo(b.orgName));
    final pending = widget.app.pendingServers();
    return AlertDialog(
      title: Text(l.settingsServers),
      content: DialogBody(
        width: 520,
        stretch: true,
        children: [
          ...pending.map(_notFinished),
          if (servers.isEmpty && pending.isEmpty)
            _empty(l)
          else
            ...servers.map(_server),
        ],
      ),
      actions: [
        if (servers.isNotEmpty || pending.isNotEmpty)
          TextButton.icon(
              onPressed: () {
                final nav = Navigator.of(context);
                nav.pop();
                showRecoverServerDialog(nav.context, widget.app);
              },
              icon: const Icon(Icons.restore, size: OnoteIcon.sm),
              label: Text(l.serverRecoverUse)),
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
