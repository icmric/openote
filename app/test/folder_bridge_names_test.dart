// A folder listing is the cloud's word for what is in it. A name that is a
// path ("../x.oplog") must never be joined into the notebook's own folder
// (cluster 3 sibling of the issue sweep).
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/sync/folder_bridge.dart';
import 'package:openote/sync/saf_folder.dart';

class _Listing implements FolderApi {
  _Listing(this.names);
  final List<String> names;
  @override
  Future<List<SafEntry>> list({String? doc}) async => doc == null
      ? [SafEntry(id: 'ops', name: 'ops', dir: true, size: -1, modified: 0)]
      : [
          for (final n in names)
            SafEntry(id: n, name: n, dir: false, size: 3, modified: 0)
        ];
  @override
  Future<Uint8List> read(String doc) async => Uint8List.fromList([1, 2, 3]);
  @override
  Future<String> write(
          {String? parent, required String name, required Uint8List bytes}) =>
      throw StateError('read only');
  @override
  Future<String> makeDir({String? parent, required String name}) =>
      throw StateError('read only');
}

void main() {
  test('a log name that is a path writes nothing outside ops/', () async {
    final root = Directory.systemTemp.createTempSync('onote_names_');
    addTearDown(() => root.deleteSync(recursive: true));
    final log = Directory(p.join(root.path, 'nb'))..createSync();
    final bridge = FolderBridge(
        folder: _Listing(['../escape.oplog', 'ok-device.oplog']),
        logDirPath: log.path);
    await bridge.pull();
    expect(File(p.join(log.path, 'escape.oplog')).existsSync(), isFalse);
    expect(File(p.join(log.path, 'ops', 'ok-device.oplog')).existsSync(),
        isTrue);
  });
}
