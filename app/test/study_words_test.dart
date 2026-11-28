// The study side's small phrases in every language, and in English exactly
// the words below.
//
// The screens say `delayIn`, `countdownIn` and `shortDateIn`, which read `L`.
// The three functions at the foot of this file are the English they must say,
// cut-off for cut-off: they used to live in `lib/study` as copies no screen
// used, and are kept here as the reference instead.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/gen/app_localizations.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/l10n/study_words.dart';
import 'package:openote/study/flashcards.dart';

void main() {
  final en = lookupL(const Locale('en'));

  test('in English, the words a student would say', () {
    const minute = 60000, hour = 60 * minute, day = 24 * hour;
    for (final ms in [
      -5,
      0,
      1,
      30 * 1000,
      minute,
      9 * minute,
      59 * minute,
      hour,
      5 * hour,
      35 * hour,
      36 * hour,
      3 * day,
      30 * day,
      31 * day,
      200 * day,
      364 * day,
      365 * day,
      900 * day,
      4000 * day,
    ]) {
      expect(delayIn(en, ms), formatDelay(ms), reason: '$ms ms');
    }
    for (var d = -20; d <= 40; d++) {
      expect(countdownIn(en, d), formatCountdown(d), reason: '$d days');
    }
    final today = DateTime(2026, 11, 17);
    for (final d in [
      DateTime(2026, 1, 3),
      DateTime(2026, 8, 12),
      DateTime(2026, 12, 31),
      DateTime(2027, 5, 9),
      DateTime(2025, 2, 28),
    ]) {
      expect(shortDateIn(en, d, today), formatExamDate(d, today));
    }
    expect([for (final g in Grade.values) g.labelIn(en)],
        ['Again', 'Hard', 'Good', 'Easy']);
    expect(delayIn(en, 600000), '10m');
    expect(delayIn(en, 3 * day), '3d');
    expect(delayIn(en, 60 * day), '2mo');
    expect(delayIn(en, -5), 'now');
    expect(countdownIn(en, 0), 'today');
    expect(countdownIn(en, 1), 'tomorrow');
    expect(countdownIn(en, 14), '14 days');
    expect(countdownIn(en, -1), 'yesterday');
    expect(countdownIn(en, -3), '3 days ago');
    expect(countdownIn(en, -90), 'passed');
    final aug = DateTime(2026, 8, 4);
    expect(shortDateIn(en, DateTime(2026, 8, 12), aug), '12 Aug');
    expect(shortDateIn(en, DateTime(2027, 2, 3), aug), '3 Feb 2027');
  });

  test('every language has twelve months and its own words', () {
    for (final locale in kOnoteLocales) {
      final l = lookupL(locale);
      expect(l.monthsShort.split(','), hasLength(12), reason: '$locale');
      if (locale.languageCode == 'en') continue;
      expect(countdownIn(l, 1), isNot(countdownIn(en, 1)), reason: '$locale');
      expect(Grade.again.labelIn(l), isNot('Again'), reason: '$locale');
    }
  });

  test('a German and a Chinese reader', () {
    final de = lookupL(const Locale('de'));
    expect(countdownIn(de, 3), '3 Tage');
    expect(countdownIn(de, -3), 'vor 3 Tagen');
    expect(shortDateIn(de, DateTime(2026, 8, 12), DateTime(2026, 1, 1)),
        '12. Aug.');
    expect(delayIn(de, 10 * 60000), '10 Min.');
    final zh = lookupL(const Locale('zh'));
    expect(shortDateIn(zh, DateTime(2027, 8, 12), DateTime(2026, 1, 1)),
        '2027年8月12日');
  });
}

// ── The English reference ───────────────────────────────────────────────────

const _dayMs = 24 * 60 * 60 * 1000;

String formatDelay(int ms) {
  if (ms <= 0) return 'now';
  final mins = ms ~/ 60000;
  if (mins < 60) return '${mins.clamp(1, 59)}m';
  final hours = ms ~/ 3600000;
  if (hours < 36) return '${hours}h';
  final days = (ms / _dayMs).round();
  if (days < 31) return '${days}d';
  if (days < 365) return '${(days / 30).round()}mo';
  final years = days / 365;
  return years < 10 ? '${years.toStringAsFixed(1)}y' : '${years.round()}y';
}

String formatCountdown(int daysLeft) {
  if (daysLeft < 0) {
    final ago = -daysLeft;
    if (ago == 1) return 'yesterday';
    return ago < 14 ? '$ago days ago' : 'passed';
  }
  return switch (daysLeft) {
    0 => 'today',
    1 => 'tomorrow',
    _ => '$daysLeft days',
  };
}

String formatExamDate(DateTime d, DateTime today) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final base = '${d.day} ${months[d.month - 1]}';
  return d.year == today.year ? base : '$base ${d.year}';
}
