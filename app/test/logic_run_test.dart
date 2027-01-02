// Logic gates played with: what each says, for every way in.
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/model/drawing.dart' show Tint;
import 'package:openote/model/flow_look.dart';
import 'package:openote/model/flow_parts.dart';
import 'package:openote/model/flowchart.dart';
import 'package:openote/model/logic_run.dart';
import 'package:openote/model/models.dart';

Block _box(String id, double y, [FlowPart? gate]) => Block(
    id: id,
    type: BlockType.shape,
    x: 0,
    y: y,
    w: 40,
    h: 40,
    content: {'shape': 'words', 'text': id, if (gate != null) 'symbol': gate.name});

Block _wire(String a, String b, {Offset? out, Offset? into}) => Block(
    type: BlockType.connector,
    x: 0,
    y: 0,
    content: {
      'from': FlowEnd(id: a, at: Offset.zero, on: out).toJson(),
      'to': FlowEnd(id: b, at: Offset.zero, on: into).toJson(),
    });

const _in = Offset(0, .28), _low = Offset(0, .72), _out = Offset(1, .5);

void main() {
  test('each gate says what it should', () {
    for (final (gate, says) in const [
      (FlowPart.and, [false, false, false, true]),
      (FlowPart.or, [false, true, true, true]),
      (FlowPart.nand, [true, true, true, false]),
      (FlowPart.nor, [true, false, false, false]),
      (FlowPart.xor, [false, true, true, false]),
      (FlowPart.xnor, [true, false, false, true]),
    ]) {
      final run = LogicRun.of([
        _box('A', 0), _box('B', 50), _box('g', 20, gate), _box('Q', 20), //
        _wire('A', 'g', into: _in),
        // Drawn from the gate back to what goes in: it is the same wire.
        _wire('g', 'B', out: _low),
        _wire('g', 'Q', out: _out),
      ])!;
      expect([run.inputs, run.outputs], [
        ['A', 'B'],
        ['Q'],
      ]);
      expect([for (final r in run.table!) r.out.single], says, reason: gate.name);
    }
  });

  test('what is not joined up is not guessed', () {
    final run = LogicRun.of([
      _box('A', 0), _box('g', 20, FlowPart.and), _box('Q', 20), //
      _wire('A', 'g', into: _in), _wire('g', 'Q', out: _out),
    ])!;
    expect(run.solve({'A'})['Q'], isNull);
    expect(run.solve({})['Q'], isFalse, reason: 'whatever the other one is');
    expect(LogicRun.of([_box('A', 0), _box('B', 0), _wire('A', 'B')]), isNull);
  });

  test('a latch remembers', () {
    final run = LogicRun.of([
      _box('R', 0), _box('S', 50), _box('Q', 0), //
      _box('a', 0, FlowPart.nor), _box('b', 50, FlowPart.nor),
      _wire('R', 'a', into: _in), _wire('b', 'a', out: _out, into: _low),
      _wire('S', 'b', into: _low), _wire('a', 'b', out: _out, into: _in),
      _wire('a', 'Q', out: _out),
    ])!;
    final set = run.solve({'S'});
    expect(set['Q'], isTrue);
    expect(run.solve({}, set)['Q'], isTrue);
    final off = run.solve({'R'}, set);
    expect(off['Q'], isFalse);
    expect(run.solve({}, off)['Q'], isFalse);
  });

  test('a line out of a gate has its colour, and no other line has', () {
    final gate = _box('g', 20, FlowPart.or), other = _box('h', 20, FlowPart.xor);
    gate.content['color'] = 'fern';
    other.content['color'] = 'orchid';
    final step = _box('s', 20)..content = {'shape': 'step', 'text': 's'};
    final all = [
      _box('A', 0), gate, other, step, _box('Q', 20), //
    ];
    ArrowLook look(Block wire, [FlowScene? scene]) =>
        (scene ?? flowSceneOf(all)).lookOf(wire);
    final out = _wire('g', 'Q', out: _out);
    expect(look(out).line, 'fern');
    expect(look(_wire('g', 'h', out: _out, into: _in)).line, 'fern');
    expect(look(_wire('g', 's', out: _out)).line, 'fern');
    // Drawn from where it goes back to the gate: it is the same wire.
    expect(look(_wire('Q', 'g', into: _out)).line, 'fern');
    // What goes in has not been through it, and two ways out say nothing.
    expect(look(_wire('A', 'g', into: _in)).line, Tint.soft);
    expect(look(_wire('g', 'h', out: _out, into: _out)).line, Tint.soft);
    expect(look(_wire('s', 'Q')).line, Tint.soft);
    // One it was given stays, and what the line says is not changed by it.
    final own = _wire('g', 'Q', out: _out)..content['color'] = 'rose';
    expect(look(own).line, 'rose');
    expect(out.content.containsKey('color'), isFalse);
    // The gate's colour now, though nothing has moved.
    final scene = flowSceneOf(all);
    gate.content = {...gate.content, 'color': 'sky'};
    expect(look(out, flowSceneOf(all, was: scene)).line, 'sky');
    gate.content = {...gate.content, 'symbol': 'junction'};
    expect(look(out, flowSceneOf(all, was: scene)).line, Tint.soft);
  });
}
