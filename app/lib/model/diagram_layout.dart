/// Where a diagram's shapes go when Openote lines them up: what Tidy does, how
/// a new diagram arrives, and what a list, a file or an AI helper that says
/// only what joins what is drawn with.
///
/// Pure arithmetic over sizes and joins. The same shapes and arrows always
/// give the same picture, so two devices that tidy the same diagram agree.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart' show EdgeInsets, Offset, Rect, Size;

/// The way a diagram is laid out. [name] is what a file says (`layout` on a
/// shape); never change one once released.
enum DiagramLayout {
  /// Layers, first at the top: a flowchart, an org chart, a tree.
  down,

  /// Layers, first at the bottom: what the arrows point at is over it.
  up,

  /// Layers, first at the left.
  right,

  /// Layers, first at the right.
  left,

  /// One in the middle, with branches out of both sides.
  mind,

  /// Round a circle, in the order the arrows go.
  ring;

  static DiagramLayout? of(Object? wire) => values.asNameMap()[wire];
}

/// Between two shapes in one layer, and between two layers.
const double _kBeside = 36, _kLayer = 56;

/// The centre of every shape in [sizes], for the joins [edges] (from, to).
///
/// [sizes] is in reading order, which decides what the joins leave open. A
/// join to something that is not there is passed over. The result starts at
/// the origin. [labels] is how big the words on a join are, which it is given
/// room for.
Map<String, Offset> layOutDiagram(Map<String, Size> sizes,
    List<(String, String)> edges, DiagramLayout how,
    {Map<(String, String), Size> labels = const {}}) {
  if (sizes.isEmpty) return const {};
  final joins = [
    for (final (a, b) in {...edges})
      if (a != b && sizes.containsKey(a) && sizes.containsKey(b)) (a, b)
  ];
  final out = <String, Offset>{};
  var past = 0.0;
  // What is joined to nothing goes beside, across the way the rest runs.
  final stack = how == DiagramLayout.right || how == DiagramLayout.left;
  for (final part in _parts(sizes.keys, joins)) {
    final mine = {for (final id in part) id: sizes[id]!};
    final own = [for (final j in joins) if (mine.containsKey(j.$1)) j];
    final at = switch (how) {
      DiagramLayout.down => _layers(mine, own, labels, down: true),
      DiagramLayout.right => _layers(mine, own, labels, down: false),
      DiagramLayout.up => {
          for (final e in _layers(mine, own, labels, down: true).entries)
            e.key: Offset(e.value.dx, -e.value.dy)
        },
      DiagramLayout.left => {
          for (final e in _layers(mine, own, labels, down: false).entries)
            e.key: Offset(-e.value.dx, e.value.dy)
        },
      DiagramLayout.mind => _mind(mine, own),
      DiagramLayout.ring => _ring(mine, own),
    };
    final box = _bounds(mine, at);
    final by = stack
        ? Offset(-box.left, past - box.top)
        : Offset(past - box.left, -box.top);
    for (final e in at.entries) {
      out[e.key] = e.value + by;
    }
    past += stack ? box.height + _kBeside : box.width + _kLayer;
  }
  return out;
}

/// Round what is in a frame, with more at the top for its name.
const kFrameRoom = EdgeInsets.fromLTRB(20, 44, 20, 20);

/// [layOutDiagram] with frames: [within] says which frame each shape, or
/// frame, is in. What is in one is lined up by itself and then stands among
/// the others as one thing, so nothing ends up in a frame it is not in. A
/// frame comes out as big as it has to be, and [sizes] is the least it is.
///
/// The first to start is at the origin. [ways] is for the frames whose insides
/// go another way than [how].
Map<String, Rect> layOutFramed(Map<String, Size> sizes,
    List<(String, String)> edges, DiagramLayout how, Map<String, String> within,
    {Map<(String, String), Size> labels = const {},
    Map<String, DiagramLayout> ways = const {}}) {
  final out = <String, Rect>{};
  final under = <String?, List<String>>{};
  for (final id in sizes.keys) {
    (under[within[id]] ??= []).add(id);
  }
  // Which of the things in [frame] has [id] in it, or is it.
  String? standIn(String id, String? frame) {
    String? at = id;
    for (var i = 0; at != null && i <= sizes.length; i++) {
      if (within[at] == frame) return sizes.containsKey(at) ? at : null;
      at = within[at];
    }
    return null;
  }

  Size level(String? frame) {
    final mine = {
      for (final id in under[frame] ?? const <String>[])
        id: under.containsKey(id) ? level(id) : sizes[id]!
    };
    final joins = <(String, String)>[];
    final said = <(String, String), Size>{};
    for (final e in edges) {
      final a = standIn(e.$1, frame), b = standIn(e.$2, frame);
      if (a == null || b == null || a == b) continue;
      joins.add((a, b));
      if (labels[e] case final s?) {
        final was = said[(a, b)] ?? Size.zero;
        said[(a, b)] =
            Size(math.max(was.width, s.width), math.max(was.height, s.height));
      }
    }
    final at = layOutDiagram(mine, joins, ways[frame] ?? how, labels: said);
    final box = _bounds(mine, at);
    final by = frame == null
        ? Offset.zero
        : kFrameRoom.topLeft - box.topLeft;
    void move(String id, Offset by) {
      out[id] = out[id]!.shift(by);
      for (final c in under[id] ?? const <String>[]) {
        move(c, by);
      }
    }

    for (final id in mine.keys) {
      final s = mine[id]!, to = at[id]! + by - Offset(s.width / 2, s.height / 2);
      out[id] = Offset.zero & s;
      move(id, to);
    }
    if (frame == null) return box.size;
    final least = sizes[frame]!;
    return Size(math.max(least.width, box.width + kFrameRoom.horizontal),
        box.height + kFrameRoom.vertical);
  }

  level(null);
  return out;
}

Rect _bounds(Map<String, Size> sizes, Map<String, Offset> at) {
  Rect? r;
  for (final e in at.entries) {
    final s = sizes[e.key]!;
    final b = Rect.fromCenter(center: e.value, width: s.width, height: s.height);
    r = r?.expandToInclude(b) ?? b;
  }
  return r ?? Rect.zero;
}

/// The pieces nothing joins, each in reading order.
List<List<String>> _parts(Iterable<String> ids, List<(String, String)> joins) {
  final beside = <String, List<String>>{for (final id in ids) id: []};
  for (final (a, b) in joins) {
    beside[a]!.add(b);
    beside[b]!.add(a);
  }
  final part = <String, int>{};
  var n = 0;
  for (final id in ids) {
    if (part.containsKey(id)) continue;
    final todo = [id];
    part[id] = n;
    while (todo.isNotEmpty) {
      for (final next in beside[todo.removeLast()]!) {
        if (part.containsKey(next)) continue;
        part[next] = n;
        todo.add(next);
      }
    }
    n++;
  }
  final out = List.generate(n, (_) => <String>[]);
  for (final id in ids) {
    out[part[id]!].add(id);
  }
  return out;
}

/// [joins] with the ones that go back round a loop turned about, so that
/// following them always gets somewhere new.
({List<(String, String)> joins, Set<(String, String)> turned}) _withoutLoops(
    Iterable<String> ids, List<(String, String)> joins) {
  final out = <String, List<int>>{for (final id in ids) id: []};
  final arrivals = <String, int>{for (final id in ids) id: 0};
  for (final (i, (a, b)) in joins.indexed) {
    out[a]!.add(i);
    arrivals[b] = arrivals[b]! + 1;
  }
  final turned = <int>{};
  // 1 while the walk is inside it, 2 once done.
  final seen = <String, int>{};
  void walk(String start) {
    if (seen.containsKey(start)) return;
    // By hand rather than by recursion: a chain can be thousands long.
    final stack = [(start, 0)];
    seen[start] = 1;
    while (stack.isNotEmpty) {
      final (id, i) = stack.removeLast();
      final mine = out[id]!;
      if (i >= mine.length) {
        seen[id] = 2;
        continue;
      }
      stack.add((id, i + 1));
      final to = joins[mine[i]].$2;
      if (seen[to] == 1) {
        turned.add(mine[i]);
      } else if (seen[to] == null) {
        seen[to] = 1;
        stack.add((to, 0));
      }
    }
  }

  for (final id in ids) {
    if (arrivals[id] == 0) walk(id);
  }
  ids.forEach(walk);
  // Two that go there and back are one, and not a way round.
  final on = {
    for (final (i, j) in joins.indexed) if (!turned.contains(i)) j
  };
  final back = {
    for (final i in turned) (joins[i].$2, joins[i].$1)
  }..removeAll(on);
  return (joins: [...on, ...back], turned: back);
}

/// Whatever [on] lets a walk by way of [next] get to from [id], and [id].
Set<String> _reach(
    String id, Map<String, List<String>> next, bool Function(String) on) {
  final seen = {id}, todo = [id];
  while (todo.isNotEmpty) {
    for (final n in next[todo.removeLast()]!) {
      if (on(n) && seen.add(n)) todo.add(n);
    }
  }
  return seen;
}

/// The joins that nothing is lined up by, as long as there are others: the
/// ones round a loop that something else leads out of, and the ones past what
/// lies between. What is left goes straight on, with those beside it.
/// [rounds] is what each loop goes round by.
Set<(String, String)> _asides(
    List<(String, String)> joins,
    Map<(String, String), Set<String>> rounds,
    Map<String, List<String>> outOf,
    Map<String, int> layer) {
  final out = {...rounds.keys};
  for (final MapEntry(key: (top, _), value: round) in rounds.entries) {
    if (outOf[top]!.every(round.contains)) continue;
    out.addAll([
      for (final to in outOf[top]!) if (round.contains(to)) (top, to)
    ]);
  }
  for (final (a, b) in joins) {
    if (layer[b]! - layer[a]! < 2 || out.contains((a, b))) continue;
    if (outOf[a]!.any((n) =>
        n != b &&
        _reach(n, outOf, (id) => layer[id]! <= layer[b]!).contains(b))) {
      out.add((a, b));
    }
  }
  return out;
}

/// Layers, each shape one further than the furthest that leads to it.
Map<String, Offset> _layers(
    Map<String, Size> sizes, List<(String, String)> given,
    Map<(String, String), Size> labels,
    {required bool down}) {
  final (:joins, :turned) = _withoutLoops(sizes.keys, given);
  final into = <String, List<String>>{for (final id in sizes.keys) id: []};
  final outOf = <String, List<String>>{for (final id in sizes.keys) id: []};
  for (final (a, b) in joins) {
    outOf[a]!.add(b);
    into[b]!.add(a);
  }
  final layer = <String, int>{};
  final waiting = {for (final id in sizes.keys) id: into[id]!.length};
  final ready = [for (final id in sizes.keys) if (waiting[id] == 0) id];
  for (final id in ready) {
    layer[id] = 0;
  }
  for (var i = 0; i < ready.length; i++) {
    for (final to in outOf[ready[i]]!) {
      layer[to] = math.max(layer[to] ?? 0, layer[ready[i]]! + 1);
      if ((waiting[to] = waiting[to]! - 1) == 0) ready.add(to);
    }
  }
  // A start that leads only to something far on sits just before it.
  for (final id in ready.reversed) {
    if (into[id]!.isEmpty && outOf[id]!.isNotEmpty) {
      layer[id] =
          outOf[id]!.map((to) => layer[to]!).reduce(math.min) - 1;
    }
  }

  // An arrow over several layers keeps a lane in each, so that it is ordered
  // with the shapes it passes and has somewhere to run.
  final rows = List.generate(
      layer.values.reduce(math.max) + 1, (_) => <String>[]);
  for (final id in sizes.keys) {
    rows[layer[id]!].add(id);
  }
  final ups = <String, List<String>>{}, downs = <String, List<String>>{};
  // A page can hold hundreds, and each of these is a walk of its own.
  final many = joins.length > 1500;
  final rounds = {
    if (!many)
      for (final (top, last) in turned)
        (top, last): _reach(last, into, (id) => layer[id]! > layer[top]!)
  };
  final asides =
      many ? const <(String, String)>{} : _asides(joins, rounds, outOf, layer);
  final loose = <(String, String)>{};
  void tie(String a, String b, bool aside) {
    (downs[a] ??= []).add(b);
    (ups[b] ??= []).add(a);
    // A lane is still straight.
    if (aside && (sizes.containsKey(a) || sizes.containsKey(b))) loose.add((a, b));
  }

  var lane = 0;
  final lanes = <(String, String), Map<int, String>>{};
  for (final (a, b) in joins) {
    final aside = asides.contains((a, b));
    var last = a;
    for (var l = layer[a]! + 1; l < layer[b]!; l++) {
      final id = '\u0000${lane++}';
      rows[l].add(id);
      tie(last, id, aside);
      if (rounds.containsKey((a, b))) (lanes[(a, b)] ??= {})[l] = id;
      last = id;
    }
    tie(last, b, aside);
  }

  // Order: each shape near the middle of what it is joined to, up and down a
  // few times, keeping the order with the fewest crossings.
  var best = [for (final r in rows) [...r]];
  var fewest = _crossings(best, downs);
  for (var pass = 0; pass < 12 && fewest > 0; pass++) {
    final goingDown = pass.isEven;
    final order = goingDown
        ? [for (var i = 1; i < rows.length; i++) i]
        : [for (var i = rows.length - 2; i >= 0; i--) i];
    for (final i in order) {
      final beside = rows[goingDown ? i - 1 : i + 1];
      final place = {for (final (n, id) in beside.indexed) id: n};
      final was = {for (final (n, id) in rows[i].indexed) id: n};
      double middle(String id) {
        final to = (goingDown ? ups : downs)[id] ?? const [];
        if (to.isEmpty) return was[id]!.toDouble();
        return to.fold(0, (s, t) => s + place[t]!) / to.length;
      }

      final want = {for (final id in rows[i]) id: middle(id)};
      rows[i].sort((a, b) {
        final d = want[a]!.compareTo(want[b]!);
        return d != 0 ? d : was[a]! - was[b]!;
      });
    }
    final n = _crossings(rows, downs);
    if (n < fewest) {
      fewest = n;
      best = [for (final r in rows) [...r]];
    }
  }

  // The way back round a loop goes outside what is in it.
  for (final MapEntry(key: (top, _) && way, value: mine) in lanes.entries) {
    final round = rounds[way]!;
    final next = best[layer[top]! + 1];
    final others = [for (final to in outOf[top]!) if (!round.contains(to)) to];
    final first = next.indexWhere(round.contains);
    final left = others.isNotEmpty &&
        others.every((o) => !next.contains(o) || next.indexOf(o) > first);
    for (final MapEntry(key: l, value: id) in mine.entries) {
      final row = best[l]..remove(id);
      row.insert(
          left ? row.indexWhere(round.contains) : row.lastIndexWhere(round.contains) + 1,
          id);
    }
  }

  // Along each layer: as near as it can be to the middle of its neighbours,
  // never closer than the gap. Ends on the way up, which puts a parent over
  // the middle of its children.
  final words = {
    for (final (a, b) in joins)
      if (labels[(a, b)] ?? labels[(b, a)] case final s?) (a, b): s
  };
  final wide = <String, double>{};
  // Arrows out of one shape are told apart at their far ends, so that is
  // where the words on them need the room.
  if (down) {
    for (final MapEntry(key: (a, b), value: s) in words.entries) {
      final to = outOf[a]!.length > 1 ? b : into[b]!.length > 1 ? a : null;
      if (to != null) wide[to] = math.max(wide[to] ?? 0, s.width - _kBeside / 2);
    }
  }
  double long(String id) {
    final s = sizes[id];
    return s == null
        ? 0
        : down
            ? math.max(s.width, wide[id] ?? 0)
            : s.height;
  }

  double deep(String id) {
    final s = sizes[id];
    return s == null ? 0 : (down ? s.height : s.width);
  }

  final x = <String, double>{};
  for (final r in best) {
    var at = 0.0;
    for (final id in r) {
      x[id] = at + long(id) / 2;
      at += long(id) + _kBeside;
    }
  }
  void settle(List<String> row, Map<String, List<String>> to) {
    final want = <String, double>{}, light = <String>{};
    for (final id in row) {
      final all = to[id] ?? const <String>[];
      final by = [
        for (final t in all)
          if (!loose.contains((id, t)) && !loose.contains((t, id))) t
      ];
      if (by.isEmpty) {
        light.add(id);
        by.addAll(all);
      }
      want[id] = by.isEmpty
          ? x[id]!
          : by.fold(0.0, (s, t) => s + x[t]!) / by.length;
    }
    x.addAll(_spread(row, long, want, light));
  }

  for (var pass = 0; pass < 8; pass++) {
    for (var i = 1; i < best.length; i++) {
      settle(best[i], ups);
    }
    for (var i = best.length - 2; i >= 0; i--) {
      settle(best[i], downs);
    }
  }

  _straighten(best, x, long, {
    for (final id in x.keys)
      id: [for (final t in ups[id] ?? const <String>[]) if (!loose.contains((t, id))) t]
  }, {
    for (final id in x.keys)
      id: [for (final t in downs[id] ?? const <String>[]) if (!loose.contains((id, t))) t]
  });

  final out = <String, Offset>{};
  final gaps = List.filled(best.length, _kLayer);
  for (final MapEntry(key: (a, b), value: s) in words.entries) {
    final l = layer[a]!;
    // One over several layers has all of them for its words.
    if (layer[b]! != l + 1) continue;
    gaps[l] = math.max(gaps[l], down ? s.height * 1.5 + 34 : s.width + 44);
  }
  var y = 0.0;
  for (final (i, r) in best.indexed) {
    final tall = r.map(deep).fold(0.0, math.max);
    for (final id in r) {
      if (!sizes.containsKey(id)) continue;
      out[id] = down
          ? Offset(x[id]!, y + tall / 2)
          : Offset(y + tall / 2, x[id]!);
    }
    y += tall + gaps[i];
  }
  return out;
}

/// How many joins cross between neighbouring layers.
int _crossings(List<List<String>> rows, Map<String, List<String>> downs) {
  var n = 0;
  for (var i = 0; i + 1 < rows.length; i++) {
    final place = {for (final (k, id) in rows[i + 1].indexed) id: k};
    final ends = [
      for (final id in rows[i])
        ...([for (final to in downs[id] ?? const <String>[]) place[to]!]..sort())
    ];
    // Counted with a tree of running totals: a page can hold hundreds.
    final tree = List.filled(rows[i + 1].length + 1, 0);
    for (final (seen, e) in ends.indexed) {
      var before = 0;
      for (var k = e + 1; k > 0; k -= k & -k) {
        before += tree[k];
      }
      n += seen - before;
      for (var k = e + 1; k < tree.length; k += k & -k) {
        tree[k]++;
      }
    }
  }
  return n;
}

/// Each run of shapes that only follow one another put on one line, as far as
/// those beside them allow: each settled by itself can end up a little to a
/// side of the last. What several runs come together in goes in the middle of
/// them.
void _straighten(List<List<String>> rows, Map<String, double> x,
    double Function(String) long, Map<String, List<String>> ups,
    Map<String, List<String>> downs) {
  bool follows(String a, String b) => downs[a]!.length == 1 && ups[b]!.length == 1;
  final place = {
    for (final (r, row) in rows.indexed)
      for (final (i, id) in row.indexed) id: (r, i)
  };
  final runs = <List<String>>[];
  for (final row in rows) {
    for (final id in row) {
      final up = ups[id]!;
      if (up.length == 1 && follows(up.first, id)) continue;
      final run = [id];
      while (downs[run.last]!.length == 1 && follows(run.last, downs[run.last]!.first)) {
        run.add(downs[run.last]!.first);
      }
      runs.add(run);
    }
  }
  // The lanes nothing is lined up by make way for the rest.
  final last = {
    for (final run in runs)
      if (long(run.first) == 0 && ups[run.first]!.isEmpty && downs[run.last]!.isEmpty)
        ...run
  };
  runs
    ..removeWhere((run) => last.contains(run.first))
    ..addAll([for (final id in last) [id]]);
  double middle(List<String> of) =>
      of.fold(0.0, (s, id) => s + x[id]!) / of.length;
  for (var pass = 0; pass < 4; pass++) {
    for (final run in runs) {
      final under = [
        for (final id in downs[run.last]!) if (ups[id]!.length == 1) id
      ];
      final want = under.isNotEmpty
          ? middle(under)
          : ups[run.first]!.length > 1
              ? middle(ups[run.first]!)
              : x[run.first]!;
      var least = double.negativeInfinity, most = double.infinity;
      for (final id in run) {
        final (r, i) = place[id]!;
        final row = rows[r];
        // How far to the nearest one that way that stays where it is.
        (String, double)? beside(int by) {
          var gap = long(id) / 2;
          for (var k = i + by; k >= 0 && k < row.length; k += by) {
            final o = row[k];
            if (last.contains(id) || !last.contains(o)) {
              return (o, gap + _kBeside + long(o) / 2);
            }
            gap += _kBeside;
          }
          return null;
        }

        if (beside(-1) case (final o, final gap)) least = math.max(least, x[o]! + gap);
        if (beside(1) case (final o, final gap)) most = math.min(most, x[o]! - gap);
      }
      if (least > most + .5) continue;
      for (final id in run) {
        x[id] = math.max(least, math.min(most, want));
      }
    }
  }
}

/// Places along a line as near to [want] as can be, in [row]'s order, with a
/// gap between: the least-squares answer, found by pooling the ones that
/// would overlap and moving each pool as one. The ones in [light] give way.
Map<String, double> _spread(List<String> row, double Function(String) long,
    Map<String, double> want, Set<String> light) {
  final offset = <double>[];
  var at = 0.0;
  for (final (i, id) in row.indexed) {
    if (i > 0) at += (long(row[i - 1]) + long(id)) / 2 + _kBeside;
    offset.add(at);
  }
  final pools = <(double sum, double weight, int count)>[];
  for (final (i, id) in row.indexed) {
    final w = light.contains(id) ? .001 : 1.0;
    var pool = ((want[id]! - offset[i]) * w, w, 1);
    while (pools.isNotEmpty &&
        pools.last.$1 / pools.last.$2 > pool.$1 / pool.$2) {
      final p = pools.removeLast();
      pool = (p.$1 + pool.$1, p.$2 + pool.$2, p.$3 + pool.$3);
    }
    pools.add(pool);
  }
  final out = <String, double>{};
  var i = 0;
  for (final (sum, weight, count) in pools) {
    for (var k = 0; k < count; k++, i++) {
      out[row[i]] = sum / weight + offset[i];
    }
  }
  return out;
}

/// The first thing in the middle, its branches shared between the two sides.
Map<String, Offset> _mind(
    Map<String, Size> sizes, List<(String, String)> joins) {
  final leaves = <String, List<String>>{for (final id in sizes.keys) id: []};
  final arrivals = {for (final id in sizes.keys) id: 0};
  for (final (a, b) in joins) {
    leaves[a]!.add(b);
    leaves[b]!.add(a);
    arrivals[b] = arrivals[b]! + 1;
  }
  final middle = sizes.keys.reduce((a, b) {
    final d = arrivals[a]! - arrivals[b]!;
    if (d != 0) return d < 0 ? a : b;
    return leaves[b]!.length > leaves[a]!.length ? b : a;
  });
  // The tree out from the middle. A join across it is drawn, not followed.
  final under = <String, List<String>>{};
  final seen = {middle};
  final queue = [middle];
  for (var i = 0; i < queue.length; i++) {
    for (final to in leaves[queue[i]]!) {
      if (seen.add(to)) {
        (under[queue[i]] ??= []).add(to);
        queue.add(to);
      }
    }
  }
  final weight = <String, double>{};
  for (final id in queue.reversed) {
    final kids = [for (final k in under[id] ?? const <String>[]) weight[k]!];
    weight[id] = math.max(sizes[id]!.height + _kBeside,
        kids.fold<double>(0, (s, w) => s + w));
  }
  // Right first, in order, until it holds half; the rest down the left.
  final branches = under[middle] ?? const <String>[];
  final total = branches.fold(0.0, (s, b) => s + weight[b]!);
  final right = <String>[], left = <String>[];
  var held = 0.0;
  for (final b in branches) {
    if (right.isEmpty || held + weight[b]! / 2 <= total / 2) {
      right.add(b);
      held += weight[b]!;
    } else {
      left.add(b);
    }
  }
  final out = <String, Offset>{middle: Offset.zero};
  for (final (side, dir) in [(right, 1.0), (left, -1.0)]) {
    if (side.isEmpty) continue;
    final ids = <String>[middle, ...side];
    for (var i = 1; i < ids.length; i++) {
      ids.addAll(under[ids[i]] ?? const []);
    }
    final at = _layers({
      for (final id in ids) id: sizes[id]!
    }, [
      for (final b in side) (middle, b),
      for (final id in ids.skip(1))
        for (final k in under[id] ?? const <String>[]) (id, k)
    ], const {}, down: false);
    final m = at[middle]!;
    for (final id in ids.skip(1)) {
      final d = at[id]! - m;
      out[id] = Offset(d.dx * dir, d.dy);
    }
  }
  return out;
}

/// Round a circle, clockwise from the top.
Map<String, Offset> _ring(
    Map<String, Size> sizes, List<(String, String)> joins) {
  final next = <String, List<String>>{};
  for (final (a, b) in joins) {
    (next[a] ??= []).add(b);
  }
  final order = <String>[];
  final left = {...sizes.keys};
  while (left.isNotEmpty) {
    String? id = left.first;
    while (id != null) {
      left.remove(id);
      order.add(id);
      id = next[id]?.where(left.contains).firstOrNull;
    }
  }
  if (order.length == 1) return {order.single: Offset.zero};
  final widest = sizes.values.map((s) => s.width).reduce(math.max);
  final tallest = sizes.values.map((s) => s.height).reduce(math.max);
  final turn = 2 * math.pi / order.length;
  // Wide enough that neighbours miss each other whichever way they lie.
  final apart = math.sqrt(widest * widest + tallest * tallest) + _kBeside;
  final r = math.max(apart / (2 * math.sin(turn / 2)), apart / 2);
  // Shapes are wider than tall, so a circle would leave the top and the
  // bottom standing off.
  final ry = math.max(r * .7, (tallest + _kLayer) / (2 * math.sin(math.min(turn, math.pi) / 2)) * .8);
  return {
    for (final (i, id) in order.indexed)
      id: Offset(r * math.sin(turn * i), -ry * math.cos(turn * i)),
  };
}
