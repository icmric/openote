// Renders the flashcard to a picture, so its LOOK can be checked by eye.
//
// Not an assertion test: it only runs when asked,
//     ONOTE_CARD_LOOK=<output folder> flutter test test/card_look_test.dart
// and writes `cards_light.png` and `cards_dark.png` into that folder, with the
// real fonts and the real widgets (the tests' own font is a row of squares).

import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/card_view.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/theme/onote_theme.dart';

final String? _out = Platform.environment['ONOTE_CARD_LOOK'];

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  await load('Inter', [
    'assets/fonts/inter/Inter-Regular.ttf',
    'assets/fonts/inter/Inter-Medium.ttf',
    'assets/fonts/inter/Inter-SemiBold.ttf',
    'assets/fonts/inter/Inter-Bold.ttf',
  ]);
  await load('JetBrains Mono', [
    'assets/fonts/jetbrains-mono/JetBrainsMono-Regular.ttf',
    'assets/fonts/jetbrains-mono/JetBrainsMono-Bold.ttf',
  ]);
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root != null) {
    final icons = File(
        '$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    if (icons.existsSync()) {
      final loader = FontLoader('MaterialIcons')
        ..addFont(Future.value(icons.readAsBytesSync().buffer.asByteData()));
      await loader.load();
    }
  }
}

void main() {
  setUpAll(() async {
    if (_out == null) return;
    await _loadFonts();
  });

  Future<void> shoot(WidgetTester t, Brightness b, String name) async {
    final key = GlobalKey();
    t.view.physicalSize = const Size(1180, 1080);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);

    Widget cell(String caption, Widget card, {double w = 340}) => Padding(
          padding: const EdgeInsets.all(10),
          child: SizedBox(
            width: w,
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(caption,
                  style: const TextStyle(fontSize: 11, color: Colors.grey)),
              const SizedBox(height: 6),
              card,
            ]),
          ),
        );

    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(b),
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: b == Brightness.dark
            ? const Color(0xFF17161C)
            : Colors.white,
        body: RepaintBoundary(
          key: key,
          child: Container(
            color: b == Brightness.dark
                ? const Color(0xFF17161C)
                : Colors.white,
            padding: const EdgeInsets.all(14),
            child: SingleChildScrollView(
              child: Wrap(children: [
                cell('Question, resting',
                    const CardFlip(front: 'Which organelle makes most of the cell’s ATP?', back: 'Mitochondria')),
                cell('Pointer over it (pencil shows)',
                    CardFlip(
                        front: 'Define osmosis.',
                        back: 'Water moving through a membrane.',
                        onEdit: (_) {},
                        selected: false)),
                cell('Selected',
                    CardFlip(
                        front: 'Define osmosis.',
                        back: 'Water moving.',
                        selected: true,
                        onEdit: (_) {})),
                cell('Answer side with a list',
                    const CardFlip(key: ValueKey('turn'), 
                        front: 'Mitochondria?',
                        back:
                            '**Mitochondria**\n\n- inner membrane holds the electron transport chain\n- about 30 to 32 ATP per glucose')),
                cell('Maths',
                    const CardFlip(key: ValueKey('turn'), 
                        front: 'Quadratic formula?',
                        back: r'$$x = \frac{-b \pm \sqrt{b^2 - 4ac}}{2a}$$')),
                cell('Code',
                    const CardFlip(key: ValueKey('turn'), 
                        front: 'Average mark per unit?',
                        back: '```sql\nSELECT unit, AVG(mark)\nFROM marks\nGROUP BY unit;\n```')),
                cell('A short question, a long answer: same size',
                    const CardFlip(
                        front: 'Mitochondria?',
                        back:
                            'Double membrane; inner folded into cristae; makes ATP; has its own DNA.')),
                cell('Empty side',
                    const CardFlip(front: 'A question with no answer yet', back: '')),
                cell('Editing the question',
                    CardEditor(
                        front: 'What is a prime number?',
                        back: '',
                        onChanged: (_, __) {},
                        onDone: () {})),
                cell('Inside a paragraph (compact)',
                    const CardFlip(
                        compact: true,
                        minHeight: 132,
                        front: 'What is osmosis?',
                        back: 'Water moving across a membrane')),
              ]),
            ),
          ),
        ),
      ),
    ));
    await t.pumpAndSettle();
    // Turn the cards that are meant to show their answer.
    final n = find.byKey(const ValueKey('turn')).evaluate().length;
    for (var i = 0; i < n; i++) {
      await t.tap(find.byKey(const ValueKey('turn')).at(i));
      await t.pump(const Duration(milliseconds: 700));
    }
    await t.pumpAndSettle();

    final boundary =
        key.currentContext!.findRenderObject() as RenderRepaintBoundary;
    final bytes = await t.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      return (await image.toByteData(format: ui.ImageByteFormat.png))!;
    });
    File('$_out/$name.png')
        .writeAsBytesSync(bytes!.buffer.asUint8List(), flush: true);
  }

  testWidgets('light', (t) async {
    if (_out == null) return markTestSkipped('set ONOTE_CARD_LOOK=<folder>');
    await shoot(t, Brightness.light, 'cards_light');
  });
  testWidgets('dark', (t) async {
    if (_out == null) return markTestSkipped('set ONOTE_CARD_LOOK=<folder>');
    await shoot(t, Brightness.dark, 'cards_dark');
  });
}
