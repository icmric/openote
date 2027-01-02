import 'package:flutter_test/flutter_test.dart';
import 'package:openote/editor/picture_move.dart';

void main() {
  const pic = '![](sha256:abc)';
  const text = 'one\n$pic\ntwo\nthree';
  final start = 4, end = 4 + pic.length;

  test('moves a picture below a later line', () {
    final m = movePictureLine(text, start, end, 4)!;
    expect(m.text, 'one\ntwo\nthree\n$pic');
    expect(m.text.substring(m.lineStart).startsWith(pic), isTrue);
  });
  test('moves a picture to the top', () {
    final m = movePictureLine(text, start, end, 0)!;
    expect(m.text, '$pic\none\ntwo\nthree');
    expect(m.lineStart, 0);
  });
  test('dropping where it already is changes nothing', () {
    expect(movePictureLine(text, start, end, 1), isNull);
    expect(movePictureLine(text, start, end, 2), isNull);
  });
  test('a stale range changes nothing', () {
    expect(movePictureLine(text, 5, end, 0), isNull);
  });
  test('gapAt picks above or below the line under the pointer', () {
    expect(gapAt(text, 5, upperHalf: true), 1);
    expect(gapAt(text, 5, upperHalf: false), 2);
    expect(gapAt(text, 0, upperHalf: true), 0);
  });
}
