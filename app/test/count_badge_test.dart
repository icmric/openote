// The top-bar badges (Study, Planner) share one widget, and with it one cap:
// past nine the badge says "9+" (owner, 25 Nov), in every language.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/gen/app_localizations.dart' show lookupL;
import 'package:openote/l10n/l10n.dart';
import 'package:openote/ui/count_badge.dart';

import 'support/app.dart';

void main() {
  test('a badge prints up to nine, then 9+', () {
    final l = lookupL(const Locale('en'));
    expect(CountBadge.badgeText(l, 1), '1');
    expect(CountBadge.badgeText(l, 9), '9');
    expect(CountBadge.badgeText(l, 10), '9+');
    expect(CountBadge.badgeText(l, 240), '9+');
  });

  test('every language caps the same way', () {
    for (final loc in L.supportedLocales) {
      final text = CountBadge.badgeText(lookupL(loc), 57);
      expect(text, contains('9'), reason: '$loc');
      expect(text, isNot(contains('57')), reason: '$loc');
    }
  });

  testWidgets('the badge draws the capped text', (tester) async {
    await tester.pumpWidget(testApp(const SizedBox(
      width: 40,
      height: 40,
      child: Stack(children: [CountBadge(count: 31)]),
    )));
    await tester.pumpAndSettle();
    expect(find.text('9+'), findsOneWidget);
    expect(find.text('31'), findsNothing);
  });
}
