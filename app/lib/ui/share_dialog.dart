/// **Share**: a notebook on a "Just me" server, with other people, to view or
/// to edit (style guide §7k; docs/server/14 §3.2, §3.3).
///
/// Two codes (Can view, Can edit), the people waiting to be let in, the
/// people who have it, and Stop sharing. Every change is sent to the server
/// and the dialog then shows what the server says, never a guess.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_sharing.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'compact_choice.dart';
import 'join_server_dialog.dart' show serverProblemText;
import 'onote_dialog.dart';
import 'toast.dart';

Future<void> showShareDialog(
        BuildContext context, ShareActions sharing, String title) =>
    showOnoteDialog<void>(
      context: context,
      builder: (_) => ShareDialog(sharing: sharing, title: title),
    );

class ShareDialog extends StatefulWidget {
  const ShareDialog(
      {super.key, required this.sharing, required this.title, this.debugState});
  final ShareActions sharing;

  /// The notebook's name.
  final String title;

  /// For the screenshots and tests: show this instead of asking the server.
  final ShareState? debugState;

  @override
  State<ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<ShareDialog> {
  ShareState? _state;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _state = widget.debugState;
    if (_state == null) _run(widget.sharing.load);
  }

  Future<void> _run(Future<ShareState> Function() f) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final s = await f();
      if (mounted) setState(() => _state = s);
    } on ServerProblem catch (e) {
      if (mounted) setState(() => _error = serverProblemText(L.of(context), e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _levelName(L l, String level) =>
      level == 'write' ? l.serverCanEdit : l.serverCanView;

  Widget _heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 6),
        child: Text(text,
            style:
                TextStyle(fontSize: 11, color: context.surfaces.textSecondary)),
      );

  Future<void> _copy(ShareCode c) async {
    final l = L.of(context);
    final m = ScaffoldMessenger.maybeOf(context);
    await Clipboard.setData(ClipboardData(
        text: l.shareCopyText(widget.title, widget.sharing.address, c.short)));
    m?.showToast(SnackBar(content: Text(l.shareCopied)));
  }

  /// One row of the dialog: every row the same height, whatever it holds.
  Widget _row(List<Widget> children) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(children: children),
      );

  Widget _codeRow(String level) {
    final l = L.of(context);
    final s = context.surfaces;
    final code = _state?.codeFor(level);
    return _row([
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_levelName(l, level),
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          Text(code?.open == true ? l.shareOpen : l.shareAskEach,
              style: TextStyle(fontSize: 11, color: s.textSecondary)),
        ]),
      ),
      if (code == null)
        OutlinedButton(
            onPressed:
                _busy ? null : () => _run(() => widget.sharing.makeCode(level)),
            child: Text(l.shareMakeCode))
      else ...[
        SelectableText(code.short,
            style: OnoteType.mono.copyWith(fontSize: 18, letterSpacing: 2)),
        const SizedBox(width: 4),
        TextButton.icon(
            onPressed: () => _copy(code),
            icon: const Icon(Icons.copy, size: OnoteIcon.sm),
            label: Text(l.commonCopy)),
        PopupMenuButton<String>(
          enabled: !_busy,
          tooltip: l.shareNewCodeTip,
          icon: const Icon(Icons.more_vert, size: OnoteIcon.sm),
          onSelected: (v) => _run(() => widget.sharing
              .makeCode(level, open: v == 'open' ? !code.open : code.open)),
          itemBuilder: (_) => [
            PopupMenuItem(value: 'new', child: Text(l.shareNewCode)),
            CheckedPopupMenuItem(
                value: 'open',
                checked: code.open,
                child: Text(l.shareLetInWithoutAsking)),
          ],
        ),
      ],
    ]);
  }

  /// **Who can find it**: private (only a code lets people in) or
  /// discoverable to everyone already on the server, at a level, asking the
  /// owner first unless they chose otherwise.
  Widget _findRow() {
    final l = L.of(context);
    final s = context.surfaces;
    final d = _state?.discover;
    return _row([
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              d == null
                  ? l.sharePrivate
                  : '${l.shareDiscoverable} · ${_levelName(l, d.level)}',
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          Text(
              d == null
                  ? l.sharePrivateHint
                  : d.open
                      ? l.shareDiscoverOpen
                      : l.shareAskEach,
              style: TextStyle(fontSize: 11, color: s.textSecondary)),
        ]),
      ),
      compactChoice<bool>(context, const [false, true], d != null, (on) {
        if (on == (d != null)) return;
        _run(() => widget.sharing.setDiscover(on));
      }, (on) => on ? l.shareDiscoverable : l.sharePrivate,
          tip: (on) => on ? l.shareDiscoverableHint : l.sharePrivateHint),
      if (d != null)
        PopupMenuButton<String>(
          enabled: !_busy,
          tooltip: l.shareDiscoverTip,
          icon: const Icon(Icons.more_vert, size: OnoteIcon.sm),
          onSelected: (v) => _run(() => widget.sharing.setDiscover(true,
              level: v == 'open' ? d.level : v,
              open: v == 'open' ? !d.open : d.open)),
          itemBuilder: (_) => [
            CheckedPopupMenuItem(
                value: 'read',
                checked: d.level == 'read',
                child: Text(l.serverCanView)),
            CheckedPopupMenuItem(
                value: 'write',
                checked: d.level == 'write',
                child: Text(l.serverCanEdit)),
            const PopupMenuDivider(),
            CheckedPopupMenuItem(
                value: 'open',
                checked: d.open,
                child: Text(l.shareLetInWithoutAsking)),
          ],
        ),
    ]);
  }

  Widget _requestRow(ShareRequest r) {
    final l = L.of(context);
    return _row([
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(r.name,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          Text(
              r.level == 'write'
                  ? l.shareAskedEdit(askedWhen(context, r.at))
                  : l.shareAskedView(askedWhen(context, r.at)),
              style: TextStyle(
                  fontSize: 11, color: context.surfaces.textSecondary)),
        ]),
      ),
      OutlinedButton(
          onPressed: _busy
              ? null
              : () => _run(() => widget.sharing.answer(r.id, true)),
          child: Text(l.shareLetIn)),
      const SizedBox(width: 4),
      TextButton(
          onPressed: _busy
              ? null
              : () => _run(() => widget.sharing.answer(r.id, false)),
          child: Text(l.shareDecline)),
    ]);
  }

  Widget _personRow(SharePerson p) {
    final l = L.of(context);
    return _row([
      Expanded(
          child: Text(p.name,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
      if (p.owner)
        Text(l.shareOwner,
            style:
                TextStyle(fontSize: 11, color: context.surfaces.textSecondary))
      else ...[
        compactChoice<String>(
            context,
            const ['read', 'write'],
            p.level,
            (v) => _busy || v == p.level
                ? null
                : _run(() => widget.sharing.setLevel(p.id, v)),
            (v) => _levelName(l, v)),
        const SizedBox(width: 8),
        OutlinedButton(
            onPressed: _busy ? null : () => _remove(p),
            child: Text(l.shareRemove)),
      ],
    ]);
  }

  /// **Remove someone, and close the door behind them when it is open**
  /// (owner, 18 Dec 2026: "There are legitimate reasons where someone might
  /// be removed and rejoin. Maybe we have a prompt in there though when
  /// removing them to enable join approvals if it is off"). A code that lets
  /// anyone in still works for the person removed, so the owner is asked
  /// whether to let people in themselves from now on. Yes makes each open
  /// code ask first, which also changes it.
  Future<void> _remove(SharePerson p) async {
    await _run(() => widget.sharing.remove(p.id));
    final open = [
      for (final c in _state?.codes ?? const <ShareCode>[])
        if (c.open) c.level
    ];
    if (!mounted || _error != null || open.isEmpty) return;
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.shareAskFirstTitle,
        body: l.shareAskFirstBody(p.name),
        confirm: l.shareAskFirst);
    if (!ok || !mounted) return;
    for (final level in open) {
      await _run(() => widget.sharing.makeCode(level, open: false));
      if (_error != null || !mounted) return;
    }
  }

  Future<void> _stop() async {
    final l = L.of(context);
    final ok = await confirmAction(context,
        title: l.shareStopTitle(widget.title),
        body: l.shareStopBody,
        confirm: l.shareStop,
        danger: true);
    if (ok && mounted) await _run(widget.sharing.stop);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final st = _state;
    final shared = st != null &&
        (st.codes.isNotEmpty ||
            st.discover != null ||
            st.requests.isNotEmpty ||
            st.people.any((p) => !p.owner));
    return AlertDialog(
      title: Text(l.shareTitle(widget.title)),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (st == null && _error == null)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(
                      child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2))),
                ),
              if (st != null) ...[
                _heading(l.shareFindHeading),
                _findRow(),
                _heading(l.shareWithCode),
                _codeRow('read'),
                _codeRow('write'),
                if (st.requests.isNotEmpty) ...[
                  _heading(l.shareWaiting),
                  ...st.requests.map(_requestRow),
                ],
                _heading(l.sharePeople),
                ...st.people.map(_personRow),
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
        Row(children: [
          TextButton(
              style: TextButton.styleFrom(foregroundColor: OnoteColors.danger),
              onPressed: _busy || !shared ? null : _stop,
              child: Text(l.shareStop)),
          const Spacer(),
          FilledButton(
              onPressed: () => Navigator.pop(context),
              child: Text(l.commonDone)),
        ]),
      ],
    );
  }
}

/// When someone asked: the time today, the date before that. Shared with the
/// join request card (§7k) so both say it the same way.
String askedWhen(BuildContext context, DateTime t) {
  final now = DateTime.now();
  final m = MaterialLocalizations.of(context);
  return t.year == now.year && t.month == now.month && t.day == now.day
      ? m.formatTimeOfDay(TimeOfDay.fromDateTime(t))
      : m.formatMediumDate(t);
}
