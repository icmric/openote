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
import 'corner_card.dart';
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
    return CornerCard(
      icon: Icons.devices_outlined,
      closable: false,
      title: l.ownAskTitle(a.device, OwnDevicesState.nameOf(a.account)),
      lines: [
        l.ownAskBody(a.account.name),
        if (a.unasked.isNotEmpty) l.ownAskAway(a.unasked.join(', ')),
        if (a.replaces case final r?) l.ownAskReplaces(r.label),
      ],
      error: _error,
      actions: [FilledButton(
          onPressed: _busy ? null : () => _answer(true),
          child: Text(l.ownAllow))],
      trailing: [TextButton(
          onPressed: _busy ? null : () => _answer(false),
          child: Text(l.joinAskNotNow))],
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
    return CornerCard(
      icon: Icons.dns_outlined,
      closable: false,
      title: l.ownOfferTitle(offer.on.join(', '), offer.name),
      lines: [l.ownOfferBody],
      actions: [FilledButton(
          onPressed: () => unawaited(own.want(offer.org).catchError((Object e) {
                debugPrint('[openote/devices] $e');
              })),
          child: Text(l.serverJoinButton))],
      trailing: [TextButton(
          onPressed: () => own.dismiss(offer.org), child: Text(l.joinAskNotNow))],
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
      return CornerCard(
      icon: Icons.check_circle_outline,
      closable: false,
      title: l.ownJoinedTitle(note.name),
      actions: [OutlinedButton(onPressed: close, child: Text(l.commonOk))],
    );
    }
    return CornerCard(
      icon: deviceIcon(device?.platform),
      title: l.ownAddedTitle(note.name),
      lines: [l.ownAddedBody],
      onClose: close,
      actions: [OutlinedButton(onPressed: close, child: Text(l.commonOk))],
      trailing: [
        if (device != null)
          TextButton(
              onPressed: () async {
                await removeOwnDevice(context, app, device);
                if (own.list.byLink(note.link!) == null) close();
              },
              child: Text(l.addDeviceNotMine)),
      ],
    );
  }
}
