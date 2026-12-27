// Logic gates played with: what each says, for every way in.
import 'package:flutter_test/flutter_test.dart';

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
}
