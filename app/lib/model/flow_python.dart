/// A flowchart as Python: what somebody would have written by hand, with its
/// loops as loops and its questions as `if`.
///
/// Arrows can go anywhere, and Python has no way to jump. A chart whose arrows
/// cross in and out of its loops is written as one loop that keeps the number
/// of the step it is at, which says the same.
library;

import 'flow_code.dart';

/// The code of a chart, and which lines of it each shape is.
typedef FlowPython = ({String code, Map<String, List<int>> lines});

FlowPython flowPython(FlowProgram p) {
  final w = _Writer(p);
  List<_Line> body;
  try {
    body = w.structured();
  } on _Tangled {
    body = w.stepped();
  }
  final top = w.top();
  final lines = <String, List<int>>{};
  final out = [...top];
  for (final l in body) {
    if (l.of != null) (lines[l.of!] ??= []).add(out.length);
    out.add('${'    ' * l.deep}${l.text}');
  }
  return (code: out.join('\n'), lines: lines);
}

class _Tangled implements Exception {
  const _Tangled();
}

class _Line {
  const _Line(this.deep, this.text, [this.of]);
  final int deep;
  final String text;
  final String? of;
  _Line get inner => _Line(deep + 1, text, of);
}

/// Where the chart is over.
const _end = '';

/// Past the end, the start of the loop round this and the way out of it.
const _out = '#';

const _taken = {
  'False', 'None', 'True', 'and', 'as', 'assert', 'async', 'await', 'break', //
  'class', 'continue', 'def', 'del', 'elif', 'else', 'except', 'finally',
  'for', 'from', 'global', 'if', 'import', 'in', 'is', 'lambda', 'nonlocal',
  'not', 'or', 'pass', 'raise', 'return', 'try', 'while', 'with', 'yield',
  'print', 'input', 'int', 'float', 'str', 'len', 'min', 'max', 'abs', 'math',
  'random', 'read', 'answer', 'step',
};

class _Writer {
  _Writer(this.p) {
    for (final part in p.parts.values) {
      next[part.id] = part.ways.isEmpty ? [_end] : [for (final w in part.ways) w.to.id];
      for (final d in part.does) {
        final n = switch (d) { FlowSet(:final name) || FlowAsk(:final name) => name, _ => null };
        if (n != null) _name(n);
      }
    }
    _judge();
  }

  final FlowProgram p;
  final next = <String, List<String>>{};
  final names = <String, String>{};

  /// Names that only ever hold words.
  final wordy = <String>{};
  bool reads = false, maths = false, dice = false;
  int written = 0;

  /// How much has been looked at. A big chart is not worth the wait.
  int looked = 0;

  String _name(String said) {
    final k = flowName(said);
    if (names[k] case final n?) return n;
    var n = said.trim().replaceAll(RegExp(r'\s+'), '_');
    final had = {..._taken, ...names.values};
    if (had.contains(n)) n = '${n}_';
    while (had.contains(n)) {
      n = '${n}2';
    }
    return names[k] = n;
  }

  void _judge() {
    final sets = <String, List<FlowSum?>>{};
    for (final part in p.parts.values) {
      for (final d in part.does) {
        if (d is FlowSet) (sets[flowName(d.name)] ??= []).add(d.at == null ? d.to : null);
        if (d is FlowAsk) (sets[flowName(d.name)] ??= []).add(null);
      }
    }
    for (var more = true; more;) {
      more = false;
      for (final MapEntry(key: n, value: of) in sets.entries) {
        if (!wordy.contains(n) && of.every((e) => e != null && _isWords(e))) {
          wordy.add(n);
          more = true;
        }
      }
    }
  }

  bool _isWords(FlowSum e) => switch (e) {
        FlowIs(:final of) => of is String,
        FlowVar(:final name) => wordy.contains(flowName(name)),
        FlowTwo(op: '+', :final a, :final b) => _isWords(a) || _isWords(b),
        FlowCall(:final name) => name == 'str',
        _ => false,
      };

  List<String> top() => [
        if (maths) 'import math',
        if (dice) 'import random',
        if (maths || dice) '',
        if (reads) ...[
          'def read(asked):',
          '    typed = input(asked + " ").strip()',
          '    for kind in (int, float):',
          '        try:',
          '            return kind(typed)',
          '        except ValueError:',
          '            pass',
          '    return typed',
          '',
        ],
      ];

  // ── Sums ──

  static String quoted(String s) => '"${s.replaceAll(r'\', r'\\').replaceAll('"', r'\"').replaceAll('\n', r'\n').replaceAll('\r', '').replaceAll('\t', r'\t')}"';

  static int _hold(FlowSum e) => switch (e) {
        FlowTwo(:final op) => switch (op) {
            'or' => 1,
            'and' => 2,
            '==' || '!=' || '<' || '>' || '<=' || '>=' => 4,
            '+' || '-' => 5,
            '^' => 8,
            _ => 6,
          },
        FlowOne(op: 'not') => 3,
        FlowOne() => 7,
        FlowIs(:final of) => of is double && of < 0 ? 7 : 9,
        _ => 9,
      };

  String sum(FlowSum e, [int least = 0]) {
    final s = _sum(e);
    return _hold(e) < least ? '($s)' : s;
  }

  String _words(FlowSum e) => _isWords(e) ? sum(e, 5) : 'str(${sum(e)})';

  String _sum(FlowSum e) {
    switch (e) {
      case FlowIs(:final of):
        return switch (of) {
          final String s => quoted(s),
          final bool b => b ? 'True' : 'False',
          _ => flowText(of),
        };
      case FlowVar(:final name):
        return _name(name);
      case FlowList(:final of):
        return '[${of.map(sum).join(', ')}]';
      case FlowAt(:final list, :final at):
        return '${sum(list, 9)}[${sum(at)}]';
      case FlowOne(:final op, :final of):
        return op == 'not' ? 'not ${sum(of, 3)}' : '-${sum(of, 7)}';
      case FlowTwo(op: '+', :final a, :final b) when _isWords(e):
        return '${_words(a)} + ${_isWords(b) ? sum(b, 6) : _words(b)}';
      case FlowTwo(:final op, :final a, :final b):
        final h = _hold(e);
        final sign = switch (op) { '^' => '**', 'div' => '//', _ => op };
        final right = op == '^';
        // One comparison after another means both of them to Python.
        final each = h == 4 || right;
        return '${sum(a, each ? h + 1 : h)} $sign ${sum(b, right ? 7 : h + 1)}';
      case FlowCall(:final name, :final of):
        final all = of.map(sum).join(', ');
        switch (name) {
          case 'sqrt' || 'floor' || 'ceil':
            maths = true;
            return 'math.$name($all)';
          case 'round':
            maths = true;
            return 'math.floor(${sum(of.single, 5)} + 0.5)';
          case 'random':
            dice = true;
            return of.isEmpty
                ? 'random.random()'
                : 'random.randint(${of.length == 1 ? '1, ' : ''}$all)';
          default:
            return '$name($all)';
        }
    }
  }

  static FlowSum _not(FlowSum e) => switch (e) {
        FlowOne(op: 'not', :final of) => of,
        FlowTwo(:final op, :final a, :final b)
            when const {'==', '!=', '<', '>', '<=', '>='}.contains(op) =>
          FlowTwo(
              const {'==': '!=', '!=': '==', '<': '>=', '>': '<=', '<=': '>', '>=': '<'}[op]!,
              a, b),
        _ => FlowOne('not', e),
      };

  // ── Steps ──

  List<String> _does(CodePart part) => [
        if (part.does.isEmpty && part.ways.length < 2 && part.words.isNotEmpty)
          for (final l in part.words.split('\n')) '# $l',
        for (final d in part.does)
          ...switch (d) {
            FlowSet(:final name, :final at?, :final to) =>
              ['${_name(name)}[${sum(at)}] = ${sum(to)}'],
            // x = x + 1
            FlowSet(:final name, to: FlowTwo(:final op, a: FlowVar(name: final was), :final b))
                when flowName(was) == flowName(name) &&
                    const {'+', '-', '*', '/'}.contains(op) &&
                    (op != '+' || !wordy.contains(flowName(name))) =>
              ['${_name(name)} $op= ${sum(b)}'],
            FlowSet(:final name, :final to) => ['${_name(name)} = ${sum(to)}'],
            FlowAsk(:final name, :final asked) => [_ask(name, asked)],
            FlowSay(:final of) => ['print(${of.map(sum).join(', ')})'],
            FlowNote(:final words) => ['# $words'],
          },
      ];

  String _ask(String name, String? asked) {
    reads = true;
    return '${_name(name)} = read(${quoted(asked ?? name)})';
  }

  /// When each way on from [part] is taken, the one for all else last with
  /// none. [first] is what has to be asked before that is known.
  ({List<String> first, List<(FlowSum?, String)> on}) _ways(CodePart part) {
    final to = next[part.id]!;
    final asks = part.asks, when = part.when;
    if (to.length == 1) return (first: const [], on: [(null, to.single)]);
    if (asks == null || when == null) {
      final said = [
        for (final (i, w) in part.ways.indexed)
          _wordsOn(w.arrow.content['text'], w.to.content['text'], i)
      ];
      final what = [
        part.words.replaceAll('\n', ' '),
        '(${said.join('/')})',
      ].where((s) => s.isNotEmpty).join(' ');
      return (
        first: ['answer = input(${quoted('$what ')})'],
        on: [
          for (final (i, s) in said.indexed)
            (i == said.length - 1 ? null : FlowTwo('==', const FlowVar('\u0000answer'), FlowIs(s)), to[i])
        ],
      );
    }
    final on = <(FlowSum?, String)>[];
    String? other;
    for (final (i, w) in when.indexed) {
      switch (w) {
        case FlowElse():
          other = to[i];
        case FlowIf(:final yes):
          on.add((yes ? asks : _not(asks), to[i]));
        case FlowCase(:final op, :final to):
          on.add((FlowTwo(op, asks, to), next[part.id]![i]));
      }
    }
    // Yes and no are all there is.
    if (on.length == 2 && when.every((w) => w is FlowIf)) {
      if (when.first case FlowIf(yes: false)) on.add(on.removeAt(0));
      on[1] = (null, on[1].$2);
    } else if (other != null) {
      on.add((null, other));
    }
    return (first: const [], on: on);
  }

  static String _wordsOn(Object? arrow, Object? to, int i) {
    for (final t in [arrow, to]) {
      final s = '${t ?? ''}'.trim().split('\n').first.replaceAll(RegExp(r'[*`]'), '');
      if (s.isNotEmpty) return s;
    }
    return '${i + 1}';
  }

  // ── Loops and questions ──

  List<_Line> structured() {
    names['\u0000answer'] = 'answer';
    return _from(p.start, null, null, null, const {}, true);
  }

  /// What can be got to from [n] without going past [stops].
  Set<String> _reach(String n, Set<String> stops) {
    final seen = <String>{};
    final todo = [n];
    while (todo.isNotEmpty) {
      final x = todo.removeLast();
      if (x == _end || !seen.add(x)) continue;
      if (++looked > 400000) throw const _Tangled();
      todo.addAll([for (final m in next[x]!) if (!stops.contains(m)) m]);
    }
    return seen;
  }

  /// What every way on from [n] comes to, the nearest first, up to [stops].
  List<String> _after(String n, Set<String> to) {
    final stops = to.difference(const {_end});
    final all = _reach(n, stops);
    // Only what gets to an end counts: a loop with no way out comes to nothing.
    final before = <String, Set<String>>{};
    for (final x in all) {
      for (final m in next[x]!) {
        (before[stops.contains(m) ? _out + m : m] ??= {}).add(x);
      }
    }
    final ends = {
      _end,
      for (final s in stops) _out + s,
    }.where(before.containsKey).toList();
    final gets = <String>{};
    final todo = [...ends];
    while (todo.isNotEmpty) {
      for (final x in before[todo.removeLast()] ?? const <String>{}) {
        if (gets.add(x)) todo.add(x);
      }
    }
    if (!gets.contains(n)) return const [];
    // On all ways: without it, no end is got to.
    bool all_(String at) {
      if (at == n) return false;
      final seen = <String>{};
      final todo = [n];
      while (todo.isNotEmpty) {
        final x = todo.removeLast();
        if (!seen.add(x)) continue;
        if (++looked > 400000) throw const _Tangled();
        for (final m in next[x]!) {
          final k = stops.contains(m) ? _out + m : m;
          if (k == at) continue;
          if (ends.contains(k)) return false;
          todo.add(m);
        }
      }
      return true;
    }

    final on = [for (final x in [...gets, ...ends]) if (all_(x)) x];
    // The nearest is got to without any of the others.
    int past(String at) {
      if (ends.contains(at)) return 1 << 30;
      final from = _reach(at, stops);
      return on.length - on.where(from.contains).length;
    }

    on.sort((a, b) => past(a).compareTo(past(b)));
    return on;
  }

  List<_Line> _from(String start, String? stop, String? head, String? exit,
      Set<String> open, bool tail, [int deep = 0, bool entering = false]) {
    if (deep > 40) throw const _Tangled();
    final out = <_Line>[];
    var n = start;
    void add(int by, String text, [String? of]) {
      if (++written > 40 + p.parts.length * 6) throw const _Tangled();
      out.add(_Line(by, text, of));
    }

    // The first thing in a loop is where it begins, and is not back there yet.
    var fresh = entering;
    while (true) {
      if (!fresh) {
        if (n == stop) return out;
        if (n == head) {
          if (!tail) add(0, 'continue');
          return out;
        }
        if (n == exit) {
          add(0, 'break');
          return out;
        }
        if (n == _end) {
          // Nothing comes after, unless there is a loop to get out of.
          if (head != null) throw const _Tangled();
          return out;
        }
        if (open.contains(n)) throw const _Tangled();
        final stops = {if (head != null) head, if (exit != null) exit};
        if (next[n]!.any((m) =>
            !stops.contains(m) && m != _end && _reach(m, stops).contains(n))) {
          final e = _loop(n, stop, head, exit, open, deep, add);
          if (e == null) return out;
          n = e;
          continue;
        }
      }
      fresh = false;

      final part = p.parts[n]!;
      for (final s in _does(part)) {
        add(0, s, n);
      }
      final (:first, :on) = _ways(part);
      for (final s in first) {
        add(0, s, n);
      }
      if (on.length == 1 && on.single.$1 == null) {
        n = on.single.$2;
        continue;
      }
      final stops = {if (head != null) head, if (exit != null) exit};
      var m = _after(n, stops).firstOrNull;
      if (m != null && m.startsWith(_out)) m = m.substring(1);
      // To the end of the loop, or of it all, is not somewhere to go on from.
      if (m == _end || m == head || m == exit) m = null;
      final last = tail && m == null;
      final arms = [
        for (final (if_, to) in on)
          (if_, _from(to, m ?? stop, head, exit, open, last, deep + 1))
      ];
      _arms(n, arms, add);
      if (m == null) return out;
      n = m;
    }
  }

  void _arms(String n, List<(FlowSum?, List<_Line>)> arms,
      void Function(int, String, [String?]) add) {
    void body(List<_Line> of, int by) {
      for (final l in of) {
        add(l.deep + by, l.text, l.of);
      }
    }

    bool leaves(List<_Line> of) =>
        of.isNotEmpty && of.last.deep == 0 && (of.last.text == 'break' || of.last.text == 'continue');
    var all = arms;
    if (all.length == 2 && all[1].$1 == null) {
      final (if_, yes) = all[0];
      final no = all[1].$2;
      // The short way out goes first, and what goes on needs no else.
      if (yes.isEmpty && no.isEmpty) return;
      if (yes.isEmpty || !leaves(yes) && leaves(no) && no.length == 1) {
        all = [(_not(if_!), no), (null, yes)];
      }
    }
    if (all.every((a) => a.$2.isEmpty)) return;
    for (final (i, (if_, of)) in all.indexed) {
      if (if_ == null) {
        if (of.isEmpty) return;
        if (all.length == 2 && leaves(all[0].$2)) {
          body(of, 0);
          return;
        }
        final first = of.where((l) => l.deep == 0);
        if (i > 0 && first.first.text.startsWith('if ') &&
            first.skip(1).every((l) => l.text.startsWith('elif ') || l.text == 'else:')) {
          add(0, 'el${of.first.text}', of.first.of);
          body(of.sublist(1), 0);
          return;
        }
        add(0, 'else:', n);
      } else {
        add(0, '${i == 0 ? 'if' : 'elif'} ${sum(if_)}:', n);
      }
      body(of, 1);
      if (_idle(of)) add(1, 'pass');
    }
  }

  /// Python needs something to do in there, and a comment is not that.
  static bool _idle(List<_Line> of) => of.every((l) => l.text.startsWith('#'));

  /// A loop that begins at [h]. Where it goes on after, or null when it does
  /// not.
  String? _loop(String h, String? stop, String? head, String? exit, Set<String> open, int deep,
      void Function(int, String, [String?]) add) {
    final stops = {if (head != null) head, if (exit != null) exit};
    final all = _reach(h, stops);
    final inside = {
      for (final x in all) if (x == h || _reach(x, stops).contains(h)) x
    };
    // Where the ways before it meet is in the middle of it.
    if (stop != head && inside.contains(stop)) throw const _Tangled();
    String? e;
    for (final x in _after(h, stops)) {
      if (inside.contains(x)) continue;
      e = x;
      break;
    }
    final leaves = inside.any((x) => next[x]!.any((m) => !inside.contains(m)));
    if (e == null && leaves) throw const _Tangled();
    if (e != null && e.startsWith(_out)) e = e.substring(1);

    final part = p.parts[h]!;
    final (:first, :on) = _ways(part);
    // Asked before every time round: a while.
    if (part.does.isEmpty && first.isEmpty && on.length == 2 && on[1].$1 == null) {
      final (if_, yes) = on[0];
      final no = on[1].$2;
      final goesIn = yes != e && no == e ? yes : no != e && yes == e ? no : null;
      if (goesIn != null) {
        add(0, 'while ${sum(goesIn == yes ? if_! : _not(if_!))}:', h);
        final body = goesIn == h
            ? const <_Line>[]
            : _from(goesIn, null, h, e, {...open, h}, true, deep + 1);
        for (final l in body) {
          add(l.deep + 1, l.text, l.of);
        }
        if (_idle(body)) add(1, 'pass');
        return e;
      }
    }
    add(0, 'while True:', h);
    final body = _from(h, null, h, e, {...open, h}, true, deep + 1, true);
    for (final l in body) {
      add(l.deep + 1, l.text, l.of);
    }
    if (_idle(body)) add(1, 'pass');
    return e;
  }

  // ── Whatever the arrows do ──

  List<_Line> stepped() {
    final ids = p.parts.keys.toList();
    int number(String id) => id == _end ? 0 : ids.indexOf(id) + 1;
    names['\u0000answer'] = 'answer';
    final out = <_Line>[
      _Line(0, 'step = ${number(p.start)}'),
      const _Line(0, 'while step:'),
    ];
    for (final (i, id) in ids.indexed) {
      out.add(_Line(1, '${i == 0 ? 'if' : 'elif'} step == ${i + 1}:'));
      final part = p.parts[id]!;
      final (:first, :on) = _ways(part);
      for (final s in [..._does(part), ...first]) {
        out.add(_Line(2, s, id));
      }
      if (on.length == 1 && on.single.$1 == null) {
        out.add(_Line(2, 'step = ${number(on.single.$2)}'));
        continue;
      }
      for (final (j, (if_, to)) in on.indexed) {
        out
          ..add(_Line(2, if_ == null ? 'else:' : '${j == 0 ? 'if' : 'elif'} ${sum(if_)}:', id))
          ..add(_Line(3, 'step = ${number(to)}'));
      }
      if (on.last.$1 != null) {
        out
          ..add(const _Line(2, 'else:'))
          ..add(const _Line(3, 'step = 0'));
      }
    }
    return out;
  }
}
