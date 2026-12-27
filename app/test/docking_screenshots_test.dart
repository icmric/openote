// Pictures of the docked panels and the viewer, for review.
//
//     ONOTE_SCREENSHOTS=1 flutter test test/docking_screenshots_test.dart --update-goldens
//
// Not an assertion: the PNGs land in `test/goldens/` (gitignored). The PDF
// itself does not draw here, because pdfium does not run under `flutter test`
// (see support/pdfium.dart); the window around it is real.
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/viewer_session.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/dock_layout.dart';

import 'support/sqlite.dart';

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/inter/Inter-Regular.ttf',
    'assets/fonts/inter/Inter-Medium.ttf',
    'assets/fonts/inter/Inter-SemiBold.ttf',
    'assets/fonts/inter/Inter-Bold.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
      await loader.load();
    }
  }
}

void main() {
  final on = Platform.environment['ONOTE_SCREENSHOTS'] == '1';
  var haveSqlite = false;
  setUpAll(() async {
    haveSqlite = initSqliteForTests();
    if (on) await _loadFonts();
  });

  late Directory tmp;
  late Repository repo;
  late AppState app;
  final key = GlobalKey();

  Future<void> start(WidgetTester t) async {
    AppState.syncLogEnabled = false;
    await t.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_dockshot_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Biology 101');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false;
      app.reloadNodes();
      final page = app.nodes.firstWhere((n) => n.kind == NodeKind.page);
      Block box(String id, double y, String text) => Block(
          id: id,
          type: BlockType.text,
          x: 40,
          y: y,
          w: 420,
          content: {'text': text, 'autoWidth': false});
      app.importPage(
          nb.id,
          page.id,
          [
            box('a', 40, '# Cell membranes'),
            box('b', 110, 'Phospholipids form a bilayer. #exam'),
            box('c', 190, 'Channels let small ions through.'),
          ],
          PageProps());
      app.reloadNodes();
      await app.selectPage(page.id);
    });
    addTearDown(() {
      AppState.syncLogEnabled = true;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    app.markOnboardingSeen();
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(key: key, child: AppShell(app: app)),
    ));
    await t.pump(const Duration(milliseconds: 900));
    await t.pumpAndSettle();
  }

  Future<void> shot(WidgetTester t, String name) async {
    await t.pumpAndSettle();
    await expectLater(find.byKey(key), matchesGoldenFile('goldens/$name.png'));
    app.cancelPendingSave();
  }

  testWidgets('panels on both sides and along the bottom', (t) async {
    if (!on || !haveSqlite) return;
    await start(t);
    app.movePanel(SidePanelKind.planner, DockEdge.left);
    app.movePanel(SidePanelKind.study, DockEdge.right);
    app.movePanel(SidePanelKind.tags, DockEdge.bottom);
    await shot(t, 'dock_three');
  });

  testWidgets('the panel menu', (t) async {
    if (!on || !haveSqlite) return;
    await start(t);
    app.showPanel(SidePanelKind.study);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('panel-move')));
    await shot(t, 'dock_menu');
  });

  testWidgets('the viewer floating, then lit toward the right edge',
      (t) async {
    if (!on || !haveSqlite) return;
    await start(t);
    // Stand-in bytes so the window itself draws.
    final h = repo.putBlob(
        app.notebookId!, Uint8List.fromList([37, 80, 68, 70]), 'application/pdf');
    app.openViewer(ViewerSession(hash: h, title: 'Lecture 3.pdf'));
    await t.pumpAndSettle();
    await shot(t, 'dock_viewer_floating');
  });
}
