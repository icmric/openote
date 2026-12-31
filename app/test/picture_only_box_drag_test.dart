// A box holding only a picture is picked up by the picture (#121).
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/canvas/block_view.dart';

void main() {
  const h = 'a' * 64;
  test('one picture and nothing else counts', () {
    expect(pictureOnlyText('![](sha256:$h)'), isTrue);
    expect(pictureOnlyText('  ![alt](sha256:$h =200x100)\n'), isTrue);
  });
  test('any other words make it an ordinary box', () {
    expect(pictureOnlyText('hello ![](sha256:$h)'), isFalse);
    expect(pictureOnlyText('![](sha256:$h)\nmore'), isFalse);
    expect(pictureOnlyText('![](sha256:$h) ![](sha256:$h)'), isFalse);
    expect(pictureOnlyText(''), isFalse);
  });
}
