// A pinch over the PDF viewer, in the real app with real pdfium.
//
// Made-up touchpad and touch events are fed in at a point away from the
// middle, and the spot on the page under that point must stay under it. The
// touchpad events carry the shift Windows sends with a pinch (which already
// stands for zooming about the cursor); with the viewer's own handling back
// on, the page slides away, which is how the cause of the Windows fault is
// shown rather than guessed.
//
//     xvfb-run -a flutter test integration_test/viewer_pinch_test.dart -d linux
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/viewer_session.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';
import 'package:openote/ui/pdf_viewer_pane.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdfrx/pdfrx.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late Directory tmp;
  late Repository repo;
  late AppState app;

  Future<ViewerControls> open(WidgetTester t) async {
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_pinch_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Viewer');
    final doc = pw.Document();
    for (var i = 1; i <= 6; i++) {
      doc.addPage(pw.Page(
          build: (_) => pw.Column(children: [
                pw.Text('Page $i', style: const pw.TextStyle(fontSize: 40)),
                for (var j = 0; j < 30; j++)
                  pw.Text('Line $j of page $i, the quick brown fox'),
              ])));
    }
    final bytes = Uint8List.fromList(await doc.save());
    final hash = repo.putBlob(nb.id, bytes, 'application/pdf');
    app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    await app
        .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    app.markOnboardingSeen();
    t.view.physicalSize = const Size(1600, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: AppShell(app: app),
    ));
    await t.pump(const Duration(milliseconds: 900));
    app.openViewer(ViewerSession(hash: hash, title: 'Lecture'));
    await t.pump(const Duration(milliseconds: 100));
    final c = app.viewer!.controls as ViewerControls;
    for (var i = 0; i < 200 && !c.controller.isReady; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(c.controller.isReady, isTrue, reason: 'pdfium opened the file');
    await t.pump(const Duration(milliseconds: 500));
    return c;
  }

  /// The spot on the page under [global], in page units.
  Offset page(ViewerControls c, Offset global) =>
      c.controller.globalToDocument(global)!;

  /// A touchpad pinch about [at], [steps] long to [scale], each sample
  /// carrying the shift Windows sends with it.
  Future<void> touchpadPinch(
      WidgetTester t, ViewerControls c, Offset at, double scale) async {
    final view = t.getTopLeft(find.byType(PdfViewer));
    final local = at - view;
    final o0 = Offset(c.controller.value.getTranslation().x,
        c.controller.value.getTranslation().y);
    final pad = TestPointer(7, PointerDeviceKind.trackpad);
    await t.sendEventToBinding(pad.panZoomStart(at));
    const steps = 8;
    for (var i = 1; i <= steps; i++) {
      final s = 1 + (scale - 1) * i / steps;
      // The content grows about the cursor, so its corner moves like this.
      final shift = (local - o0) * (1 - s);
      await t.sendEventToBinding(pad.panZoomUpdate(at, scale: s, pan: shift));
      await t.pump(const Duration(milliseconds: 30));
    }
    await t.sendEventToBinding(pad.panZoomEnd());
    await t.pump(const Duration(milliseconds: 300));
  }

  Offset offCentre(WidgetTester t) {
    final r = t.getRect(find.byType(PdfViewer));
    return r.topLeft + Offset(r.width * .72, r.height * .68);
  }

  testWidgets('a touchpad pinch keeps the page under the cursor', (t) async {
    PdfViewerPane.readsPinch = true;
    final c = await open(t);
    final at = offCentre(t);
    final z0 = c.controller.currentZoom;
    final before = page(c, at);
    await touchpadPinch(t, c, at, 1.8);
    final after = page(c, at);
    final drift = (after - before).distance * c.controller.currentZoom;
    // ignore: avoid_print
    print('touchpad, new: zoom ${z0.toStringAsFixed(2)} to '
        '${c.controller.currentZoom.toStringAsFixed(2)}, drift '
        '${drift.toStringAsFixed(1)} px');
    expect(c.controller.currentZoom, greaterThan(z0 * 1.5));
    expect(drift, lessThan(2));
  });

  testWidgets('the viewer\'s own handling slides the page away (the cause)',
      (t) async {
    PdfViewerPane.readsPinch = false;
    addTearDown(() => PdfViewerPane.readsPinch = true);
    final c = await open(t);
    final at = offCentre(t);
    final before = page(c, at);
    await touchpadPinch(t, c, at, 1.8);
    final after = page(c, at);
    final drift = (after - before).distance * c.controller.currentZoom;
    // ignore: avoid_print
    print('touchpad, old: drift ${drift.toStringAsFixed(1)} px, page point '
        'moved by ${(after - before)}');
    expect(drift, greaterThan(20));
  });

  testWidgets('two fingers pinch about the point between them', (t) async {
    PdfViewerPane.readsPinch = true;
    final c = await open(t);
    final mid = offCentre(t);
    final z0 = c.controller.currentZoom;
    final before = page(c, mid);
    final a = await t.startGesture(mid - const Offset(40, 0),
        kind: PointerDeviceKind.touch);
    final b = await t.startGesture(mid + const Offset(40, 0),
        kind: PointerDeviceKind.touch);
    for (var i = 1; i <= 8; i++) {
      await a.moveTo(mid - Offset(40 + 12.0 * i, 0));
      await b.moveTo(mid + Offset(40 + 12.0 * i, 0));
      await t.pump(const Duration(milliseconds: 30));
    }
    await a.up();
    await b.up();
    await t.pump(const Duration(milliseconds: 300));
    final drift = (page(c, mid) - before).distance * c.controller.currentZoom;
    // ignore: avoid_print
    print('touch: zoom ${z0.toStringAsFixed(2)} to '
        '${c.controller.currentZoom.toStringAsFixed(2)}, drift '
        '${drift.toStringAsFixed(1)} px');
    expect(c.controller.currentZoom, greaterThan(z0 * 1.5));
    expect(drift, lessThan(2));
  });

  testWidgets('both fingers dragging together carry the page along', (t) async {
    PdfViewerPane.readsPinch = true;
    final c = await open(t);
    final mid = offCentre(t);
    final before = page(c, mid);
    final a = await t.startGesture(mid - const Offset(40, 0),
        kind: PointerDeviceKind.touch);
    final b = await t.startGesture(mid + const Offset(40, 0),
        kind: PointerDeviceKind.touch);
    const to = Offset(0, -150); // up: the page is as wide as the view
    for (var i = 1; i <= 8; i++) {
      await a.moveTo(mid - const Offset(40, 0) + to * (i / 8));
      await b.moveTo(mid + const Offset(40, 0) + to * (i / 8));
      await t.pump(const Duration(milliseconds: 30));
    }
    await a.up();
    await b.up();
    await t.pump(const Duration(milliseconds: 300));
    // The page point that was under the middle is under it now, moved.
    final now = page(c, mid + to);
    final drift = (now - before).distance * c.controller.currentZoom;
    // ignore: avoid_print
    print('touch drag: drift ${drift.toStringAsFixed(1)} px');
    expect(drift, lessThan(3));
  });

  testWidgets('pinching while both fingers move carries the page too',
      (t) async {
    PdfViewerPane.readsPinch = true;
    final c = await open(t);
    final mid = offCentre(t);
    final z0 = c.controller.currentZoom;
    final before = page(c, mid);
    final a = await t.startGesture(mid - const Offset(40, 0),
        kind: PointerDeviceKind.touch);
    final b = await t.startGesture(mid + const Offset(40, 0),
        kind: PointerDeviceKind.touch);
    const to = Offset(-70, -80);
    var focal = mid;
    for (var i = 1; i <= 10; i++) {
      focal = mid + to * (i / 10);
      await a.moveTo(focal - Offset(40 + 8.0 * i, 0));
      await b.moveTo(focal + Offset(40 + 8.0 * i, 0));
      await t.pump(const Duration(milliseconds: 30));
    }
    await a.up();
    await b.up();
    await t.pump(const Duration(milliseconds: 300));
    final drift = (page(c, focal) - before).distance * c.controller.currentZoom;
    // ignore: avoid_print
    print('touch pinch and drag: zoom ${z0.toStringAsFixed(2)} to '
        '${c.controller.currentZoom.toStringAsFixed(2)}, drift '
        '${drift.toStringAsFixed(1)} px');
    expect(c.controller.currentZoom, greaterThan(z0 * 1.5));
    // The page point that began under the middle ends under where it went,
    // unless the page's edge stopped it.
    expect(drift, lessThan(6));
  });
}
