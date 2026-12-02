// Every appearance keeps the text contrast it promises, measured, not judged
// by eye (WCAG 2.x relative luminance). 4.5 is the AA minimum for body text;
// the high-contrast appearances commit to 7 (AAA).
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/theme/appearances.dart';

double _lin(double c) =>
    c <= 0.03928 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();

double _luminance(Color c) =>
    0.2126 * _lin(c.r) + 0.7152 * _lin(c.g) + 0.0722 * _lin(c.b);

double contrast(Color a, Color b) {
  final x = _luminance(a), y = _luminance(b);
  final hi = math.max(x, y), lo = math.min(x, y);
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  for (final a in appearances) {
    group('${a.id} (promises ${a.minTextContrast}:1)', () {
      final s = a.surfaces;
      final grounds = {
        'canvas': s.canvas,
        'chrome': s.chrome,
        'chrome2': s.chrome2,
        'raised': s.raised,
      };
      for (final text in {
        'textPrimary': s.textPrimary,
        'textStrong': s.textStrong,
        'textSecondary': s.textSecondary,
      }.entries) {
        for (final g in grounds.entries) {
          test('${text.key} on ${g.key}', () {
            expect(contrast(text.value, g.value),
                greaterThanOrEqualTo(a.minTextContrast));
          });
        }
      }

      test('the accent colour reads on the page', () {
        final accent = a.buildTheme().colorScheme.primary;
        expect(contrast(accent, s.canvas), greaterThanOrEqualTo(3),
            reason: 'links, focus rings and selection need 3:1 (WCAG 1.4.11)');
        if (a.minTextContrast >= 7) {
          expect(contrast(accent, s.canvas), greaterThanOrEqualTo(7));
        }
      });

      if (a.minTextContrast >= 7) {
        test('lines and disabled text are still findable', () {
          expect(contrast(s.borderStrong, s.canvas), greaterThanOrEqualTo(7));
          expect(contrast(s.border, s.canvas), greaterThanOrEqualTo(3));
          expect(contrast(s.textDisabled, s.canvas), greaterThanOrEqualTo(4.5));
        });
      }

      test('the page is the extreme the family promises', () {
        final dark = a.brightness == Brightness.dark;
        if (a.id == 'midnight' || a.id.startsWith('high-contrast')) {
          expect(s.canvas, dark ? const Color(0xFF000000) : Colors.white);
        }
      });
    });
  }
}
