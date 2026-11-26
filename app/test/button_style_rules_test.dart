// **Buttons are one family** (style guide §7a.2b, owner 26 Nov).
//
// The "Add a notebook" button was bronze: Material's tonal button takes the
// scheme's secondary colour, which is brass, so the one tonal button in the
// manager looked like a different product. Tonal is now a tint of the primary.
// These fail the build if a button goes back to the accent colour, or is
// drawn as a pill (pills are for choice chips only).
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/theme/onote_theme.dart';

double _hue(Color c) {
  final hsl = HSLColor.fromColor(c);
  return hsl.hue;
}

double _hueGap(double a, double b) {
  final d = (a - b).abs() % 360;
  return math.min(d, 360 - d);
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance(), lb = b.computeLuminance();
  final hi = math.max(la, lb), lo = math.min(la, lb);
  return (hi + .05) / (lo + .05);
}

void main() {
  for (final b in [Brightness.light, Brightness.dark]) {
    test('the tonal button is a tint of the primary, not brass (${b.name})', () {
      final scheme = onoteTheme(b).colorScheme;
      expect(_hueGap(_hue(scheme.secondaryContainer), _hue(scheme.primary)),
          lessThan(20),
          reason: 'tonal must be the primary hue');
      expect(
          _hueGap(_hue(scheme.secondaryContainer),
              _hue(OnoteColors.brass400)),
          greaterThan(60),
          reason: 'brass is the accent, never a button');
    });

    test('tonal text is readable on its fill (${b.name})', () {
      final scheme = onoteTheme(b).colorScheme;
      expect(_contrast(scheme.onSecondaryContainer, scheme.secondaryContainer),
          greaterThanOrEqualTo(4.5));
    });
  }

  test('no button style borrows the accent colour or is drawn as a pill', () {
    final offenders = <String>[];
    var pills = 0;
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final m in RegExp(r'\.styleFrom\(').allMatches(src)) {
        var i = m.end, depth = 1;
        while (depth > 0 && i < src.length) {
          if (src[i] == '(') depth++;
          if (src[i] == ')') depth--;
          i++;
        }
        final args = src.substring(m.end, i);
        final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
        if (RegExp(r'brass|\.secondary\b|tertiary').hasMatch(args)) {
          offenders.add('${f.path}:$line uses the accent colour');
        }
        if (args.contains('StadiumBorder')) pills++;
      }
    }
    expect(offenders, isEmpty);
    // The one pill is the review panel's row of suggested fixes, which are
    // choice chips. A button is a rounded rectangle.
    expect(pills, lessThanOrEqualTo(1),
        reason: 'buttons are rounded rectangles; a pill is a chip');
  });
}
