import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/op_log.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tmp;
  late OpLogStore store;
  final hash = 'a' * 64;
  final other = 'b' * 64;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('blob_link');
    store = OpLogStore(Directory(p.join(tmp.path, 'nb.onotebook')))
      ..ensureInitialised(notebookId: 'nb', title: 'T');
    store.blobsDir.createSync(recursive: true);
  });
  tearDown(() => tmp.deleteSync(recursive: true));

  test('a blob that is a link to a file outside the notebook is not read', () {
    final secret = File(p.join(tmp.path, 'secret.txt'))..writeAsStringSync('private');
    Link(store.blobFileCanonical(hash)!.path).createSync(secret.path);
    expect(store.readBlob(hash), isNull);
  });

  test('a blob that is a link to a device that never ends is not read', () {
    if (!File('/dev/zero').existsSync()) return;
    Link(store.blobFileCanonical(hash)!.path).createSync('/dev/zero');
    expect(store.readBlob(hash), isNull);
  });

  test('ordinary blobs, and links within the folder, are still read', () {
    store.blobFileCanonical(other)!.writeAsBytesSync(Uint8List.fromList([1, 2, 3]));
    expect(store.readBlob(other), [1, 2, 3]);
    Link(store.blobFileCanonical(hash)!.path).createSync(store.blobFileCanonical(other)!.path);
    expect(store.readBlob(hash), [1, 2, 3]);
  });
}
