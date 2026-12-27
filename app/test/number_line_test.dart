// A number line: points taken along it, numbers written over, the ends pulled
// out, and nothing on it ever left behind.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/diagram_kinds.dart';
import 'package:openote/model/flow_parts.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/models.dart';
import 'package:openote/model/number_line.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/state/flowchart_ops.dart';
import 'package:openote/state/number_line_ops.dart';
import 'package:openote/store/repository.dart';

import 'support/sqlite.dart';

void main() {
  test('numbers are read however they are written', () {
    expect(numberIn('−3'), -3);
    expect(numberIn(' -3 '), -3);
    expect(numberIn('0,5'), .5);
    expect(numberIn('1/4'), .25);
    expect(numberIn('1/0'), isNull);
    expect(numberIn('x'), isNull);
    expect(numberIn(''), isNull);
    expect(numberIn('Infinity'), isNull);
    const s = LineScale(0, 1, 5);
    expect(s.say(-.1 - .2), '−0.3');
    expect(s.say(-0.00001), '0');
    expect(s.copyWith(comma: true).say(1.5), '1,5');
  });

  test('writing over one says what the rest are', () {
    List<String> after(LineScale s, int tick, double v) {
      final n = s.written(tick, v);
      return [for (var i = 0; i < n.count; i++) n.say(n.at(i.toDouble()))];
    }

    const about = LineScale(-3, 1, 7), up = LineScale(0, 1, 5);
    expect(after(up, 1, 10), ['0', '10', '20', '30', '40']);
    expect(after(up, 0, 5), ['5', '6', '7', '8', '9']);
    expect(after(up, 4, 2), ['0', '0.5', '1', '1.5', '2']);
    expect(after(about, 4, 10), ['−30', '−20', '−10', '0', '10', '20', '30'],
        reason: '0 stays where it is');
    expect(after(about, 0, -30), ['−30', '−20', '−10', '0', '10', '20', '30']);
    expect(after(about, 0, -4), ['−4', '−3', '−2', '−1', '0', '1', '2'],
        reason: 'not in steps of a third');
    expect(after(about, 3, 100).first, '97');
  });

  final have = initSqliteForTests();
  if (!have) return;
  late Repository repo;
  late Directory tmp;
  late AppState app;

  setUp(() async {
    AppState.syncLogEnabled = false;
    tmp = Directory.systemTemp.createTempSync('onote_line_');
    repo = await Repository.openAt(tmp);
    final nb = await repo.createNotebook('Line');
    app = AppState(repo)..notebookId = nb.id;
    app.reloadNodes();
    await app
        .selectPage(app.nodes.firstWhere((n) => n.kind == NodeKind.page).id);
    app.blocks.clear();
    app.insertDiagram(DiagramKind.numberLine, const Offset(200, 200));
  });
  tearDown(() {
    AppState.syncLogEnabled = true;
    app.cancelPendingSave();
    repo.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } catch (_) {}
  });

  List<Block> all(String role) => [
        for (final b in app.blocks) if (lineRole(b) == role) b
      ]..sort((a, b) => app.blockRect(a).center.dx.compareTo(app.blockRect(b).center.dx));
  Block axis() => all('axis').single;
  List<String> said(String role) => [for (final b in all(role)) '${b.content['text']}'];
  double mid(Block b) => app.blockRect(b).center.dx;

  /// The number each point is on.
  List<double> on() {
    final s = LineScale.of(axis())!, gap = axis().w / (s.count + 1);
    return [
      for (final p in all('point'))
        double.parse(s.at((mid(p) - axis().x) / gap - 1).toStringAsFixed(3))
    ];
  }

  void drag(Block b, double dx, {double dy = 0, int steps = 5}) {
    app
      ..select(b.id)
      ..pushUndo()
      ..setDragging(true);
    for (var i = 0; i < steps; i++) {
      app.moveSelectedBy(dx / steps, dy / steps);
    }
    app
      ..settleSelected()
      ..setDragging(false);
  }

  void write(Block b, String text) {
    app
      ..select(b.id, edit: true)
      ..pushUndo();
    b.content = {...b.content, 'text': text};
    app
      ..updateBlock(b)
      ..select(null);
  }

  test('starts as everything from −1 up to 2, but not 2', () {
    expect(said('number'), ['−3', '−2', '−1', '0', '1', '2', '3']);
    expect(on(), [-1, 2]);
    expect(all('value'), isEmpty);
    final c = all('span').single;
    final p = app.flow.pathOf(c);
    expect(p.start.dy, closeTo(axis().y + kLineDown, .1));
    expect(p.end.dy, closeTo(p.start.dy, .1));
    expect(p.end.dx, lessThan(mid(all('point').last) - 5), reason: 'not under the ring');
  });

  test('a point goes along the line, and onto a number', () {
    final p = all('point').first, y = p.y;
    drag(p, -60, dy: 90);
    expect(on(), [-2, 2]);
    expect(p.y, closeTo(y, .01));
    expect(app.flow.pathOf(all('span').single).start.dx, closeTo(mid(p) + 6.5, .6));
    app.undo();
    expect(on(), [-1, 2], reason: 'one step');
  });

  test('between two numbers it says what it is on', () {
    final p = all('point').first;
    drag(p, 32);
    expect(on(), [-.5, 2]);
    expect(said('value'), ['−0.5']);
    expect(mid(all('value').single), closeTo(mid(p), .01));
    write(all('value').single, '0,3');
    expect(on(), [.3, 2]);
    write(all('value').single, '1');
    expect(on(), [1, 2]);
    expect(all('value'), isEmpty, reason: 'the number says it');
  });

  test('never off the line, and past the other the part between follows', () {
    drag(all('point').first, 5000);
    final [a, b] = all('point');
    expect(mid(b), closeTo(axis().x + axis().w, .01));
    final p = app.flow.pathOf(all('span').single);
    final ends = [p.start.dx, p.end.dx]..sort();
    expect(ends.first, closeTo(mid(a) + 6.5, .1));
    expect(ends.last, closeTo(mid(b) - 6.5, .1));
  });

  test('the line or a number takes all of it, and the part between its ends', () {
    for (final role in ['axis', 'number']) {
      final was = {for (final b in app.blocks) if (b.type == BlockType.shape) b.id: Offset(b.x, b.y)};
      drag(all(role).first, 40, dy: 30);
      final by = {
        for (final b in app.blocks)
          if (was[b.id] case final w?)
            ((b.x - w.dx).toStringAsFixed(1), (b.y - w.dy).toStringAsFixed(1))
      };
      expect(by, hasLength(1), reason: role);
      expect(on(), [-1, 2]);
    }
    drag(all('span').single, 64);
    expect(on(), [0, 3]);
  });

  test('writing over a number waits until it is done', () {
    final one = all('number')[4];
    app.select(one.id, edit: true);
    app.pushUndo();
    one.content = {...one.content, 'text': '1'};
    app.updateBlock(one);
    one.content = {...one.content, 'text': '10'};
    app.updateBlock(one);
    expect(said('number').first, '−3');
    app.select(null);
    expect(said('number'), ['−30', '−20', '−10', '0', '10', '20', '30']);
    expect(on(), [-10, 20], reason: 'a point stays where it is drawn');
    app.undo();
    expect(said('number'), ['−3', '−2', '−1', '0', '1', '2', '3']);
  });

  test('a letter over a number is kept', () {
    write(all('number')[5], 'a');
    expect(said('number'), ['−3', '−2', '−1', '0', '1', 'a', '3']);
    app.setNumberStep(axis(), 2);
    expect(said('number'), ['−6', '−4', '−2', '0', '2', 'a', '6']);
  });

  test('longer and shorter at either end', () {
    final at = mid(all('point').first);
    app.growNumberLine(axis(), left: 2, right: 1);
    expect(said('number'), ['−5', '−4', '−3', '−2', '−1', '0', '1', '2', '3', '4']);
    expect(on(), [-1, 2]);
    expect(mid(all('point').first), closeTo(at, .01));
    app.growNumberLine(axis(), left: -20, right: -20);
    expect(on(), [-1, 2], reason: 'no point is left off it');
    expect(axis().w, greaterThan(mid(all('point').last) - mid(all('point').first) - .1));
    for (var i = 0; i < 30; i++) {
      app.growNumberLine(axis(), left: 5);
    }
    expect(axis().x, greaterThanOrEqualTo(0));
    expect(all('number'), hasLength(kMostNumbers));
    expect(on(), [-1, 2]);
  });

  test('a number taken away stays away', () {
    app.removeBlock(all('number')[2].id);
    app.growNumberLine(axis(), right: 1);
    expect(said('number'), ['−3', '−2', '0', '1', '2', '3', '4']);
  });

  test('more points: from the line, from a point, and where it is pressed', () {
    app.addFlowShape(axis(), FlowSide.top);
    expect(on(), [-1, 0, 2]);
    app.undo();
    final b = app.addFlowShape(all('point').last, FlowSide.right)!;
    expect(on(), [-1, 2, 3]);
    expect(all('span'), hasLength(2));
    expect(app.pressNumberLine(axis(), mid(all('number')[0]) + 3), isTrue);
    expect(on(), [-3, -1, 2, 3]);
    expect(app.pressNumberLine(b, 0), isTrue);
    expect(FlowPart.of(b), FlowPart.pointOut);
    expect(lineRole(b), 'point');
  });

  test('one that goes on for ever points away from the other', () {
    final [a, b] = all('point');
    app.setFlowPart([a, b], FlowPart.pointOn);
    double tip(Block p) {
      final run = ((p.content['path'] as List).first as List).cast<num>();
      return run[2].toDouble();
    }

    expect(tip(a), lessThan(50));
    expect(tip(b), greaterThan(50));
  });

  test('a copy of all of it is another one, and of a point another point', () {
    app
      ..copyBlocks([...app.blocks])
      ..pasteBlocks();
    expect(all('axis'), hasLength(2));
    final [a, b] = all('axis');
    expect(a.content['whole'], isNot(b.content['whole']));
    app.setNumberStep(a, 5);
    expect(LineScale.of(b)!.step, 1);
    app
      ..copyBlocks([all('point').first])
      ..pasteBlocks();
    expect(all('point'), hasLength(5));
  });

  test('one from before is left as it was', () {
    for (final b in app.blocks) {
      b.content = {...b.content}..remove('line')..remove('scale')..remove('tick')..remove('said');
    }
    final was = [for (final b in app.blocks) '${b.toJson()}'];
    app.markDirty();
    expect([for (final b in app.blocks) '${b.toJson()}'], was);
  });
}
