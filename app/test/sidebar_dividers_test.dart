// Dividers between pages and between notebooks (issue #117): where they stay
// when the things around them move, that no label is lost, and that a device
// from before them is not harmed and does no harm.
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/sidebar.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('stored form: none, plain, labelled, and one from a later build', () {
    TreeNode n(String? d) => TreeNode(kind: NodeKind.page, divider: d);
    expect(n(null).dividerLabel, isNull);
    expect(n(TreeNode.dividerOf(null)).dividerLabel, isNull);
    expect(n(TreeNode.dividerOf('')).dividerLabel, '');
    expect(n(TreeNode.dividerOf(' Assignments ')).dividerLabel, 'Assignments');
    expect(n('{"v":2}').dividerLabel, isNull);
  });

  group('in the log', () {
    Op upsert(int n, Map<String, dynamic> d) => Op(
        lamport: n,
        device: 'dev',
        seq: n,
        timestamp: n,
        kind: OpKind.nodeUpsert,
        data: {'id': 'p1', 'kind': 'page', 'title': 'Page', ...d});

    test('a device from before dividers renames the page and leaves it', () {
      final m = Materializer()
        ..apply(upsert(1, {'divider': '-Exams'}))
        ..apply(upsert(2, {'title': 'Renamed'}));
      expect(m.nodes['p1']!.divider, '-Exams');
    });

    test('taking one off reaches the others', () {
      final m = Materializer()
        ..apply(upsert(1, {'divider': '-'}))
        ..apply(upsert(2, {'divider': ''}));
      expect(m.nodes['p1']!.divider, isEmpty);
    });

    test('a page without one reads as it always did', () {
      final m = Materializer()..apply(upsert(1, {}));
      expect(m.nodes['p1']!.toJson().containsKey('divider'), isFalse);
    });
  });

  group('in a notebook', () {
    late Directory tmp;
    late Repository repo;
    late AppState app;
    late String nb, section;

    setUp(() async {
      if (!haveSqlite) return;
      tmp = Directory.systemTemp.createTempSync('onote_dividers_');
      repo = await Repository.openAt(tmp);
      nb = (await repo.createNotebook('Dividers')).id;
      app = AppState(repo)
        ..notebookId = nb
        ..spellCheckEnabled = false;
      app.reloadNodes();
      section = app.nodes.firstWhere((n) => n.kind == NodeKind.section).id;
      app.renameNode(app.pagesOf(section).first.id, 'A');
      for (final t in ['B', 'C', 'D']) {
        await app.selectPage(app.pagesOf(section).last.id);
        await app.addPage(sectionId: section);
        app.renameNode(app.pageId!, t);
      }
    });

    tearDown(() {
      if (!haveSqlite) return;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    String id(String title) =>
        app.pagesOf(section).firstWhere((p) => p.title == title).id;

    /// The section as it is drawn: titles, with `|label` for a divider.
    /// Read back from the file, not from memory.
    String drawn() {
      app.reloadNodes();
      return [
        for (final p in app.pagesOf(section)) ...[
          if (p.dividerLabel case final d?) '|$d',
          p.title,
        ]
      ].join(' ');
    }

    void check(String what, void Function() body) => test(what, () {
          if (!haveSqlite) return markTestSkipped('sqlite unavailable');
          app.setPageDivider(id('C'), 'Exams');
          expect(drawn(), 'A B |Exams C D');
          body();
        });

    check('label, plain, and off again, each undone', () {
      app.setPageDivider(id('C'), '');
      expect(drawn(), 'A B | C D');
      app.undo();
      expect(drawn(), 'A B |Exams C D');
      app.setPageDivider(id('C'), null);
      expect(drawn(), 'A B C D');
      app.undo();
      expect(drawn(), 'A B |Exams C D');
      app.undo();
      expect(drawn(), 'A B C D');
      app.redo();
      expect(drawn(), 'A B |Exams C D');
    });

    check('it stays in place when the page under it is dragged away', () {
      app.reorderNode(id('C'), id('A'), after: false);
      expect(drawn(), 'C A B |Exams D');
      app.undo();
      expect(drawn(), 'A B |Exams C D');
      app.moveNodeToEnd(id('C'));
      expect(drawn(), 'A B |Exams D C');
    });

    check('a page dropped just above the first one under it joins them', () {
      app.reorderNode(id('A'), id('C'), after: false);
      expect(drawn(), 'B |Exams A C D');
      app.reorderNode(id('A'), id('B'), after: true);
      expect(drawn(), 'B A |Exams C D');
    });

    check('Move up and Move down step over it', () {
      app.moveNode(id('C'), -1);
      expect(drawn(), 'A C |Exams B D');
      app.moveNode(id('C'), 1);
      expect(drawn(), 'A B |Exams C D');
    });

    check('sorting keeps each side of it apart', () {
      app.renameNode(id('A'), 'Z');
      app.renameNode(id('C'), 'Y');
      app.sortSection(section, byTitle: true);
      expect(drawn(), 'B Z |Exams D Y');
    });

    check('making the page a subpage leaves it for the next one', () {
      app.indentPage(id('C'), 1);
      expect(drawn(), 'A B C |Exams D');
    });

    test('deleting the page keeps it, and undo puts all of it back', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      app.setPageDivider(id('C'), 'Exams');
      final c = id('C');
      await app.deleteNode(c);
      expect(drawn(), 'A B |Exams D');
      await app.restoreDeleted(c);
      expect(drawn(), 'A B |Exams C D');
    });

    check('two in a row: neither label is written over', () {
      app.setPageDivider(id('D'), 'Later');
      app.reorderNode(id('C'), id('A'), after: false);
      expect(drawn(), contains('|Exams'));
      expect(drawn(), contains('|Later'));
      app.movePageDivider(id('C'), id('D'), after: false);
      expect(drawn(), contains('|Exams'));
    });

    check('dragging the divider itself', () {
      app.movePageDivider(id('C'), id('A'), after: true);
      expect(drawn(), 'A |Exams B C D');
      app.movePageDivider(id('B'), id('D'), after: false);
      expect(drawn(), 'A B C |Exams D');
      app.movePageDivider(id('D'), id('D'), after: true);
      expect(drawn(), 'A B C |Exams D', reason: 'nothing below to divide');
      app.undo();
      expect(drawn(), 'A |Exams B C D');
    });

    check('a write that says nothing about it does not take it off', () {
      final n = app.node(id('C'))!;
      app.importNode(
          nb,
          TreeNode(
              id: n.id,
              kind: n.kind,
              parentId: n.parentId,
              title: 'C',
              position: n.position,
              createdAt: n.createdAt));
      expect(drawn(), 'A B |Exams C D');
    });

    test('a duplicate has none, and an older notebook opens and takes one',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      app.setPageDivider(id('C'), 'Exams');
      await app.duplicatePage(id('C'));
      expect('|Exams'.allMatches(drawn()).length, 1);

      final file = repo.notebooks.single.file;
      final a = id('A');
      repo.closeNotebook(nb);
      final raw = sqlite3.open(file);
      raw.execute('ALTER TABLE nodes DROP COLUMN divider;');
      raw.dispose();
      app.reloadNodes();
      app.setPageDivider(a, '');
      expect(drawn(), startsWith('| A B'));
    });

    test('between notebooks', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final two = (await repo.createNotebook('Two')).id;
      final three = (await repo.createNotebook('Three')).id;
      final names = {nb: 'One', two: 'Two', three: 'Three'};
      String rows() => [
            for (final r in app.notebookRows)
              names[r] ?? '|${AppState.notebookDividerLabel(r)}'
          ].join(' ');
      String line() => app.notebookRows.firstWhere(AppState.isNotebookDivider);

      app.addNotebookDivider(three);
      expect(rows(), 'One Two | Three');
      app.labelNotebookDivider(line(), 'Uni: year 2');
      expect(rows(), 'One Two |Uni: year 2 Three');
      expect(app.orderedNotebooks.map((n) => n.id), [nb, two, three]);
      // The order in Manage has no dividers; each keeps its side.
      app.moveNotebookTo(nb, 1);
      expect(rows(), 'Two One |Uni: year 2 Three');
      app.moveNotebookTo(three, 0);
      expect(rows(), 'Three Two One |Uni: year 2');
      app.moveNotebookRow(line(), two);
      expect(rows(), 'Three |Uni: year 2 Two One');
      app.removeNotebookDivider(line());
      expect(rows(), 'Three Two One');
    });

    testWidgets('right-click adds one, labels it and takes it off', (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      app.navSectionsW = 160;
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        home: Scaffold(
          body: ListenableBuilder(
            listenable: app,
            builder: (_, __) => Row(children: [
              SizedBox(width: 420, child: Sidebar(app: app)),
            ]),
          ),
        ),
      ));
      await t.pumpAndSettle();
      await t.tap(find.text('C'), buttons: kSecondaryButton);
      await t.pumpAndSettle();
      await t.tap(find.text('Add divider'));
      await t.pumpAndSettle();
      expect(drawn(), 'A B | C D');

      final line = find.byKey(ValueKey('divider-${id('C')}'));
      await t.tap(line, buttons: kSecondaryButton);
      await t.pumpAndSettle();
      await t.tap(find.text('Add label'));
      await t.pumpAndSettle();
      await t.enterText(
          find.descendant(of: line, matching: find.byType(TextField)), 'Exams');
      await t.testTextInput.receiveAction(TextInputAction.done);
      await t.pumpAndSettle();
      expect(drawn(), 'A B |Exams C D');
      expect(find.text('Exams'), findsOneWidget);

      // Dragged between A and B: onto the lower edge of A.
      final a = t.getRect(find.text('A'));
      final g = await t.startGesture(t.getCenter(find.text('Exams')));
      await g.moveBy(const Offset(0, -24));
      await t.pump();
      await g.moveTo(Offset(a.center.dx, a.bottom + 4));
      await t.pump();
      await g.moveBy(const Offset(0, 1));
      await t.pump();
      await g.up();
      await t.pumpAndSettle();
      expect(drawn(), 'A |Exams B C D');

      await t.tap(find.text('Exams'), buttons: kSecondaryButton);
      await t.pumpAndSettle();
      await t.tap(find.text('Remove'));
      await t.pumpAndSettle();
      expect(drawn(), 'A B C D');
      expect(t.takeException(), isNull);
      app.cancelPendingSave();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });
  });
}
