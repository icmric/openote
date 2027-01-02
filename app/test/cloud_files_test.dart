import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/cloud_files.dart';

void main() {
  test('attrib: files on the device pass, online-only ones and doubt do not', () {
    expect(attribSaysAllLocal('A            C:\\n\\blobs\\a.blob\nA    P       C:\\n\\blobs\\b.blob\n'), isTrue);
    expect(attribSaysAllLocal('A      O     C:\\n\\blobs\\a.blob\n'), isFalse);
    expect(attribSaysAllLocal('A      U     C:\\n\\blobs\\a.blob\n'), isFalse);
    expect(attribSaysAllLocal('File not found - C:\\n\\blobs\\*\n'), isFalse);
    expect(attribSaysAllLocal(''), isFalse);
  });
}
