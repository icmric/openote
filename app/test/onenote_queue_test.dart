// Several OneNote notebooks ticked at once (owner, 1 Dec): one at a time, each
// as its own notebook, and merged into one named notebook only when that was
// chosen. If one does not finish, the queue stops there and nothing is merged.
//
// The import itself is stood in for (the same `ImportJob.startFromCloud` the
// real one uses, writing a section and a page through the real sink), so what
// is tested is the queue and the merge after it, not the OneNote service.
import 'dart:io';

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/export/import_job.dart';
import 'package:openote/export/onenote_queue.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/onenote/graph_auth.dart';
import 'package:openote/onenote/graph_client.dart';
import 'package:openote/onenote/graph_import.dart';
import 'package:openote/onenote/graph_pages.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/free_space.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Repository repo;
  late AppState app;
  final auth = GraphAuth(words: lookupL(const Locale('en')));

  Future<void> build() async {
    AppState.syncLogEnabled = false;
    FreeSpace.overrideForTest = (_) => 1 << 40;
    final tmp = Directory.systemTemp.createTempSync('onote_queue_');
    addTearDown(() {
      AppState.syncLogEnabled = true;
      FreeSpace.overrideForTest = null;
      ImportJob.current = null;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    repo = await Repository.openAt(tmp);
    final home = await repo.createNotebook('Welcome');
    app = AppState(repo)..notebookId = home.id;
    app.reloadNodes();
  }

  const notebooks = [
    GraphNotebook(id: 'g1', name: 'Physics'),
    GraphNotebook(id: 'g2', name: 'History'),
    GraphNotebook(id: 'g3', name: 'English'),
  ];

  /// An import that writes one section with one page, or, for [stopOn], one
  /// that is cancelled before it writes anything.
  Future<ImportJob?> Function(GraphNotebook, int, int) fake(
          {String? stopOn, List<String>? started}) =>
      (nb, i, total) async {
        started?.add(nb.name);
        final job = ImportJob.startFromCloud(app, nb.name,
            (sink, onProgress, shouldCancel) async {
          if (nb.name == stopOn) {
            return GraphImportResult(
                pages: 0,
                sections: 0,
                loss: GraphPageLoss(),
                firstPageId: null,
                cancelled: true);
          }
          final s = sink.node(
              TreeNode(kind: NodeKind.section, title: '${nb.name} notes'));
          final p = sink.node(
              TreeNode(kind: NodeKind.page, parentId: s.id, title: 'Week 1'));
          sink.page(p.id, const [], PageProps());
          return GraphImportResult(
              pages: 1, sections: 1, loss: GraphPageLoss(), firstPageId: p.id);
        }, graphNotebookId: nb.id);
        job
          ?..queueIndex = i
          ..queueTotal = total;
        return job;
      };

  test('separate notebooks: one each, one at a time, nothing merged', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final r = await importOneNoteNotebooks(app,
        auth: auth, notebooks: notebooks, start: fake());
    expect(r.stoppedAt, isNull);
    expect(r.merge, isNull);
    expect(r.imported, hasLength(3));
    expect(app.notebooks.map((n) => n.title),
        containsAll(['Physics', 'History', 'English']));
    expect(app.trashedNotebooks, isEmpty);
  });

  test('one notebook: each becomes a group in it, named as asked', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final r = await importOneNoteNotebooks(app,
        auth: auth, notebooks: notebooks, mergeInto: 'Year 12', start: fake());
    final m = r.merge!;
    expect(m.refusal, isNull);
    expect(m.targetTitle, 'Year 12');
    expect(app.notebookId, m.targetId, reason: 'it is opened');
    final tree = app.importNodes(m.targetId!);
    final groups = {
      for (final g in tree.where((n) => n.kind == NodeKind.sectionGroup))
        g.title: g.id
    };
    expect(groups.keys.toSet(), {'Physics', 'History', 'English'});
    expect(tree.firstWhere((n) => n.title == 'History notes').parentId,
        groups['History']);
    expect(app.notebooks.map((n) => n.title), isNot(contains('Physics')),
        reason: 'no separate copies are left beside it');
    expect(ImportJob.current, isNull,
        reason: "the last card pointed at a notebook now in the bin");
  });

  test('one does not finish: the queue stops there and nothing is merged',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await build();
    final started = <String>[];
    final r = await importOneNoteNotebooks(app,
        auth: auth,
        notebooks: notebooks,
        mergeInto: 'Year 12',
        start: fake(stopOn: 'History', started: started));
    expect(r.stoppedAt, 'History');
    expect(r.merge, isNull);
    expect(started, ['Physics', 'History'],
        reason: 'English was never started');
    expect(app.notebooks.map((n) => n.title), contains('Physics'),
        reason: 'what came in stays, as its own notebook');
    expect(app.notebooks.map((n) => n.title), isNot(contains('Year 12')));
  });
}
