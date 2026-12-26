// A new notebook can start from a ready-made layout: Blank, Class or Project.
// The layout is only starter sections, written once.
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
    tmp = Directory.systemTemp.createTempSync('onote_layout_');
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

  List<TreeNode> sections() =>
      app.nodes.where((n) => n.kind == NodeKind.section).toList();

  test('a layout makes its sections in order, each with a first page', () async {
    if (!haveSqlite) return;
    await app.createNotebook('Physics',
        sections: ['Lessons', 'Homework', 'Revision']);
    expect(sections().map((s) => s.title), ['Lessons', 'Homework', 'Revision']);
    for (final s in sections()) {
      expect(
          app.nodes.where((n) => n.kind == NodeKind.page && n.parentId == s.id),
          isNotEmpty,
          reason: '${s.title} has a page');
    }
  });

  test('no layout leaves the one default section, as before', () async {
    if (!haveSqlite) return;
    await app.createNotebook('Plain');
    expect(sections().length, 1);
  });
}
