// Frames of the docking motion, for a short film of how it feels.
//
//     ONOTE_FRAMES=/tmp/frames flutter test test/docking_motion_test.dart
//
// Not an assertion: every frame is 1/60 s of the app's own clock, written as a
// PNG, and ffmpeg joins them. The pdf needs pdfium beside the test runner (see
// support/pdfium.dart).
import 'dart:io';
import 'dart:ui' as ui;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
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
  final out = Platform.environment['ONOTE_FRAMES'];
  final on = out != null;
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

  var n = 0;
  Future<void> frame(WidgetTester t, {bool pdf = false}) async {
    await t.pump(const Duration(microseconds: 16667));
    await t.runAsync(() async {
      // sleep-ok: lets pdfium's own isolate draw between frames
      if (pdf) await Future<void>.delayed(const Duration(milliseconds: 25));
      final b = key.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final img = await b.toImage(pixelRatio: .75);
      final d = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$out/f${(n++).toString().padLeft(5, '0')}.png')
          .writeAsBytesSync(d!.buffer.asUint8List());
    });
  }

  Future<void> hold(WidgetTester t, int frames, {bool pdf = false}) async {
    for (var i = 0; i < frames; i++) {
      await frame(t, pdf: pdf);
    }
  }

  /// Drags from [from] through [to] over [frames] frames, then lets go.
  Future<void> drag(WidgetTester t, Offset from, Offset to, int frames,
      {bool pdf = false, int rest = 12}) async {
    final g = await t.startGesture(from);
    await hold(t, 6, pdf: pdf);
    for (var i = 1; i <= frames; i++) {
      final k = Curves.easeInOut.transform(i / frames);
      await g.moveTo(Offset.lerp(from, to, k)!);
      await frame(t, pdf: pdf);
    }
    await hold(t, rest, pdf: pdf);
    await g.up();
  }

  testWidgets('the film', (t) async {
    if (!on || !haveSqlite) return;
    Directory(out).createSync(recursive: true);
    await start(t);
    await hold(t, 30);

    // 1. A panel slides in, then is dragged to the bottom.
    app.showPanel(SidePanelKind.study);
    await hold(t, 36);
    await drag(t, t.getCenter(find.byKey(const ValueKey('panel-move'))),
        const Offset(700, 870), 40);
    await hold(t, 45);

    // 2. A second panel beside it on the bottom.
    app.showPanel(SidePanelKind.planner);
    await hold(t, 36);
    await drag(t, t.getCenter(find.byKey(const ValueKey('panel-move')).first),
        const Offset(900, 870), 40);
    await hold(t, 45);

    // 3. The divider between them dragged, then the whole group made taller.
    final div = find.byKey(const ValueKey('dock-divider-0'));
    await drag(t, t.getCenter(div), t.getCenter(div) + const Offset(260, 0), 40,
        rest: 20);
    final bar = find.byKey(const ValueKey('panel-sheet-resize'));
    await drag(t, t.getCenter(bar), t.getCenter(bar) - const Offset(0, 140), 36,
        rest: 20);
    await hold(t, 30);

    final bar2 = find.byKey(const ValueKey('panel-sheet-resize'));
    await drag(t, t.getCenter(bar2), t.getCenter(bar2) + const Offset(0, 230), 30,
        rest: 10);

    // A third, dropped in the middle: the two make room where it will go.
    app.showPanel(SidePanelKind.tags);
    await hold(t, 36);
    final mid = t.getCenter(find.byKey(const ValueKey('dock-divider-0')));
    await drag(t, t.getCenter(find.byKey(const ValueKey('panel-move')).first),
        Offset(mid.dx, 870), 44);
    await hold(t, 40);
    final d1 = find.byKey(const ValueKey('dock-divider-1'));
    await drag(t, t.getCenter(d1), t.getCenter(d1) - const Offset(220, 0), 36,
        rest: 24);
    await hold(t, 30);
    app.closePanel(SidePanelKind.study);
    app.closePanel(SidePanelKind.planner);
    app.closePanel(SidePanelKind.tags);
    await hold(t, 40);

    // 4. A tag panel on the right, stacked with another.
    app.showPanel(SidePanelKind.tags);
    await hold(t, 40);
    app.movePanel(SidePanelKind.review, DockEdge.right);
    await hold(t, 50);
    app.closePanel(SidePanelKind.tags);
    app.closePanel(SidePanelKind.review);
    await hold(t, 40);

    // 5. The PDF as a window, snapped to the right.
    final h = await realPdf(t);
    app.openViewer(ViewerSession(hash: h, title: 'Lecture 3.pdf'));
    for (var i = 0; i < 25; i++) {
      await frame(t, pdf: true);
    }
    await hold(t, 40, pdf: true);
    final title = find.byKey(const ValueKey('viewer-title'));
    await drag(t, t.getCenter(title) - const Offset(150, 0),
        const Offset(1590, 450), 50,
        pdf: true);
    await hold(t, 70, pdf: true);
    // And on to the bottom: the pages should not go blank on the way.
    app.movePanel(SidePanelKind.viewer, DockEdge.bottom);
    await hold(t, 70, pdf: true);
    app.cancelPendingSave();
  });
}
