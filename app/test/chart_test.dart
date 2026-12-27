// Reading numbers out of a table, and working out where a chart's parts go.
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/chart.dart';
import 'package:openote/model/chart_drawing.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/drawing.dart';
import 'package:openote/model/outline.dart';

double _measure(String words, double size, bool bold) =>
    words.length * size * (bold ? .58 : .54);
String _format(double v) =>
    v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

Drawing _draw(ChartKind kind, List<List<String>> cells,
        {Size size = const Size(400, 280), String title = ''}) =>
    drawChart(kind, cells, size,
        title: title, measure: _measure, format: _format);

/// Where the line really goes: a path's own bounds take in the points that
/// only bend it.
Rect _drawnBounds(Path p) {
  final rough = p.getBounds();
  if (!rough.isFinite) return rough;
  Rect? r;
  for (final m in p.computeMetrics()) {
    for (var i = 0; i <= 24; i++) {
      final at = m.getTangentForOffset(m.length * i / 24)!.position;
      final one = at & Size.zero;
      r = r?.expandToInclude(one) ?? one;
    }
  }
  return r ?? rough;
}

List<String> _words(Drawing d) =>
    [for (final m in d.marks.whereType<WordMark>()) m.words];

void main() {
  group('a number', () {
    test('is read the way people write one', () {
      for (final (t, v) in const [
        ('82', 82.0),
        ('1,234.5', 1234.5),
        (r'$1,200', 1200.0),
        (r'-$5', -5.0),
        ('(5)', -5.0),
        ('−3', -3.0),
        ('45%', 45.0),
        ('21 °C', 21.0),
        ('12 €', 12.0),
        ('1 000 000', 1000000.0),
        ('.5', .5),
        ('6.02e23', 6.02e23),
      ]) {
        expect(numberIn(t), v, reason: t);
      }
      expect(numberIn('1.234,5', comma: true), 1234.5);
      expect(numberIn('3,14', comma: true), 3.14);
    });

    test('is never made out of something that is not one', () {
      for (final t in const [
        '', ' ', 'n/a', '-', 'Year 9', '3 apples', '12:30', '2024-05-01',
        '1/2', 'x', '5kg', //
      ]) {
        expect(numberIn(t), isNull, reason: t);
      }
    });
  });

  group('a table', () {
    test('with names across the top and down the side', () {
      final d = ChartData.of(const [
        ['', 'Term 1', 'Term 2'],
        ['Maths', '82', '90'],
        ['Physics', '74', ''],
        ['Art', 'away', '88'],
      ]);
      expect(d.labels, ['Maths', 'Physics', 'Art']);
      expect([for (final s in d.series) s.name], ['Term 1', 'Term 2']);
      expect(d.series[0].values, [82, 74, null]); // a gap, never nothing
      expect(d.series[1].values, [90, null, 88]);
    });

    test('with no names over the columns', () {
      final d = ChartData.of(const [
        ['Maths', '82'],
        ['Physics', '74'],
      ]);
      expect(d.labels, ['Maths', 'Physics']);
      expect(d.series.single.values, [82, 74]);
    });

    test('with years over the columns', () {
      final d = ChartData.of(const [
        ['', '2023', '2024'],
        ['Rain', '610', '540'],
      ]);
      expect([for (final s in d.series) s.name], ['2023', '2024']);
      expect(d.series.first.values, [610]);
    });

    test('with years down the side: they are what it is drawn against', () {
      final d = ChartData.of(const [
        ['Year', 'Rain'],
        ['2022', '700'],
        ['2023', '610'],
      ]);
      expect(d.labels, ['2022', '2023']);
      expect(d.series.single.name, 'Rain');
      expect(d.numbers, hasLength(2));
    });

    test('keeps what every number has in common, and nothing less', () {
      expect(ChartData.of(const [['a', r'$5'], ['b', r'$6']]).before, r'$');
      expect(ChartData.of(const [['a', '5%'], ['b', '6%']]).after, '%');
      expect(ChartData.of(const [['a', '5%'], ['b', '6']]).after, '');
    });

    test('is read through its bold, links and comma decimals', () {
      final d = ChartData.of(const [
        ['**Maths**', '**1,5**'],
        ['[Art](https://a.b)', '2,25'],
      ]);
      expect(d.labels, ['Maths', 'Art']);
      expect(d.series.single.values, [1.5, 2.25]);
    });

    test('of words has nothing to draw', () {
      for (final cells in const [
        <List<String>>[],
        [['', ''], ['', '']],
        [['Term', 'Meaning'], ['ATP', 'energy']],
      ]) {
        expect(ChartData.of(cells).isEmpty, isTrue);
        expect(chartsFor(cells), isEmpty);
      }
    });
  });

  group('what fits', () {
    test('parts of a whole are never less than nothing', () {
      const some = [['a', '5'], ['b', '-6'], ['c', '3']];
      expect(chartsFor(some), contains(ChartKind.bar));
      for (final k in const [ChartKind.pie, ChartKind.funnel, ChartKind.treemap]) {
        expect(chartsFor(some), isNot(contains(k)));
      }
      expect(chartsFor(some).first, ChartKind.bar);
    });

    test('a flow needs from, to and how much', () {
      expect(
          chartsFor(const [
            ['From', 'To', 'kJ'],
            ['Sun', 'Grass', '100'],
            ['Grass', 'Rabbit', '10'],
          ]),
          contains(ChartKind.sankey));
      expect(
          chartsFor(const [
            ['Maths', 'Good', '100'],
            ['Art', '', '10'],
          ]),
          isNot(contains(ChartKind.sankey)));
    });

    test('every kind fits the numbers it starts with', () {
      for (final k in ChartKind.values) {
        final cells = chartStarter(
            k, (n) => String.fromCharCode(64 + n), (n) => 'Series $n');
        // Numbers alone could be anything, so a plan is only offered for days.
        k == ChartKind.gantt
            ? expect(tasksIn(cells).tasks, hasLength(4))
            : expect(chartsFor(cells), contains(k), reason: k.name);
        expect(_draw(k, cells).marks, isNotEmpty, reason: k.name);
      }
    });
  });

  group('drawn', () {
    const tables = {
      'one row': [['a', '5']],
      'plain': [['', 'x'], ['Maths', '82'], ['Physics', '74'], ['English', '65']],
      'nothing but noughts': [['a', '0'], ['b', '0'], ['c', '0']],
      'below nothing': [['a', '-4'], ['b', '3'], ['c', '-1'], ['d', '9'], ['e', '2']],
      'gaps': [['', 'x', 'y'], ['a', '', '1'], ['b', '3', ''], ['c', '', ''], ['d', '4', '7']],
      'enormous': [['a', '1e99'], ['b', '3'], ['c', '9e98']],
      'tiny': [['a', '.00001'], ['b', '.00003'], ['c', '.00002']],
      'all the same': [['a', '7'], ['b', '7'], ['c', '7'], ['d', '7'], ['e', '7']],
      'long names': [
        ['', 'A very long name for a column', 'Another very long name for one'],
        ['The first of the rows, with a great deal to say', '3', '4'],
        ['The second of them, which is no shorter', '5', '6'],
        ['The third', '1', '2'],
      ],
      'round in a ring': [['a', 'b', '3'], ['b', 'c', '2'], ['c', 'a', '1']],
    };

    test('stays in its box, whatever the numbers', () {
      final big = [
        ['', for (var c = 0; c < 12; c++) 'S$c'],
        for (var r = 0; r < 200; r++)
          ['Row $r', for (var c = 0; c < 12; c++) '${(r * 37 + c * 11) % 101}'],
      ];
      for (final e in {...tables, 'two hundred rows': big}.entries) {
        for (final k in ChartKind.values) {
          for (final size in const [Size(400, 280), Size(90, 60), Size(900, 120)]) {
            final why = '${k.name}, ${e.key}, $size';
            late final Drawing d;
            try {
              d = _draw(k, e.value, size: size, title: 'A title');
            } catch (x, st) {
              fail('$why: $x\n$st');
            }
            final box = (Offset.zero & size).inflate(1);
            for (final m in d.marks) {
              switch (m) {
                case PictureMark():
                  fail('$why: a picture');
                case PathMark():
                  final b = _drawnBounds(m.path);
                  expect(b.isFinite, isTrue, reason: why);
                  if (b.isEmpty && b.width == 0 && b.height == 0) continue;
                  expect(
                      box.contains(b.topLeft) &&
                          box.contains(b.bottomRight - const Offset(.01, .01)),
                      isTrue,
                      reason: '$why $b');
                case WordMark():
                  expect(box.contains(m.at), isTrue, reason: '$why ${m.words}');
                  final w = _measure(m.words, m.size, m.bold);
                  if (m.turn == 0) {
                    final left = m.at.dx - w * (m.align + 1) / 2;
                    expect(left, greaterThan(-2), reason: '$why ${m.words}');
                    expect(left + w, lessThan(size.width + 2),
                        reason: '$why ${m.words}');
                  }
              }
            }
          }
        }
      }
    });

    test('a bar is as tall as its number', () {
      final d = _draw(ChartKind.bar, const [['a', '10'], ['b', '20'], ['c', '5']]);
      final bars = [
        for (final m in d.marks.whereType<PathMark>())
          if (m.fill != null) m.path.getBounds()
      ];
      expect(bars, hasLength(3));
      expect(bars[1].height / bars[0].height, closeTo(2, .02));
      expect(bars[2].height / bars[0].height, closeTo(.5, .02));
      expect({for (final b in bars) b.bottom.round()}, hasLength(1));
      expect(_words(d), containsAll(['a', 'b', 'c', '10', '20', '5']));
    });

    test('a gap in a line is a gap', () {
      final d = _draw(ChartKind.line,
          const [['a', '1'], ['b', '2'], ['c', ''], ['d', '4'], ['e', '5']]);
      final lines = [
        for (final m in d.marks.whereType<PathMark>())
          if (m.stroke == 'ink') m
      ];
      final parts = [
        for (final m in lines) ...m.path.computeMetrics()
      ].where((m) => m.length > 10);
      expect(parts, hasLength(2));
    });

    test('says what each part is when it is pointed at', () {
      final d = _draw(ChartKind.pie, const [['a', r'$10'], ['b', r'$30']]);
      expect([for (final s in d.spots) s.says].join(' | '),
          allOf(contains(r'a'), contains(r'$10'), contains('25%'),
              contains(r'$30'), contains('75%')));
    });
  });

  group('writing', () {
    test('that is names and numbers is a table', () {
      expect(cellsInText('Maths: 82\nPhysics: 74'),
          [['Maths', '82'], ['Physics', '74']]);
      expect(cellsInText('- Maths 82\n- Physics - 74%\n\n- Art, 60'),
          [['Maths', '82'], ['Physics', '74%'], ['Art', '60']]);
      expect(cellsInText('a\t1\nb\t2'), [['a', '1'], ['b', '2']]);
    });

    test('that is anything else is not', () {
      for (final t in const [
        'Maths: 82',
        'I went to the shop\nand bought 3 apples today',
        'Maths: 82\nI like it',
        'one\ntwo',
      ]) {
        expect(cellsInText(t), isNull, reason: t);
      }
    });

    test('that is a list knows what belongs to what', () {
      final l = outlineIn('- Plants\n  - Roots\n  - **Leaves**\n    - Veins\n- Animals')!;
      expect(l.words, ['Plants', 'Roots', 'Leaves', 'Veins', 'Animals']);
      expect(l.parents, [null, 0, 0, 2, null]);
      expect(l.numbered, isFalse);
      final over = outlineIn('Life\n- Plants\n- Animals')!;
      expect(over.parents, [null, 0, 0]);
      expect(outlineIn('1. Wake\n2. Eat\n3. Go')!.numbered, isTrue);
      expect(outlineIn('Just a line\nand another'), isNull);
      expect(outlineIn('- a\nnot one\n- b'), isNull);
    });

    test('that is a list becomes the diagram it looks like', () {
      final steps = outlineIn('1. Wake\n2. Eat\n3. Go')!;
      expect(DiagramPlan.kindsFor(steps).first, DiagramKind.flowchart);
      final f = DiagramPlan.fromOutline(DiagramKind.flowchart, steps);
      expect([for (final a in f.arrows) (a.from, a.to)], [(0, 1), (1, 2)]);
      final c = DiagramPlan.fromOutline(DiagramKind.cycle, steps);
      expect([for (final a in c.arrows) (a.from, a.to)], [(0, 1), (1, 2), (2, 0)]);

      final two = outlineIn('- Plants\n  - Roots\n- Animals')!;
      expect(DiagramPlan.kindsFor(two).first, DiagramKind.mindMap);
      final m = DiagramPlan.fromOutline(DiagramKind.mindMap, two);
      // Nothing was over them, so the middle is left to be written.
      expect([for (final s in m.shapes) s.words], ['', 'Plants', 'Roots', 'Animals']);
      expect([for (final a in m.arrows) (a.from, a.to)], [(0, 1), (1, 2), (0, 3)]);
      expect(m.shapes[1].color, m.shapes[2].color);
      expect(m.shapes[1].color, isNot(m.shapes[3].color));
      final one = DiagramPlan.fromOutline(
          DiagramKind.orgChart, outlineIn('- Boss\n  - A\n  - B')!);
      expect(one.shapes, hasLength(3));
      expect([for (final a in one.arrows) (a.from, a.to)], [(0, 1), (0, 2)]);
    });
  });

  group('pulled', () {
    const cells = [['Subject', 'Score'], ['Maths', r'$82.00'], ['Art', '60%']];

    test('what is round a number stays', () {
      expect(withNumber(r'$82', 90), r'$90');
      expect(withNumber('60 %', 61.5), '61.5 %');
      expect(withNumber('-4', 3), '3');
      expect(withNumber('4 €', -3.5, comma: true), '-3,5 €');
      expect(withNumber('', 3), '3');
      expect(withNumber('words', 0), '0');
    });

    test('a bar follows the pointer, and stops at nothing', () {
      final d = _draw(ChartKind.bar, const [['', 'n'], ['a', '40'], ['b', '100']]);
      final (a, b) = (d.grips[0], d.grips[1]);
      final per = 60 / (a.at.dy - b.at.dy);
      expect(a.pull(const Offset(0, -30)), {(1, 1): '${(40 + 30 * per).round()}'});
      expect(a.pull(const Offset(0, 999)), {(1, 1): '0'});
    });

    test('its scale stays while it is pulled', () {
      final d = _draw(ChartKind.bar, const [['', 'n'], ['a', '40'], ['b', '81']]);
      final now = drawChart(ChartKind.bar, const [['', 'n'], ['a', '40'], ['b', '55']],
          const Size(400, 280), keep: d.scale, measure: _measure, format: _format);
      expect(now.grips[0].at, d.grips[0].at);
    });

    test('a point goes both ways, a slice takes from the next', () {
      final s = _draw(ChartKind.scatter, const [['x', 'y'], ['1', '1'], ['5', '5']]);
      final got = s.grips[1].pull(const Offset(-120, 80));
      expect(got.keys, {(2, 0), (2, 1)});
      expect(got.values.every((v) => double.parse(v) < 5), isTrue);
      final p = _draw(ChartKind.pie, const [['a', '50'], ['b', '30'], ['c', '20']]);
      expect(p.grips, hasLength(2));
      final cut = p.grips.first.pull(const Offset(-20, 0));
      expect(cut.values.map(double.parse).reduce((a, b) => a + b), 80);
      expect(double.parse(cut[(0, 1)]!), greaterThan(50));
      final r = _draw(ChartKind.radar, const [['a', '3'], ['b', '3'], ['c', '3'], ['d', '4']]);
      expect(double.parse(r.grips.first.pull(const Offset(0, -900)).values.single),
          greaterThan(4));
    });

    test('blank rows above do not move what is written to', () {
      final d = _draw(ChartKind.bar, const [['', ''], ['', 'n'], ['', ''], ['a', '4']]);
      expect(d.grips.single.pull(const Offset(0, -10)).keys.single, (3, 1));
    });

    test('its axes say what they are', () {
      final d = drawChart(ChartKind.bar, cells, const Size(400, 280),
          across: 'Subject', up: 'Score', measure: _measure, format: _format);
      expect(_words(d), containsAll(['Subject', 'Score']));
      expect(axisTitles(const {}, ChartData.of(cells)), (across: 'Subject', up: 'Score'));
      expect(axisTitles(const {'yTitle': 'Mark'}, ChartData.of(cells)).up, 'Mark');
    });

    test('a part renamed keeps its colour', () {
      final c = <String, dynamic>{'colors': {'Art': 'rose'}};
      carryColours(c, cells, [cells[0], cells[1], ['Arts', '60%']]);
      expect(partColours(c), {'Arts': 'rose'});
      carryColours(c, [['Arts', '1']], [['', '1']]);
      expect(partColours(c), {'Arts': 'rose'}, reason: 'on its way to another name');
    });
  });
}
