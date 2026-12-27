// How long the app's own thread takes per pointer move while the viewer is
// dragged and resized, with a real multi-page PDF open.
//
//     ONOTE_PERF=1 flutter test test/viewer_drag_perf_test.dart
//
// Wall-clock time for build, layout and paint of each frame (the raster thread
// is not in a widget test). Prints a table; asserts nothing, because wall
// clocks differ between machines. Needs pdfium beside the test runner (see
// support/pdfium.dart).
import 'dart:io';

import 'package:flutter/material.dart';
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
import 'package:openote/ui/floating_viewer.dart';
import 'package:openote/ui/side_panel.dart';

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
  final on = Platform.environment['ONOTE_PERF'] == '1';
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
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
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

  Future<String> realPdf(WidgetTester t) async {
    final doc = pw.Document();
    for (var i = 1; i <= 40; i++) {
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

  final rows = <String>[];

  Future<void> measure(WidgetTester t, String name, Offset from, Offset to,
      int steps) async {
    final times = <double>[];
    final g = await t.startGesture(from);
    await t.pump(const Duration(milliseconds: 16));
    final sw = Stopwatch();
    for (var i = 1; i <= steps; i++) {
      sw.reset();
      sw.start();
      await g.moveTo(Offset.lerp(from, to, i / steps)!);
      await t.pump(const Duration(microseconds: 16667));
      sw.stop();
      times.add(sw.elapsedMicroseconds / 1000);
    }
    await g.up();
    await t.pumpAndSettle();
    times.sort();
    double q(double f) => times[((times.length - 1) * f).round()];
    rows.add('${name.padRight(44)} steps ${steps.toString().padLeft(3)}  '
        'median ${q(.5).toStringAsFixed(1).padLeft(6)} ms  '
        'p95 ${q(.95).toStringAsFixed(1).padLeft(6)} ms  '
        'worst ${times.last.toStringAsFixed(1).padLeft(6)} ms');
  }

  testWidgets('dragging and resizing the viewer', (t) async {
    if (!on || !haveSqlite) return;
    await start(t);
    final h = await realPdf(t);
    app.openViewer(ViewerSession(hash: h, title: 'Week 10.pdf'));
    await settle(t);
    final title = find.byKey(const ValueKey('viewer-title'));
    for (final steps in [60, 12]) {
      final c = t.getCenter(title);
      await measure(t, 'float: move across the page', c, c + const Offset(-300, 160), steps);
      final c2 = t.getCenter(title);
      await measure(t, 'float: move back', c2, c2 + const Offset(300, -160), steps);
      // The bottom-right corner grip.
      final r = app.viewerRect!;
      final corner = t.getTopLeft(find.byType(FloatingViewer)) +
          Offset(r.right - 3, r.bottom - 3);
      await measure(t, 'float: resize from the corner', corner, corner + const Offset(-200, -150), steps);
    }
    // Docked right, then pulled out by the top bar and dragged on.
    app.movePanel(SidePanelKind.viewer, DockEdge.right);
    await settle(t);
    final grab = t.getCenter(find.byKey(const ValueKey('panel-move')));
    await measure(t, 'docked: pull out by the icon and drag on', grab, const Offset(700, 400), 60);
    app.movePanel(SidePanelKind.viewer, DockEdge.right);
    await settle(t);
    final bar = t.getTopLeft(find.byType(PanelHeader).first) + const Offset(120, 14);
    await measure(t, 'docked: pull out by the bar and drag on', bar, const Offset(700, 400), 60);
    // ignore: avoid_print
    print('\n${rows.join('\n')}\n');
    app.cancelPendingSave();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 3));
  });
}
