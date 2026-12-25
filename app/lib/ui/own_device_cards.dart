/// **The person's own devices, in the corner** (style guide §7j-4, §7f-2):
/// one asks to join a server, one is on a server this one is not, one was
/// added, or this one joined a server. The same card as a reminder's.
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../state/own_devices_state.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../theme/tokens.dart';
import 'device_line.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'your_devices_dialog.dart' show removeOwnDevice;

/// The cards there are, the ones someone is waiting on first.
List<Widget> ownDeviceCards(AppState app) {
  final own = app.ownDevices;
  return [
    for (final a in own.asks()) _AskCard(app, a, key: ValueKey(a.id)),
    for (final n in own.notes()) _NoteCard(app, n, key: ValueKey(n.id)),
    for (final o in own.offers()) _OfferCard(app, o, key: ValueKey(o.org)),
  ];
}

class _Card extends StatelessWidget {
  const _Card(
      {required this.icon,
      required this.title,
      required this.lines,
      required this.primary,
      this.quiet,
      this.onClose,
      this.error});
  final IconData icon;
  final String title;
  final List<String> lines;
  final Widget primary;
  final Widget? quiet;
  final VoidCallback? onClose;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Material(
      color: s.raised,
      elevation: 6,
      shadowColor: Colors.black.withValues(alpha: .28),
      borderRadius: OnoteRadius.lgAll,
      child: Container(
        padding: const EdgeInsets.all(OnoteSpace.x5),
        decoration: BoxDecoration(
          borderRadius: OnoteRadius.lgAll,
          border: Border.all(color: s.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icon,
                  size: OnoteIcon.md,
                  color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: OnoteSpace.x4),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(title,
                        style:
                            OnoteType.uiStrong.copyWith(color: s.textPrimary),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis),
                    for (final t in lines) ...[
                      const SizedBox(height: OnoteSpace.x1),
                      Text(t,
                          style: OnoteType.small
                              .copyWith(color: s.textSecondary)),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: OnoteSpace.x1),
                      Text(error!,
                          style: OnoteType.small
                              .copyWith(color: context.surfaces.danger)),
                    ],
                  ],
                ),
              ),
              if (onClose != null)
                IconButton(
                  icon: const Icon(Icons.close, size: OnoteIcon.sm),
                  tooltip: L.of(context).alertDismiss,
                  visualDensity: VisualDensity.compact,
                  onPressed: onClose,
                ),
            ]),
            const SizedBox(height: OnoteSpace.x3),
            Row(children: [
              primary,
              const Spacer(),
              if (quiet != null) quiet!,
            ]),
          ],
        ),
      ),
    );
  }
}

/// **Let “Study desktop” join “Riverside”?** It stays until answered: the
/// other device is waiting on it.
class _AskCard extends StatefulWidget {
  const _AskCard(this.app, this.ask, {super.key});
  final AppState app;
  final DeviceAsk ask;

  @override
  State<_AskCard> createState() => _AskCardState();
}

class _AskCardState extends State<_AskCard> {
  bool _busy = false;
  String? _error;

  Future<void> _answer(bool yes) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final code = await widget.app.ownDevices.answer(widget.ask.id, yes);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (code != null && code != 'replaces' && code != 'unasked') {
        _error = serverProblemText(L.of(context), ServerProblem(code));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final a = widget.ask;
    return _Card(
      icon: Icons.devices_outlined,
      title: l.ownAskTitle(a.device, OwnDevicesState.nameOf(a.account)),
      lines: [
        l.ownAskBody(a.account.name),
        if (a.unasked.isNotEmpty) l.ownAskAway(a.unasked.join(', ')),
        if (a.replaces case final r?) l.ownAskReplaces(r.label),
      ],
      error: _error,
      primary: FilledButton(
          onPressed: _busy ? null : () => _answer(true),
          child: Text(l.ownAllow)),
      quiet: TextButton(
          onPressed: _busy ? null : () => _answer(false),
          child: Text(l.joinAskNotNow)),
    );
  }
}

class _OfferCard extends StatelessWidget {
  const _OfferCard(this.app, this.offer, {super.key});
  final AppState app;
  final OtherServer offer;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final own = app.ownDevices;
    return _Card(
      icon: Icons.dns_outlined,
      title: l.ownOfferTitle(offer.on.join(', '), offer.name),
      lines: [l.ownOfferBody],
      primary: FilledButton(
          onPressed: () => unawaited(own.want(offer.org).catchError((Object e) {
                debugPrint('[openote/devices] $e');
              })),
          child: Text(l.serverJoinButton)),
      quiet: TextButton(
          onPressed: () => own.dismiss(offer.org), child: Text(l.joinAskNotNow)),
    );
  }
}

class _NoteCard extends StatelessWidget {
  const _NoteCard(this.app, this.note, {super.key});
  final AppState app;
  final DeviceNote note;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final own = app.ownDevices;
    void close() => own.closeNote(note.id);
    final device = note.link == null
        ? null
        : own.entries().where((e) => e.own?.id == note.link).firstOrNull;
    if (note.kind == 'joined') {
      return _Card(
        icon: Icons.check_circle_outline,
        title: l.ownJoinedTitle(note.name),
        lines: const [],
        primary: OutlinedButton(onPressed: close, child: Text(l.commonOk)),
      );
    }
    return _Card(
      icon: deviceIcon(device?.platform),
      title: l.ownAddedTitle(note.name),
      lines: [l.ownAddedBody],
      onClose: close,
      primary: OutlinedButton(onPressed: close, child: Text(l.commonOk)),
      quiet: device == null
          ? null
          : TextButton(
              onPressed: () async {
                await removeOwnDevice(context, app, device);
                if (own.list.byLink(note.link!) == null) close();
              },
              child: Text(l.addDeviceNotMine)),
    );
  }
}
