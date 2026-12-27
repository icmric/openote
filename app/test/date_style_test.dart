// **One way to write a date, a size, and to ask where to save.**
//
// Dates are day, month, year in every screen (owner, 25 Dec 2026). The server
// windows had each asked `intl` or Flutter instead, which answer an English
// reader with "Dec 25, 2026"; two file cards had their own English-only sizes;
// and three saves skipped the code that knows what each system can do.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:openote/l10n/formats.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/l10n/planner_words.dart';

void main() {
  final en = lookupL(const Locale('en'));

  test('day, month, year, then the time', () {
    final t = DateTime(2026, 12, 25, 3, 21);
    expect(dateIn(en, t), '25 Dec 2026');
    expect(dateTimeIn(en, t), '25 Dec 2026, 3:21am');
    expect(dateTimeIn(lookupL(const Locale('de')), t), '25. Dez. 2026, 3:21');
    expect(dateIn(lookupL(const Locale('zh')), t), '2026年12月25日');
  });

  test('asked for today, the time alone; before that, the date', () {
    final now = DateTime(2026, 12, 25, 9);
    final today = DateTime(2026, 12, 25, 3, 21);
    final before = DateTime(2026, 12, 24, 23, 50);
    expect(askedWhenIn(en, today, now: now), '3:21am');
    expect(askedWhenIn(en, before, now: now), '24 Dec 2026');
    expect(momentIn(en, today, now: now), '3:21am');
    expect(momentIn(en, before, now: now), '24 Dec 2026, 11:50pm');
  });

  test('a chart\'s scale puts the day first', () async {
    await initializeDateFormatting();
    expect(daysIn(en)(DateTime(2026, 1, 5)), '5 Jan');
  });

  test('sizes read as gigabytes, not as a ten-digit number', () {
    expect(formatBytes(en, 512), '512 B');
    expect(formatBytes(en, 2048), '2 KB');
    expect(formatBytes(en, 5 * 1024 * 1024), '5.0 MB');
    expect(formatBytes(en, 3 * 1024 * 1024 * 1024), '3.00 GB');
    expect(formatBytes(en, 5 * 1024 * 1024 + 1, up: true), '5.1 MB');
  });

  testWidgets('Flutter\'s own date picker is day first in English',
      (tester) async {
    late MaterialLocalizations m;
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      home: Builder(builder: (context) {
        m = MaterialLocalizations.of(context);
        return const SizedBox();
      }),
    ));
    await tester.pumpAndSettle();
    expect(m.formatCompactDate(DateTime(2026, 12, 25)), '25/12/2026');
    expect(m.formatMediumDate(DateTime(2026, 12, 25)), contains('25 Dec'));
  });

  test('no screen writes a date, a size or a save of its own', () {
    final rules = {
      RegExp(r'\bDateFormat\b|\.format(Medium|Short|Full|Compact)Date\(|'
          r'\.formatTimeOfDay\('): 'lib/l10n/formats.dart',
      RegExp(r'\bgetSaveLocation\('): 'lib/export/save_where.dart',
      RegExp(r"toStringAsFixed\(\d\)\} (KB|MB|GB)"): 'lib/l10n/formats.dart',
    };
    final found = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final path = f.path.replaceAll(r'\', '/');
      if (path.contains('l10n/gen/')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (lines[i].trimLeft().startsWith('//')) continue;
        rules.forEach((what, home) {
          if (path != home && what.hasMatch(lines[i])) {
            found.add('$path:${i + 1}');
          }
        });
      }
    }
    expect(found, isEmpty,
        reason: 'Dates: l10n/planner_words.dart. Sizes: formatBytes. '
            'Saving: export/save_where.dart.');
  });
}
