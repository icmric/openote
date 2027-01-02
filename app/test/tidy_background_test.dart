// Tidy up without freezing the window: the estimate, and compaction on a
// connection of its own. Made-up notebook in a temporary folder.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  test('the estimate counts empty space, and background compaction gives it back',
      () async {
    if (!initSqliteForTests()) return markTestSkipped('sqlite unavailable');
    final tmp = Directory.systemTemp.createTempSync('onote_tidy_');
    addTearDown(() {
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    final repo = await Repository.openAt(tmp);
    addTearDown(() async {
      await repo.flushWorkspace();
      repo.dispose();
    });
    final nb = await repo.createNotebook('Tidy');
    final ref = repo.notebooks.firstWhere((n) => n.id == nb.id);

    // Fill the file with a legacy second copy of a picture, then empty it.
    repo.debugExecute(nb.id,
        "INSERT INTO blobs(hash,bytes,mime,size,created_at) "
        "VALUES('h', zeroblob(3000000), 'image/png', 3000000, 1)");
    int total() =>
        File(ref.file).lengthSync() +
        (File('${ref.file}-wal').existsSync()
            ? File('${ref.file}-wal').lengthSync()
            : 0);
    final bigBytes = total();
    expect(repo.tidyEstimate(nb.id).copies, 3000000);
    repo.debugExecute(nb.id, "DELETE FROM blobs");
    expect(repo.tidyEstimate(nb.id).empty, greaterThan(2000000));

    final r = await repo.reclaimFreeSpaceInBackground(nb.id);
    expect(r.ran, isTrue, reason: r.details);
    expect(r.freed, greaterThan(2000000));
    expect(total(), lessThan(bigBytes));
    expect(repo.tidyEstimate(nb.id).empty, lessThan(100000));
  });
}
