// The one helper that replaces a file without ever leaving half of it there
// (batch 7, cluster 8). Real files in a temp directory.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/store/atomic_write.dart';
import 'package:path/path.dart' as p;

void main() {
  Directory tempDir() {
    final d = Directory.systemTemp.createTempSync('onote_atomic_');
    addTearDown(() {
      try {
        d.deleteSync(recursive: true);
      } catch (_) {}
    });
    return d;
  }

  List<String> names(Directory d) =>
      [for (final e in d.listSync()) p.basename(e.path)]..sort();

  test('writes the new content and leaves no temporary file', () async {
    final d = tempDir();
    final f = p.join(d.path, 'a.json');
    atomicWriteStringSync(f, 'one');
    expect(File(f).readAsStringSync(), 'one');
    await atomicWriteString(f, 'two');
    expect(File(f).readAsStringSync(), 'two');
    expect(names(d), ['a.json']);
  });

  test('a failed replace leaves the original intact and no temp file', () {
    final d = tempDir();
    final f = p.join(d.path, 'a.json');
    File(f).writeAsStringSync('original');
    // A directory cannot be renamed over by a file, so the rename fails after
    // the bytes are written: the worst moment to fail.
    final blocked = p.join(d.path, 'blocked');
    Directory(p.join(blocked, 'inside')).createSync(recursive: true);
    expect(() => atomicWriteStringSync(blocked, 'new'),
        throwsA(isA<FileSystemException>()));
    expect(File(f).readAsStringSync(), 'original');
    expect(names(d), ['a.json', 'blocked'],
        reason: 'the temp file is removed on failure');
  });

  test('two writers never share a temporary name', () {
    final a = atomicTempFor('/x/y.json').path;
    final b = atomicTempFor('/x/y.json').path;
    expect(a, isNot(b));
    expect(a, endsWith('.tmp'),
        reason: 'the op log and the watcher already ignore .tmp');
  });

  test('an abandoned write replaces nothing', () async {
    final d = tempDir();
    final f = p.join(d.path, 'a.json');
    File(f).writeAsStringSync('original');
    await atomicWriteString(f, 'new', beforeRename: () => false);
    expect(File(f).readAsStringSync(), 'original');
    expect(names(d), ['a.json']);
  });

  test('keepBackup keeps the previous version as .bak', () async {
    final d = tempDir();
    final f = p.join(d.path, 'a.json');
    await atomicWriteString(f, 'v1', keepBackup: true);
    expect(names(d), ['a.json'], reason: 'nothing to back up the first time');
    await atomicWriteString(f, 'v2', keepBackup: true);
    expect(File('$f.bak').readAsStringSync(), 'v1');
    expect(File(f).readAsStringSync(), 'v2');
  });

  test('createParent makes the folder, bytes are exact', () {
    final d = tempDir();
    final f = p.join(d.path, 'deep', 'er', 'a.bin');
    atomicWriteBytesSync(f, [0, 255, 1, 2], createParent: true);
    expect(File(f).readAsBytesSync(), [0, 255, 1, 2]);
    expect(utf8.decode(File(f).readAsBytesSync().sublist(2)), '\u0001\u0002');
  });
}
