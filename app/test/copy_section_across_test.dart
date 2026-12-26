// A whole section is copied between notebooks: pages in order, sub-page levels kept, and the source untouched.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  late AppState app;

  setUp(() async {
    if (!haveSqlite) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_copysec_');
    repo = await Repository.openAt(tmp);
    app = AppState(repo)..spellCheckEnabled = false;
  });

  tearDown(() {
    AppState.syncLogEnabled = true;
    if (!haveSqlite) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('copies pages in order with their levels and leaves the source alone',
      () async {
    if (!haveSqlite) return;
    final a = (await repo.createNotebook('Source')).id;
    final b = (await repo.createNotebook('Target')).id;
    final sec = repo.upsertNode(
        a, TreeNode(kind: NodeKind.section, title: 'Homework', position: 'a1'));
    repo.upsertNode(a,
        TreeNode(kind: NodeKind.page, title: 'One', parentId: sec.id, position: 'a1'));
    repo.upsertNode(
        a,
        TreeNode(
            kind: NodeKind.page,
            title: 'Two',
            parentId: sec.id,
            level: 1,
            position: 'a2'));
    final before = repo.loadNodes(a).length;

    final made = await app.copySectionAcross(from: a, sectionId: sec.id, to: b);
    expect(made, isNotNull);
    final pages = repo
        .loadNodes(b)
        .where((n) => n.parentId == made && n.kind == NodeKind.page)
        .toList()
      ..sort((x, y) => x.position.compareTo(y.position));
    expect(pages.map((p) => p.title), ['One', 'Two']);
    expect(pages.map((p) => p.level), [0, 1]);
    expect(repo.loadNodes(a).length, before);
  });

  test('a section that is not here is not guessed at', () async {
    if (!haveSqlite) return;
    final a = (await repo.createNotebook('Source')).id;
    final b = (await repo.createNotebook('Target')).id;
    expect(await app.copySectionAcross(from: a, sectionId: 'nope', to: b), isNull);
  });
}
