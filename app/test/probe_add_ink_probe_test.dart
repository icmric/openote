// Adds a page of 3,000 saved handwriting strokes (written the way a real save
// writes them) to the first notebook of the fixture in PROBE_DIR.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  test('add a saved ink page', () async {
    if (Platform.environment['PROBE_DIR'] == null) return; // a fixture builder, run by hand or by the speed check
    if (!initSqliteForTests()) return;
    AppState.syncLogEnabled = true;
    final dir = Directory(Platform.environment['PROBE_DIR']!);
    final repo = await Repository.openAt(dir);
    final nb = repo.notebooks.first;
    final app = AppState(repo)..spellCheckEnabled = false;
    app.notebookId = nb.id;
    app.reloadNodes();
    final section = app.nodes.firstWhere((x) => x.kind == NodeKind.section);
    final page = app.importNode(
        nb.id,
        TreeNode(
            kind: NodeKind.page,
            parentId: section.id,
            title: 'Ink3000',
            position: 'a000001'));
    app.pageId = page.id;
    app.blocks = [
      Block(type: BlockType.ink, x: 40, y: 100, w: 900, h: 2000, content: {
        'strokes': [
          for (var k = 0; k < 3000; k++)
            {
              'id': 's$k',
              'x': [for (var j = 0; j < 12; j++) 50.0 + (k % 80) * 10 + j * 1.3],
              'y': [for (var j = 0; j < 12; j++) 100.0 + (k ~/ 80) * 9 + j * 0.7 + (k % 7)],
            }
        ]
      })
    ];
    app.markDirty();
    await app.flushSave();
    await app.settleBackgroundWork();
    final back = repo.readPage(nb.id, page.id);
    stdout.writeln('INKBACK ${back.blocks.length} blocks');
    repo.dispose();
  }, timeout: const Timeout(Duration(minutes: 10)));
}
