// Case-insensitive matching must report positions in the text itself, not
// in its lowercased copy. In a browser that copy is longer when the text
// holds a Turkish `İ` (JavaScript lowercases it to `i` plus a combining dot),
// and Replace then landed a character off after every `İ`: a letter cut,
// half the word left behind. The Dart VM keeps `İ` to one code unit, so these
// tests lowercase the way a browser does.
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/text_fold.dart';

/// `toLowerCase` as JavaScript does it: `İ` becomes two code units.
String browserLower(String s) =>
    s.replaceAll('İ', 'i̇').toLowerCase();

List<(int, int)> matches(String text, String needle) =>
    caseInsensitiveMatches(text, needle, lower: browserLower);

String replaceAllIgnoringCase(String text, String find, String with_) {
  final out = StringBuffer();
  var i = 0;
  for (final (s, e) in matches(text, find)) {
    out
      ..write(text.substring(i, s))
      ..write(with_);
    i = e;
  }
  out.write(text.substring(i));
  return out.toString();
}

void main() {
  test('in a browser the lowercased copy is longer, which is the trap', () {
    expect(browserLower('İ').length, 2);
  });

  test('a match after an İ is placed in the original text', () {
    const text = 'İstanbul and Ankara';
    expect(matches(text, 'ankara'), [(13, 19)]);
    expect(replaceAllIgnoringCase(text, 'ankara', 'Izmir'),
        'İstanbul and Izmir');
  });

  test('several İ before the match still land exactly', () {
    const text = 'İİİ word İ Word';
    expect(replaceAllIgnoringCase(text, 'word', 'x'), 'İİİ x İ x');
  });

  test('matching the İ itself takes the whole character', () {
    expect(matches('aİb', 'İ'), [(1, 2)]);
    expect(replaceAllIgnoringCase('aİb', 'İ', 'I'), 'aIb');
  });

  test('never half of an İ', () {
    // `i` matches the first half of `i̇`. Replacing only that half would
    // leave a lone combining dot, so it is not a match.
    expect(matches('İ', 'i'), isEmpty);
  });

  test('ordinary case-insensitive matching is unchanged', () {
    expect(caseInsensitiveMatches('Hello hello HELLO', 'hello'),
        [(0, 5), (6, 11), (12, 17)]);
    expect(caseInsensitiveMatches('aaa', 'aa'), [(0, 2)],
        reason: 'no overlapping matches');
    expect(caseInsensitiveMatches('abc', ''), isEmpty);
    expect(caseInsensitiveMatches('', 'a'), isEmpty);
    expect(containsIgnoringCase('Straße', 'STRAßE'), isTrue);
  });

  test('emoji (two code units) before a match do not shift it', () {
    const text = '😀 Straße 😀 straße';
    expect(replaceAllIgnoringCase(text, 'STRAßE', 'x'), '😀 x 😀 x');
  });
}
