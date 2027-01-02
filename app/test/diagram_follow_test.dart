// What a diagram works out for itself, and how its parts are changed and
// moved: rays through a lens, the longest way through some work, the other
// answer, and all of it at once.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/diagram/drawio.dart';
import 'package:openote/diagram/excalidraw.dart';
import 'package:openote/diagram/json_canvas.dart';
import 'package:openote/model/answers.dart';
import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/drawing.dart' show Tint;
import 'package:openote/model/flow_parts.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/model/diagram_starters.dart' show kRayOn, kRayTo;
import 'package:openote/model/ray_optics.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/diagram_blocks.dart' show wholeIds;
import 'package:openote/state/diagram_follow.dart';
import 'package:openote/state/flow_magnet.dart';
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
    tmp = Directory.systemTemp.createTempSync('onote_follow_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Follow');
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

  Block role(String r) => app.blocks.firstWhere((b) => b.content['ray'] == r);
  bool has(String r) => app.blocks.any((b) => b.content['ray'] == r);
  Block to(Block b) => app.blockById(flowTo(b).id!)!;
  List<Block> shapes() =>
      [for (final b in app.blocks) if (b.type == BlockType.shape) b];
  List<Block> arrows() =>
      [for (final b in app.blocks) if (b.type == BlockType.connector) b];

  group('light', () {
    test('goes where a lens sends it', () {
      final s = raysThrough(FlowPart.convexLens, away: 200, tall: 40, focus: 100, half: 110);
      expect(s.image!.along, closeTo(200, .01));
      expect(s.image!.tall, closeTo(-40, .01));
      final near = raysThrough(FlowPart.convexLens, away: 50, tall: 40, focus: 100, half: 110);
      expect(near.image!.along, closeTo(-100, .01), reason: 'a magnifying glass');
      expect(near.image!.tall, closeTo(80, .01));
      final out = raysThrough(FlowPart.concaveLens, away: 100, tall: 40, focus: 100, half: 110);
      expect(out.image!.along, closeTo(-50, .01));
      expect(out.image!.tall, closeTo(20, .01));
    });

    // Worked by hand from 1/v = 1/f - 1/u and m = -v/u, as in any textbook.
    // Along is the way the light goes, so in front of a mirror is less than 0.
    test('comes out as the worked examples do', () {
      const convex = FlowPart.convexLens, concave = FlowPart.concaveLens;
      const dish = FlowPart.concaveMirror, bulge = FlowPart.convexMirror;
      for (final (part, f, u, along, m) in const [
        (convex, 10.0, 30.0, 15.0, -.5), // real, upside down, smaller
        (convex, 10.0, 20.0, 20.0, -1.0), // at twice the focus: the same size
        (convex, 10.0, 15.0, 30.0, -2.0), // real, upside down, larger
        (convex, 10.0, 5.0, -10.0, 2.0), // a magnifying glass
        (concave, 10.0, 15.0, -6.0, .4),
        (concave, 10.0, 10.0, -5.0, .5),
        (dish, 10.0, 30.0, -15.0, -.5),
        (dish, 10.0, 15.0, -30.0, -2.0),
        (dish, 10.0, 5.0, 10.0, 2.0), // a shaving mirror
        (bulge, 10.0, 30.0, 7.5, .25),
        (FlowPart.planeMirror, 10.0, 12.0, 12.0, 1.0),
      ]) {
        final why = '${part.name} f $f u $u';
        final s = raysThrough(part, away: u, tall: 2, focus: f, half: 50);
        expect(s.image!.along, closeTo(along, 1e-9), reason: why);
        expect(s.image!.tall, closeTo(2 * m, 1e-9), reason: why);
        final mirror = part != convex && part != concave;
        final seems = mirror ? along > 0 : along < 0;
        for (final r in s.rays) {
          expect(r.back != null, seems,
              reason: '$why: dashed back to an image light only seems to come from');
        }
        // And from the image back to the thing.
        expect(awayFor(part, along, f), closeTo(u, 1e-6), reason: why);
        if (part == FlowPart.planeMirror) continue;
        // In level, out through a focus, or as if from one. Through the
        // middle, straight on through a lens and back at the same angle from
        // a mirror.
        double slope(Ray r) => (r.to.dy - r.meets) / r.to.dx;
        final spreads = part == concave || part == bulge;
        expect(slope(s.rays[0]), closeTo((mirror ? 1 : -1) * (spreads ? -1 : 1) * 2 / f, 1e-9),
            reason: why);
        expect(slope(s.rays[1]), closeTo((mirror ? 1 : -1) * 2 / u, 1e-9),
            reason: why);
      }
      for (final part in [convex, dish]) {
        final s = raysThrough(part, away: 10, tall: 2, focus: 10, half: 50);
        expect(s.image, isNull, reason: 'at the focus there is none');
        double slope(Ray r) => (r.to.dy - r.meets) / r.to.dx;
        expect(slope(s.rays[0]), closeTo(slope(s.rays[1]), 1e-9),
            reason: 'the rays come out side by side');
      }
    });

    test('goes along with a drag, before it is let go', () {
      app.insertDiagram(DiagramKind.rays, const Offset(600, 600));
      double mid(String r) => app.blockRect(role(r)).center.dx;
      final x = mid('optic'), f = mid('far') - x;
      final foot = app.blockRect(role('object')).bottom;
      void drag(String r, List<double> steps, void Function(int i) then) {
        app
          ..select(role(r).id)
          ..pushUndo()
          ..setDragging(true);
        for (final (i, dx) in steps.indexed) {
          app
            ..moveSelectedBy(dx, 7)
            ..updateAlignGuides(1);
          expect(app.dragOffset.value, Offset.zero);
          then(i);
        }
        app
          ..settleSelected()
          ..setDragging(false);
      }

      void seen() {
        final u = x - mid('object');
        expect(mid('image') - x, closeTo(1 / (1 / f - 1 / u), .1));
      }

      final was = [for (final b in app.blocks) b.toJson().toString()];
      final from = mid('object');
      drag('object', [-40, 33, 23], (i) {
        seen();
        expect(app.blockRect(role('object')).bottom, closeTo(foot, .1),
            reason: 'it stays on the line');
      });
      expect(mid('object'), closeTo(from + 16, .1), reason: 'as far as the hand');
      seen();

      // Near the focus it is on it, and there is no image; past that there is
      // one the light only seems to come from.
      drag('object', [x - f - mid('object') + 3, 20], (i) {
        if (i == 0) {
          expect(mid('object'), closeTo(x - f, .1));
          expect(has('image'), isFalse);
          expect(has('back0'), isFalse);
        }
      });
      expect(mid('image'), lessThan(mid('object')));
      expect(role('image').content['dash'], isTrue);
      expect(role('back0').content['dash'], isTrue);

      // A focus sets the lens, and the other one goes with it.
      drag('far', [30], (_) {
        expect(x - mid('near'), closeTo(f + 30, .1));
      });
      for (var i = 0; i < 3; i++) {
        app.undo();
      }
      expect([for (final b in app.blocks) b.toJson().toString()], was,
          reason: 'each drag is one step back');

      // The line takes all of it.
      final all = {for (final b in app.blocks) if (b.type == BlockType.shape) b.id: app.blockRect(b)};
      app
        ..select(role('axis').id)
        ..setDragging(true)
        ..moveSelectedBy(50, 40)
        ..settleSelected()
        ..setDragging(false);
      final moved = {
        for (final MapEntry(key: id, value: r) in all.entries)
          app.blockRect(app.blockById(id)!).topLeft - r.topLeft
      };
      expect(moved.map((o) => o.dx.round()).toSet(), hasLength(1));
      expect(moved.map((o) => o.dy.round()).toSet(), hasLength(1));
      expect(moved.first.dy, greaterThan(20));
    });

    test('an arrow is pulled taller by its tip, and the light still meets', () {
      app.insertDiagram(DiagramKind.rays, const Offset(300, 400));
      Rect at(String r) => app.blockRect(role(r));
      final wide = at('object').width, x = at('object').center.dx;
      final foot = at('object').bottom, glass = at('optic').height;
      app.setRayHeight(role('object'), 180);
      expect(at('object').height, 180);
      expect(at('object').bottom, closeTo(foot, .1));
      expect(at('object').width, wide);
      expect(at('object').center.dx, closeTo(x, .1));
      // The level ray goes through the lens and not over it.
      expect(at('optic').height, greaterThan(360));
      expect(app.flow.pathOf(role('in0')).end.dy, greaterThan(at('optic').top));
      expect(at('image').height, closeTo(180, 1), reason: 'at twice the focus');
      // And back to the lens there was.
      app.setRayHeight(role('object'), 50);
      expect(at('optic').height, closeTo(glass, .1));
      // By the image too, which hangs down.
      expect(app.rayPointsDown(role('image')), isTrue);
      app.setRayHeight(role('image'), 80);
      expect(at('object').height, closeTo(80, 1));
    }, skip: !have);

    test('the line goes back to its length when the lens is changed', () {
      app.insertDiagram(DiagramKind.rays, const Offset(500, 500));
      final own = app.blockRect(role('axis'));
      // Nearly at the focus, so its image is a long way off.
      app.moveBy(role('object'), 72, 0);
      app.updateBlock(role('object'));
      expect(app.blockRect(role('axis')).width, greaterThan(own.width));
      for (final part in kOptics.where((p) => p != FlowPart.convexLens)) {
        app.setFlowPart([role('optic')], part);
        if (part == FlowPart.concaveMirror) continue;
        final now = app.blockRect(role('axis'));
        expect(now.left, closeTo(own.left, .1), reason: '$part');
        expect(now.width, closeTo(own.width, .1), reason: '$part');
      }
      // Nothing is drawn further than anybody would look.
      app.setFlowPart([role('optic')], FlowPart.convexLens);
      for (var i = 0; i < 12; i++) {
        app.moveBy(role('object'), 1, 0);
        app.updateBlock(role('object'));
        expect(app.blockRect(role('axis')).width, lessThan(1200));
      }
      // Made longer by hand it stays that long.
      app.moveBy(role('object'), -84, 0);
      role('axis').w += 100;
      app.updateBlock(role('axis'));
      app.setFlowPart([role('optic')], FlowPart.planeMirror);
      expect(app.blockRect(role('axis')).width, closeTo(own.width + 100, .1));
    }, skip: !have);

    test('light has another colour once it has been through', () {
      app.insertDiagram(DiagramKind.rays, const Offset(500, 500));
      expect(role('in0').content['color'], kRayTo);
      expect(role('out0').content['color'], kRayOn);
      app.setFlowPart([role('optic')], FlowPart.concaveLens);
      expect(role('back0').content['color'], kRayOn);
      // Somebody's own is kept, and is what the next has.
      for (final r in ['out0', 'out1', 'out2']) {
        role(r).content = {...role(r).content, 'color': 'fern'};
      }
      app.setFlowPart([role('optic')], FlowPart.convexLens);
      expect(role('out0').content['color'], 'fern');
      app.setFlowPart([role('optic')], FlowPart.convexMirror);
      expect(role('back0').content['color'], 'fern');
    }, skip: !have);

    test('light meets a curved mirror where it is drawn', () {
      for (final part in [FlowPart.convexMirror, FlowPart.concaveMirror]) {
        app.blocks = [];
        app.insertDiagram(DiagramKind.rays, const Offset(300, 400));
        app.setFlowPart([role('optic')], part);
        app.setRayHeight(role('object'), 90);
        final glass = app.blockRect(role('optic'));
        for (final r in ['0', '1', '2']) {
          if (!has('in$r')) continue;
          final hit = app.flow.pathOf(role('in$r')).end;
          expect(app.flow.pathOf(role('out$r')).start, hit);
          final t = (hit.dy - glass.top) / glass.height;
          expect(hit.dx, closeTo(glass.left + part.surfaceAt(t) * glass.width, .6),
              reason: '$part $r');
        }
      }
    }, skip: !have);

    test('an image off the page is not there, and the light still points to it', () {
      app.insertDiagram(DiagramKind.rays, const Offset(100, 200));
      final thing = role('object'), f = app.blockRect(role('optic')).center.dx -
          app.blockRect(role('near')).center.dx;
      app.moveBy(thing, app.blockRect(role('optic')).center.dx - f + 16 -
          app.blockRect(thing).center.dx, 0);
      app.updateBlock(thing);
      expect(has('image'), isFalse);
      expect(app.flow.pathOf(role('back0')).end.dx, greaterThan(0));
      expect(app.flow.pathOf(role('back0')).end.dy, greaterThan(0));
      app.moveBy(role('object'), -90, 0);
      app.updateBlock(role('object'));
      expect(has('image'), isTrue);
      expect(has('back0'), isFalse);
    }, skip: !have);

    test('follows the arrow, the lens and what the lens is changed for', () {
      app.insertDiagram(DiagramKind.rays, const Offset(100, 200));
      final thing = role('object');
      double mid(Block b) => app.blockRect(b).center.dx;
      final was = mid(role('image')) - mid(role('optic'));
      app.moveBy(thing, -60, 25);
      app.updateBlock(thing);
      expect(mid(role('image')) - mid(role('optic')), lessThan(was),
          reason: 'further off, so it comes to a point sooner');
      final line = app.blockRect(role('axis')).center.dy;
      expect(app.blockRect(role('object')).bottom, closeTo(line, .1),
          reason: 'back on the line');
      expect(app.flow.pathOf(role('in0')).start.dx,
          closeTo(mid(role('object')), 1));
      final glass = role('optic');
      app.moveBy(glass, 0, 40);
      app.updateBlock(glass);
      expect(app.blockRect(role('optic')).center.dy, closeTo(line, .1),
          reason: 'back in the middle');

      app.setFlowPart([role('optic')], FlowPart.concaveLens);
      expect(mid(role('image')), lessThan(mid(role('optic'))),
          reason: 'spread out, it seems to come from this side');
      expect(role('image').content['dash'], isTrue);
      expect(has('back0'), isTrue);
      app.setFlowPart([role('optic')], FlowPart.convexLens);
      expect(has('back0'), isFalse);
      expect(mid(role('image')), greaterThan(mid(role('optic'))));
    }, skip: !have);

    test('goes with the whole of it, and undone goes back', () {
      app.insertDiagram(DiagramKind.rays, const Offset(100, 200));
      List<Offset> places() => [for (final b in shapes()) app.blockRect(b).topLeft];
      final was = places();
      app.selectWhole(role('optic'));
      expect(app.selectedIds, hasLength(app.blocks.length));
      app.pushUndo();
      app.setDragging(true);
      app.moveSelectedBy(63, 41);
      app.settleSelected();
      app.setDragging(false);
      final by = places().first - was.first;
      expect(by.distance, greaterThan(40));
      for (final (i, p) in places().indexed) {
        expect((p - was[i] - by).distance, lessThan(.6), reason: '$i');
      }
      app.undo();
      expect(places(), was);
    }, skip: !have);
  });

  test('the longest way through is worked out, and left alone by hand', () {
    app.insertDiagram(DiagramKind.criticalPath, const Offset(100, 200));
    Set<String> on() => {
          for (final (i, b) in shapes().indexed)
            if (b.content['critical'] == true) '$i'
        };
    expect(on(), {'0', '1', '3', '5'});
    final slow = arrows()[3]; // the other way round
    slow.content = {...slow.content, 'text': '9 days'};
    app.updateBlock(slow);
    expect(on(), {'0', '2', '4', '5'});
    expect(shapes()[1].content['color'], 'ink', reason: 'its own again');
    app.setFlowStyle([shapes()[2]], 'color', 'fern');
    expect(shapes()[2].content['color'], 'fern');
    slow.content = {...slow.content, 'text': '1'};
    app.updateBlock(slow);
    expect(shapes()[2].content['color'], 'fern', reason: 'somebody chose it');
    app.setFlowStyle([shapes()[1]], 'color', null);
    expect(shapes()[1].content['color'], kCriticalColour);
  }, skip: !have);

  test('the other answer is the opposite of the first', () {
    expect(oppositeOf('yes', yes: 'Yes'), 'no');
    expect(oppositeOf('No', yes: 'Yes'), 'Yes');
    expect(oppositeOf('y', yes: 'Yes'), 'n');
    expect(oppositeOf('TRUE', yes: 'Yes'), 'FALSE');
    expect(oppositeOf('Confirm', yes: 'Yes'), 'Reject');
    expect(oppositeOf('ja', yes: 'Ja'), 'nein');
    expect(oppositeOf('Tuesday', yes: 'Yes'), isNull);
    if (!have) return;
    Block ask() {
      app.blocks.clear();
      return app.addBlock(Block(
          type: BlockType.shape, x: 300, y: 200, w: 150, h: 90,
          content: {'shape': 'decision', 'text': 'Ready?'}));
    }

    void say(Block c, String words) {
      c.content = {...c.content, 'text': words};
      app.updateBlock(c);
    }

    // Written before there is another.
    var q = ask();
    app.addFlowShape(q, FlowSide.bottom);
    expect(arrows().single.content['text'], 'Yes');
    say(arrows().single, 'no');
    app.addFlowShape(q, FlowSide.right);
    expect(arrows().last.content['text'], 'yes');
    // And after.
    say(arrows().first, 'true');
    expect(arrows().last.content['text'], 'false');
    say(arrows().last, 'maybe');
    say(arrows().first, 'y');
    expect(arrows().last.content['text'], 'maybe', reason: 'somebody wrote it');
  });

  group('a part', () {
    test('is one of its own kind of diagram', () {
      for (final kind in DiagramKind.values) {
        app.blocks.clear();
        app.insertDiagram(kind, const Offset(100, 200));
        for (final b in shapes()) {
          final can = partsFor(b);
          if (can.isEmpty) continue;
          expect(can, contains(FlowPart.of(b)), reason: kind.name);
          expect(can.toSet(), hasLength(can.length), reason: kind.name);
        }
      }
    }, skip: !have);

    test('goes round and comes back as it was, where it was', () {
      for (final kind in DiagramKind.values) {
        app.blocks.clear();
        app.insertDiagram(kind, const Offset(100, 200));
        final b = shapes().where((b) => partsFor(b).isNotEmpty).firstOrNull;
        // What light goes through changes the rest of its diagram.
        if (b == null || kind == DiagramKind.rays) continue;
        final was = app.blockRect(b), said = {...b.content};
        final ends = [for (final c in arrows()) '${flowFrom(c).on}${flowTo(c).on}'];
        for (final p in [...partsFor(b), FlowPart.of(b)!]) {
          app.setFlowPart([b], p);
          expect(FlowPart.of(b), p);
          if (!p.isSymbol && !FlowPart.of(b)!.isSymbol && !(partsFor(b).first.isSymbol)) {
            expect(app.blockRect(b).topLeft, was.topLeft, reason: '${kind.name} $p');
          }
        }
        expect(app.blockRect(b), was, reason: kind.name);
        expect({...b.content}, said, reason: kind.name);
        if (kind == DiagramKind.circuit || kind == DiagramKind.logicGates) {
          expect([for (final c in arrows()) '${flowFrom(c).on}${flowTo(c).on}'], ends);
        }
      }
    }, skip: !have);

    test('on a wire can be turned, and its wires stay on it', () {
      app.insertDiagram(DiagramKind.circuit, const Offset(100, 200));
      final cell = shapes().firstWhere((b) => FlowPart.of(b) == FlowPart.cell);
      expect(app.canTurn([cell]), isTrue);
      for (var i = 0; i < 4; i++) {
        app.turnFlowParts([cell]);
        expect(FlowPart.turnOf(cell), (i + 1) % 4);
        final ports = FlowPart.of(cell)!.ports(FlowPart.turnOf(cell))!;
        for (final c in arrows()) {
          for (final e in [flowFrom(c), flowTo(c)]) {
            if (e.id == cell.id) {
              expect(ports.any((p) => (p - e.on!).distance < .01), isTrue);
            }
          }
        }
      }
    }, skip: !have);
  });

  test('a gate gives its lines their colour, and a file keeps it that way', () {
    app.insertDiagram(DiagramKind.logicGates, const Offset(100, 200));
    final gates = [
      for (final b in shapes())
        if (FlowPart.of(b)!.isGate) b
    ];
    List<String> lines(List<Block> of) {
      final scene = flowSceneOf(of);
      return [
        for (final c in of)
          if (c.type == BlockType.connector) scene.lookOf(c).line
      ]..sort();
    }

    expect(lines(app.blocks),
        ['coral', 'fern', 'ink', Tint.soft, Tint.soft, Tint.soft]);
    // Another colour for the gate is another colour for its line.
    app.setFlowStyle([gates.first], 'color', 'rose');
    expect(lines(app.blocks), contains('rose'));
    final now = lines(app.blocks);
    for (final (name, plan) in [
      ('canvas', readJsonCanvas(writeJsonCanvas(app.blocks))),
      ('drawio', readDrawio(writeDrawio(app.blocks))),
      ('excalidraw', readExcalidraw(writeExcalidraw(app.blocks))),
    ]) {
      app.blocks.clear();
      app.insertPlan(plan!, const Offset(100, 200));
      expect(lines(app.blocks), now, reason: name);
      // Still the gate's, and not a colour of its own now.
      expect(arrows().where((c) => c.content['color'] != null), isEmpty,
          reason: name);
    }
  }, skip: !have);

  test('the whole of a diagram is what was put there with it', () {
    for (final kind in DiagramKind.values) {
      app.blocks.clear();
      app.insertDiagram(kind, const Offset(100, 200));
      final other = app.addBlock(Block(
          type: BlockType.shape, x: 900, y: 900, w: 150, h: 54,
          content: {'shape': 'step', 'text': ''}));
      final all = wholeIds(app.blocks, [shapes().first]);
      expect(all, hasLength(app.blocks.length - 1), reason: kind.name);
      expect(all, isNot(contains(other.id)));
    }
  }, skip: !have);

  test('a shape comes into line with what its arrow goes to', () {
    final p = flowPull(const Rect.fromLTWH(207, 300, 150, 54),
        [(const Offset(-7, -140), false)], const [], 1);
    expect(p.by, const Offset(-7, 0));
    expect((p.x, p.y), (true, false));
    // Further off it is left where it is.
    expect(
        flowPull(const Rect.fromLTWH(230, 300, 150, 54),
            [(const Offset(-30, -140), false)], const [], 1).by,
        Offset.zero);
    if (!have) return;
    final a = app.addBlock(Block(
        type: BlockType.shape, x: 200, y: 200, w: 150, h: 54,
        content: {'shape': 'step', 'text': ''}));
    final b = app.addFlowShape(a, FlowSide.bottom)!;
    app.select(b.id);
    app.setDragging(true);
    app.moveSelectedBy(6, 40);
    app.updateAlignGuides(1);
    expect(app.dragOffset.value.dx, 0, reason: 'held under the other');
    app.moveSelectedBy(30, 0);
    app.updateAlignGuides(1);
    expect(app.dragOffset.value.dx, 36, reason: 'and let go of');
    app.moveSelectedBy(-30, 0);
    app.updateAlignGuides(1);
    app.settleSelected();
    app.setDragging(false);
    expect(app.blockRect(b).center.dx, app.blockRect(a).center.dx);
    expect(to(arrows().single).id, b.id);
  });
}
