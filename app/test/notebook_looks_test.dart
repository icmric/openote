// A notebook's colour, hiding, order, and taking a cloud notebook off this
// computer (v1.0.3: the notebook manager and the sidebar's several notebooks).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/theme/section_palette.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('onote_looks_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<(Repository, AppState)> workspace() async {
    final repo = await Repository.openAt(
        Directory(p.join(root.path, 'ws'))..createSync());
    final app = AppState(repo);
    addTearDown(repo.dispose);
    addTearDown(app.dispose);
    return (repo, app);
  }

  test('a new notebook takes the next colour on the wheel', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (repo, app) = await workspace();
    await app.createNotebook('One');
    await app.createNotebook('Two');
    final one = repo.notebooks.firstWhere((n) => n.title == 'One').id;
    final two = repo.notebooks.firstWhere((n) => n.title == 'Two').id;
    final tokens = [for (final h in sectionPalette) h.token];
    expect(tokens.indexOf(app.notebookColour(two)),
        (tokens.indexOf(app.notebookColour(one)) + 1) % tokens.length);

    app.setNotebookColour(one, 'fern');
    expect(app.notebookColour(one), 'fern');
    app.setNotebookColour(one, 'not a colour');
    expect(app.notebookColour(one), 'fern', reason: 'an unknown token is ignored');
  });

  test('hiding changes nothing but whether it is shown', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (repo, app) = await workspace();
    await app.createNotebook('One');
    final id = repo.notebooks.first.id;
    expect(app.isNotebookHidden(id), isFalse);
    app.setNotebookHidden(id, true);
    expect(app.isNotebookHidden(id), isTrue);
    expect(repo.notebooks.any((n) => n.id == id), isTrue,
        reason: 'still a notebook here');
    app.setNotebookHidden(id, false);
    expect(app.isNotebookHidden(id), isFalse);
  });

  test('notebooks stay in the order they were put in', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (repo, app) = await workspace();
    for (final t in ['A', 'B', 'C']) {
      await app.createNotebook(t);
    }
    List<String> titles() => [for (final n in app.orderedNotebooks) n.title]
      ..removeWhere((t) => !['A', 'B', 'C'].contains(t));
    expect(titles(), ['A', 'B', 'C']);
    final c = repo.notebooks.firstWhere((n) => n.title == 'C').id;
    app.moveNotebookTo(c, 0);
    expect(titles(), ['C', 'A', 'B']);
    await app.createNotebook('D');
    expect(app.orderedNotebooks.last.title, 'D',
        reason: 'a new notebook goes at the end');
  });

  group('removing a notebook from this computer', () {
    test('refuses a notebook that is only on this computer', () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app) = await workspace();
      await app.createNotebook('Local');
      await app.createNotebook('Other');
      final local = repo.notebooks.firstWhere((n) => n.title == 'Local').id;
      expect(await app.removeNotebookFromThisComputer(local),
          RemoveRefusal.notInCloud);
      expect(repo.notebooks.any((n) => n.id == local), isTrue);
    });

    test('saves the last edit first, keeps the cloud copy, and is gone here',
        () async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final (repo, app) = await workspace();
      final shared = Directory(p.join(root.path, 'FakeDrive'))..createSync();
      await app.createNotebook('Elsewhere');
      await app.createNotebook('Shared');
      final id = repo.notebooks.firstWhere((n) => n.title == 'Shared').id;
      app.notebookId = id;
      app.reloadNodes();
      final path = await app.moveNotebookToFolder(id, shared.path);
      expect(app.livesInSharedFolder(id), isTrue);

      // An edit still waiting to be saved: removal must save it first.
      app.pageId = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
      app.blocks = [
        Block(
            type: BlockType.text,
            x: 0,
            y: 0,
            content: {'text': 'the last thing written'})
      ];
      app.markDirty();

      expect(await app.removeNotebookFromThisComputer(id), isNull);
      expect(repo.notebooks.any((n) => n.id == id), isFalse);
      expect(repo.trashedNotebooks.any((n) => n.id == id), isFalse,
          reason: 'not the recycle bin: it is still in the cloud');
      expect(app.notebookId, isNot(id), reason: 'another one is open instead');

      final logs = Directory('${p.withoutExtension(path)}.onotebook');
      expect(logs.existsSync(), isTrue, reason: 'the cloud copy is untouched');
      final written = logs
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.contains('${p.separator}ops${p.separator}'))
          .map((f) => f.readAsStringSync())
          .join();
      expect(written, contains('the last thing written'),
          reason: 'the unsaved edit reached the folder before removal');
    });
  });
}
