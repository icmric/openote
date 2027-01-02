// Logic gates: an ending of your own, and Tidy with one, without one, and when
// a line goes back round.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flow_parts.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/logic_run.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  final have = initSqliteForTests();
  late Repository repo;
  late Directory tmp;
  late AppState app;

  setUp(() async {
    if (!have) return;
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_logic_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Logic');
    app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    await app
        .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    app.blocks.clear();
  });
  tearDown(() {
    AppState.syncLogEnabled = true;
    if (!have) return;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  List<Block> shapes() =>
      [for (final b in app.blocks) if (b.type == BlockType.shape) b];
  List<Block> wires() =>
      [for (final b in app.blocks) if (b.type == BlockType.connector) b];
  Block gate(FlowPart p) => shapes().firstWhere((b) => FlowPart.of(b) == p);
  String said(Block b) => '${b.content['text'] ?? ''}';
  Block letter(String s) =>
      shapes().firstWhere((b) => isGateLetter(b) && said(b) == s);
  LogicRun run() => LogicRun.of(app.blocks)!;

  /// Which gate each line goes from and to, with nothing going in yet.
  List<({String from, String to})> run0() => [
        for (final c in wires())
          if (wireGoesOn(FlowPart.of(app.blockById(flowFrom(c).id!)!), flowFrom(c),
              FlowPart.of(app.blockById(flowTo(c).id!)!), flowTo(c))!)
            (from: flowFrom(c).id!, to: flowTo(c).id!)
          else
            (from: flowTo(c).id!, to: flowFrom(c).id!)
      ];
  List<String> outs() => [for (final id in run().outputs) said(app.blockById(id)!)];

  /// The answers, by the names of what goes in and comes out.
  String truth() => [
        for (final r in run().table ?? const <({List<bool> into, List<bool?> out})>[])
          '${r.into}${r.out}'
      ].join('\n');

  Block put(FlowPart p, double x, double y) => app.addBlock(
      Block(type: BlockType.shape, x: x, y: y, w: 70, h: 50, content: {
        'shape': 'step',
        'text': '',
        'color': p.color,
        'layout': 'placed',
        'diagram': 'logicGates',
        ...p.look(p.color),
      }),
      exact: true);
  Block name(String s, double x, double y) => app.addBlock(
      Block(type: BlockType.shape, x: x, y: y, w: 48, h: 33, content: {
        'shape': 'words', 'text': s, 'layout': 'placed', 'diagram': 'logicGates', //
      }),
      exact: true);

  /// No two lines from different places on one another, none through a shape,
  /// and no shape on another.
  void clear(String why) {
    final all = shapes(), scene = app.flow;
    for (final (i, a) in all.indexed) {
      for (final b in all.skip(i + 1)) {
        expect(app.blockRect(a).overlaps(app.blockRect(b)), isFalse,
            reason: '$why: $a on $b');
      }
    }
    final runs = <(String, Rect)>[];
    for (final c in wires()) {
      final pts = scene.pathOf(c).points;
      // By where it comes from, which may be the end it was drawn to.
      final net = run().wires.firstWhere((w) => w.arrow == c.id).from;
      for (var i = 0; i + 1 < pts.length; i++) {
        final r = Rect.fromPoints(pts[i], pts[i + 1]);
        for (final b in all) {
          if (flowTouches(c, b.id)) continue;
          expect(r.inflate(1).overlaps(app.blockRect(b)), isFalse,
              reason: '$why: a line through ${said(b)}${FlowPart.of(b)} at $r');
        }
        runs.add((net, r));
      }
    }
    for (final (i, (n, r)) in runs.indexed) {
      for (final (m, o) in runs.skip(i + 1)) {
        if (n == m || (r.height < 1) != (o.height < 1)) continue;
        expect(r.inflate(1.5).overlaps(o.inflate(1.5)), isFalse,
            reason: '$why: two lines on one another at $r and $o');
      }
    }
  }

  group('an ending', () {
    test('and what goes in are offered at every open end', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      final and = put(FlowPart.and, 300, 200);
      List<GateEnd> open() => app.openGateEnds(shapes());
      expect(open().map((e) => e.out), [false, false, true]);
      final q = app.addGateEnd(open().last)!;
      expect(FlowPart.of(q), FlowPart.gateOut);
      expect(said(q), 'Q');
      expect(app.selectedIds, {q.id});
      expect(app.editingBlockId, isNull);
      // Level with the way out, and the line ends at its edge.
      final path = app.flow.pathOf(wires().single);
      expect(path.start.dy, closeTo(path.end.dy, .6));
      expect(app.blockRect(q).left, closeTo(path.end.dx, .6));

      final a = app.addGateEnd(open().first)!, b = app.addGateEnd(open().single)!;
      expect([said(a), said(b)], ['A', 'B']);
      expect(a.y, lessThan(b.y));
      expect(open(), isEmpty);
      expect(run().inputs, [a.id, b.id]);
      expect(run().wires.where((w) => w.to == and.id).map((w) => w.from),
          unorderedEquals([a.id, b.id]));
      clear('all three');
      // One step of undo each.
      app.undo();
      expect(open(), hasLength(1));
    });

    test('is not what the + of a gate adds: that is a gate, either side', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      final and = put(FlowPart.and, 400, 300);
      final next = app.addFlowShape(and, FlowSide.right)!;
      final before = app.addFlowShape(app.blockById(and.id)!, FlowSide.left)!;
      expect([FlowPart.of(next), FlowPart.of(before)], [FlowPart.and, FlowPart.and]);
      expect(run0().map((w) => (w.from, w.to)),
          unorderedEquals([(and.id, next.id), (before.id, and.id)]));
      final not = app.addFlowShape(app.blockById(and.id)!, FlowSide.left,
          part: FlowPart.not, centre: const Offset(200, 420))!;
      expect(run0().map((w) => (w.from, w.to)), contains((not.id, and.id)));
    });

    test('can be made of any gate, and a gate of it again', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      app.insertDiagram(DiagramKind.logicGates, const Offset(100, 200));
      final or = gate(FlowPart.or), next = app.addFlowShape(or, FlowSide.right)!;
      expect(FlowPart.of(next), FlowPart.or);
      expect(outs(), ['Q']);
      app.setFlowPart([next], FlowPart.gateOut);
      expect(outs(), ['Q', 'R']);
      expect(next.w, FlowPart.gateOut.sizeAt().width);
      final wire = wires().singleWhere((c) => flowTo(c).id == next.id);
      expect(flowTo(wire).on, const Offset(0, .5));
      app.setFlowPart([next], FlowPart.not);
      expect(said(next), '');
      expect(outs(), ['Q']);
      // One somebody has named keeps its name.
      final q = letter('Q');
      app.setFlowPart([q], FlowPart.gateOut);
      expect(said(q), 'Q');
      // Made a gate, the Q it came with is not left on it.
      app.setFlowPart([q], FlowPart.not);
      expect(said(q), '');
    });

    test('is as wide as its name, with its line where it was', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      app.insertDiagram(DiagramKind.logicGates, const Offset(400, 200));
      final q = letter('Q'), a = letter('A');
      Offset end(Block b, {required bool to}) {
        final p = app.flow.pathOf(wires().firstWhere((c) => flowTouches(c, b.id)));
        return to ? p.end : p.start;
      }

      final into = end(q, to: true), out = end(a, to: false);
      for (final b in [q, a]) {
        b.content = {...b.content, 'text': 'Carry out'};
        app.fitShape(b, b.h!);
        expect(b.w, greaterThan(80));
      }
      expect((end(q, to: true) - into).distance, lessThan(.5));
      expect((end(a, to: false) - out).distance, lessThan(.5));
      final w = q.w;
      app.fitShape(q, q.h!);
      expect(q.w, w);
    });

    test('takes a gate on its right and nothing on its other sides', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      final a = name('A', 200, 200);
      expect(app.sidesOf(a), {FlowSide.right});
      
      final g = app.addFlowShape(a, FlowSide.right)!;
      expect(FlowPart.of(g), FlowPart.and);
      expect(run().wires.single.from, a.id);
    });

    test('put back after the way out was led into another gate', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      app.insertDiagram(DiagramKind.logicGates, const Offset(100, 200));
      final or = gate(FlowPart.or), q = letter('Q');
      final not = put(FlowPart.not, 480, 330);
      app.select(q.id);
      app.removeSelected();
      app.connectFlow(or, FlowSide.right, not);
      expect(run().outputs, isEmpty);
      final end = app.addGateEnd(app.openGateEnds([not]).single)!;
      expect(said(end), 'Q');
      expect(outs(), ['Q']);
      expect(truth().split('\n').first, '[false, false, false][false]');
    });
  });

  group('Tidy', () {
    void tidy(Block b, String why) {
      expect(app.canTidy([b]), isTrue, reason: why);
      final was = truth();
      app.tidyDiagram([b]);
      expect(truth(), was, reason: '$why says the same');
      clear(why);
      // Pressed again it stays as it is.
      final at = [for (final s in shapes()) app.blockRect(s)];
      app.tidyDiagram([b]);
      for (final (i, s) in shapes().indexed) {
        expect((app.blockRect(s).topLeft - at[i].topLeft).distance, lessThan(.5),
            reason: '$why, pressed again');
      }
      clear('$why again');
    }

    test('lines up gates, from a gate, a letter or a line', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      app.insertDiagram(DiagramKind.logicGates, const Offset(100, 200));
      gate(FlowPart.not)..x += 130..y -= 60;
      tidy(gate(FlowPart.or), 'the starter');
      expect(app.canTidy([wires().first]), isTrue);
      expect(app.canTidy([letter('A')]), isTrue);
      final by = [for (final n in [letter('A'), gate(FlowPart.and), gate(FlowPart.or), letter('Q')]) n.x];
      expect(by, [...by]..sort());
    });

    test('with no ending, and with a line that goes past a gate', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      final a = name('A', 200, 200), b = name('B', 160, 300), c = name('C', 400, 90);
      final x1 = put(FlowPart.xor, 500, 400), a1 = put(FlowPart.and, 240, 380);
      final x2 = put(FlowPart.xor, 330, 210), a2 = put(FlowPart.nand, 620, 200);
      final o = put(FlowPart.or, 420, 300);
      for (final (from, to) in [
        (a, x1), (b, x1), (a, a1), (b, a1), (x1, x2), (c, x2), (x1, a2), //
        (c, a2), (a1, o), (a2, o), (x2, a2),
      ]) {
        if (to.id == a2.id && from.id == x2.id) continue;
        app.connectFlow(from, null, to);
      }
      expect(run().outputs, isEmpty);
      tidy(x1, 'no ending');
      final [s, q] = [
        for (final g in [x2, o]) app.addGateEnd(app.openGateEnds([g]).single)!
      ];
      expect([said(s), said(q)], ['Q', 'R']);
      tidy(wires().last, 'an adder');
    });

    test('with lines that go back round', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      final r = name('R', 300, 400), s = name('S', 100, 100);
      final top = put(FlowPart.nor, 200, 250), low = put(FlowPart.nor, 220, 210);
      app.connectFlow(r, null, top);
      app.connectFlow(s, null, low);
      app.connectFlow(top, FlowSide.right, low);
      app.connectFlow(low, FlowSide.right, top);
      tidy(top, 'a latch with no ending');
      final q = name('Q', 500, 100);
      app.connectFlow(top, FlowSide.right, q);
      tidy(q, 'a latch');
    });

    test('is not offered where every place means something', () {
      if (!have) return markTestSkipped('sqlite unavailable');
      app.insertDiagram(DiagramKind.circuit, const Offset(100, 200));
      expect(app.canTidy([shapes().first]), isFalse);
      expect(app.canTidy([wires().first]), isFalse);
    });
  });
}
