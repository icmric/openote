// A notebook whose file is mostly empty space is compacted on the way out
// (owner, 1 Dec 2026: "definitely worth running the regular compaction more
// often"). Only notebooks this run opened, and only when it is worth it.
//
// Everything is in folders this test makes. No real notebook is touched.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/models.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Directory tmp;
  late Repository repo;
  tearDown(() {
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  test('a file left mostly empty is listed; compacting it shrinks it',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    tmp = Directory.systemTemp.createTempSync('onote_compact_close_');
    repo = await Repository.openAt(tmp);
    final nb = (await repo.createNotebook('Big')).id;
    final page =
        repo.loadNodes(nb).firstWhere((n) => n.kind == NodeKind.page).id;
    repo.writePage(
        nb,
        page,
        [
          for (var i = 0; i < 400; i++)
            Block(
                type: BlockType.text,
                x: 0,
                y: i * 20.0,
                content: {'text': 'filler $i ' * 200}),
        ],
        PageProps());
    // Smaller thresholds than the app's (2 MB), so the test stays quick.
    List<String> worth() => repo.notebooksWorthCompacting(minBytes: 256 << 10);
    expect(worth(), isEmpty, reason: 'full of pages, nothing to give back');

    repo.writePage(nb, page, const [], PageProps());
    expect(worth(), [nb]);
    expect(repo.notebooksWorthCompacting(), isEmpty,
        reason: 'the app waits for at least 2 MB');
    final r = repo.reclaimFreeSpace(nb);
    expect(r.freed, greaterThan(256 << 10));
    expect(worth(), isEmpty);
  });
}
