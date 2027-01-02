// The line under a field tells people what to type, so it must never end in
// "…": a German or French one is often a line longer than the English.

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/theme/onote_theme.dart';
import 'package:openote/ui/server_signin_dialog.dart';

import 'support/fonts.dart';

void main() {
  Future<void> show(WidgetTester t, Widget child, [Locale? locale]) async {
    await loadTestFonts();
    await t.pumpWidget(MaterialApp(
        localizationsDelegates: kOnoteLocalizations,
        supportedLocales: kOnoteLocales,
        locale: locale,
        theme: onoteTheme(Brightness.light),
        home: Scaffold(body: child)));
    await t.pumpAndSettle();
  }

  void nothingCut(WidgetTester t) {
    final cut = [
      for (final p in t.renderObjectList<RenderParagraph>(find.byType(RichText)))
        if (p.didExceedMaxLines) p.text.toPlainText()
    ];
    expect(cut, isEmpty, reason: 'these end in "…" on the screen');
  }

  testWidgets('a long help or error under a field wraps', (t) async {
    const long = 'People from these organisations join as members as soon as '
        'they sign in, one on each line with a name if you like.';
    await show(
        t,
        const SizedBox(
            width: 200,
            child: Column(children: [
              TextField(decoration: InputDecoration(helperText: long)),
              TextField(decoration: InputDecoration(errorText: long)),
            ])));
    nothingCut(t);
  });

  for (final locale in kOnoteLocales) {
    testWidgets('the sign-in settings are whole in $locale', (t) async {
      t.view.physicalSize = const Size(900, 1800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await show(
          t,
          ServerSignInDialog(
              origin: 'https://notes.example',
              isAdmin: true,
              call: (method, path, {Object? body}) async => {
                    'provider': 'microsoft',
                    'tenant': 'riverside.example',
                    'clientId': 'client-1',
                    'hasSecret': true,
                    'domains': ['riverside.example'],
                    'required': true,
                    'redirect': 'https://notes.example/auth/callback',
                    'linked': <Object>[],
                  }),
          locale);
      nothingCut(t);
    });
  }
}
