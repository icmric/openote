// The export dialog (v1.0.3 S12): opened on what you pointed at, PDF chosen,
// the page group offered where a page has one, and every item of the old
// Export menu still reachable from it (export.md, build step 5).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/export_request.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/export_dialog.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late String section, top, sub;

  Future<void> open(WidgetTester tester, {String? node, ExportScope? scope}) async {
    AppState.syncLogEnabled = false;
    await tester.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_expdlg_');
      repo = await Repository.openAt(tmp);
      final nb = (await repo.createNotebook('Chemistry')).id;
      app = AppState(repo)..notebookId = nb;
      app.reloadNodes();
      section = app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
      top = app
          .importNode(nb, TreeNode(kind: NodeKind.page, parentId: section, title: 'Acids', position: 'z1'))
          .id;
      sub = app
          .importNode(nb, TreeNode(kind: NodeKind.page, parentId: section, title: 'pH', position: 'z2', level: 1))
          .id;
      app.importPage(nb, top, const [], PageProps());
      app.importPage(nb, sub, const [], PageProps());
      app.reloadNodes();
    });
    addTearDown(() {
      AppState.syncLogEnabled = true;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () => showExportDialog(context, app,
              nodeId: node == null ? null : (node == 'sub' ? sub : section),
              scope: scope),
          child: const Text('open'),
        ),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('on a subpage: Page chosen, PDF chosen, the whole page group '
      'offered, and the old page-only items under More formats',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(tester, node: 'sub');
    expect(tester.takeException(), isNull);
    final seg = tester.widget<SegmentedButton<ExportScope>>(
        find.byKey(const ValueKey('export-scope')));
    expect(seg.selected, {ExportScope.page});
    expect(find.text('Page'), findsOneWidget);
    expect(find.text('Section'), findsOneWidget);
    expect(find.text('Notebook'), findsOneWidget);
    expect(find.text('Group'), findsNothing, reason: 'it is in no group');

    final pdf = tester.widget<RadioListTile<ExportFormat>>(
        find.byKey(const ValueKey('export-format-pdf')));
    expect(pdf.value, ExportFormat.pdf);
    expect(find.text('Markdown'), findsOneWidget);
    expect(find.text('Openote file'), findsOneWidget);

    // The whole page group: Acids and pH, as one.
    expect(find.text('The whole page group, 2 pages'), findsOneWidget);
    expect(find.text('1 page · Chemistry'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('export-whole-group')));
    await tester.pumpAndSettle();
    expect(find.text('2 pages · Chemistry'), findsOneWidget);
    expect(find.text('Acids'), findsOneWidget, reason: 'named after its top');

    // The old Export menu, item by item.
    await tester.tap(find.text('More formats for one page'));
    await tester.pumpAndSettle();
    for (final old in ['PDF — picture of the page',
        'For Obsidian Canvas (.canvas)', 'Just the drawing (.inkml)',
        'Print…']) {
      expect(find.text(old), findsOneWidget, reason: '"$old" is reachable');
    }
    expect(find.text('Choose where to save…'), findsOneWidget);
  });

  testWidgets('on a section: Section chosen, and Notebook takes every page',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(tester, node: 'section');
    final seg = tester.widget<SegmentedButton<ExportScope>>(
        find.byKey(const ValueKey('export-scope')));
    expect(seg.selected, {ExportScope.section});
    expect(find.text('More formats for one page'), findsNothing);
    await tester.tap(find.text('Notebook'));
    await tester.pumpAndSettle();
    expect(find.textContaining('pages'), findsWidgets);
    expect(find.text('Print…'), findsNothing,
        reason: 'print is for a page or a section');
  });

  testWidgets('fits a phone', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await open(tester, node: 'sub');
    tester.view.physicalSize = const Size(390, 800);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
