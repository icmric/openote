// A picture in a table cell is a picture, read or written (owner, 1 Dec 2026:
// a OneNote table of text and pictures came in with its pictures missing).
// Cells used to draw only text, so even a correctly linked picture showed as
// its reference.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/inline_table.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/inline_atom.dart' show TableData;
import 'package:openote/theme/onote_theme.dart';

void main() {
  // A 1x1 PNG.
  final png = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==');
  final ref = 'sha256:${'a' * 64}';

  Future<void> show(WidgetTester t,
      {required bool editable,
      Uint8List? Function(String src)? resolve}) async {
    var data = TableData.from({
      'cells': [
        ['Heading', 'Other'],
        ['![image]($ref =120x80)\nAnd some text', 'Plain'],
      ],
      'colWidths': [200.0, 200.0],
    });
    await t.pumpWidget(MaterialApp(
      localizationsDelegates: kOnoteLocalizations,
      supportedLocales: kOnoteLocales,
      theme: onoteTheme(Brightness.light),
      home: Scaffold(
        body: InlineTable(
          binding: TableBinding(
              read: () => data, write: (n, {required pushUndo}) => data = n),
          editable: editable,
          style: const TextStyle(fontSize: 13),
          dark: false,
          imageResolver: resolve,
        ),
      ),
    ));
    await t.pumpAndSettle();
  }

  testWidgets('read: the picture is drawn, and the text beside it', (t) async {
    await show(t, editable: false, resolve: (s) => s == ref ? png : null);
    expect(find.byType(Image), findsOneWidget);
    expect(find.textContaining('sha256'), findsNothing);
    expect(find.textContaining('And some text', findRichText: true),
        findsOneWidget);
  });

  testWidgets('written: still a picture, not its reference', (t) async {
    await show(t, editable: true, resolve: (s) => s == ref ? png : null);
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('with nothing to look pictures up in, the cell still reads',
      (t) async {
    await show(t, editable: false);
    expect(find.byType(Image), findsNothing);
    expect(find.textContaining('And some text', findRichText: true),
        findsOneWidget);
  });
}
