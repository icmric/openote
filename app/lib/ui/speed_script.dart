import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../core/startup_trace.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import 'earlier_versions_dialog.dart';
import 'export_dialog.dart';
import 'notebook_manager.dart';
import 'server_window.dart';
import 'servers_dialog.dart';
import 'settings_dialog.dart';
import 'sidebar.dart' show showRecycleBin;

/// Opens the main windows one after another and writes how long each took to
/// appear to the speed trace, so a build can be timed on any system without
/// someone clicking. Does nothing unless `OPENOTE_SPEED_SCRIPT` is set, and
/// only ever opens and closes windows and switches notebook.
///
/// The time for each is from asking to the first frame with the window drawn;
/// the trace's own lines carry the same marks, so a window that waits for
/// something before it opens shows that wait.
abstract final class SpeedScript {
  static bool get wanted =>
      Platform.environment.containsKey('OPENOTE_SPEED_SCRIPT');

  static Future<void> run(AppState app, GlobalKey<NavigatorState> nav) async {
    await Future<void>.delayed(const Duration(seconds: 3));
    // stays-english: timing labels, never shown
    final cases = <String, Future<void> Function(BuildContext)>{
      'settings': (c) => showSettingsDialog(c, app),
      // stays-english: a timing label
      'manage notebooks': (c) => showNotebookManager(c, app),
      'servers': (c) => showServersDialog(c, app),
      // stays-english: a timing label
      if (app.serverAccounts().isNotEmpty)
        'server window': (c) => showServerWindow(c, app, app.serverAccounts().first),
      'export': (c) => showExportDialog(c, app),
      // stays-english: a timing label
      'recycle bin': (c) => showRecycleBin(c, app),
      // stays-english: a timing label
      'earlier versions': (c) {
        final id = app.pageId;
        final node = app.nodes.where((n) => n.id == id).firstOrNull;
        return node == null
            ? Future.value()
            : showEarlierVersions(c, app, node);
      },
    };
    // Windows named in OPENOTE_SPEED_SKIP (separated by commas) are left out, to see the rest without them.
    final skip = (Platform.environment['OPENOTE_SPEED_SKIP'] ?? '')
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet();
    cases.removeWhere((k, _) => skip.contains(k));
    // stays-english: timing labels
    for (final round in const ['first open', 'later open']) {
      for (final e in cases.entries) {
        final ctx = nav.currentContext;
        if (ctx == null) return;
        await _time('${e.key} ($round)', nav, () => e.value(ctx));
      }
    }
    // Switch to another notebook and back.
    final others = app.orderedNotebooks.where((n) => n.id != app.notebookId);
    final home = app.notebookId;
    if (others.isNotEmpty && home != null) {
      for (final round in const ['first', 'second']) {
        final sw = Stopwatch()..start();
        await app.selectNotebook(others.first.id);
        await _frame();
        // stays-english: a timing label
        _note('notebook switch there ($round)', sw);
        await Future<void>.delayed(const Duration(milliseconds: 500));
        final sw2 = Stopwatch()..start();
        await app.selectNotebook(home);
        await _frame();
        // stays-english: a timing label
        _note('notebook switch back ($round)', sw2);
        await Future<void>.delayed(const Duration(milliseconds: 500));
      }
    }
    // Pages named in OPENOTE_SPEED_PAGE (titles, separated by commas), each
    // opened twice with another page between, so heavy pages can be timed.
    final wanted = (Platform.environment['OPENOTE_SPEED_PAGE'] ?? '')
        .split(',')
        .where((t) => t.isNotEmpty);
    for (final want in wanted) {
      final target = app.nodes
          .where((n) => n.kind == NodeKind.page && n.title == want)
          .firstOrNull;
      final other = app.nodes
          .where((n) => n.kind == NodeKind.page && n.id != target?.id)
          .firstOrNull;
      if (target == null || other == null) continue;
      for (final round in const ['first', 'second']) {
        await app.selectPage(other.id);
        await _frame();
        await Future<void>.delayed(const Duration(milliseconds: 600));
        final sw = Stopwatch()..start();
        await app.selectPage(target.id);
        await _frame();
        // stays-english: a timing label
        _note('page $want ($round)', sw);
        await Future<void>.delayed(const Duration(milliseconds: 1500));
      }
    }
    // stays-english: a timing label, never shown
    StartupTrace.mark('script: done');
  }

  static Future<void> _time(String name, GlobalKey<NavigatorState> nav,
      Future<void> Function() open) async {
    final sw = Stopwatch()..start();
    unawaited(open());
    // Until the window is on the navigator, then one more frame so it is drawn.
    while (!(nav.currentState?.canPop() ?? false)) {
      await _frame();
      if (sw.elapsedMilliseconds > 8000) {
        // stays-english: a timing label
        _note('$name: did not open', sw);
        return;
      }
    }
    await _frame();
    _note(name, sw);
    await Future<void>.delayed(Duration(
        milliseconds: name.startsWith(_holdFor) ? _hold : 400));
    nav.currentState?.pop();
    await Future<void>.delayed(const Duration(milliseconds: 400));
  }

  /// How long each window stays open, so it can be looked at (default 400).
  static final int _hold =
      int.tryParse(Platform.environment['OPENOTE_SPEED_HOLD_MS'] ?? '') ?? 400;

  /// Only windows whose name starts with this are held (default: all of them).
  static final String _holdFor =
      Platform.environment['OPENOTE_SPEED_HOLD_FOR'] ?? '';

  static Future<void> _frame() {
    final c = Completer<void>();
    SchedulerBinding.instance.addPostFrameCallback((_) => c.complete());
    SchedulerBinding.instance.scheduleFrame();
    return c.future;
  }

  static void _note(String name, Stopwatch sw) =>
      // stays-english: a timing label, never shown
      StartupTrace.mark('script: $name took ${sw.elapsedMilliseconds} ms');
}
