import 'package:flutter_test/flutter_test.dart';
import 'package:openote/ui/pdf_viewer_pane.dart';

void main() {
  test('a typed phrase matches across a line break in the page', () {
    final p = viewerSearchPattern('first official  benchmark') as RegExp;
    expect(p.hasMatch('the first official\nbenchmark. Over'), isTrue);
    expect(p.hasMatch('The FIRST official benchmark'), isTrue);
    expect(p.hasMatch('the first official\r\n benchmark'), isTrue);
  });

  test('typed punctuation is matched as itself', () {
    final p = viewerSearchPattern('(training/testing).') as RegExp;
    expect(p.hasMatch('vs. underfitting (training/testing).'), isTrue);
    expect(p.hasMatch('training testing'), isFalse);
  });

  test('an empty or blank query searches for nothing', () {
    expect(viewerSearchPattern('   '), '');
  });
}
