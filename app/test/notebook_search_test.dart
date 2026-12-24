// The sidebar's search, across notebooks (issue #117).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/notebook_search.dart';
import 'package:openote/state/page_protection.dart';
import 'package:openote/store/page_text.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

String page(List<Map<String, dynamic>> contents) => jsonEncode({
      'blocks': [
        for (final c in contents) {'id': 'b', 'type': 'text', 'content': c}
      ]
    });

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  group('what a page says', () {
    test('words, equations, code, files, tables, cards and tags', () {
      final got = pageText(page([
        {
          'text': '**Bold** words with \$\\frac{a}{b}\$ inside\nsecond line',
          'tags': [
            {'kind': 'important', 'line': 1}
          ]
        },
        {'latex': r'E = mc^2'},
        {'source': 'print(1)', 'language': 'python'},
        {'name': 'brief.docx', 'blob': 'sha256:abc'},
        {
          'cells': [
            ['north', 'south']
          ]
        },
        {'front': 'capital?', 'back': 'Canberra'},
        {
          'columns': [
            {
              'title': 'Doing',
              'cards': ['wash up']
            }
          ]
        },
      ]));
      String of(TextKind k) =>
          got.where((p) => p.kind == k).map((p) => p.text).join('|');
      expect(of(TextKind.text), contains('Bold words'));
      expect(of(TextKind.text), contains('north'));
      expect(of(TextKind.text), contains('Canberra'));
      expect(of(TextKind.text), contains('wash up'));
      expect(of(TextKind.equation), contains(r'\frac{a}{b}'));
      expect(of(TextKind.equation), contains('mc^2'));
      expect(of(TextKind.code), 'print(1)');
      expect(of(TextKind.file), 'brief.docx');
      final tag = got.singleWhere((p) => p.kind == TextKind.tag);
      expect(tag.tag, 'important');
      expect(tag.text, 'second line');
    });

    test('nothing a person cannot see, and nothing from a broken page', () {
      final all = pageText(page([
        {'text': 'hello', 'blob': 'sha256:deadbeef', 'madeIn': '1.0.4'}
      ])).map((p) => p.text).join(' ');
      expect(all, 'hello');
      expect(pageText('not json'), isEmpty);
      expect(pageText('{"blocks": 3}'), isEmpty);
    });
  });

  group('across notebooks', () {
    late Directory tmp;
    late Repository repo;
    late AppState app;
    late String first, second, third;
    final pages = <String, TreeNode>{};

    /// A notebook whose one page says [text].
    Future<String> notebook(String title, String text) async {
      final nb = (await repo.createNotebook(title)).id;
      final p = repo.loadNodes(nb).firstWhere((n) => n.kind == NodeKind.page);
      repo.writePage(nb, p.id, [
        Block(type: BlockType.text, x: 0, y: 0, content: {'text': text})
      ], PageProps());
      pages[nb] = p;
      return nb;
    }

    setUp(() async {
      if (!haveSqlite) return;
      tmp = Directory.systemTemp.createTempSync('onote_search_');
      repo = await Repository.openAt(tmp);
      first = await notebook('First', 'the derivative of f');
      second = await notebook('Second', 'finite Derivative notes');
      third = await notebook('Third', 'nothing here');
      app = AppState(repo)
        ..notebookId = second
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

    Future<List<NotebookHits>> find(String q,
        {Map<String, String> tags = const {}}) async {
      var got = const <NotebookHits>[];
      expect(await app.search.find(q, tags, (f) => got = f), isTrue);
      return got;
    }

    test('every shown notebook, the open one first', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final got = await find('DERIV');
      expect([for (final g in got) g.notebook.id], [second, first]);
      final hit = got.first.hits.single;
      expect(hit.node.id, pages[second]!.id);
      expect(
          hit.preview.substring(hit.match, hit.match + hit.matchLength),
          'Deriv');
    });

    test('not a hidden one', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      app.setNotebookHidden(first, true);
      final got = await find('derivative');
      expect([for (final g in got) g.notebook.id], [second]);
    });

    test('nothing locked, in a notebook that is not open', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      // Locked from inside that notebook, on the SECTION, then left.
      final section = pages[first]!.parentId!;
      app.notebookId = first;
      app
        ..reloadNodes()
        ..reloadProtection()
        ..protectNode(section, 'pw', UnlockPolicy.session)
        ..notebookId = second
        ..reloadNodes()
        ..reloadProtection();
      expect([for (final g in await find('derivative')) g.notebook.id],
          [second]);
      final title = pages[first]!.title;
      for (final g in await find(title.isEmpty ? 'zz' : title)) {
        expect(g.notebook.id, isNot(first), reason: 'nor by its title');
      }
    });

    test('a page saved again is read again', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      expect(await find('platypus'), isEmpty);
      repo.writePage(third, pages[third]!.id, [
        Block(
            type: BlockType.text, x: 0, y: 0, content: {'text': 'a platypus'})
      ], PageProps());
      expect([for (final g in await find('platypus')) g.notebook.id], [third]);
    });

    test('a tag by its name on screen', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      repo.writePage(third, pages[third]!.id, [
        Block(type: BlockType.text, x: 0, y: 0, content: {
          'text': 'hand it in',
          'tags': [
            {'kind': 'important', 'line': 0}
          ]
        })
      ], PageProps());
      final hit =
          (await find('wichtig', tags: {'important': 'Wichtig'})).single;
      expect(hit.hits.single.kind, TextKind.tag);
      expect(hit.hits.single.preview, 'hand it in');
    });

    test('typing on stops the search before it', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final one = app.search.find('deriv', const {}, (_) {});
      final two = app.search.find('derivative', const {}, (_) {});
      expect(await one, isFalse);
      expect(await two, isTrue);
    });

    test('opening a result in another notebook goes there', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      await app.openPageIn(first, pages[first]!.id);
      expect(app.notebookId, first);
      expect(app.pageId, pages[first]!.id);
    });
  });
}
