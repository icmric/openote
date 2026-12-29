import 'package:flutter_test/flutter_test.dart';
import 'package:openote/ui/pdf_viewer_pane.dart';

void main() {
  test('pages sit side by side only when each keeps a readable width', () {
    expect(viewerColumns(300), 1);
    expect(viewerColumns(560), 1);
    expect(viewerColumns(720), 2);
    expect(viewerColumns(1200), 3);
    expect(viewerColumns(1600), 4);
    // Never more than six, however wide.
    expect(viewerColumns(5000), 6);
  });
}
