// How long a save takes with the edit log on, and how long the disk takes to
// confirm one write on this machine. Prints, does not assert. Run by the Speed
// workflow on Windows and macOS, where confirming a write is much slower than
// on a Linux test machine.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  test('what one save and one disk confirmation cost', () async {
    if (!haveSqlite) return;
    final tmp = Directory.systemTemp.createTempSync('onote_savecost_');

    // The disk alone: append a line and ask for it to be on disk.
    final f = File('${tmp.path}/probe.log');
    final sw0 = Stopwatch()..start();
    for (var i = 0; i < 50; i++) {
      final raf = f.openSync(mode: FileMode.append);
      raf.writeStringSync('line $i\n');
      raf.flushSync();
      raf.closeSync();
    }
    // ignore: avoid_print
    print('SAVECOST disk confirm each=${(sw0.elapsedMicroseconds / 50 / 1000).toStringAsFixed(2)}ms');

    AppState.syncLogEnabled = true;
    final repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Cost');
    final app = AppState(repo)
      ..notebookId = nb.id
      ..spellCheckEnabled = false;
    app.reloadNodes();
    final section = app.nodes.firstWhere((n) => n.kind == NodeKind.section);
    final page = app.importNode(
        nb.id,
        TreeNode(
            kind: NodeKind.page,
            parentId: section.id,
            title: 'P',
            position: 'a'));
    app.importPage(nb.id, page.id, [
      for (var i = 0; i < 30; i++)
        Block(type: BlockType.text, x: 40, y: 100.0 + i * 60, w: 500,
            content: {'text': 'Block $i'}),
    ], PageProps());
    app.reloadNodes();
    await app.selectPage(page.id);
    await app.flushSave();
    final times = <int>[];
    for (var i = 0; i < 20; i++) {
      app.blocks.first.content['text'] = 'edit $i';
      app.markDirty();
      final sw = Stopwatch()..start();
      await app.flushSave();
      times.add(sw.elapsedMilliseconds);
    }
    times.sort();
    // ignore: avoid_print
    print('SAVECOST page save median=${times[10]}ms max=${times.last}ms '
        'min=${times.first}ms');
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  }, timeout: const Timeout(Duration(minutes: 3)));
}
