/// **Earlier versions** of a page, a section or a group (restore plan, B
/// and D; design board, Restore 1 to 5).
///
/// Left: stretches of work, newest first under day headings, with *Now* at
/// the top. Right: the thing as it was. Only what differs from now is shown,
/// and each difference has its own **Restore**, so one or two things take one
/// click each (owner, 27 November 2026: "by default it should do everything,
/// but i want to be able to click on stuff to specifically restore just it").
/// **Restore all** is the main button; on a section or group it asks first.
///
/// Every restore is ordinary edits (`AppState.applyRestore`), so it reaches
/// other devices and Undo puts it back by restoring the same things to the
/// moment before.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../l10n/planner_words.dart' show clockIn;
import '../l10n/version_words.dart';
import '../l10n/study_words.dart' show shortDateIn;
import '../model/models.dart';
import '../state/app_state.dart';
import '../sync/earlier_versions.dart';
import '../theme/tokens.dart';
import 'backups_dialog.dart';
import 'onote_dialog.dart';
import 'protect_dialog.dart';
import 'toast.dart';
import 'version_page_view.dart';
import 'version_rows_view.dart';

/// Open the window for [node] in the open notebook.
Future<void> showEarlierVersions(
    BuildContext context, AppState app, TreeNode node) async {
  final messenger = ScaffoldMessenger.of(context);
  await showOnoteDialog<void>(
    context: context,
    builder: (_) =>
        EarlierVersionsWindow(app: app, node: node, messenger: messenger),
  );
}

/// Undo did nothing: say why. Someone else's edit since is the common one on
/// a notebook several people write in.
void _undoRefused(ScaffoldMessengerState messenger, L l, UndoRestore result) =>
    messenger.showToast(SnackBar(
        content: Text(result == UndoRestore.changedSince
            ? l.versionsUndoChangedSince
            : l.versionsUndoFailed)));

/// One level of the window: the thing it opened on, or a page or section
/// reached through a row's arrow.
class _Level {
  _Level(this.id, this.title, this.kind);
  final String id;
  final String title;
  final NodeKind kind;
  VersionView? view;
  bool loading = false;

  /// Rows and boxes restored here, each with what Undo needs.
  final Map<String, ({VersionCut before, VersionCut after})> restored = {};
}

class EarlierVersionsWindow extends StatefulWidget {
  const EarlierVersionsWindow(
      {super.key,
      required this.app,
      required this.node,
      required this.messenger,
      this.debugList,
      this.debugView});
  final AppState app;
  final TreeNode node;
  final ScaffoldMessengerState messenger;

  /// Read beforehand, for a screenshot: the history is read on another
  /// thread, which a test's pretend clock never lets finish.
  @visibleForTesting
  final VersionList? debugList;
  @visibleForTesting
  final VersionView? debugView;

  @override
  State<EarlierVersionsWindow> createState() => _EarlierVersionsWindowState();
}

class _EarlierVersionsWindowState extends State<EarlierVersionsWindow> {
  AppState get app => widget.app;

  VersionList? _list;
  bool _noHistory = false;
  VersionPoint? _point; // null: Now
  final List<_Level> _levels = [];
  bool _showChanges = true;
  bool _busy = false;

  /// On a narrow window the list and the version take turns.
  bool _showingVersion = false;

  _Level get _top => _levels.last;

  bool get _readOnly => app.notebookIsReadOnly(app.notebookId!);

  @override
  void initState() {
    super.initState();
    _levels.add(_Level(widget.node.id, widget.node.title, widget.node.kind));
    if (widget.debugList case final list?) {
      _list = list;
      _point = list.points.firstOrNull;
      _top.view = widget.debugView;
      _showingVersion = true;
      return;
    }
    if (!app.isLocked(widget.node.id)) unawaited(_load());
  }

  Future<void> _load() async {
    final list = await app.earlierVersionsOf(widget.node.id);
    if (!mounted) return;
    setState(() {
      _list = list;
      _noHistory = list == null;
    });
    final first = list?.points.firstOrNull;
    if (first != null) await _choose(first);
  }

  Future<void> _choose(VersionPoint? p) async {
    setState(() {
      _point = p;
      _levels.removeRange(1, _levels.length);
      _top.view = null;
      _top.restored.clear();
      _showingVersion = true;
    });
    if (p != null) await _compareTop();
  }

  Future<void> _compareTop() async {
    final p = _point;
    if (p == null) return;
    final level = _top;
    setState(() => level.loading = true);
    final v = await app.earlierVersion(level.id, p.cut);
    // Another time was chosen, or the window moved on, while this was read.
    if (!mounted || !identical(_point, p) || !identical(_top, level)) return;
    setState(() {
      level.view = v;
      level.loading = false;
    });
  }

  Future<void> _drill(RowDiff r) async {
    // A page with its own passcode shows nothing until it is unlocked, here
    // as everywhere else.
    if (app.isLocked(r.id)) {
      final ok = await askToUnlock(
          context, r.title, (pw) => app.unlockNode(r.id, pw));
      if (!ok || !mounted) return;
    }
    setState(() => _levels.add(_Level(r.id, r.title, r.kind)));
    await _compareTop();
  }

  // ── Restoring ──────────────────────────────────────────────────────────

  String _when(L l, int ms, {bool inSentence = false}) => versionWhen(
      l, DateTime.fromMillisecondsSinceEpoch(ms), inSentence: inSentence);

  /// One row or box, straight away. The window stays open.
  Future<void> _restoreItem(String item) async {
    final v = _top.view;
    final steps = v?.perItem[item];
    if (v == null || steps == null || _busy) return;
    if (v.nowCut == null) return;
    setState(() => _busy = true);
    final done = await _apply(steps, v);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (done != null) _top.restored[item] = done;
    });
  }

  /// Apply [steps], planned against [v]. If the history has moved on since
  /// [v] was read (a card synced, a line typed), nothing is written: the
  /// comparison is read again and shown, and the person decides on that.
  /// Returns where the restore sat in the history, for Undo.
  Future<({VersionCut before, VersionCut after})?> _apply(
      List<RestoreStep> steps, VersionView v) async {
    try {
      return await app.applyRestore(steps, plannedAt: v.nowCut);
    } on RestoreStale {
      if (!mounted) return null;
      widget.messenger.showToast(
          SnackBar(content: Text(L.of(context).versionsChangedSinceOpen)));
      await _compareTop();
      return null;
    }
  }

  Future<void> _undoItem(String item) async {
    final r = _top.restored[item];
    if (r == null || _busy) return;
    setState(() => _busy = true);
    final result = await app.undoRestore(_top.id, r.before, r.after, item: item);
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (result == UndoRestore.done) _top.restored.remove(item);
    });
    if (result != UndoRestore.done && mounted) {
      _undoRefused(widget.messenger, L.of(context), result);
    }
  }

  /// Everything. A section or group asks first.
  Future<void> _restoreAll() async {
    final v = _top.view;
    final p = _point;
    if (v == null || p == null || v.all.isEmpty || _busy) return;
    final l = L.of(context);
    final when = _when(l, p.endMs, inSentence: true);
    if (v.kind != NodeKind.page && !await _confirm(v, when)) return;
    if (v.nowCut == null) return;
    setState(() => _busy = true);
    final done = await _apply(v.all, v);
    if (!mounted) return;
    setState(() => _busy = false);
    if (done == null) return;
    final (:before, :after) = done;
    final id = _top.id;
    final title = _top.title;
    final messenger = widget.messenger;
    Navigator.of(context).pop();
    messenger.showToast(SnackBar(
      content: Text(l.versionsRestoredNotice(title, when)),
      action: SnackBarAction(
          label: l.navUndo,
          onPressed: () async {
            final result = await app.undoRestore(id, before, after);
            if (result != UndoRestore.done) _undoRefused(messenger, l, result);
          }),
    ));
  }

  Future<bool> _confirm(VersionView v, String when) async {
    final l = L.of(context);
    var back = 0, returns = 0, toBin = 0;
    for (final r in v.rows) {
      switch (r.change) {
        case VersionChange.changed:
          back += r.kind == NodeKind.page ? 1 : math.max(1, r.inside);
        case VersionChange.removed:
          returns++;
        case VersionChange.added:
          toBin++;
        case VersionChange.moved:
          break;
      }
    }
    final ok = await showOnoteDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.versionsConfirmTitle(_top.title, when)),
        content: Text([
          if (back > 0) l.versionsConfirmBack(back),
          if (returns > 0) l.versionsConfirmReturns(returns),
          if (toBin > 0) l.versionsConfirmToBin(toBin),
          '',
          l.versionsConfirmUndo,
        ].join('\n')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l.commonCancel)),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l.navRestore)),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _restoreCopy() async {
    final v = _top.view;
    final p = _point;
    if (v == null || p == null || _busy) return;
    final l = L.of(context);
    final date =
        shortDateIn(l, DateTime.fromMillisecondsSinceEpoch(p.endMs), DateTime.now());
    setState(() => _busy = true);
    final title = _top.title;
    final id = await app.restoreVersionAsCopy(
        _top.id, v, l.versionsCopyName(title, date));
    if (!mounted) return;
    setState(() => _busy = false);
    if (id == null) return;
    Navigator.of(context).pop();
    widget.messenger
        .showToast(SnackBar(content: Text(l.versionsCopiedNotice(title, date))));
  }

  Future<void> _unlock() async {
    final ok = await askToUnlock(context, widget.node.title,
        (pw) => app.unlockNode(widget.node.id, pw));
    if (!ok || !mounted) return;
    setState(() {});
    await _load();
  }

  // ── Building ───────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final size = MediaQuery.sizeOf(context);
    final width = math.min(1000.0, size.width - 32);
    final height = math.min(780.0, size.height - 48);
    final narrow = width < 720;
    final locked = app.isLocked(widget.node.id);
    final v = _top.view;
    // A notebook Openote is only showing, not changing, offers nothing to do.
    final canAct = !locked &&
        !app.notebookIsReadOnly(app.notebookId!) &&
        _point != null &&
        v != null &&
        v.rebuilt &&
        !_busy;
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: SizedBox(
        width: width,
        height: height,
        child: Column(children: [
          // Title row.
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 8, 10),
            child: Row(children: [
              if (narrow && _showingVersion && !locked)
                IconButton(
                  tooltip: l.commonBack,
                  icon: const Icon(Icons.arrow_back, size: 20),
                  onPressed: () => setState(() => _showingVersion = false),
                ),
              const Icon(Icons.history, size: 20),
              const SizedBox(width: 10),
              Text(l.versionsTitle,
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(l.versionsOf(widget.node.title),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: s.textSecondary)),
              ),
              IconButton(
                tooltip: l.commonClose,
                icon: const Icon(Icons.close, size: 20),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ]),
          ),
          Divider(height: 1, color: s.border),
          Expanded(
            child: locked
                ? _locked(l)
                : _noHistory
                    ? _message(l, Icons.history, l.versionsNoneTitle, l.versionsNoneBody)
                    : _list == null
                        ? _reading(l)
                        : _list!.unsupported
                            ? _cantRebuild(l)
                            : _list!.points.isEmpty
                                ? _message(l, Icons.history, l.versionsNoneTitle,
                                    l.versionsNoneBody)
                                : narrow
                                    ? (_showingVersion ? _version(l) : _times(l))
                                    : Row(children: [
                                        SizedBox(width: 270, child: _times(l)),
                                        VerticalDivider(width: 1, color: s.border),
                                        Expanded(child: _version(l)),
                                      ]),
          ),
          Divider(height: 1, color: s.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
            child: Wrap(
              alignment: WrapAlignment.end,
              spacing: 8,
              runSpacing: 8,
              children: [
                TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(l.commonClose)),
                if (!locked && _list != null && !_list!.unsupported) ...[
                  OutlinedButton.icon(
                    onPressed: canAct ? _restoreCopy : null,
                    icon: const Icon(Icons.copy_all_outlined, size: 18),
                    label: Text(l.versionsRestoreCopy),
                  ),
                  FilledButton(
                    onPressed: canAct && v.all.isNotEmpty ? _restoreAll : null,
                    child: Text(l.versionsRestoreAll),
                  ),
                ],
              ],
            ),
          ),
        ]),
      ),
    );
  }

  Widget _reading(L l) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(
              width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5)),
          const SizedBox(height: 10),
          Text(l.versionsReading, style: const TextStyle(fontSize: 12)),
        ]),
      );

  Widget _message(L l, IconData icon, String title, String body,
      {Widget? action}) {
    final s = context.surfaces;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 28, color: s.textSecondary),
          const SizedBox(height: 8),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          Text(body,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: s.textSecondary)),
          if (action != null) ...[const SizedBox(height: 12), action],
        ]),
      ),
    );
  }

  Widget _locked(L l) => _message(
        l,
        Icons.lock_outline,
        l.versionsLockedTitle(widget.node.title),
        l.versionsLockedBody,
        action: FilledButton(onPressed: _unlock, child: Text(l.shellUnlock)),
      );

  /// The history can't reproduce it: nothing is offered from it, and the
  /// backups that hold the notebook are, as new notebooks.
  Widget _cantRebuild(L l) {
    final s = context.surfaces;
    final places = app.backupFoldersOfOpenNotebook();
    return ListView(padding: const EdgeInsets.all(20), children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.info_outline, size: 20, color: s.textSecondary),
        const SizedBox(width: 10),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l.versionsCantTitle,
                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
            const SizedBox(height: 2),
            Text(places.isEmpty ? l.versionsCantNoBackups : l.versionsCantBody,
                style: TextStyle(fontSize: 12, color: s.textSecondary)),
          ]),
        ),
      ]),
      const SizedBox(height: 10),
      for (final holder in places)
        BackupCopiesList(app: app, holder: holder, dense: true),
    ]);
  }

  // ── The list of times ──────────────────────────────────────────────────

  Widget _times(L l) {
    final s = context.surfaces;
    final points = _list!.points;
    final nb = app.notebookId!;
    final labels = app.deviceLabels(nb);
    final me = app.localDeviceId();
    // Another of the person's own devices is them, not someone else: its
    // name, when it has one, otherwise "Your other device".
    String deviceOf(String d) =>
        labels[d] ??
        (d == me
            ? app.thisComputerLabel(nb)
            : app.isMyOtherDevice(nb, d)
                ? l.deviceMineOther
                : l.deviceOther);
    final rows = <Widget>[
      _timeRow(icon: Icons.radio_button_checked, title: l.versionsNow,
          selected: _point == null, onTap: () => _choose(null)),
    ];
    String? day;
    for (final p in points) {
      final start = DateTime.fromMillisecondsSinceEpoch(p.startMs);
      final end = DateTime.fromMillisecondsSinceEpoch(p.endMs);
      final d = versionDay(l, end);
      if (d != day) {
        day = d;
        rows.add(Padding(
          padding: const EdgeInsets.fromLTRB(10, 12, 8, 4),
          child: Text(d.toUpperCase(),
              style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: .3,
                  color: s.textSecondary)),
        ));
      }
      final a = clockIn(l, start), b = clockIn(l, end);
      final made = switch (widget.node.kind) {
        NodeKind.page => l.versionsPageMade,
        NodeKind.section => l.versionsSectionMade,
        NodeKind.sectionGroup => l.versionsGroupMade,
      };
      rows.add(_timeRow(
        icon: Icons.laptop_outlined,
        title: a == b ? a : l.versionsTimeRange(a, b),
        detail: [
          // Everyone who worked in it, as several people may at once.
          p.devices.map(deviceOf).toSet().join(', '),
          if (widget.node.kind != NodeKind.page && p.pages > 0)
            l.versionsPagesTouched(p.pages),
          if (p.made) made,
        ].join(' · '),
        selected: identical(_point, p),
        onTap: () => _choose(p),
      ));
    }
    return ListView(padding: const EdgeInsets.all(8), children: rows);
  }

  Widget _timeRow(
      {required IconData icon,
      required String title,
      String? detail,
      required bool selected,
      required VoidCallback onTap}) {
    final s = context.surfaces;
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary.withValues(alpha: .12) : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        hoverColor: s.textStrong.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, size: 16, color: s.textSecondary),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title,
                    style: TextStyle(
                        fontSize: 13,
                        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected ? scheme.primary : null)),
                if (detail != null && detail.isNotEmpty)
                  Text(detail,
                      style: TextStyle(fontSize: 11, color: s.textSecondary)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }

  // ── The version ────────────────────────────────────────────────────────

  Widget _version(L l) {
    final p = _point;
    if (p == null) {
      return _message(l, Icons.radio_button_checked, l.versionsNow, l.versionsNowBody);
    }
    final level = _top;
    final v = level.view;
    if (level.loading || v == null) return _reading(l);
    if (!v.rebuilt) return _cantRebuild(l);
    final s = context.surfaces;
    final count = v.differences;
    final summary = count == 0
        ? l.versionsSame
        : switch (v.kind) {
            NodeKind.page => l.versionsBoxesDifferent(count),
            NodeKind.section => l.versionsPagesDifferent(count),
            NodeKind.sectionGroup => l.versionsSectionsDifferent(count),
          };
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 14, 8),
        child: Row(children: [
          if (_levels.length > 1)
            IconButton(
              tooltip: l.commonBack,
              icon: const Icon(Icons.arrow_back, size: 18),
              onPressed: () => setState(() => _levels.removeLast()),
            )
          else
            const SizedBox(width: 8),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                  _levels.length > 1
                      ? '${level.title} · ${_when(l, p.endMs)}'
                      : _when(l, p.endMs),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
              Text(
                  v.kind == NodeKind.page && v.boxesAdded > 0
                      ? '$summary ${l.versionsBoxesAdded(v.boxesAdded)}'
                      : summary,
                  style: TextStyle(fontSize: 11, color: s.textSecondary)),
            ]),
          ),
          if (v.kind == NodeKind.page) ...[
            Text(l.versionsShowChanges, style: const TextStyle(fontSize: 12)),
            const SizedBox(width: 6),
            Switch(
                value: _showChanges,
                onChanged: (on) => setState(() => _showChanges = on)),
          ],
        ]),
      ),
      Divider(height: 1, color: s.border),
      Expanded(
        child: v.kind == NodeKind.page
            ? VersionPageView(
                app: app,
                view: v,
                pageId: _top.id,
                showChanges: _showChanges,
                restored: _top.restored.keys.toSet(),
                enabled: !_busy && !_readOnly,
                onRestore: _restoreItem,
                onUndo: _undoItem,
              )
            : v.rows.isEmpty
                ? _message(l, Icons.check_circle_outline, l.versionsSame, '')
                : VersionRowsView(
                    app: app,
                    rows: v.rows,
                    restored: _top.restored.keys.toSet(),
                    enabled: !_busy && !_readOnly,
                    onRestore: _restoreItem,
                    onUndo: _undoItem,
                    onOpen: _drill,
                  ),
      ),
    ]);
  }

}
