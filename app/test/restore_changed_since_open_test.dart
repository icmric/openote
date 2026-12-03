// Restore all, after the page changed since the Earlier versions window was
// opened: nothing is written over the new work, and the person is told.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/earlier_versions.dart';
import 'package:openote/sync/op_log.dart';
import 'package:openote/ui/earlier_versions_dialog.dart';
import 'package:openote/ui/onote_dialog.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  testWidgets('a page that changed since it was opened is not restored over, '
      'and says so', (t) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    t.view.physicalSize = const Size(1400, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final tmp = Directory.systemTemp.createTempSync('onote_restore_stale_');
    late Repository repo;
    late AppState app;
    late String page;
    late VersionView view;
    late VersionCut cut;
    Block text(String id, String s, double y) =>
        Block(id: id, type: BlockType.text, x: 50, y: y, content: {'text': s});
    Future<void> save(List<Block> blocks) async {
      app.blocks = blocks;
      app.markDirty();
      await app.flushSave();
    }

    await t.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('R');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      page = app.nodes.firstWhere((n) => n.kind == NodeKind.page).id;
      await app.selectPage(page);
      await save([text('b1', 'one', 100), text('b2', 'two', 200)]);
      cut = VersionCut.of(OpLogStore.forNotebook(nb.file).readAll().last);
      await save([text('b1', 'ONE', 100)]);
      view = (await app.earlierVersion(page, cut))!;
      // The page changes after the comparison was made.
      await save([text('b1', 'ONE', 100), text('b9', 'arrived', 300)]);
    });
    addTearDown(() {
      app.cancelPendingSave();
      app.dispose();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    await t.pumpWidget(testApp(Builder(
      builder: (context) => Scaffold(
        body: TextButton(
            onPressed: () => showOnoteDialog<void>(
                  context: context,
                  builder: (_) => EarlierVersionsWindow(
                    app: app,
                    node: app.node(page)!,
                    messenger: ScaffoldMessenger.of(context),
                    debugList: VersionList([
                      VersionPoint(
                          startMs: 0,
                          endMs: 1,
                          devices: [app.localDeviceId()],
                          cut: cut,
                          pages: 1,
                          made: false)
                    ]),
                    debugView: view,
                  ),
                ),
            child: const Text('open')),
      ),
    )));
    await t.tap(find.text('open'));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Restore all'));
    await t.runAsync(
        // sleep-ok: the history is read from the real disk, outside fake time
        () => Future<void>.delayed(const Duration(milliseconds: 300)));
    await t.pump(const Duration(milliseconds: 400));

    expect(find.textContaining('changed since you opened it'), findsOneWidget);
    expect({for (final b in app.blocks) b.id}, {'b1', 'b9'},
        reason: 'what arrived is still there');
    app.cancelPendingSave();
  });
}
