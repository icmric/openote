// "Files and space" opens already filled in (owner, 25 Nov): the notebook's
// size is measured in the background a beat after its details open, kept for a
// few minutes, and measured again after anything that changes it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  late Repository repo;
  late AppState app;
  late String nb;

  setUp(() async {
    if (!haveSqlite) return;
    final tmp = Directory.systemTemp.createTempSync('onote_space_');
    addTearDown(() {
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    repo = await Repository.openAt(tmp);
    nb = (await repo.createNotebook('Alpha')).id;
    app = AppState(repo)..notebookId = nb;
  });

  test('a second look is the same measurement, not another walk of the disk',
      () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = app.storageFor(nb);
    expect(identical(app.storageFor(nb), first), isTrue);
    await first;
  });

  test('asking for a fresh one measures again', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final first = app.storageFor(nb);
    await first;
    final again = app.storageFor(nb, fresh: true);
    expect(identical(again, first), isFalse);
    await again;
  });

  test('the figures are on hand once measured, and not before', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    expect(app.storageIfReady(nb), isNull);
    app.preloadStorage(nb);
    expect(app.storageIfReady(nb), isNull, reason: 'still measuring');
    final st = await app.storageFor(nb);
    // The completion callback runs a turn later than the await.
    await Future<void>.delayed(Duration.zero);
    expect(app.storageIfReady(nb), same(st));
  });

  test('a fresh measurement drops the old figures at once', () async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await app.storageFor(nb);
    await Future<void>.delayed(Duration.zero);
    expect(app.storageIfReady(nb), isNotNull);
    final again = app.storageFor(nb, fresh: true);
    expect(app.storageIfReady(nb), isNull,
        reason: 'figures from before a tidy-up must not be shown as current');
    await again;
  });
}
