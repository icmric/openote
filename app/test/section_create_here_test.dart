// Making sections and groups from wherever the right-click is (owner, 1 Dec):
// "anywhere in a notebook section list i right click id like to be able to
// create a new section and have it inserted there", with "the carret in the
// section title box" so the name can be typed straight away. Sorting pages
// moved to the page list, and groups can be dragged into order.
//
// Whole window, mouse right-clicks, and the name typed through the keyboard
// connection (not `enterText`, which would focus the field for us and hide
// exactly the bug this guards).
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/app_shell.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;
  late String term1, term2, groupA, groupB, inA;

  Future<void> shell(WidgetTester tester) async {
    AppState.syncLogEnabled = false;
    await tester.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_createhere_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Here');
      app = AppState(repo)
        ..notebookId = nb.id
        ..spellCheckEnabled = false;
      app.reloadNodes();
      String add(NodeKind k, String title, String pos, {String? parent}) {
        final n = app.importNode(nb.id,
            TreeNode(kind: k, title: title, parentId: parent, position: pos));
        if (k == NodeKind.section) {
          final p = app.importNode(nb.id,
              TreeNode(kind: NodeKind.page, parentId: n.id, title: 'Notes'));
          app.importPage(nb.id, p.id, const [], PageProps());
        }
        return n.id;
      }

      // The seeded section goes; these are the ones the test reads. Positions
      // in the app's own form, which a new one (the time) sorts after.
      for (final n in app.importNodes(nb.id)) {
        if (n.parentId == null) app.importPurgeNode(nb.id, n.id);
      }
      groupA = add(NodeKind.sectionGroup, 'Year 11', 'a000000000000001');
      groupB = add(NodeKind.sectionGroup, 'Year 12', 'a000000000000002');
      inA = add(NodeKind.section, 'Maths', 'a000000000000003', parent: groupA);
      term1 = add(NodeKind.section, 'Term 1', 'a000000000000004');
      term2 = add(NodeKind.section, 'Term 2', 'a000000000000005');
      app.reloadNodes();
      await app.selectPage(app.pagesOf(term1).first.id);
    });
    app.markOnboardingSeen();
    tester.view.physicalSize = const Size(1400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() {
      AppState.syncLogEnabled = true;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: AppShell(app: app),
    ));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();
  }

  Future<void> rightClick(WidgetTester tester, Finder f) async {
    await tester.tapAt(tester.getCenter(f.first),
        buttons: kSecondaryMouseButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
  }

  Future<void> choose(WidgetTester tester, String item) async {
    await tester.tap(find.text(item).last);
    await tester.runAsync(
        // sleep-ok: making a section writes its first page to disk
        () => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pumpAndSettle();
  }

  /// Type [name] into whatever has the keyboard, and press Enter.
  Future<void> typeName(WidgetTester tester, String name) async {
    tester.testTextInput.enterText(name);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
  }

  List<String> order(String? parent, NodeKind kind) => [
        for (final n
            in app.nodes
                .where((n) => n.kind == kind && n.parentId == parent)
                .toList()
              ..sort((a, b) => a.position.compareTo(b.position)))
          n.title
      ];

  testWidgets(
      'a section\'s menu makes a section just below it, with its name '
      'ready to type', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(tester);
    await rightClick(tester, find.text('Term 1'));
    expect(find.text('New section'), findsOneWidget);
    expect(find.text('New group'), findsOneWidget);
    expect(find.text('Sort by name'), findsNothing,
        reason: 'sorting is about pages, so it is with the pages now');
    await choose(tester, 'New section');
    await typeName(tester, 'Physics');
    expect(order(null, NodeKind.section), ['Term 1', 'Physics', 'Term 2'],
        reason: 'below the one right-clicked, and named as typed');
  });

  testWidgets('a group\'s menu makes a section inside it, name ready',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(tester);
    await rightClick(tester, find.text('Year 11'));
    await choose(tester, 'New section');
    await typeName(tester, 'Chemistry');
    expect(order(groupA, NodeKind.section), ['Maths', 'Chemistry']);
  });

  testWidgets('New group from a section in a group goes just below that group',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(tester);
    await rightClick(tester, find.text('Maths'));
    await choose(tester, 'New group');
    await typeName(tester, 'Electives');
    expect(order(null, NodeKind.sectionGroup),
        ['Year 11', 'Electives', 'Year 12']);
  });

  testWidgets('a page\'s menu and the empty page list sort the pages',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(tester);
    await rightClick(tester, find.text('Notes'));
    expect(find.text('Sort by name'), findsOneWidget);
    expect(find.text('Sort by last edit'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();

    final plus = tester.getRect(find.byKey(const ValueKey('nav-add-page')));
    await tester.tapAt(Offset(plus.left - 40, plus.bottom + 500),
        buttons: kSecondaryMouseButton, kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(find.text('Sort by name'), findsOneWidget);
    expect(find.text('New page'), findsOneWidget);
  });

  testWidgets('a group can be dragged above another', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(tester);
    expect(order(null, NodeKind.sectionGroup), ['Year 11', 'Year 12']);
    final from = tester.getCenter(find.text('Year 12'));
    final to = tester.getRect(find.text('Year 11'));
    final g = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(0, -10));
    await tester.pump();
    await g.moveTo(Offset(to.center.dx, to.top + 2));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(order(null, NodeKind.sectionGroup), ['Year 12', 'Year 11']);
    expect(app.node(inA)!.parentId, groupA, reason: 'its sections came too');
    expect(app.node(groupB)!.parentId, isNull);
  });

  Future<void> ctrl(WidgetTester tester, LogicalKeyboardKey key,
      {bool shift = false}) async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(key);
    if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
  }

  testWidgets('Ctrl+Z puts a dragged group back, and redo moves it again',
      (tester) async {
    // Owner, 1 Dec: "ctrl + z doesnt undo a group move".
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(tester);
    final from = tester.getCenter(find.text('Year 12'));
    final to = tester.getRect(find.text('Year 11'));
    final g = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(0, -10));
    await tester.pump();
    await g.moveTo(Offset(to.center.dx, to.top + 2));
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(order(null, NodeKind.sectionGroup), ['Year 12', 'Year 11']);

    await ctrl(tester, LogicalKeyboardKey.keyZ);
    expect(order(null, NodeKind.sectionGroup), ['Year 11', 'Year 12'],
        reason: 'back where it was');
    await ctrl(tester, LogicalKeyboardKey.keyZ, shift: true);
    expect(order(null, NodeKind.sectionGroup), ['Year 12', 'Year 11'],
        reason: 'and redo moves it again');
  });

  testWidgets('Move down from the menu is undone by Ctrl+Z too',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(tester);
    await rightClick(tester, find.text('Term 1'));
    await choose(tester, 'Move down');
    expect(order(null, NodeKind.section), ['Term 2', 'Term 1']);
    await ctrl(tester, LogicalKeyboardKey.keyZ);
    expect(order(null, NodeKind.section), ['Term 1', 'Term 2']);
  });

  testWidgets('a section dropped on a group still goes into it',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await shell(tester);
    final from = tester.getCenter(find.text('Term 2'));
    final to = tester.getCenter(find.text('Year 12'));
    final g = await tester.startGesture(from, kind: PointerDeviceKind.mouse);
    await g.moveBy(const Offset(0, -10));
    await tester.pump();
    await g.moveTo(to);
    await tester.pump();
    await g.up();
    await tester.pumpAndSettle();
    expect(app.node(term2)!.parentId, groupB);
  });
}
