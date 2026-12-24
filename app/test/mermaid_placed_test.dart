// Mermaid whose words say where things go: sequence, Gantt, timeline, journey,
// Git, quadrant, architecture, C4 and block. Read, put on a page, and for the
// two that can be, written out again.

import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/diagram/mermaid.dart';
import 'package:openote/model/chart.dart';
import 'package:openote/model/diagram_plan.dart';
import 'package:openote/model/diagram_starters.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/chart_ops.dart';
import 'package:openote/state/diagram_blocks.dart';

const _sequence = '''
sequenceDiagram
  title Paying
  box transparent Us
  actor p1 as Ann
  participant p2 as Shop
  end
  participant p3 as Bank
  p1->>p2: Buy
  activate p2
  alt has money
  p2->>p3: Charge
  p3-->>p2: Paid
  else has none
  Note right of p2: Say so
  p2-xp1: No
  end
  loop every day
  p2->>p2: Count
  end
  Note over p1,p3: All done
  p2-->>p1: Bye
  deactivate p2
''';

const _samples = {
  'sequence': _sequence,
  'gantt': '''
gantt
  title Plan
  dateFormat YYYY-MM-DD
  excludes weekends
  section Build
  Draw it :done, a, 2026-03-02, 3d
  Make it :b, after a, 1w
  Show it :milestone, after b, 0d
''',
  'timeline': '''
timeline
  title Phones
  section Early
  1876 : Bell : Watson
  1973 : Mobile
  section Late
  2007 : Touch
''',
  'journey': '''
journey
  title A day
  section Morning
  Wake up: 2: Me
  Walk: 5: Me, Dog
  section Night
  Sleep: 4: Dog
''',
  'git': '''
gitGraph
  commit id: "one"
  branch side
  commit
  checkout main
  commit tag: "v1"
  merge side
''',
  'quadrant': '''
quadrantChart
  title Jobs
  x-axis Easy --> Hard
  y-axis Small --> Big
  quadrant-1 Plan
  quadrant-2 Do
  quadrant-3 Fill in
  quadrant-4 Leave
  Tests: [0.2, 0.9]
  Docs: [0.8, 0.1]
''',
  'architecture': '''
architecture-beta
  group api(cloud)[API]
  service db(database)[Database] in api
  service server(server)[Server] in api
  db:L -- R:server
''',
  'c4': '''
C4Context
  title Bank
  Person(ann, "Ann")
  System(bank, "Bank", "Keeps money")
  Rel(ann, bank, "Uses", "HTTPS")
''',
  'block': '''
block-beta
  columns 2
  a["One"] b["Two"]
  c["Wide"]:2
  a --> b
''',
};

void main() {
  DiagramPlan plan(String kind) => readMermaid(_samples[kind]!)! as DiagramPlan;
  List<Block> page(String text) =>
      blocksOfPlan(readMermaid(text)! as DiagramPlan, (_) => const Offset(100, 100));
  PlanShape called(DiagramPlan p, String words) =>
      p.shapes.firstWhere((s) => s.words.replaceAll('*', '').split('\n').first == words,
          orElse: () => fail('no $words in ${[for (final s in p.shapes) s.words]}'));

  test('each kind is read, and all its words are there', () {
    final said = {
      'sequence': ['Paying', 'Us', 'Ann', 'Shop', 'Bank', 'Say so', 'All done'],
      'timeline': ['Phones', '1876', '1973', '2007', 'Early', 'Late'],
      'journey': ['A day', 'Wake up', 'Walk', 'Sleep', 'Morning', 'Night'],
      'quadrant': ['Jobs', 'Plan', 'Do', 'Fill in', 'Leave', 'Tests', 'Docs'],
      'architecture': ['API', 'Database', 'Server'],
      'c4': ['Bank', 'Ann'],
      'block': ['One', 'Two', 'Wide'],
      'git': ['main', 'side', 'one', 'v1'],
    };
    for (final MapEntry(key: kind, value: words) in said.entries) {
      final p = plan(kind);
      for (final w in words) {
        called(p, w);
      }
    }
  });

  test('everybody in a sequence stands in order, and what is said goes down', () {
    final p = plan('sequence');
    final who = [
      for (final s in p.shapes) if (s.extra?['layout'] == kLifelineLayout) s
    ];
    expect([for (final s in who) s.words], ['Ann', 'Shop', 'Bank']);
    expect(who[0].box!.right, lessThan(who[1].box!.left));
    expect(who[1].box!.right, lessThan(who[2].box!.left));
    double y(PlanArrow a) {
      final b = p.shapes[a.from!].box!;
      return b.top + a.leavesAt!.dy * b.height;
    }

    for (var i = 1; i < p.arrows.length; i++) {
      expect(y(p.arrows[i]), greaterThan(y(p.arrows[i - 1])));
    }
    expect([for (final a in p.arrows) a.words],
        ['Buy', 'Charge', 'Paid', 'No', 'Count', 'Bye']);
    expect(p.arrows[2].dashed, isTrue);
    expect(p.arrows[0].dashed, isFalse);
    // What goes round some of it goes round only that.
    final alt = p.shapes.firstWhere((s) => s.words.contains('alt'));
    final inside = [
      for (final a in p.arrows)
        if (y(a) > alt.box!.top && y(a) < alt.box!.bottom) a.words
    ];
    expect(inside, ['Charge', 'Paid', 'No']);
  });

  test('a sequence written out and read again is the same one', () {
    expect(sequenceToMermaid(page(_sequence)), _sequence);
    // Words that would mean something are kept as words.
    const odd = 'sequenceDiagram\n  participant p1 as A\n  participant p2 as B\n'
        '  p1->>p2: a #59; b #35; c #lt;d#gt; <br/>e: f\n';
    final once = sequenceToMermaid(page(odd))!;
    expect(sequenceToMermaid(page(once)), once);
    final said = page(once).firstWhere((b) => b.type == BlockType.connector);
    expect(said.content['text'], 'a ; b # c <d>\ne: f');
    // What is not all lifelines would lose something.
    expect(sequenceToMermaid(page(_samples['timeline']!)), isNull);
    expect(
        sequenceToMermaid([
          ...page(_sequence),
          flowShapeBlock(FlowShape.step, const Rect.fromLTWH(0, 900, 100, 50)),
        ]),
        isNull);
  });

  test('a plan of work has its days, and comes back the same', () {
    final c = readMermaid(_samples['gantt']!)! as PlanChart;
    expect(c.kind, ChartKind.gantt);
    expect(c.title, 'Plan');
    expect(c.cells, [
      ['Build', '', ''],
      ['✓ Draw it', '2026-03-02', '3'],
      // Thursday for a week of days worked: the days nobody works do not count.
      ['Make it', '2026-03-05', '9'],
      ['Show it', '2026-03-14', '0'],
    ]);
    String? out(PlanChart c) =>
        chartToMermaid(chartBlock(c.kind, c.cells, Offset.zero)..content['title'] = c.title);
    final again = readMermaid(out(c)!)! as PlanChart;
    expect(again.cells, c.cells);
    expect(again.title, 'Plan');
    // Part of a day.
    final short = readMermaid('gantt\n dateFormat YYYY-MM-DD HH:mm\n'
        ' Eat :2026-03-02 12:00, 40m\n Rest :30m')! as PlanChart;
    expect((readMermaid(out(short)!)! as PlanChart).cells, short.cells);
    // Numbers that are not days cannot be written as days.
    expect(chartToMermaid(chartBlock(ChartKind.gantt, [['a', '1', '2']], Offset.zero)),
        isNull);
  });

  test('a timeline goes along in time', () {
    final p = plan('timeline');
    final x = [for (final w in ['1876', '1973', '2007']) called(p, w).box!.center.dx];
    expect(x, [...x]..sort());
  });

  test('a square of four has its marks where they were put', () {
    final p = plan('quadrant');
    final tests = called(p, 'Tests').box!, docs = called(p, 'Docs').box!;
    expect(tests.center.dx, lessThan(docs.center.dx));
    expect(tests.center.dy, lessThan(docs.center.dy)); // High is up.
  });

  test('blocks stand in their columns', () {
    final p = plan('block');
    final a = called(p, 'One').box!, b = called(p, 'Two').box!;
    final c = called(p, 'Wide').box!;
    expect(a.top, b.top);
    expect(c.top, greaterThanOrEqualTo(a.bottom));
    expect(c.left, lessThanOrEqualTo(a.left + 1));
    expect(c.right, greaterThanOrEqualTo(b.right - 1));
  });

  test('one that is not finished, or not right, stays as words', () {
    for (final s in [
      'sequenceDiagram',
      'sequenceDiagram\n A->>B: hi\n end',
      'sequenceDiagram\n A->>B: hi\n deactivate B',
      'sequenceDiagram\n alt a\n A->>B: hi',
      'sequenceDiagram\n A->>B: hi\n else b\n end',
      'sequenceDiagram\n A says B',
      'gantt\n A :a, after a, 2d',
      'gantt\n A :b, 2026-02-31, 2d',
      'gantt\n no colon',
      'gitGraph\n checkout nowhere',
      'gitGraph\n merge nowhere',
      'quadrantChart\n A: [2, 3]',
      'architecture-beta\n a:L -- R:b',
    ]) {
      expect(readMermaid(s), isNull, reason: s);
    }
  });

  test('nothing throws or takes long, whatever is lost from it', () {
    final r = Random(7);
    final clock = Stopwatch()..start();
    for (final text in _samples.values) {
      for (var i = 0; i < 400; i++) {
        final c = text.split('');
        for (var k = 0; k <= r.nextInt(4); k++) {
          final at = r.nextInt(c.length);
          switch (r.nextInt(3)) {
            case 0:
              c.removeRange(at, min(c.length, at + 1 + r.nextInt(12)));
            case 1:
              c.insert(at, ':;"[](){},-->\n+0'[r.nextInt(15)]);
            default:
              c.insertAll(at, text.substring(0, r.nextInt(text.length)).split(''));
          }
          if (c.isEmpty) break;
        }
        final read = readMermaid(c.join());
        if (read is DiagramPlan) {
          final all = blocksOfPlan(read, (_) => Offset.zero);
          for (final b in all) {
            expect((b.x + b.y + b.w + (b.h ?? 0)).isFinite, isTrue);
          }
          if (read.placed) sequenceToMermaid(all);
        }
      }
    }
    for (final s in [
      'sequenceDiagram\n${' A->>B: hi\n' * 30000}',
      'sequenceDiagram\n${' loop x\n' * 30000}',
      'sequenceDiagram\n ${'A' * 60000}->>B: hi',
      'gantt\n${List.generate(20000, (i) => ' T$i :t$i, after t${i + 1}, 1d').join('\n')}',
      'gantt\n A :2026-01-01, 9999999999d',
      'gitGraph\n${' commit\n' * 30000}',
      'timeline\n${' 1 : a\n' * 30000}',
      'block-beta\n columns 1\n${' a' * 60000}',
      'block-beta\n columns 999999999\n a:999999999',
    ]) {
      readMermaid(s);
    }
    expect(clock.elapsed, lessThan(const Duration(seconds: 60)));
  });
}
