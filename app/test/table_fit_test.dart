import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/editor/inline_table.dart' show kTableCellPad;
import 'package:openote/export/onenote_import.dart' show fitTableColumns;

/// An import must never leave boxes overlapping that did not overlap in
/// OneNote. A table's columns were recorded for OneNote's text, which is a
/// little narrower than ours, so a word that sat on one line there ("Operator")
/// wrapped here, every wrapped row grew, and the table ran down over whatever
/// was below it. `fitTableColumns` widens exactly those columns.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // The tests' own font draws every letter as a square. Only the real one
  // says what fits.
  Future<void> inter() async {
    final l = FontLoader('Inter');
    for (final f in ['Regular', 'SemiBold']) {
      l.addFont(rootBundle.load('assets/fonts/inter/Inter-$f.ttf'));
    }
    await l.load();
  }

  Map<String, dynamic> table(List<double> cols, List<List<String>> cells,
          {double x = 82, double y = 100}) =>
      {
        'kind': 'table',
        'x': x,
        'y': y,
        'w': cols.fold<double>(0, (a, b) => a + b),
        'col_w': cols,
        'cells': cells,
      };

  testWidgets(
      'a short word that wrapped by a few pixels gets room for one line',
      (t) async {
    await inter();
    final t = table([
      74,
      338,
      69
    ], [
      ['Operator', 'Description', 'Example'],
      ['+', 'Addition', 'Z = X + Y'],
    ]);
    fitTableColumns([t]);
    final cw = (t['col_w'] as List).cast<double>();
    expect(cw[0], inInclusiveRange(74, 74 + 28));
    expect(cw[2], greaterThan(69));
    expect(cw[2], lessThan(69 + 29));
    expect(cw[1], 338, reason: 'a column that already fits is left alone');
    expect(t['w'], closeTo(cw.fold<double>(0, (a, b) => a + b), 0.01));
  });

  testWidgets('a column that was wrapping in OneNote too is left as it was',
      (t) async {
    await inter();
    final t = table([
      60,
      200
    ], [
      ['Description of the whole thing', 'x'],
    ]);
    fitTableColumns([t]);
    expect((t['col_w'] as List)[0], 60);
  });

  testWidgets('a table does not grow into a box beside it', (t) async {
    await inter();
    final t = table([
      74,
      100
    ], [
      ['Operator', 'a'],
    ]);
    final beside = {'kind': 'text', 'x': 82 + 174 + 3, 'y': 100, 'h': 20};
    fitTableColumns([t, beside]);
    expect((t['col_w'] as List)[0], 74);
  });

  testWidgets('unknown or odd column data is left alone, not guessed at',
      (t) async {
    await inter();
    final noWidths = {
      'kind': 'table',
      'cells': [
        ['a']
      ]
    };
    final mismatch = table([
      50
    ], [
      ['Operator', 'two']
    ]);
    fitTableColumns([
      noWidths,
      mismatch,
      'junk',
      {'kind': 'text'}
    ]);
    expect((mismatch['col_w'] as List), [50]);
    expect(kTableCellPad.horizontal, greaterThan(0));
  });
}
