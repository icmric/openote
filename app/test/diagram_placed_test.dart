// Diagrams whose parts each have a place of their own: what they start as, how
// one more is added to them, and the Gantt chart.

import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/model/chart.dart';
import 'package:openote/model/chart_drawing.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/drawing.dart';
import 'package:openote/model/flow_look.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {

  group('on a page', () {
    var haveSqlite = false;
    setUpAll(() => haveSqlite = initSqliteForTests());

    late Repository repo;
    late Directory tmp;
    late AppState app;

    setUp(() async {
      if (!haveSqlite) return;
      AppState.syncLogEnabled = false;
      tmp = Directory.systemTemp.createTempSync('onote_placed_');
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Diagrams');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      await app
          .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    });

    tearDown(() {
      AppState.syncLogEnabled = true;
      if (!haveSqlite) return;
      app.cancelPendingSave();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });

    List<Block> shapes() =>
        [for (final b in app.blocks) if (b.type == BlockType.shape) b];
    List<Block> arrows() =>
        [for (final b in app.blocks) if (b.type == BlockType.connector) b];
    bool wordy(Block b) => !FlowLook.of(b).hasOwnPath;
    // Where each arrow meets the line it is on, on the page.
    Map<String, Offset> met() =>
        {for (final c in arrows()) c.id: app.flow.pathOf(c).end};

    void on(String name, void Function() body) => test(name, () {
          if (!haveSqlite) return markTestSkipped('sqlite unavailable');
          body();
        });

    on('one more on a timeline goes at its end, on the other side', () {
      final first = app.insertDiagram(DiagramKind.timeline, const Offset(60, 60));
      expect(app.editingBlockId, first.id);
      final line = shapes().firstWhere((b) => !wordy(b));
      for (var i = 0; i < 5; i++) {
        final was = shapes().where(wordy).toList()..sort((a, b) => a.x.compareTo(b.x));
        final places = met();
        final next = app.addFlowShape(first, FlowSide.right)!;
        expect(app.editingBlockId, next.id);
        expect(next.x, greaterThan(was.last.x));
        final y = app.blockRect(line).center.dy;
        expect(app.blockRect(next).center.dy < y,
            isNot(app.blockRect(was.last).center.dy < y));
        expect(next.content['color'], isNot(was.last.content['color']));
        final c = arrows().firstWhere((c) => flowFrom(c).id == next.id);
        final end = app.flow.pathOf(c).end;
        expect(end.dy, closeTo(y, .5));
        expect(end.dx, closeTo(app.blockRect(next).center.dx, .5));
        expect(app.blockRect(line).right, greaterThan(end.dx + 20));
        // Those before it have not moved, however long the line now is.
        for (final MapEntry(key: id, value: at) in places.entries) {
          expect((met()[id]! - at).distance, lessThan(.6));
        }
      }
      for (var i = 0; i < 6; i++) {
        app.undo();
      }
      expect(app.blocks, isEmpty);
    });

    on('a fish has two bones to a place, and its head moves along', () {
      app.insertDiagram(DiagramKind.fishbone, const Offset(60, 60));
      final head = shapes().firstWhere((b) => b.content['color'] == 'coral');
      final cause = shapes().firstWhere((b) => b.content['color'] == 'ink' && wordy(b));
      final was = head.x;
      final a = app.addFlowShape(cause, FlowSide.right)!;
      final b = app.addFlowShape(a, FlowSide.right)!;
      expect(a.x, b.x);
      expect(a.y < b.y, isTrue);
      expect(head.x, greaterThan(was));
      expect(app.blockRect(head).left, greaterThan(app.blockRect(b).right));
      final spine = arrows().firstWhere((c) => flowTo(c).id == head.id);
      expect(app.flow.pathOf(spine).end.dx, closeTo(app.blockRect(head).left, .5));
    });

    on('what is said goes under what was said, and the lines grow for it', () {
      final first = app.insertDiagram(DiagramKind.sequence, const Offset(60, 60));
      final who = shapes();
      final tall = who.first.h!;
      final places = met();
      final c = app.addFlowShape(first, FlowSide.bottom)!;
      expect(c.type, BlockType.connector);
      expect((flowFrom(c).id, flowTo(c).id), (first.id, who[1].id));
      final path = app.flow.pathOf(c);
      expect(path.start.dy, path.end.dy);
      for (final at in places.values) {
        expect(path.start.dy, greaterThan(at.dy));
      }
      expect({for (final b in who) app.blockById(b.id)!.h}, hasLength(1));
      expect(app.blockById(first.id)!.h!, greaterThan(tall));
      for (final MapEntry(key: id, value: at) in places.entries) {
        expect((met()[id]! - at).distance, lessThan(.6));
      }
      // Saying it again is not the same arrow.
      final again = app.connectFlow(first, null, who[1])!;
      expect(again.id, isNot(c.id));
      expect(app.flow.pathOf(again).start.dy, greaterThan(path.start.dy));

      final other = app.addFlowShape(first, FlowSide.right)!;
      expect(other.x, greaterThan(who.last.x));
      expect(other.content['stem'], 46);
      expect(other.h, app.blockById(first.id)!.h);
    });

    on('one more commit is one more dot, on a line like the last', () {
      app.insertDiagram(DiagramKind.git, const Offset(60, 60));
      final last = shapes().reduce((a, b) => a.x > b.x ? a : b);
      final next = app.addFlowShape(last, FlowSide.right)!;
      expect(app.blockRect(next).size, app.blockRect(last).size);
      expect(next.content['fill'], last.content['fill']);
      expect(next.y, last.y);
      expect(arrows().last.content['lineWidth'], 3);
      expect(FlowTips.of(arrows().last.content).end, FlowTip.none);
    });
  });

  group('a plan of work', () {
    Drawing draw(List<List<String>> cells, [Size size = const Size(400, 240)]) =>
        drawChart(ChartKind.gantt, cells, size,
            measure: (t, size, bold) => t.length * size * .55,
            format: (v) => '${v.round()}');

    test('reads numbers, days, last days and the names of its parts', () {
      final (:tasks, :dated) = tasksIn([
        ['Task', 'Start', 'Days'],
        ['Design'],
        ['Draw', '2026-02-27', '3'],
        ['Check', '2026-03-02', '2026-03-04'],
        ['Done', '2026-03-05', '0'],
      ]);
      expect(dated, isTrue);
      expect(tasks.first, (name: 'Design', start: null, end: null, row: 1));
      expect(tasks[1].end! - tasks[1].start!, 3);
      expect(tasks[2].end! - tasks[2].start!, 3, reason: 'the last day is in it');
      expect(tasks[3].end, tasks[3].start);
      expect(tasksIn([['A', '0', '3'], ['B', '2.5', '4']]).tasks[1].end, 6.5);
    });

    String fillAt(Drawing d, String name) {
      final area = d.parts.firstWhere((p) => p.name == name).area.getBounds();
      return d.marks
          .whereType<PathMark>()
          .firstWhere((m) => m.fill != null && area.contains(m.path.getBounds().center))
          .fill!;
    }

    test('the same thing done twice is one line, and keeps its colour', () {
      const plan = [['Plan', '0', '3'], ['Build', '3', '2'], ['Test', '5', '1'], ['Build', '6', '2']];
      final d = draw(plan);
      expect(d.marks.whereType<WordMark>().where((m) => m.words == 'Build'), hasLength(1));
      final of = [for (final p in d.parts) if (p.name == 'Build') p.area.getBounds()];
      expect(of, hasLength(2));
      expect(of[0].center.dy, of[1].center.dy);
      // Two at once are two lines.
      expect(
          draw(const [['A', '0', '3'], ['A', '2', '3']]).marks.whereType<WordMark>()
              .where((m) => m.words == 'A'),
          hasLength(2));
    });

    test('a name being added does not repaint the rest', () {
      const plan = [['Plan', '0', '3'], ['Build', '3', '2'], ['Test', '5', '1']];
      final was = draw(plan);
      for (final now in [
        draw([...plan, ['New', '', '']]),
        draw([plan[0], ['New', '', ''], ...plan.skip(1)]),
      ]) {
        for (final n in ['Plan', 'Build', 'Test']) {
          expect(fillAt(now, n), fillAt(was, n), reason: n);
        }
      }
    });

    test('a bar has the colour it was given', () {
      final d = drawChart(ChartKind.gantt, const [['A', '0', '3'], ['B', '3', '2']],
          const Size(400, 240),
          own: const {'B': 'rose'},
          measure: (t, size, bold) => t.length * size * .55,
          format: (v) => '${v.round()}');
      expect(fillAt(d, 'B'), 'rose');
      expect(fillAt(d, 'A'), 'ink');
    });

    test('pulled by its middle it moves, by its end it grows', () {
      final d = draw(const [['A', '2026-02-27', '3'], ['B', '2026-03-02', '2026-03-04']]);
      final px = d.grips[2].at.dx - d.grips[1].at.dx; // Three days.
      expect(d.grips[0].pull(Offset(px, 40)), {(0, 1): '2026-03-02'});
      expect(d.grips[2].pull(Offset(px / 3, 0)), {(0, 2): '4'});
      expect(d.grips[3].pull(Offset(px, 0)),
          {(1, 1): '2026-03-05', (1, 2): '2026-03-07'});
      expect(d.grips[5].pull(Offset(-px * 9, 0)), {(1, 2): '2026-03-02'},
          reason: 'never before it starts');
    });

    test('does not guess at a day, or mix days and numbers', () {
      for (final cells in [
        [['A', '03/04/2026', '3'], ['B', '05/04/2026', '3']],
        [['A', '2026-02-30', '3'], ['B', '2026-02-31', '3']],
        [['A', '2026-02-01', '3'], ['B', '4', '3']],
        [['A', 'soon', '3'], ['B', 'later', '3']],
        <List<String>>[],
      ]) {
        expect(tasksIn(cells).tasks, isEmpty, reason: '$cells');
        expect(draw(cells).marks, isEmpty);
      }
    });

    test('is offered for days, and first', () {
      const days = [['Draw', '2026-02-27', '3'], ['Check', '2026-03-02', '2']];
      expect(chartsFor(days).first, ChartKind.gantt);
      expect(chartsFor([['A', '1', '3'], ['B', '4', '3']]),
          isNot(contains(ChartKind.gantt)));
      expect(chartsFor([['A', '2026-02-27', '2026-03-01'], ['B', '2026-03-02', '2026-03-05']]),
          [ChartKind.gantt]);
    });

    test('is whole at any size and over any time', () {
      for (final size in const [Size(400, 240), Size(120, 80), Size(20, 20), Size(1400, 900)]) {
        for (final (from, long) in const [
          ('2026-01-05T09:30', '0.1'), ('2026-01-05', '4'), ('2026-01-05', '40'),
          ('2025-11-20', '200'), ('2020-02-29', '4000'), ('0001-01-01', '999999'),
          ('2026-01-05', '0'), ('1e9', '1e-9'), ('-5', '3'), //
        ]) {
          final d = draw([['A long name for a piece of work', from, long], ['B', from, '1']], size);
          for (final m in d.marks) {
            final r = switch (m) {
              PathMark() => m.path.getBounds(),
              WordMark() => m.at & Size.zero,
              _ => Rect.zero,
            };
            expect(r.isFinite, isTrue, reason: '$size $from $long');
            expect(r.left, greaterThan(-9));
            expect(r.right, lessThan(size.width + 9), reason: '$size $from $long');
          }
          expect(d.marks.length, lessThan(80));
        }
      }
    });
  });
}
