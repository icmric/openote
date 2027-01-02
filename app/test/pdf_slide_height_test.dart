import 'package:flutter_test/flutter_test.dart';
import 'package:openote/export/pdf_import.dart';

void main() {
  test('a page that gives no usable size is taken for A4', () {
    for (final (w, h) in [(0.0, 842.0), (595.0, 0.0), (-1.0, 5.0), (double.nan, 5.0), (5.0, double.infinity)]) {
      expect(pdfSlideHeight(w, h, 1000), closeTo(1414.2, .1), reason: '$w x $h');
    }
  });

  test('a slide keeps the shape of the page within what a page can be', () {
    expect(pdfSlideHeight(595, 842, 1000), closeTo(1415, 1));
    expect(pdfSlideHeight(0.001, 14400, 1000), 50000);
    expect(pdfSlideHeight(14400, 0.001, 1000), 20);
  });
}
