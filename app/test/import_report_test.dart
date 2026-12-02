// What an import says arrived (P5).
//
// The failure half has been surfaced since the Tier-1 pass — skipped sections,
// dropped strokes. This is the other half, and the reason it matters is
// conversion, not symmetry: someone who has just handed over five years of
// OneNote notes cannot tell whether it worked, and a bare page count followed
// by silence reads as "it probably lost something".
//
// Said in the reader's language (`importArrivalIn`); checked here in English,
// and once in German for the thousands separator and the "and".

import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/l10n/labels.dart' show importArrivalIn;

void main() {
  final en = lookupL(const Locale('en'));
  String note(int pages, int images, int strokes, [int tags = 0]) =>
      importArrivalIn(
          en, (pages: pages, images: images, strokes: strokes, tags: tags));

  group('the arrival note', () {
    test('names everything that came in', () {
      expect(note(324, 372, 64616),
          '324 pages, 372 pictures and 64,616 handwriting strokes');
    });

    test('groups thousands, because 64616 is a number you count digits on', () {
      expect(note(1000, 0, 0), '1,000 pages');
      expect(note(1234567, 0, 0), '1,234,567 pages');
      expect(note(999, 0, 0), '999 pages');
    });

    test('names imported tags too', () {
      expect(note(12, 0, 0, 40), '12 pages and 40 tags');
      expect(note(324, 372, 64616, 811),
          '324 pages, 372 pictures, 64,616 handwriting strokes and 811 tags');
    });

    test('singulars', () {
      expect(note(1, 1, 1), '1 page, 1 picture and 1 handwriting stroke');
    });

    // A notebook of typed notes should not be told it imported no ink; a clause
    // that is always present stops being information.
    test('omits what a notebook does not have', () {
      expect(note(12, 0, 0), '12 pages');
      expect(note(12, 3, 0), '12 pages and 3 pictures');
      expect(note(12, 0, 9), '12 pages and 9 handwriting strokes');
    });

    test('in another language, its own separator and its own "and"', () {
      final de = lookupL(const Locale('de'));
      expect(
          importArrivalIn(
              de, (pages: 1234, images: 3, strokes: 0, tags: 0)),
          '1.234 Seiten und 3 Bilder');
    });
  });
}
