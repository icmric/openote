// Running a flowchart: what its words are read as, what comes of them, and the
// Python it is written as.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:openote/model/diagram_walk.dart';
import 'package:openote/model/flow_code.dart';
import 'package:openote/model/flow_python.dart';
import 'package:openote/model/models.dart';

Block _shape(String id, String text) => Block(
        id: id, type: BlockType.shape, x: 0, y: 0, w: 160, h: 56, //
        content: {
          'shape': switch (id[0]) { 's' => 'start', 'q' => 'decision', 'i' => 'io', _ => 'step' },
          'text': text,
        });

/// A chart from `id: words` and `a > b` or `a > b: words`. An id beginning with
/// s is a start, q a question, i in or out.
List<Block> chart(String of) {
  final shapes = <Block>[], arrows = <Block>[];
  for (final raw in of.trim().split('\n')) {
    final s = raw.trim();
    final m = RegExp(r'^(\w+) -> (\w+)(?::(.*))?$').firstMatch(s);
    if (m != null) {
      arrows.add(Block(type: BlockType.connector, x: 0, y: 0, content: {
        'from': {'id': m[1]}, 'to': {'id': m[2]}, 'text': (m[3] ?? '').trim(), //
      }));
    } else {
      final at = s.indexOf(': ');
      shapes.add(_shape(s.substring(0, at), s.substring(at + 2).replaceAll(r'\n', '\n')));
    }
  }
  return [...shapes, ...arrows];
}

FlowProgram? read(String of) {
  final b = chart(of);
  return FlowProgram.of(b, walkStart(b)!.id);
}

/// What it shows, with [typed] when it asks. What stopped it is last, in
/// capitals.
String run(FlowProgram p, [List<String> typed = const [], int most = 2000]) {
  var walk = DiagramWalk.from('p', p.start, p);
  final left = [...typed];
  while (true) {
    final (walk: to, :more) = walk.onward(p, most: most);
    walk = to;
    final s = walk.state!;
    String said(String why) => [...FlowSaid.last(s.said, 9999), if (why.isNotEmpty) why].join('\n');
    if (more) return 'LONG';
    if (s.trouble case final t?) return said('TROUBLE ${t.name ?? ''}'.trim());
    if (p.waitsFor(walk.at, s) != null) {
      if (left.isEmpty) return said('WAITS');
      walk = walk.told(p, left.removeAt(0));
      if (walk.state!.trouble == null && p.waitsFor(walk.at, walk.state!) == null &&
          p.onward(walk.at, walk.state!).way == null) {
        return FlowSaid.last(walk.state!.said, 9999).join('\n');
      }
      continue;
    }
    final on = p.onward(walk.at, s);
    if (on.trouble case final t?) return said('TROUBLE ${t.name ?? ''}'.trim());
    return said(on.ask ? 'ASKS' : '');
  }
}

/// What `x` comes to after [line].
String sum(String line) => run(read('s: Start\na: $line\ni: Print x\ns -> a\na -> i')!);

const _total = r'''
s: Start
i: Input n
a: total = 0\ni = 1
q: Is i ≤ n?
b: total = total + i\ni = i + 1
i2: Output total
s2: End
s -> i
i -> a
a -> q
q -> b: Yes
b -> q
q -> i2: No
i2 -> s2
''';

void main() {
  test('a loop adds up, and is a while in Python', () {
    final p = read(_total)!;
    expect(run(p, ['5']), '15');
    expect(run(p, ['0']), '0');
    expect(flowPython(p).code, endsWith('''
# Start
n = read("n")
total = 0
i = 1
while i <= n:
    total += i
    i += 1
print(total)
# End'''));
    final code = flowPython(p).code.split('\n');
    expect([for (final i in flowPython(p).lines['b']!) code[i].trim()],
        ['total += i', 'i += 1']);
  });

  test('sums come to what they should', () {
    for (final (line, want) in const [
      ('x = 2 + 3 * 4', '14'),
      ('x = (2 + 3) * 4', '20'),
      ('x = 2 ^ 3 ^ 2', '512'),
      ('x = -2 ^ 2', '-4'),
      ('x = 7 / 2', '3.5'),
      ('x = 6 / 2', '3'),
      ('x = 7 mod 3', '1'),
      ('x = -7 % 3', '2'),
      ('x = 7 // 2', '3'),
      ('x = 0.1 + 0.2', '0.3'),
      ('x = 3,5 + 1', '4.5'),
      ('x = max(3,5)', '5'),
      ('x = 2 × 3 − 1', '5'),
      ('x = 5²', '25'),
      ('x = round(2.5)', '3'),
      ('x = sqrt(16)', '4'),
      ('x = "a" + 1', 'a1'),
      ("x = 'it' + “s”", 'its'),
      ('x = [1, 2, 3]', '[1, 2, 3]'),
      (r'x = [1, 2, 3]\nx[1] = 9\nx[3] = 4', '[1, 9, 3, 4]'),
      ('x = 1 < 2 < 3', 'true'),
      ('x = not 1 > 2 and 3 = 3', 'true'),
      (r'x = 1\nx++\nx += 3\nx *= 2', '10'),
      ('x := 4', '4'),
      ('x ← 4', '4'),
      ('Set x to 4', '4'),
      (r'x = 4\nAdd 2 to x\nSubtract 1 from x', '5'),
      ('x = 4; x = x + 1', '5'),
      (r'price = 3\nsetze x auf price * 2', '6'),
      (r'pon x en 3\nsumar 2 a x', '5'),
      (r'mettre x à 3\najouter 2 à x', '5'),
      (r'imposta x a 3\naggiungi 2 a x', '5'),
      (r'definir x para 3\nsomar 2 a x', '5'),
      (r'将 x 设为 3\nx 加 2', '5'),
      (r'the total = 3\nx = The  Total', '3'),
    ]) {
      expect(sum(line), want, reason: line);
    }
  });

  test('a sum that cannot be done says so, and is never guessed at', () {
    expect(sum('x = 1 / 0'), 'TROUBLE');
    expect(sum(r'x = 1\nx = y + 1'), 'TROUBLE y');
    expect(sum(r'x = 1\nx = x +'), 'TROUBLE');
    expect(sum(r'x = 1\nx = 2x'), 'TROUBLE');
    // A thousand, or one?
    expect(sum(r'x = 1\nx = 1,000 + 1'), 'TROUBLE');
    expect(sum(r'x = [1]\nx = x[4]'), 'TROUBLE');
    expect(sum('x = "a" * 2'), 'TROUBLE');
    expect(sum('x = 10 ^ 999'), 'TROUBLE');
    expect(sum('x = "a" > 2'), 'TROUBLE');
  });

  test('questions are read in every language', () {
    for (final (asked, yes, no, wants) in const [
      ('Is n > 5?', 'Yes', 'No', true),
      ('n is greater than 5?', 'yes', 'no', true),
      ('Is n at least 8', 'Y', 'N', true),
      ('n = 7', 'True', 'False', false),
      ('Ist n größer als 5?', 'Ja', 'Nein', true),
      ('¿Es n mayor que 5?', 'Sí', 'No', true),
      ('n est supérieur à 5 ?', 'Oui', 'Non', true),
      ('n è maggiore di 5?', 'Sì', 'No', true),
      ('n é maior que 5?', 'Sim', 'Não', true),
      ('n 大于 5？', '是', '否', true),
      ('n > 5 and n < 7?', 'Yes', '', false),
      ('n mod 2 = 0?', 'Yes', '', true),
    ]) {
      final p = read('s: Start\na: n = 8\nq: $asked\ni1: Print "a"\ni2: Print "b"\n'
          's -> a\na -> q\nq -> i1: $yes\nq -> i2: $no')!;
      expect(run(p), wants ? 'a' : 'b', reason: asked);
    }
  });

  test('a question can have an answer on each arrow', () {
    FlowProgram p(String x) => read('a: x = $x\nq: x\ni1: Print "big"\ni2: Print "five"\n'
        'i3: Print "small"\na -> q\nq -> i1: > 5\nq -> i2: 5\nq -> i3: Otherwise')!;
    expect(run(p('9')), 'big');
    expect(run(p('5')), 'five');
    expect(run(p('1')), 'small');
    expect(flowPython(p('1')).code, contains('if x > 5:\n    print("big")\nelif x == 5:'));
    final grade = read('i: Input grade\nq: Grade?\ni1: Print "well done"\ni2: Print "again"\n'
        'i -> q\nq -> i1: A\nq -> i2')!;
    expect(run(grade, ['A']), 'well done');
    expect(run(grade, ['C']), 'again');
  });

  test('what it does not know is left for the person', () {
    final p = read('a: x = 3\nb: Make some tea\nq: Is it raining?\nc: x = x + 1\nd: x = x - 1\n'
        'i: Print x\na -> b\nb -> q\nq -> c: Yes\nq -> d: No\nc -> i\nd -> i')!;
    expect(run(p), 'ASKS');
    expect(flowPython(p).code, '''
x = 3
# Make some tea
answer = input("Is it raining? (Yes/No) ")
if answer == "Yes":
    x += 1
else:
    x -= 1
print(x)''');
  });

  test('a flowchart that is only words is not run', () {
    for (final s in [
      'a: Make tea\nq: Is it hot?\nb: Show the report\nc: Get 2 cups\na -> q\nq -> b: Yes\nq -> c: No',
      'a: Enter the building\nq: More than 5 people?\nb: Print badges\nc: Go in\na -> q\nq -> b: Yes\nq -> c: No',
      'a: Revenue = price x volume\nb: E = mc²\na -> b',
      'a: Read chapter 3\nb: Write "Hello"\na -> b',
      'a: Phase 1 - plan\nb: Phase 2 - build\na -> b',
    ]) {
      expect(read(s), isNull, reason: s);
    }
  });

  test('a loop that never ends is stopped, and can be gone on with', () {
    final p = read('a: x = 0\nb: x = x + 1\na -> b\nb -> b')!;
    final to = DiagramWalk.from('p', p.start, p).onward(p);
    expect(to.more, isTrue);
    expect(to.walk.state!.vars['x'], 10000.0);
    expect(to.walk.onward(p).walk.state!.vars['x'], 20000.0);
  });

  test('going back asks again', () {
    final p = read(_total)!;
    var walk = DiagramWalk.from('p', p.start, p).onward(p).walk;
    expect(walk.at, 'i');
    walk = walk.told(p, '3');
    expect(walk.at, 'a');
    expect(walk.state!.vars, {'n': 3.0, 'total': 0.0, 'i': 1.0});
    walk = walk.back!;
    expect(walk.state!.vars, isEmpty);
    expect(p.waitsFor(walk.at, walk.state!)!.name, 'n');
  });

  test('odd words do not throw or take long', () {
    final r = Random(5);
    final bits = ['x', '=', '+', '(', ')', '[', ']', '"', '“', '”', ',', '3', '.5', 'not', 'and', //
        'Input', 'Print', 'Set', 'to', ' ', '\n', '?', 'is', '**', '_', '`', '>', '设', '\\', ';', '^', '-'];
    final clock = Stopwatch()..start();
    for (var i = 0; i < 4000; i++) {
      final s = [for (var k = r.nextInt(14); k >= 0; k--) bits[r.nextInt(bits.length)]].join(r.nextBool() ? ' ' : '');
      final blocks = [
        _shape('a', 'x = 1'), _shape('b', s), _shape('q', s), _shape('c', s), //
        ...chart('a -> b\nb -> q\nq -> a: Yes\nq -> c: $i'),
      ];
      final p = FlowProgram.of(blocks, 'a')!;
      run(p, ['1', 'two'], 50);
      flowPython(p);
    }
    for (final s in ['x = ${'(' * 9000}', 'x = ${'-' * 9000}1', 'x = ${'1+' * 9000}1', 'Input ${'a ' * 9000}', 'a' * 50000, 'set ${'x ' * 5000}']) {
      FlowProgram.of([_shape('a', 'x = 1'), _shape('b', s), ...chart('a -> b')], 'a');
    }
    expect(clock.elapsed, lessThan(const Duration(seconds: 20)));
  });

  test('Python does the same as Openote, whatever the arrows do', () async {
    try {
      if ((await Process.run('python3', ['--version'])).exitCode != 0) throw const FormatException();
    } catch (_) {
      return markTestSkipped('no Python here');
    }
    final r = Random(11);
    final all = <Map<String, String>>[];
    for (var k = 0; k < 400; k++) {
      final n = 3 + r.nextInt(9);
      int to(int i) => r.nextInt(4) == 0 ? r.nextInt(n) : min(n - 1, i + 1 + r.nextInt(3));
      final asks = {for (var i = 0; i < n - 1; i++) if (r.nextInt(5) < 2) i};
      String id(int i) => i == n - 1 ? 'i$i' : asks.contains(i) ? 'q$i' : 'n$i';
      final out = StringBuffer('s: Start\nz: a = 0\\nb = 0\ns -> z\nz -> ${id(0)}\n');
      for (var i = 0; i < n; i++) {
        if (i == n - 1) {
          out.writeln('${id(i)}: Print a, b');
        } else if (asks.contains(i)) {
          out
            ..writeln('${id(i)}: ${['a', 'b'][r.nextInt(2)]} ${['<', '>', '<=', '=='][r.nextInt(4)]} ${r.nextInt(6)}?')
            ..writeln('${id(i)} -> ${id(to(i))}: Yes')
            ..writeln('${id(i)} -> ${id(to(i))}: No');
        } else {
          out
            ..writeln('${id(i)}: ${['a = a + 1', 'b = b + a', 'a = a + 2', r'b = b + 1\nPrint b', 'Print a'][r.nextInt(5)]}')
            ..writeln('${id(i)} -> ${id(to(i))}');
        }
      }
      final p = read('$out')!;
      final want = run(p, const [], 3000);
      if (want == 'LONG') continue;
      all.add({'code': flowPython(p).code, 'want': want, 'chart': '$out'});
    }
    final dir = Directory.systemTemp.createTempSync('onote_python_');
    addTearDown(() => dir.deleteSync(recursive: true));
    File('${dir.path}/all.json').writeAsStringSync(jsonEncode(all));
    File('${dir.path}/go.py').writeAsStringSync('''
import contextlib, io, json, sys
for c in json.load(open(sys.argv[1], encoding="utf-8")):
    out = io.StringIO()
    try:
        with contextlib.redirect_stdout(out):
            exec(compile(c["code"], "chart", "exec"), {})
        got = out.getvalue().strip()
    except Exception as e:
        got = repr(e)
    if got != c["want"]:
        print(c["chart"], c["code"], "WANTED", c["want"], "GOT", got, sep="\\n")
        break
''');
    final did = await Process.run('python3', ['-I', '${dir.path}/go.py', '${dir.path}/all.json']);
    expect('${did.stdout}${did.stderr}', isEmpty);
    expect(all.length, greaterThan(250));
  });
}
