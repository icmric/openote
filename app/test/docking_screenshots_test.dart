// Pictures of the docked panels and the viewer, for review.
//
//     ONOTE_SCREENSHOTS=1 flutter test test/docking_screenshots_test.dart --update-goldens
//
// Not an assertion: the PNGs land in `test/goldens/` (gitignored). The PDF
// itself does not draw here, because pdfium does not run under `flutter test`
// (see support/pdfium.dart); the window around it is real.
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/viewer_session.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/dock_layout.dart';
import 'package:openote/ui/pdf_viewer_pane.dart';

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
  // ONOTE_SCALE=2 draws the pictures at two pixels to a logical pixel, for the website's guides.
  final scale = double.tryParse(Platform.environment['ONOTE_SCALE'] ?? '') ?? 1.0;
  var haveSqlite = false;
  setUpAll(() async {
    haveSqlite = initSqliteForTests();
    if (on) await _loadFonts();
  });

  late Directory tmp;
  late Repository repo;
  late AppState app;
  final key = GlobalKey();

  Future<void> start(WidgetTester t, {Brightness b = Brightness.light}) async {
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
    t.view.physicalSize = const Size(1600, 900) * scale;
    t.view.devicePixelRatio = scale;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      darkTheme: onoteTheme(Brightness.dark),
      themeMode: b == Brightness.dark ? ThemeMode.dark : ThemeMode.light,
      debugShowCheckedModeBanner: false,
      home: RepaintBoundary(key: key, child: AppShell(app: app)),
    ));
    await t.pump(const Duration(milliseconds: 900));
    await t.pumpAndSettle();
  }

  // The picture at [scale], written where the golden would go (the golden comparer always draws at one).
  Future<void> save(WidgetTester t, String name) async {
    if (scale == 1) {
      await expectLater(
          find.byKey(key), matchesGoldenFile('goldens/$name.png'));
      return;
    }
    final boundary = t.renderObject(find.byKey(key)) as RenderRepaintBoundary;
    await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: scale);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      File('test/goldens/$name.png')
          .writeAsBytesSync(bytes!.buffer.asUint8List());
    });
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

  testWidgets('several panels on one edge', (t) async {
    if (!on || !haveSqlite) return;
    await start(t);
    app.movePanel(SidePanelKind.planner, DockEdge.right);
    app.movePanel(SidePanelKind.study, DockEdge.right);
    app.movePanel(SidePanelKind.tags, DockEdge.bottom);
    app.movePanel(SidePanelKind.review, DockEdge.bottom);
    await shot(t, 'dock_split');
  });

  testWidgets('the panel menu', (t) async {
    if (!on || !haveSqlite) return;
    await start(t);
    app.showPanel(SidePanelKind.study);
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('panel-move')));
    await shot(t, 'dock_menu');
  });

  // A real PDF, so this needs pdfium beside the test runner (see
  // support/pdfium.dart): copy libpdfium.so into
  // `<flutter>/bin/cache/artifacts/engine/linux-x64/lib/` to run it.
  Future<String> realPdf(WidgetTester t) async {
    final doc = pw.Document();
    for (var i = 1; i <= 5; i++) {
      doc.addPage(pw.Page(
          build: (_) => pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('Lecture 3: Cell membranes',
                        style: pw.TextStyle(
                            fontSize: 26, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 16),
                    pw.Text(
                        'Slide $i. Phospholipids form a bilayer with the '
                        'heads outward and the tails inward.',
                        style: const pw.TextStyle(fontSize: 16)),
                  ])));
    }
    final bytes = Uint8List.fromList(await doc.save());
    Pdfrx.getCacheDirectory = () async => tmp.path;
    return repo.putBlob(app.notebookId!, bytes, 'application/pdf');
  }

  Future<void> settle(WidgetTester t) async {
    for (var i = 0; i < 40; i++) {
      // A picture harness: pdfium draws on its own isolate, nothing to poll.
      await t.runAsync(() =>
          // sleep-ok: no condition to wait for
          Future<void>.delayed(const Duration(milliseconds: 150)));
      await t.pump(const Duration(milliseconds: 250));
    }
  }

  for (final dark in [false, true])
    for (final shape in ['floating', 'right', 'bottom']) {
      testWidgets('a real PDF, $shape${dark ? ', dark' : ''}', (t) async {
        if (!on || !haveSqlite) return;
        await start(t, b: dark ? Brightness.dark : Brightness.light);
        final h = await realPdf(t);
        app.openViewer(ViewerSession(hash: h, title: 'Lecture 3.pdf'));
        if (shape == 'right')
          app.movePanel(SidePanelKind.viewer, DockEdge.right);
        if (shape == 'bottom') {
          app.movePanel(SidePanelKind.viewer, DockEdge.bottom);
        }
        await settle(t);
        await save(t, 'dock_pdf_$shape${dark ? '_dark' : ''}');
        app.cancelPendingSave();
      });
    }

  testWidgets('a real PDF with a search', (t) async {
    if (!on || !haveSqlite) return;
    await start(t);
    final h = await realPdf(t);
    app.openViewer(ViewerSession(hash: h, title: 'Lecture 3.pdf'));
    app.movePanel(SidePanelKind.viewer, DockEdge.right);
    await settle(t);
    await t.tap(find.descendant(
        of: find.byType(ViewerActions), matching: find.byIcon(Icons.search)));
    await t.pump();
    await t.enterText(
        find.descendant(
            of: find.byType(ViewerActions), matching: find.byType(TextField)),
        'bilayer');
    await settle(t);
    await settle(t);
    await expectLater(
        find.byKey(key), matchesGoldenFile('goldens/dock_pdf_search.png'));
    app.cancelPendingSave();
  });

  testWidgets('a PDF beside a panel along the bottom', (t) async {
    if (!on || !haveSqlite) return;
    await start(t);
    final h = await realPdf(t);
    app.openViewer(ViewerSession(hash: h, title: 'Lecture 3.pdf'));
    app.movePanel(SidePanelKind.viewer, DockEdge.bottom);
    app.movePanel(SidePanelKind.tags, DockEdge.bottom);
    app.movePanel(SidePanelKind.study, DockEdge.left);
    await settle(t);
    await expectLater(
        find.byKey(key), matchesGoldenFile('goldens/dock_split_pdf.png'));
    app.cancelPendingSave();
  });
}
