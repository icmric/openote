/// Working out a diagram of logic gates: what every wire carries when some of
/// what goes in is on.
library;

import 'flow_parts.dart';
import 'flowchart.dart';
import 'models.dart';

/// A logic diagram as wires from one thing to the next.
class LogicRun {
  LogicRun._(this._part, this.wires, this.inputs, this.outputs);

  /// [diagram] read as gates and what is wired to them. Null without a gate, or
  /// with nothing going in.
  static LogicRun? of(List<Block> diagram) {
    final part = <String, FlowPart?>{
      for (final b in diagram)
        if (b.type == BlockType.shape) b.id: FlowPart.of(b)
    };
    if (!part.values.any(isGate)) return null;
    // Which way out of a gate an end is on. Null for anything else, which has
    // no ways in and out of its own.
    bool? out(FlowEnd e, bool first) {
      if (!isGate(part[e.id])) return null;
      if (e.on case final on?) return on.dx > .6;
      return switch (e.side) {
        FlowSide.right => true,
        FlowSide.left => false,
        _ => first,
      };
    }

    final wires = <({String arrow, String from, String to})>[];
    for (final c in diagram) {
      if (c.type != BlockType.connector) continue;
      final a = flowFrom(c), b = flowTo(c);
      if (!part.containsKey(a.id) || !part.containsKey(b.id) || a.id == b.id) {
        continue;
      }
      final oa = out(a, true), ob = out(b, false);
      // Two ways out, or two ways in, are joined to nothing that can be known.
      if (oa != null && oa == ob) continue;
      wires.add((oa ?? !(ob ?? false))
          ? (arrow: c.id, from: a.id!, to: b.id!)
          : (arrow: c.id, from: b.id!, to: a.id!));
    }
    final to = {for (final w in wires) w.to}, from = {for (final w in wires) w.from};
    List<String> plain(bool Function(String) of) => [
          for (final b in diagram)
            if (part.containsKey(b.id) && !isGate(part[b.id]) && of(b.id)) b.id
        ]..sort((a, b) {
            final p = diagram.firstWhere((x) => x.id == a);
            final q = diagram.firstWhere((x) => x.id == b);
            return p.y != q.y ? p.y.compareTo(q.y) : p.x.compareTo(q.x);
          });
    final ins = plain((id) => from.contains(id) && !to.contains(id));
    return ins.isEmpty
        ? null
        : LogicRun._(part, wires, ins,
            plain((id) => to.contains(id) && !from.contains(id)));
  }

  static bool isGate(FlowPart? p) => switch (p) {
        FlowPart.and ||
        FlowPart.or ||
        FlowPart.not ||
        FlowPart.nand ||
        FlowPart.nor ||
        FlowPart.xor ||
        FlowPart.xnor =>
          true,
        _ => false,
      };

  final Map<String, FlowPart?> _part;

  /// From the thing that says to the thing that is told.
  final List<({String arrow, String from, String to})> wires;

  /// What can be turned on and off, and where the answer is, from the top.
  final List<String> inputs, outputs;

  /// What everything is while [on] are on: null where that cannot be known, as
  /// for a gate with nothing in one of its ways in. [was] is what it all was
  /// before, which a circuit that goes back into itself remembers.
  Map<String, bool?> solve(Set<String> on, [Map<String, bool?> was = const {}]) {
    final at = <String, bool?>{
      for (final id in _part.keys)
        id: inputs.contains(id) ? on.contains(id) : was[id]
    };
    // Each round reaches one gate further. One that never settles is left as it
    // was when it had had long enough to.
    for (var n = 0; n < _part.length * 2 + 2; n++) {
      var moved = false;
      for (final id in _part.keys) {
        if (inputs.contains(id)) continue;
        final into = [for (final w in wires) if (w.to == id) at[w.from]];
        final now = _of(_part[id], into);
        if (now != at[id]) {
          at[id] = now;
          moved = true;
        }
      }
      if (!moved) break;
    }
    return at;
  }

  static bool? _of(FlowPart? part, List<bool?> into) {
    bool? any() => into.contains(true)
        ? true
        : into.isEmpty || into.contains(null) || isGate(part) && into.length < 2
            ? null
            : false;
    bool? all() => into.contains(false)
        ? false
        : into.contains(null) || into.length < 2
            ? null
            : true;
    bool? odd() => into.contains(null) || into.length < 2
        ? null
        : into.where((v) => v!).length.isOdd;
    bool? not(bool? v) => v == null ? null : !v;
    return switch (part) {
      FlowPart.and => all(),
      FlowPart.nand => not(all()),
      FlowPart.or => any(),
      FlowPart.nor => not(any()),
      FlowPart.xor => odd(),
      FlowPart.xnor => not(odd()),
      FlowPart.not => into.isEmpty ? null : not(_some(into)),
      _ => into.isEmpty ? null : _some(into),
    };
  }

  /// On if any that comes in is.
  static bool? _some(List<bool?> into) => into.contains(true)
      ? true
      : into.contains(null)
          ? null
          : false;

  /// The answers for every way the inputs can be, in the order they are counted
  /// in. Null when that is more than anybody would read.
  List<({List<bool> into, List<bool?> out})>? get table {
    if (inputs.length > 4 || outputs.isEmpty) return null;
    return [
      for (var n = 0; n < 1 << inputs.length; n++)
        () {
          final into = [
            for (var i = 0; i < inputs.length; i++)
              n >> (inputs.length - 1 - i) & 1 == 1
          ];
          final at = solve({
            for (final (i, v) in into.indexed) if (v) inputs[i],
          });
          return (into: into, out: [for (final o in outputs) at[o]]);
        }(),
    ];
  }
}

/// A logic diagram being played with.
class LogicPlay {
  const LogicPlay(this.page, this.start, this.on, this.values);
  final String page;

  /// Something in the diagram, to find it by.
  final String start;
  final Set<String> on;
  final Map<String, bool?> values;

  LogicPlay turned(LogicRun run, Set<String> on) =>
      LogicPlay(page, start, on, run.solve(on, values));
}
