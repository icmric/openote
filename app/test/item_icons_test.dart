// Icons on notebooks, sections and pages (issue #117): what is saved, and that
// a notebook shared with a device from before icons keeps them.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/materializer.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/theme/item_icons.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/icon_colour_panel.dart';
import 'package:openote/ui/sidebar.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  group('emoji', () {
    test('the last emoji typed is the one kept, whole', () {
      expect(emojiToken('📚'), 'e:📚');
      expect(emojiToken('hello 📚 ✈️'), 'e:✈️');
      // One picture made of several characters stays one picture.
      expect(emojiToken('👩‍🔬'), 'e:👩‍🔬');
      expect(emojiToken('🇦🇺'), 'e:🇦🇺');
    });

    test('writing is not an emoji', () {
      expect(emojiToken('notes 12'), isNull);
      expect(emojiToken(''), isNull);
    });

    test('a token from another device is held to the same rule', () {
      expect(emojiOf('e:📚'), '📚');
      expect(emojiOf('e:a whole sentence'), isNull);
      expect(emojiOf('book'), isNull);
      expect(emojiOf(null), isNull);
    });
  });

  group('in the log', () {
    Op upsert(int n, Map<String, dynamic> d) => Op(
        lamport: n,
        device: 'dev',
        seq: n,
        timestamp: n,
        kind: OpKind.nodeUpsert,
        data: {'id': 'p1', 'kind': 'page', 'title': 'Page', ...d});

    test('a device from before icons renames the page and leaves its icon', () {
      final m = Materializer()
        ..apply(upsert(1, {'icon': 'book'}))
        ..apply(upsert(2, {'title': 'Renamed'}));
      expect(m.nodes['p1']!.icon, 'book');
      expect(m.nodes['p1']!.title, 'Renamed');
    });

    test('taking an icon off reaches the others', () {
      final m = Materializer()
        ..apply(upsert(1, {'icon': 'book'}))
        ..apply(upsert(2, {'icon': ''}));
      expect(m.nodes['p1']!.icon, isEmpty);
    });

    test('a page nobody gave an icon reads as it always did', () {
      final m = Materializer()..apply(upsert(1, {}));
      expect(m.nodes['p1']!.toJson().containsKey('icon'), isFalse);
    });
  });

  group('in a notebook', () {
    late Directory tmp;
    late Repository repo;
    late AppState app;
    late String nb;

    setUp(() async {
      if (!haveSqlite) return;
      tmp = Directory.systemTemp.createTempSync('onote_icons_');
      repo = await Repository.openAt(tmp);
      nb = (await repo.createNotebook('Icons')).id;
      app = AppState(repo)
        ..notebookId = nb
        ..spellCheckEnabled = false;
      app.reloadNodes();
    });

    tearDown(() {
      if (!haveSqlite) return;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    TreeNode firstPage() =>
        app.nodes.firstWhere((n) => n.kind == NodeKind.page);

    test('an icon is kept, copied with its page, and comes off', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final page = firstPage();
      app.setNodeIcon(page.id, 'science');
      app.setNodeColor(page.id, 'rose');
      app.reloadNodes();
      expect(app.node(page.id)!.icon, 'science');

      await app.selectPage(page.id);
      final before = {for (final n in app.nodes) n.id};
      await app.duplicatePage(page.id);
      final copy = app.nodes.firstWhere((n) => !before.contains(n.id));
      expect(copy.icon, 'science');
      expect(copy.color, 'rose');

      app.setNodeIcon(page.id, null);
      app.reloadNodes();
      expect(app.node(page.id)!.icon, isEmpty);
    });

    test('a notebook keeps its icon', () {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      expect(app.notebookIcon(nb), isNull);
      app.setNotebookIcon(nb, 'e:📚');
      expect(app.notebookIcon(nb), 'e:📚');
      app.setNotebookIcon(nb, null);
      expect(app.notebookIcon(nb), isNull);
    });

    test('a notebook made before icons opens, and takes one', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final file = repo.notebooks.single.file;
      final id = firstPage().id;
      repo.closeNotebook(nb);
      final raw = sqlite3.open(file);
      raw.execute('ALTER TABLE nodes DROP COLUMN icon;');
      raw.dispose();
      app.reloadNodes();
      expect(app.node(id), isNotNull);
      app.setNodeIcon(id, 'star');
      app.reloadNodes();
      expect(app.node(id)!.icon, 'star');
    });

    testWidgets('the panel changes it as you click, and + takes an emoji',
        (t) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final page = firstPage();
      await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        theme: onoteTheme(Brightness.light),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showIconAndColour(
                  context, iconTargetFor(app, page), const Offset(20, 20)),
              child: const Text('open'),
            ),
          ),
        ),
      ));
      await t.tap(find.text('open'));
      await t.pumpAndSettle();
      await t.tap(find.byIcon(Icons.science_outlined));
      await t.pump();
      expect(app.node(page.id)!.icon, 'science');
      await t.tap(find.bySemanticsLabel('Rose'));
      await t.pump();
      expect(app.node(page.id)!.color, 'rose');
      expect(find.byIcon(Icons.science_outlined), findsOneWidget,
          reason: 'still open');

      await t.tap(find.byIcon(Icons.add));
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField), 'x');
      expect(app.node(page.id)!.icon, 'science', reason: 'not an emoji');
      await t.enterText(find.byType(TextField), '🧪');
      expect(app.node(page.id)!.icon, 'e:🧪');
      expect(t.takeException(), isNull);
      app.cancelPendingSave();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 3));
    });
  });
}
