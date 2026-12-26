/// The longest way through some work, which is how soon all of it can be done.
library;

import 'dart:math' as math;

import 'flowchart.dart';
import 'models.dart';
import 'page_stats.dart' show plainTextOf;

final _number = RegExp(r'\d+(?:[.,]\d+)?');

double? _in(String words) {
  final m = _number.allMatches(words).lastOrNull;
  return m == null ? null : double.parse(m.group(0)!.replaceAll(',', '.'));
}

/// How long the work [b] is says it takes: the number on an arrow, or in a
/// shape the one under its name, as its name can have a number in it.
double? timeOf(Block b) {
  final t = plainTextOf('${b.content['text'] ?? ''}').trim();
  if (b.type == BlockType.connector) return _in(t);
  final lines = t.split('\n');
  if (lines.length > 1) return _in(lines.skip(1).join('\n'));
  return _in(RegExp(r'\(([^)]*)\)\s*$').firstMatch(t)?.group(1) ?? '');
}

/// The ids of the shapes and arrows of [diagram] that nothing can be late on
/// without all of it being late. Null when it does not say how long anything
/// takes, or goes round in a circle: then there is nothing to work out.
Set<String>? criticalPath(List<Block> diagram) {
  final shapes = {
    for (final b in diagram) if (b.type == BlockType.shape) b.id: b
  };
  final arrows = [
    for (final c in diagram)
      if (c.type == BlockType.connector &&
          shapes.containsKey(flowFrom(c).id) &&
          shapes.containsKey(flowTo(c).id) &&
          flowFrom(c).id != flowTo(c).id)
        c
  ];
  final along = {for (final c in arrows) c.id: timeOf(c)};
  // Written on the arrows or in the shapes, never both: then a number in a
  // shape is only what it is called.
  final onArrows = along.values.any((v) => v != null);
  final at = {
    for (final b in shapes.values) b.id: onArrows ? 0.0 : timeOf(b) ?? 0.0
  };
  if (arrows.isEmpty || !onArrows && at.values.every((v) => v == 0)) return null;
  final out = <String, List<Block>>{}, left = {for (final id in shapes.keys) id: 0};
  for (final c in arrows) {
    (out[flowFrom(c).id!] ??= []).add(c);
    left[flowTo(c).id!] = left[flowTo(c).id!]! + 1;
  }
  final order = [for (final e in left.entries) if (e.value == 0) e.key];
  // The soonest each can start.
  final soon = {for (final id in shapes.keys) id: 0.0};
  double after(Block c) =>
      soon[flowFrom(c).id!]! + at[flowFrom(c).id!]! + (along[c.id] ?? 0);
  for (var i = 0; i < order.length; i++) {
    for (final c in out[order[i]] ?? const <Block>[]) {
      final to = flowTo(c).id!;
      soon[to] = math.max(soon[to]!, after(c));
      left[to] = left[to]! - 1;
      if (left[to] == 0) order.add(to);
    }
  }
  if (order.length < shapes.length) return null;
  final all = [for (final id in order) soon[id]! + at[id]!].reduce(math.max);
  // And the latest, with all of it still done by then.
  final late = <String, double>{};
  for (final id in order.reversed) {
    late[id] = [
      all - at[id]!,
      for (final c in out[id] ?? const <Block>[])
        late[flowTo(c).id!]! - (along[c.id] ?? 0) - at[id]!,
    ].reduce(math.min);
  }
  bool tight(double a, double b) => (a - b).abs() < 1e-6;
  final joined = {for (final c in arrows) ...[flowFrom(c).id, flowTo(c).id]};
  return {
    for (final id in order)
      if (joined.contains(id) && tight(soon[id]!, late[id]!)) id,
    for (final c in arrows)
      if (tight(soon[flowFrom(c).id!]!, late[flowFrom(c).id!]!) &&
          tight(after(c), late[flowTo(c).id!]!))
        c.id,
  };
}
