// A PDF card's thumbnail is decoded at the size it is drawn, not at the size
// the page was rendered (cluster 7, "PDF thumbnails at full scale").
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/file_block_view.dart';

void main() {
  for (final dpr in [1.0, 2.0, 3.0]) {
    test('decode height follows the pixel density ($dpr)', () {
      final image = pdfThumbnailImage(Uint8List(0), dpr) as Image;
      final provider = image.image;
      expect(provider, isA<ResizeImage>(),
          reason: 'a full-size decode is what held a slide in memory');
      expect((provider as ResizeImage).height, (160 * dpr).round());
    });
  }
}
