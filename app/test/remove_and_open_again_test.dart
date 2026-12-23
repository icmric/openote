// A notebook removed from this device and opened again from its cloud folder
// comes back with what this device wrote in it.
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:path/path.dart' as p;

import 'support/sqlite.dart';
import 'support/wait.dart';

void main() {
  setUpAll(initSqliteForTests);

  test('what this device wrote is there again', () async {
    final root = Directory.systemTemp.createTempSync('onote_again_');
    addTearDown(() => root.deleteSync(recursive: true));
    final repo = await Repository.openAt(
        Directory(p.join(root.path, 'ws'))..createSync());
    final app = AppState(repo)..spellCheckEnabled = false;
    addTearDown(() {
      app.cancelPendingSave();
      app.dispose();
      repo.dispose();
    });
    await app.createNotebook('Garden');
    await app.addSection(nameIt: false);
    final nb = app.notebookId!, page = app.pageId!;
    app.blocks = [
      Block(
          id: 't1',
          type: BlockType.text,
          x: 0,
          y: 0,
          content: {'text': 'tomatoes'}),
    ];
    app.markDirty();
    await app.flushSave();
    final cloud = Directory(p.join(root.path, 'Cloud'))..createSync();
    final at = await app.moveNotebookToFolder(nb, cloud.path);
    await app.createNotebook('Another');
    expect(await app.removeNotebookFromThisComputer(nb), isNull);
    await app.openExistingNotebook(at);
    final again = repo.notebooks.firstWhere((n) => n.title == 'Garden').id;
    expect(repo.readPage(again, page).blocks.map((b) => b.content['text']),
        ['tomatoes']);
    app.reloadNodes();
    expect(app.node(page), isNotNull);
    // Once it is all read in, the next start does not read it again.
    await eventually(() {
      unawaited(app.syncPull(again));
      return repo.getSetting('${Repository.ownLogUnreadKey}$again') == null;
    }, what: 'it to be all read in');
  });
}
