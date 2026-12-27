// The copy kept in a folder (docs/server/05 §8b): when one is due, what it is called, that the oldest
// of this app's own copies are dropped and nothing else in the folder is touched, and that a folder
// that is gone is said, not guessed.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/server_archive_auto.dart';

Future<Map<String, dynamic>> _one(String m, String p, {Object? body}) async =>
    {'line': {'n': 1}, 'next': null};

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('archive_auto'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('a copy is due when there is none, or the last is about a day old', () {
    final now = DateTime(2026, 12, 23, 3);
    const a = ArchiveAuto(folder: 'x', key: 'K');
    expect(archiveDue(a, now), isTrue);
    expect(archiveDue(a.copy(lastAt: now.subtract(const Duration(hours: 5)).millisecondsSinceEpoch), now), isFalse);
    expect(archiveDue(a.copy(lastAt: now.subtract(const Duration(hours: 23)).millisecondsSinceEpoch), now), isTrue);
  });

  test('the file name keeps only safe letters of the server name', () {
    expect(archiveFileName('Eric’s notebooks / main', DateTime(2026, 12, 3, 4, 5), 'ab'),
        'openote-archive-Eric-s-notebooks-main-2026-12-03-0405-ab.jsonl');
    expect(archiveFileName('???', DateTime(2026, 1, 2, 3, 4), 'ab'), 'openote-archive-server-2026-01-02-0304-ab.jsonl');
  });

  final tag = archiveTag('K');

  test('saves a copy, keeps the newest few of its own, and leaves other files alone', () async {
    for (var d = 1; d <= 5; d++) {
      File('${dir.path}/${archiveFileName('Eric', DateTime(2026, 12, d, 2), tag)}').writeAsStringSync('old');
    }
    File('${dir.path}/notes.jsonl').writeAsStringSync('mine');
    // Another device's or another server's copies in the same synced folder, one with the same name.
    final others = [
      'openote-archive-Eric-2026-12-01-0200-0a1b2c3d.jsonl',
      'openote-archive-Eric-2026-12-01-0200.jsonl',
      'openote-archive-Other-2026-12-01-0200.jsonl',
    ];
    for (final o in others) {
      File('${dir.path}/$o').writeAsStringSync('another server');
    }
    // From before the server was renamed: still this setting's.
    File('${dir.path}/${archiveFileName('Before', DateTime(2026, 11, 30, 2), tag)}').writeAsStringSync('old');
    final out = await saveArchiveCopy(
        call: _one,
        setting: ArchiveAuto(folder: dir.path, key: 'K'),
        orgName: 'Eric',
        now: DateTime(2026, 12, 6, 2),
        keep: 3);
    expect(out.existsSync(), isTrue);
    final names = dir.listSync().map((e) => e.uri.pathSegments.last).toList()..sort();
    expect(names, [
      'notes.jsonl',
      others[0],
      others[1],
      for (final d in ['04', '05', '06'])
        'openote-archive-Eric-2026-12-$d-0200-$tag.jsonl',
      others[2],
    ]);
  });

  test('a folder that is gone is an error, nothing is made elsewhere', () async {
    await expectLater(
        saveArchiveCopy(
            call: _one,
            setting: ArchiveAuto(folder: '${dir.path}/gone', key: 'K'),
            orgName: 'Eric',
            now: DateTime(2026, 12, 6)),
        throwsA(isA<FileSystemException>()));
  });

  test('the setting round-trips and ignores a damaged one', () {
    const a = ArchiveAuto(folder: 'f', key: 'K', lastAt: 5, problem: 'folder');
    final b = ArchiveAuto.fromJson(a.toJson())!;
    expect((b.folder, b.key, b.lastAt, b.problem), ('f', 'K', 5, 'folder'));
    expect(ArchiveAuto.fromJson({'folder': 3}), isNull);
    expect(ArchiveAuto.fromJson(null), isNull);
  });
}
