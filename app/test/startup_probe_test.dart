// Start-up and notebook-switch probe. Prints, does not assert.
// Builds two big notebooks, closes them, then times a cold open the way main()
// does it: Repository.openAt, AppState.init, first shell build, switch notebook.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';

import 'support/sqlite.dart';

Future<void> fill(AppState app, NotebookRef nb, int sections, int pages) async {
  app.notebookId = nb.id;
  app.reloadNodes();
  final first = app.nodes.firstWhere((n) => n.kind == NodeKind.section);
  final sids = <String>[first.id];
  for (var s = 1; s < sections; s++) {
    sids.add(app
        .importNode(
            nb.id,
            TreeNode(
                kind: NodeKind.section,
                title: 'Section $s',
                position: 's${s.toString().padLeft(4, '0')}'))
        .id);
  }
  for (final sid in sids) {
    for (var p = 0; p < pages; p++) {
      final page = app.importNode(
          nb.id,
          TreeNode(
              kind: NodeKind.page,
              parentId: sid,
              title: 'Page $p of $sid',
              position: 'a${p.toString().padLeft(6, '0')}'));
      final strokes = int.tryParse(Platform.environment['PROBE_STROKES'] ?? '') ?? 0;
      app.importPage(nb.id, page.id, [
        // Long handwritten pages: a few thousand strokes on every fifth page.
        if (strokes > 0 && p % 5 == 0)
          Block(type: BlockType.ink, x: 40, y: 3000, w: 900, h: 2000, content: {
            'strokes': [
              for (var k = 0; k < strokes; k++)
                {
                  'id': 's$k',
                  'x': [for (var j = 0; j < 12; j++) 50.0 + (k % 80) * 10 + j],
                  'y': [for (var j = 0; j < 12; j++) 3000.0 + (k ~/ 80) * 9 + j * 0.5],
                }
            ]
          }),
        for (var i = 0; i < 40; i++)
          Block(type: BlockType.text, x: 40, y: 100.0 + i * 60, w: 500,
              content: {
                'text': 'Block $i with **bold**, a [link](https://e.com), '
                    '`code`, and prose that is long enough to wrap a couple '
                    'of lines.\nMore.'
              }),
        for (var t = 0; t < 2; t++)
          Block(type: BlockType.table, x: 600, y: 100.0 + t * 400, w: 400,
              content: {
                'cells': [
                  for (var r = 0; r < 8; r++)
                    [for (var c = 0; c < 4; c++) 'r$r c$c']
                ]
              }),
      ], PageProps());
    }
  }
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  testWidgets('cold start and switch on big notebooks', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    AppState.syncLogEnabled = Platform.environment['PROBE_LOG'] != null;
    late Directory tmp;
    late String nbB;
    await tester.runAsync(() async {
      tmp = Platform.environment['PROBE_DIR'] != null
          ? Directory(Platform.environment['PROBE_DIR']!)
          : Directory.systemTemp.createTempSync('onote_start_');
      var repo = await Repository.openAt(tmp);
      var app = AppState(repo)..spellCheckEnabled = false;
      final a = repo.notebooks.isNotEmpty
          ? repo.notebooks.first
          : await repo.createNotebook('A');
      final secs =
          int.tryParse(Platform.environment['PROBE_SECTIONS'] ?? '') ?? 10;
      final per =
          int.tryParse(Platform.environment['PROBE_PAGES'] ?? '') ?? 40;
      await fill(app, a, secs, per);
      final b = await repo.createNotebook('B');
      nbB = b.id;
      await fill(app, b, secs, per);
      // More notebooks in the list, as a long-time user has.
      for (var k = 0; k < (int.tryParse(Platform.environment['PROBE_EXTRA'] ?? '') ?? 0); k++) {
        final x = await repo.createNotebook('Extra $k');
        await fill(app, x, 3, 10);
      }
      app.notebookId = a.id;
      if (Platform.environment['PROBE_LOG'] != null) {
        await app.refreshHistory(a.id);
        await app.refreshHistory(b.id);
        await app.warmRecorder(a.id);
      }
      app.cancelPendingSave();
      repo.dispose();
    });

    if (Platform.environment['PROBE_BUILD_ONLY'] != null) return;
    for (var run = 0; run < 3; run++) {
      late Repository repo;
      late AppState app;
      var sw = Stopwatch()..start();
      await tester.runAsync(() async {
        repo = await Repository.openAt(tmp);
      });
      final tOpen = sw.elapsedMilliseconds;
      sw = Stopwatch()..start();
      await tester.runAsync(() async {
        app = AppState(repo)..spellCheckEnabled = false;
        await app.init();
      });
      final tInit = sw.elapsedMilliseconds;
      app.markOnboardingSeen();
      tester.view.physicalSize = const Size(1500, 950);
      tester.view.devicePixelRatio = 1;
      sw = Stopwatch()..start();
      await tester.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        home: AppShell(app: app),
      ));
      await tester.pump(const Duration(milliseconds: 100));
      final tBuild = sw.elapsedMilliseconds;
      sw = Stopwatch()..start();
      await tester.runAsync(() => app.selectNotebook(nbB));
      await tester.pump();
      final tSwitchState = sw.elapsedMilliseconds;
      await tester.pumpAndSettle(const Duration(milliseconds: 100));
      final tSwitchAll = sw.elapsedMilliseconds;
      // ignore: avoid_print
      print('STARTPROBE run=$run openRepo=${tOpen}ms init=${tInit}ms '
          'firstBuild=${tBuild}ms switchFirstFrame=${tSwitchState}ms '
          'switchSettled=${tSwitchAll}ms');
      await tester.runAsync(() async {
        app.cancelPendingSave();
        repo.dispose();
      });
      await tester.pumpWidget(const SizedBox());
    }
    if (Platform.environment['PROBE_DIR'] == null) {
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    }
    AppState.syncLogEnabled = true;
  }, timeout: const Timeout(Duration(minutes: 10)));
}
