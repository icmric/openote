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
import '../sync/device_label.dart';
import '../sync/server_client.dart' show ServerProblem;
import '../sync/server_sharing.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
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

  String _levelName(L l, String level) => switch (level) {
        'manage' => l.serverCanManage,
        'write' => l.serverCanEdit,
        _ => l.serverCanView,
      };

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
        text: l.shareCopyLinkText(
            widget.title,
            '${widget.sharing.address.replaceFirst(RegExp(r'/+$'), '')}/j/${c.short.replaceAll(RegExp(r'[^0-9A-Z]'), '')}',
            c.short)));
    m?.showToast(SnackBar(content: Text(l.shareLinkCopied)));
  }

  /// One row of the dialog: every row the same height, whatever it holds.
  Widget _row(List<Widget> children) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Row(children: children),
      );

  Widget _codeRow(String level) {
    final l = L.of(context);
    final code = _state?.codeFor(level);
    return _row([
      Expanded(
          child: Text(_levelName(l, level),
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600))),
      if (code == null)
        OutlinedButton(
            onPressed: _busy
                ? null
                : () => _run(() => widget.sharing.makeCode(level, open: _open)),
            child: Text(l.shareMakeCode))
      else ...[
        SelectableText(code.short,
            style: OnoteType.mono.copyWith(fontSize: 18, letterSpacing: 2)),
        const SizedBox(width: 4),
        TextButton.icon(
            onPressed: () => _copy(code),
            icon: const Icon(Icons.copy, size: OnoteIcon.sm),
            label: Text(l.commonCopy)),
        IconButton(
            tooltip: l.shareNewCodeTip,
            icon: const Icon(Icons.refresh, size: OnoteIcon.sm),
            onPressed: _busy
                ? null
                : () => _run(
                    () => widget.sharing.makeCode(level, open: code.open))),
      ],
    ]);
  }

  /// Whether people get in without asking: on when any way in lets them, so
  /// an open door is never shown as shut. With no way in yet, what the owner
  /// last chose here, for the first code or listing.
  bool get _open {
    final st = _state;
    if (st == null) return _openWanted;
    final ways = [
      for (final c in st.codes) c.open,
      if (st.discover != null) st.discover!.open,
    ];
    return ways.isEmpty ? _openWanted : ways.any((o) => o);
  }

  bool _openWanted = false;

  /// **Let people in without asking**, for every way in at once: both codes
  /// and the listing. A code that changes how it lets people in is a new
  /// code (the old one stops working), as the switch's tooltip says.
  Future<void> _setOpen(bool on) async {
    setState(() => _openWanted = on);
    final st = _state;
    if (st == null) return;
    // Every way in as it was when the switch was pressed.
    final d = st.discover;
    for (final c in st.codes) {
      if (c.open == on) continue;
      await _run(() => widget.sharing.makeCode(c.level, open: on));
      if (_error != null || !mounted) return;
    }
    if (d != null && d.open != on) {
      await _run(
          () => widget.sharing.setDiscover(true, level: d.level, open: on));
    }
  }

  Widget _openRow() {
    final l = L.of(context);
    final s = context.surfaces;
    return Tooltip(
      message: l.shareOpenTip,
      child: SwitchListTile(
        value: _open,
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(l.shareLetInWithoutAsking,
            style: const TextStyle(fontSize: 13)),
        subtitle: Text(_open ? l.shareOpenAll : l.shareAskEach,
            style: TextStyle(fontSize: 11, color: s.textSecondary)),
        onChanged: _busy ? null : _setOpen,
      ),
    );
  }

  /// **Also open in a web browser**: off unless the owner turns it on, and
  /// only offered when the server allows it at all. Browsers only ever read.
  Widget _webRow() {
    final l = L.of(context);
    final w = _state?.web;
    if (w == null || !w.allowed) return const SizedBox.shrink();
    return SwitchListTile(
      value: w.on,
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(l.shareWebTitle, style: const TextStyle(fontSize: 13)),
      subtitle: Text(w.on ? l.shareWebOn : l.shareWebOff,
          style:
              TextStyle(fontSize: 11, color: context.surfaces.textSecondary)),
      onChanged: _busy ? null : (on) => _run(() => widget.sharing.setWeb(on)),
    );
  }

  /// **Who can find it**: private (only a code lets people in) or
  /// discoverable to everyone already on the server. Two words side by side,
  /// so both choices are always in view; the line under says what the chosen
  /// one means.
  Widget _findRows() {
    final l = L.of(context);
    final s = context.surfaces;
    final d = _state?.discover;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _row([
        Expanded(
          child: Text(d == null ? l.sharePrivateHint : l.shareDiscoverableHint,
              style: TextStyle(fontSize: 12, color: s.textSecondary)),
        ),
        const SizedBox(width: 8),
        SegmentedButton<bool>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: false, label: Text(l.sharePrivate)),
            ButtonSegment(value: true, label: Text(l.shareDiscoverable)),
          ],
          selected: {d != null},
          onSelectionChanged: _busy
              ? null
              : (v) {
                  final on = v.first;
                  if (on == (d != null)) return;
                  _run(() => widget.sharing.setDiscover(on, open: _open));
                },
        ),
      ]),
      if (d != null)
        _row([
          Expanded(
            child: Text(l.shareFindersCan,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ),
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: 'read', label: Text(l.serverCanView)),
              ButtonSegment(value: 'write', label: Text(l.serverCanEdit)),
            ],
            selected: {d.level},
            onSelectionChanged: _busy
                ? null
                : (v) {
                    if (v.first == d.level) return;
                    _run(() => widget.sharing
                        .setDiscover(true, level: v.first, open: d.open));
                  },
          ),
        ]),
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
              [
                r.level == 'write'
                    ? l.shareAskedEdit(askedWhen(context, r.at))
                    : l.shareAskedView(askedWhen(context, r.at)),
                DeviceLabels.kindOf(l, r.platform),
              ].whereType<String>().join(' · '),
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

  /// One person: their name, and what they can do as a quiet button whose
  /// menu changes it or removes them. One control per row, not a dropdown
  /// beside a button.
  /// Whether this person owns the notebook, as the server lists it. Not
  /// known counts as not the owner.
  bool get _iAmOwner {
    final me = widget.sharing.me;
    return me != null &&
        (_state?.people.any((x) => x.owner && x.id == me) ?? false);
  }

  Widget _personRow(SharePerson p) {
    final l = L.of(context);
    return _row([
      Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(p.name,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        if (p.web)
          Text(l.deviceBrowser,
              style: TextStyle(
                  fontSize: 11, color: context.surfaces.textSecondary)),
      ])),
      if (p.owner)
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: Text(l.shareOwner,
              style: TextStyle(
                  fontSize: 12, color: context.surfaces.textSecondary)),
        )
      else
        MenuAnchor(
          builder: (context, controller, _) => TextButton.icon(
            onPressed: _busy
                ? null
                : () =>
                    controller.isOpen ? controller.close() : controller.open(),
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.arrow_drop_down, size: OnoteIcon.sm),
            label: Text(_levelName(l, p.level)),
          ),
          menuChildren: [
            for (final v in const ['read', 'write'])
              MenuItemButton(
                leadingIcon: Icon(
                    // Can edit and share is also Can edit.
                    v == p.level || (v == 'write' && p.level == 'manage')
                        ? Icons.check
                        : null,
                    size: OnoteIcon.sm),
                onPressed: v == p.level || (v == 'write' && p.level == 'manage')
                    ? null
                    : () => _run(() => widget.sharing.setLevel(p.id, v)),
                child: Text(_levelName(l, v)),
              ),
            // Only someone who can edit can also share, and only the owner
            // gives that (owner, 22 Dec 2026: "manage" read as a button to
            // manage the person, so it is a tick under Can edit).
            if (_iAmOwner)
              CheckboxMenuButton(
                value: p.level == 'manage',
                onChanged: p.level == 'read'
                    ? null
                    : (on) => _run(() => widget.sharing
                        .setLevel(p.id, on == true ? 'manage' : 'write')),
                child: Text(l.shareAlsoManage),
              ),
            const Divider(height: 8),
            MenuItemButton(
              leadingIcon:
                  const Icon(Icons.person_remove_outlined, size: OnoteIcon.sm),
              onPressed: () => _remove(p),
              child: Text(l.shareRemove),
            ),
          ],
        ),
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
                _findRows(),
                _heading(l.shareWithCode),
                _codeRow('read'),
                _codeRow('write'),
                _openRow(),
                _webRow(),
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
