// Choosing between two versions of a box in the app (owner, 3 December;
// sync-core-progress.md "Conflict copies are merged, not ignored"): the
// status bar's list, the dialog, and what keeping writes into the notebook.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/op.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/ui/choice_card.dart';
import 'package:openote/ui/two_versions_dialog.dart';

import 'support/sqlite.dart';

Op _set(int seq, int lamport, String pageId, String text) => Op(
    device: 'other-device',
    seq: seq,
    lamport: lamport,
    timestamp: 1000 + seq,
    kind: OpKind.blockSet,
    data: {
      'pageId': pageId,
      'block': {
        'id': 'shared',
        'type': 'text',
        'x': 0,
        'y': 100,
        'w': 320,
        'content': {'text': text}
      }
    });

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  /// A notebook whose other device was written by two installs: its log and
  /// a cloud client's copy of it hold two versions of seq 2, on one box.
  Future<(AppState, Repository, String, String)> twoVersions() async {
    final tmp = Directory.systemTemp.createTempSync('onote_two_versions_');
    final repo = await Repository.openAt(tmp);
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final nb = await repo.createNotebook('Two');
    final app = AppState(repo);
    app.notebookId = nb.id;
    app.reloadNodes();
    final pageId = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
    final ref = repo.notebooks.firstWhere((n) => n.id == nb.id);
    final store = OpLogStore.forNotebook(ref.file);
    store.append('other-device', [
      _set(1, 500, pageId, 'base'),
      _set(2, 501, pageId, 'from one install'),
    ]);
    File(p.join(store.opsDir.path, 'other-device (1).oplog')).writeAsStringSync(
        '${_set(1, 500, pageId, 'base').encode()}\n'
        '${_set(2, 502, pageId, 'from another install').encode()}\n');
    await app.syncPull(nb.id);
    // The list is made off the UI thread.
    await app.debugVersionLookup;
    return (app, repo, nb.id, pageId);
  }

  List<String?> texts(Repository repo, String nb, String pageId) => [
        for (final b in repo.readPage(nb, pageId).blocks)
          b.content['text'] as String?
      ];

  test('a box with two versions is listed, and keeping both writes both',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, repo, nb, pageId) = await twoVersions();
    expect(app.versionChoices, hasLength(1));
    expect(texts(repo, nb, pageId), ['from another install'],
        reason: 'the later version is on the page until the person chooses');

    await app.keepVersions(nb, both: {app.versionChoices.single});
    expect(texts(repo, nb, pageId),
        unorderedEquals(['from another install', 'from one install']));
    await app.debugVersionLookup;
    expect(app.versionChoices, isEmpty);
  });

  test('keeping the other version puts it on the page', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, repo, nb, pageId) = await twoVersions();
    final c = app.versionChoices.single;
    await app.keepVersions(nb, keep: {c: c.others.single});
    expect(texts(repo, nb, pageId), ['from one install']);
  });

  testWidgets('the dialog offers keep both first, with each version shown',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final (app, _, _, _) =
        (await tester.runAsync(twoVersions))!;
    await tester.pumpWidget(MaterialApp(
      localizationsDelegates: L.localizationsDelegates,
      supportedLocales: L.supportedLocales,
      home: Builder(
          builder: (context) => Scaffold(
              body: TextButton(
                  onPressed: () => showTwoVersionsDialog(context, app),
                  child: const Text('open')))),
    ));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Choose what to keep'), findsOneWidget);
    expect(find.text('Keep both'), findsOneWidget);
    expect(find.text('from another install'), findsOneWidget);
    expect(find.text('from one install'), findsOneWidget);
    final cards = tester
        .widgetList<ChoiceCard<int>>(find.byType(ChoiceCard<int>))
        .toList();
    expect([for (final c in cards) if (c.selected) c.title], ['Keep both'],
        reason: 'keep both is chosen until the person picks another');
    await tester.tap(find.text('Later'));
    await tester.pumpAndSettle();
    expect(find.text('Choose what to keep'), findsNothing);
    expect(app.versionChoices, hasLength(1), reason: 'Later chooses nothing');
  });
}
