@Timeout(Duration(minutes: 3))
library;

// The `.git` folder left behind once Git sync is off clears by itself, but
// only when nothing in it would be lost. Real git, made-up notebooks.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/sync/git_sync.dart';

void main() {
  late Directory root;
  var haveGit = false;

  setUpAll(() async => haveGit = await GitSync.gitExecutable() != null);
  setUp(() => root = Directory.systemTemp.createTempSync('onote_gitleft_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  Future<GitSync> notebook() async {
    final dir = Directory('${root.path}/a.onotebook')
      ..createSync(recursive: true);
    final g = GitSync(dir.path);
    await g.init();
    File('${dir.path}/ops/a.oplog')
      ..createSync(recursive: true)
      ..writeAsStringSync('one');
    File('${dir.path}/blobs/abc.blob')
      ..createSync(recursive: true)
      ..writeAsStringSync('picture');
    await g.commitAll('Openote: sync');
    return g;
  }

  Future<String> bare() async {
    final dir = Directory('${root.path}/remote.git')..createSync();
    final git = (await GitSync.gitExecutable())!;
    await Process.run(git, ['init', '--bare', '--initial-branch=main'],
        workingDirectory: dir.path);
    return dir.path;
  }

  test('Openote\'s own history with no remote clears', () async {
    if (!haveGit) return markTestSkipped('git not installed');
    final g = await notebook();
    expect(await g.leftoverVerdict(), GitLeftover.clear);
    final freed = await g.clearLeftover();
    expect(freed, isNotNull);
    expect(g.isRepo, isFalse);
    // The notebook's own files are untouched.
    expect(File('${g.dir}/ops/a.oplog').readAsStringSync(), 'one');
    expect(File('${g.dir}/blobs/abc.blob').existsSync(), isTrue);
    expect(await g.leftoverVerdict(), GitLeftover.none);
  });

  test('turning sync off and straight back on still works', () async {
    if (!haveGit) return markTestSkipped('git not installed');
    final g = await notebook();
    await g.clearLeftover();
    final again = await g.init();
    expect(again.ok, isTrue, reason: again.message);
    expect(g.isRepo, isTrue);
  });

  test('a history someone else wrote is kept', () async {
    if (!haveGit) return markTestSkipped('git not installed');
    final g = await notebook();
    final git = (await GitSync.gitExecutable())!;
    File('${g.dir}/ops/b.oplog').writeAsStringSync('mine');
    await Process.run(git, ['add', '-A'], workingDirectory: g.dir);
    await Process.run(
        git,
        [
          '-c', 'user.name=Pat', '-c', 'user.email=pat@example.com',
          'commit', '-m', 'my own note'
        ],
        workingDirectory: g.dir);
    expect(await g.leftoverVerdict(), GitLeftover.keep);
    expect(await g.clearLeftover(), isNull);
    expect(g.isRepo, isTrue);
  });

  test('a folder Openote did not set up is kept', () async {
    if (!haveGit) return markTestSkipped('git not installed');
    final g = await notebook();
    File('${g.dir}/.gitignore').writeAsStringSync('*.tmp\n');
    expect(await g.leftoverVerdict(), GitLeftover.keep);
  });

  test('commits not yet pushed are kept; pushed ones clear', () async {
    if (!haveGit) return markTestSkipped('git not installed');
    final g = await notebook();
    await g.setRemote(await bare());
    expect(await g.leftoverVerdict(), GitLeftover.keep);
    final pushed = await g.push();
    expect(pushed.ok, isTrue, reason: pushed.message);
    expect(await g.leftoverVerdict(), GitLeftover.clear);
  });

  test('a log file that only the history still has is kept', () async {
    if (!haveGit) return markTestSkipped('git not installed');
    final g = await notebook();
    File('${g.dir}/ops/a.oplog').deleteSync();
    expect(await g.leftoverVerdict(), GitLeftover.keep);
  });

  test('a deleted picture does not stop it', () async {
    if (!haveGit) return markTestSkipped('git not installed');
    final g = await notebook();
    File('${g.dir}/blobs/abc.blob').deleteSync();
    expect(await g.leftoverVerdict(), GitLeftover.clear);
  });

  test('no folder means nothing to do', () async {
    final dir = Directory('${root.path}/b.onotebook')..createSync();
    expect(await GitSync(dir.path).leftoverVerdict(), GitLeftover.none);
  });
}
