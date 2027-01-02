/// A diagram's plan as boxes, and lining up the boxes of one that is there:
/// the work behind the Diagram window, a dropped file, Tidy and the API, with
/// nothing about which page is open.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../core/ids.dart' show newId;
import '../editor/onote_text_editor.dart' show kCentredInset;
import '../model/block_metrics.dart' 
    show kFlowFontPx, kFlowLabelWidth, kFlowLineHeight;
import '../model/diagram_kinds.dart' show DiagramKind;
import '../model/diagram_layout.dart';
import '../model/diagram_plan.dart';
import '../model/diagram_starters.dart' show kPlacedLayouts;
import '../model/flow_look.dart';
import '../model/flow_parts.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import '../theme/onote_theme.dart' show onoteFontFallback;
import 'diagram_room.dart';
import 'wire_lanes.dart';

Rect _rect(Block b) => Rect.fromLTWH(b.x, b.y, b.w, b.h ?? 60);

/// The boxes of [plan], in the order they go on a page. [place] says how far
/// all of them move from where they were worked out, and [said] what a shape
/// says, for one with a picture to store. An arrow's own box is not worked
/// out: that takes the page it is on ([framedArrow]).
/// [named] is given the box of each of the plan's shapes, in the plan's order.
List<Block> blocksOfPlan(DiagramPlan plan, Offset Function(List<Rect>) place,
    {String Function(PlanShape) said = _words,
    void Function(List<Block>)? named}) {
  final groups = <int, String>{};
  // One with parts that nothing joins still is one diagram.
  final whole = plan.placed && plan.shapes.length > 1 ? newId() : null;
  final kind = plan.kind == DiagramKind.flowchart ? null : plan.kind?.name;
  final made = [
    for (final s in plan.shapes)
      (s.asIs ? _asIs : _fitted)(s, flowShapeBlock(s.kind, s.box ?? Offset.zero & (s.size ??
              (s.round ? _roundFor(s.words) : flowSizeFor(s.kind, s.words))))
        ..content.addAll({
          'text': said(s),
          if (s.color != null) 'color': s.color,
          // What Tidy lines it up as, and what is added to it is part of.
          if (plan.keep && !plan.placed) 'layout': plan.layout.name,
          if (kind != null) 'diagram': kind,
          if (whole != null) 'whole': whole,
          ...?s.extra,
        }))
        ..groupId = s.group == null ? null : groups[s.group!] ??= newId()
  ];
  named?.call([...made]);
  if (!plan.placed) {
    final round = {for (final s in plan.shapes) s.within};
    final rects = layOutFramed({
      for (final (i, b) in made.indexed)
        b.id: round.contains(i)
            ? _leastFrame('${b.content['text']}')
            : Size(b.w, b.h!)
    }, [
      for (final j in plan.arrows)
        if (j.from != null && j.to != null)
          (made[j.from!].id, made[j.to!].id)
    ], plan.layout, {
      for (final (i, s) in plan.shapes.indexed)
        if (s.within case final f?) made[i].id: made[f].id
    }, labels: _labelSizes([
      for (final j in plan.arrows)
        if (j.from != null && j.to != null)
          (made[j.from!].id, made[j.to!].id, j.words)
    ]), ways: {
      for (final (i, s) in plan.shapes.indexed)
        if (s.inner case final way?) made[i].id: way
    });
    for (final b in made) {
      _putAt(b, rects[b.id]!);
    }
    if (plan.title.isNotEmpty) {
      final all = rects.values.reduce((a, b) => a.expandToInclude(b));
      final size = flowSizeFor(FlowShape.words, plan.title);
      made.add(flowShapeBlock(
          FlowShape.words,
          Rect.fromLTWH(all.center.dx - size.width / 2,
              all.top - size.height - 16, size.width, size.height))
        ..content['text'] = plan.title);
    }
  }
  // The page is moved to as one: each shape kept on it by itself would pile
  // them up at the edge.
  final by = place([
    for (final b in made) _rect(b),
    for (final j in plan.arrows)
      for (final p in [j.start, j.end])
        if (p != null) p & Size.zero,
    for (final l in plan.lines)
      for (final p in l.points) p & Size.zero,
  ]);
  // Which way the arrows between two shapes go: as the frame they are in does.
  DiagramLayout wayOf(PlanArrow j) {
    for (int? f = plan.shapes[j.from!].within; f != null; f = plan.shapes[f].within) {
      if (plan.shapes[f].inner case final way?) return way;
    }
    return plan.layout;
  }

  final added = <Block>[], arrows = <Block>[];
  for (final l in plan.lines) {
    if (_inkOf(l, by) case final ink?) added.add(ink);
  }
  for (final b in made) {
    b
      ..x += by.dx
      ..y += by.dy;
  }
  // A frame goes behind all there is, so the one furthest back is put down
  // last: the first of them where they are in order already, or the largest.
  var frames = [for (final b in made) if (isFrame(b)) b];
  if (plan.placed) {
    frames = frames.reversed.toList();
  } else {
    frames.sort((a, b) => (a.w * a.h!).compareTo(b.w * b.h!));
  }
  for (final b in [...made.where((b) => !isFrame(b)), ...frames]) {
    added.add(b);
  }
  bool finds(PlanArrow j) =>
      !plan.placed && j.from != null && j.to != null && j.route != 'straight';
  final sides = _allSides([
    for (final j in plan.arrows)
      if (finds(j)) (wayOf(j), made[j.from!], made[j.to!])
  ], _rect).iterator;
  for (final j in plan.arrows) {
    final a = j.from == null ? null : made[j.from!];
    final b = j.to == null ? null : made[j.to!];
    final (out, into) = finds(j) && sides.moveNext()
        ? sides.current
        : (j.leaves, j.arrives);
    // A shape can have come out another size than it was drawn.
    Offset? where(Offset? at, int? i) {
      final box = i == null ? null : plan.shapes[i].box;
      if (at == null || box == null) return at;
      final r = _rect(made[i!]).shift(-by);
      if (r == box) return at;
      return Offset((box.left + at.dx * box.width - r.left) / r.width,
          (box.top + at.dy * box.height - r.top) / r.height);
    }

    FlowEnd end(Block? on, FlowSide? side, Offset? loose, Offset? where) =>
        FlowEnd(
            id: on?.id,
            side: side,
            at: loose == null ? Offset.zero : loose + by,
            on: where);
    arrows.add(Block(type: BlockType.connector, x: 0, y: 0, content: {
      'from': end(a, out, j.start, where(j.leavesAt, j.from)).toJson(),
      'to': end(b, into, j.end, where(j.arrivesAt, j.to)).toJson(),
      'text': j.words,
      if (j.route != null) 'route': j.route,
      if (j.heads != null) 'heads': j.heads,
      if (j.color != null) 'color': j.color,
      if (j.dashed) 'dash': true,
      if (whole != null) 'whole': whole,
      ...?j.extra,
    }));
  }
  added.addAll(arrows);
  if (!plan.placed) {
    // Words can reach further out than any shape.
    final off = _toldApart(added, arrows);
    if (off < 0) {
      for (final b in made) {
        b.x -= off;
      }
    }
  }
  return added;
}

String _words(PlanShape s) => s.words;
Block _asIs(PlanShape s, Block b) => b;

/// How big the words on the joins [said] (from, to, words) are.
Map<(String, String), Size> _labelSizes(Iterable<(String, String, String)> said) {
  final out = <(String, String), Size>{};
  for (final (a, b, w) in said) {
    if (w.trim().isEmpty) continue;
    final s = _labelSize(w), was = out[(a, b)] ?? Size.zero;
    out[(a, b)] = Size(math.max(was.width, s.width), was.height + s.height);
  }
  return out;
}

/// How big [words] are where a line is at most [room] long.
Size flowWordsSize(String words, double room) {
  final t = _written(words, kFlowFontPx)..layout(maxWidth: room);
  final size = Size(t.width, t.height);
  t.dispose();
  return size;
}

Size _labelSize(String words) {
  final t = _written(words, kFlowFontPx)..layout(maxWidth: kFlowLabelWidth);
  final size = Size(t.width + 12, t.height + 4);
  t.dispose();
  return size;
}

/// Arrows that would lie on one another set side by side, and words that would
/// be over a shape or other words moved along the arrow they are on, among
/// [all] the boxes of a diagram that has just been lined up. How far off the
/// page some words are still, or nought.
double _toldApart(List<Block> all, List<Block> arrows) {
  final same = <Object, List<Block>>{};
  for (final c in arrows) {
    final a = flowFrom(c), b = flowTo(c);
    if (a.id == null || b.id == null) continue;
    (same[(a.id, b.id)] ??= []).add(c);
  }
  final shapes = {
    for (final b in all) if (b.type == BlockType.shape) b.id: b
  };
  // Where along a side: only a straight side is met anywhere along it.
  Offset? spot(FlowEnd e, double at) {
    final kind = FlowShape.ofBlock(shapes[e.id]!);
    if (e.side == null ||
        !const {FlowShape.step, FlowShape.sub, FlowShape.entity, FlowShape.frame}
            .contains(kind)) {
      return null;
    }
    return switch (e.side!) {
      FlowSide.top => Offset(at, 0),
      FlowSide.bottom => Offset(at, 1),
      FlowSide.left => Offset(0, at),
      FlowSide.right => Offset(1, at),
    };
  }

  for (final run in same.values) {
    if (run.length < 2 || run.length > 8) continue;
    for (final (i, c) in run.indexed) {
      final at = (i + 1) / (run.length + 1);
      c.content = {
        ...c.content,
        for (final (k, e) in [('from', flowFrom(c)), ('to', flowTo(c))])
          k: FlowEnd(id: e.id, side: e.side, at: e.at, on: spot(e, at)).toJson(),
      };
    }
  }
  // Arrows that end in different ways would make a blot of one place.
  final ends = <Object, List<(Block, String, FlowEnd, FlowEnd)>>{};
  for (final c in arrows) {
    final a = flowFrom(c), b = flowTo(c);
    if (a.id == null || b.id == null) continue;
    (ends[(a.id, a.side)] ??= []).add((c, 'from', a, b));
    (ends[(b.id, b.side)] ??= []).add((c, 'to', b, a));
  }
  for (final run in ends.values) {
    if (run.length < 2 || run.length > 8) continue;
    if ({
          for (final (c, k, _, _) in run)
            k == 'from' ? FlowTips.of(c.content).start : FlowTips.of(c.content).end
        }.length <
        2) {
      continue;
    }
    if (spot(run.first.$3, .5) == null) continue;
    final up = run.first.$3.side!.out.dy != 0;
    double far(FlowEnd e) {
      final c = _rect(shapes[e.id]!).center;
      return up ? c.dx : c.dy;
    }

    final order = [...run.indexed]..sort((x, y) {
        final d = far(x.$2.$4).compareTo(far(y.$2.$4));
        return d != 0 ? d : x.$1 - y.$1;
      });
    for (final (i, (_, (c, k, e, _))) in order.indexed) {
      c.content = {
        ...c.content,
        k: FlowEnd(
                id: e.id,
                side: e.side,
                at: e.at,
                on: spot(e, (i + 1) / (run.length + 1)))
            .toJson(),
      };
    }
  }
  var scene = flowSceneOf(all);
  final solid = [
    for (final b in shapes.values) if (!isFrame(b)) _rect(b)
  ];
  if (arrows.length <= 400) {
    for (final run in ends.values) {
      _turnTogether(run, scene, solid);
    }
    scene = flowSceneOf(all);
  }
  final worded = [
    for (final c in arrows) if ('${c.content['text'] ?? ''}'.trim().isNotEmpty) c
  ];
  if (worded.isEmpty || worded.length > 400) return 0;
  final taken = [...solid];
  // How much of another line the words would hide, and their own corners.
  double hides(Block c, Rect r) {
    var n = 0.0;
    for (final o in arrows) {
      final pts = scene.pathOf(o).points;
      for (var i = 1; i < pts.length; i++) {
        if (identical(o, c)) {
          if (i + 1 < pts.length && r.inflate(4).contains(pts[i])) n += 60;
        } else if (r.overlaps(Rect.fromPoints(pts[i - 1], pts[i]).inflate(1))) {
          n += 300;
        }
      }
    }
    return n;
  }

  for (final c in worded) {
    final path = scene.pathOf(c), size = _labelSize('${c.content['text']}');
    var best = .5, least = double.infinity;
    for (final t in const [.5, .6, .4, .7, .3, .8, .2]) {
      final r = Rect.fromCenter(
          center: path.along(t), width: size.width, height: size.height);
      var over = hides(c, r);
      for (final o in taken) {
        final x = o.intersect(r);
        if (x.width > 0 && x.height > 0) over += x.width * x.height;
      }
      if (over < least - 1) {
        best = t;
        least = over;
      }
      if (over < 1) break;
    }
    taken.add(Rect.fromCenter(
        center: path.along(best), width: size.width, height: size.height));
    if (best != .5) c.content['label'] = [best, 0, 0];
  }
  return taken.fold(0.0, (m, r) => math.min(m, r.left - 4));
}

/// The arrows that all leave, or all arrive at, one side of a shape turn at
/// one height rather than beside each other. [run] is as `_toldApart` has it,
/// and [solid] is what no line may be moved on to.
void _turnTogether(List<(Block, String, FlowEnd, FlowEnd)> run, FlowScene scene,
    List<Rect> solid) {
  if (run.length < 2) return;
  // Each turn: which piece of the line it is, and how far from the shape.
  final turns = <(Block, List<Offset>, int)>[];
  for (final (c, k, _, _) in run) {
    final path = scene.pathOf(c);
    if (path.route != FlowRoute.elbow || path.points.length < 4) continue;
    turns.add((c, path.points, k == 'from' ? 1 : path.points.length - 3));
  }
  if (turns.length < 2) return;
  final from = run.first.$2 == 'from';
  Offset shapeEnd((Block, List<Offset>, int) t) => from ? t.$2.first : t.$2.last;
  final o = shapeEnd(turns.first), p = turns.first.$2[turns.first.$3 + (from ? 0 : 1)];
  final upright = (p.dx - o.dx).abs() < .5;
  double at((Block, List<Offset>, int) t) => upright
      ? t.$2[t.$3].dy - shapeEnd(t).dy
      : t.$2[t.$3].dx - shapeEnd(t).dx;
  final least = turns.map(at).reduce((a, b) => a.abs() < b.abs() ? a : b);
  for (final t in turns) {
    final by = least - at(t);
    if (by.abs() < .5 || (shapeEnd(t) - o).distance > .5) continue;
    final (c, pts, i) = t;
    final d = upright ? Offset(0, by) : Offset(by, 0);
    final to = [...pts]
      ..[i] += d
      ..[i + 1] += d;
    if (solid.any((r) => flowCrosses(to, r) && !flowCrosses(pts, r))) continue;
    c.content = {...c.content, 'bends': flowBends(to)};
  }
}

/// To the boxes named in [ids], add the frames of [page] round any of them, all
/// that is in those frames, and the arrows between.
void addFrames(List<Block> page, Set<String> ids) {
  final some = [for (final b in page) if (ids.contains(b.id)) b];
  for (final f in page) {
    if (!isFrame(f)) continue;
    if (ids.contains(f.id) || inFrame(f, some).isNotEmpty) {
      ids
        ..add(f.id)
        ..addAll([
          for (final b in inFrame(f, page))
            if (b.type.isFlow || b.type == BlockType.chart) b.id
        ]);
    }
  }
  for (final c in page) {
    if (c.type == BlockType.connector &&
        ids.contains(flowFrom(c).id) &&
        ids.contains(flowTo(c).id)) {
      ids.add(c.id);
    }
  }
}

/// Every shape joined to one of [from], however far off, with the arrows
/// between them.
List<Block> wholeDiagramIn(List<Block> page, Iterable<Block> from) {
  final beside = <String, Set<String>>{};
  for (final c in page) {
    if (c.type != BlockType.connector) continue;
    final a = flowFrom(c).id, b = flowTo(c).id;
    if (a == null || b == null) continue;
    (beside[a] ??= {}).add(b);
    (beside[b] ??= {}).add(a);
  }
  final ids = <String>{
    for (final b in from)
      if (b.type == BlockType.shape)
        b.id
      else if (b.type == BlockType.connector) ...[
        if (flowFrom(b).id case final id?) id,
        if (flowTo(b).id case final id?) id,
      ]
  };
  final todo = [...ids];
  while (todo.isNotEmpty) {
    for (final next in beside[todo.removeLast()] ?? const <String>{}) {
      if (ids.add(next)) todo.add(next);
    }
  }
  return [
    for (final b in page)
      if (b.type == BlockType.shape
          ? ids.contains(b.id)
          : b.type == BlockType.connector &&
              ids.contains(flowFrom(b).id) &&
              ids.contains(flowTo(b).id))
        b
  ];
}

/// Everything that is moved with [from] when its whole diagram is: what is
/// joined to it, what was put on the page with it, and what is in a frame or a
/// group with any of that.
Set<String> wholeIds(List<Block> page, Iterable<Block> from) {
  final ids = {for (final b in from) b.id};
  for (var n = -1; n != ids.length;) {
    n = ids.length;
    final some = [for (final b in page) if (ids.contains(b.id)) b];
    final wholes = {for (final b in some) b.content['whole']}..remove(null);
    final groups = {for (final b in some) b.groupId}..remove(null);
    for (final b in page) {
      if (wholes.contains(b.content['whole']) || groups.contains(b.groupId)) {
        ids.add(b.id);
      }
      if (b.type != BlockType.connector) continue;
      final a = flowFrom(b).id, z = flowTo(b).id;
      if (ids.contains(b.id) || ids.contains(a) || ids.contains(z)) {
        ids.addAll([b.id, if (a != null) a, if (z != null) z]);
      }
    }
    addFrames(page, ids);
  }
  return ids.intersection({for (final b in page) b.id});
}

/// Where [b] is means something: a day along a line, a wire in a circuit.
bool isPlaced(Block b) => kPlacedLayouts.contains(b.content['layout']);

/// Whether [all] are logic gates and what is joined to them. Where one is means
/// nothing. Which way in each line is on does, so Tidy keeps those.
bool _areGates(List<Block> all) =>
    all.any((b) => b.type == BlockType.shape && (FlowPart.of(b)?.isGate ?? false)) &&
    all.every((b) => !isPlaced(b) || diagramKindOf(b) == DiagramKind.logicGates);

/// Whether the diagram [all] has anything in it that Tidy could move.
bool canTidyBlocks(List<Block> all) {
  if (all.any(isPlaced) && !_areGates(all)) return false;
  final shapes = all.where((b) => b.type == BlockType.shape);
  return shapes.length > 1 && !shapes.every((b) => b.locked);
}

/// Line up [all], a whole diagram on [page], and return what changed. An
/// arrow's box is left to the caller, as in [blocksOfPlan].
/// It goes [as] a layout, or the way it goes already. All of it is then moved
/// clear of what else can be seen on the page, if there is room near by.
List<Block> tidyBlocks(List<Block> page, List<Block> all,
    {DiagramLayout? as,
    required Rect Function(Block) rectOf,
    required Offset Function(List<Rect>, Offset) place,
    required void Function(Block, double, double) move,
    required void Function(Block) settle}) {
  final shapes = [for (final b in all) if (b.type == BlockType.shape) b];
  if (!canTidyBlocks(all)) return const [];
  final changed = <Block>[];
  final pinned = [for (final b in shapes) if (b.locked) b];
  // The frames round any of them, and what else those have in them, which
  // stays in.
  final frames = [
    for (final b in page)
      if (isFrame(b) && !b.locked && inFrame(b, shapes).isNotEmpty) b
  ]..sort((a, b) => (b.w * b.h!).compareTo(a.w * a.h!));
  final within = <String, String>{};
  for (final f in frames) {
    for (final b in inFrame(f, page)) {
      within[b.id] = f.id; // The smallest is the last to say.
    }
  }
  if (pinned.isEmpty) {
    for (final b in page) {
      if ((within.containsKey(b.id) || frames.contains(b)) &&
          !b.locked &&
          !shapes.contains(b) &&
          !shapes.any((s) => s.groupId != null && s.groupId == b.groupId)) {
        shapes.add(b);
      }
    }
  }
  shapes.sort((a, b) {
    final d = a.y.compareTo(b.y);
    return d != 0 ? d : a.x.compareTo(b.x);
  });
  final rects = {for (final b in shapes) b.id: rectOf(b)};
  final arrows = [for (final b in all) if (b.type == BlockType.connector) b];
  final gates = _areGates(all);
  final byId = {for (final b in shapes) b.id: b};
  final joins = [
    for (final c in arrows)
      if (gates && _goesBack(c, byId))
        (flowTo(c).id!, flowFrom(c).id!)
      else
        (flowFrom(c).id!, flowTo(c).id!)
  ];
  final how =
      gates ? DiagramLayout.right : as ?? _layoutOf(shapes, rects, joins);
  final tidy = layOutFramed({
    for (final b in shapes)
      b.id: pinned.isEmpty && isFrame(b)
          ? _leastFrame('${b.content['text'] ?? ''}')
          : rects[b.id]!.size
  }, joins, how, pinned.isEmpty ? within : const {}, labels: _labelSizes([
    for (final c in arrows)
      (flowFrom(c).id!, flowTo(c).id!, '${c.content['text'] ?? ''}')
  ]));
  final Offset by;
  if (pinned.isEmpty) {
    final corner = rects.values.reduce((a, b) => a.expandToInclude(b)).topLeft;
    by = place([...tidy.values], corner);
  } else {
    by = pinned.fold(Offset.zero,
            (s, b) => s + rects[b.id]!.center - tidy[b.id]!.center) /
        pinned.length.toDouble();
  }
  final taken = [for (final b in pinned) rects[b.id]!];
  for (final b in shapes) {
    if (b.locked) continue;
    var to = tidy[b.id]!.shift(by);
    if (pinned.isNotEmpty) {
      to = _clearOf(taken, to);
      taken.add(to);
    }
    if (isFrame(b) && pinned.isEmpty) {
      _putAt(b, to);
    } else {
      move(b, to.left - b.x, to.top - b.y);
    }
    settle(b);
    changed.add(b);
  }
  if (pinned.isNotEmpty) {
    // What is pinned holds the rest where it is, so a frame goes to them.
    for (final f in frames.reversed) {
      final has = [
        for (final b in page)
          if (within[b.id] == f.id) rectOf(b)
      ].reduce((a, b) => a.expandToInclude(b));
      _putAt(f, kFrameRoom.inflateRect(has));
      changed.add(f);
    }
  }
  // Words and pictures that are one with a shape go where it goes.
  for (final b in shapes) {
    if (b.groupId == null || b.locked) continue;
    final to = rectOf(b).topLeft - rects[b.id]!.topLeft;
    if (to == Offset.zero) continue;
    for (final o in page) {
      if (o.groupId != b.groupId || o.locked || rects.containsKey(o.id)) continue;
      move(o, to.dx, to.dy);
      changed.add(o);
    }
  }
  final now = {for (final b in shapes) b.id: b};
  if (gates) {
    double top() => shapes.map((b) => rectOf(b).top).reduce(math.min);
    final was = top();
    _levelLetters(arrows, byId, rectOf, move);
    // The corner stays put, or it would creep each time.
    if (pinned.isEmpty) {
      final back = was - top();
      for (final b in shapes) {
        move(b, 0, back);
      }
    }
    _wireUp(arrows, byId, rectOf);
    changed.addAll(arrows);
  }
  bool finds(Block c) => c.content['route'] != 'straight';
  final sides = _allSides([
    if (!gates)
      for (final c in arrows)
        if (finds(c)) (how, now[flowFrom(c).id]!, now[flowTo(c).id]!)
  ], rectOf).iterator;
  for (final c in gates ? const <Block>[] : arrows) {
    // Which side an arrow leaves by was right for where things were.
    final a = now[flowFrom(c).id]!, b = now[flowTo(c).id]!;
    final (out, into) =
        finds(c) && sides.moveNext() ? sides.current : (null, null);
    c.content = {
      ...c.content,
      'from': FlowEnd(id: a.id, side: out, at: Offset.zero).toJson(),
      'to': FlowEnd(id: b.id, side: into, at: Offset.zero).toJson(),
    }
      ..remove('bends')
      ..remove('label');
    changed.add(c);
  }
  if (!gates) _toldApart(page.where((b) => b.type == BlockType.shape).toList(), arrows);
  if (pinned.isEmpty) {
    final ours = {for (final b in changed) b.id};
    final scene = FlowScene.of(page, rectOf);
    final mine = [
      for (final b in changed)
        if (b.type != BlockType.connector)
          rectOf(b)
        else ...[
          ...alongPath(scene.pathOf(b)),
          if ('${b.content['text'] ?? ''}'.trim() case final said when said.isNotEmpty)
            Rect.fromCenter(
                center: scene.pathOf(b).along(
                    ((b.content['label'] as List?)?.first as num?)?.toDouble() ?? .5),
                width: _labelSize(said).width,
                height: _labelSize(said).height),
        ]
    ];
    final taken = [
      for (final b in page)
        if (!ours.contains(b.id) &&
            !(b.type == BlockType.connector && ours.any((id) => flowTouches(b, id))))
          ...seenIn(b, rectOf(b), scene)
    ];
    final boxes = [for (final b in shapes) rectOf(b)];
    final corner = boxes.reduce((a, b) => a.expandToInclude(b)).topLeft;
    final by = clearOf(mine, taken, (d) => place(boxes, corner + d));
    if (by != Offset.zero) {
      for (final b in changed) {
        if (b.type != BlockType.connector) move(b, by.dx, by.dy);
      }
    }
  }
  return changed;
}

/// Whether what the line [c] carries goes the other way from how it was drawn.
bool _goesBack(Block c, Map<String, Block> by) {
  FlowPart? part(FlowEnd e) => by[e.id] == null ? null : FlowPart.of(by[e.id]!);
  final a = flowFrom(c), b = flowTo(c);
  return wireGoesOn(part(a), a, part(b), b) == false;
}

/// Make [b] wide enough for its words on one line, where it is a letter beside
/// logic gates. The side its line is on stays where it is. False when it is
/// anything else, or is wide enough.
bool widenGateLetter(Block b, List<Block> page) {
  if (!isGateLetter(b) || b.locked) return false;
  final t = _written('${b.content['text'] ?? ''}', kFlowFontPx)..layout();
  final bare = FlowPart.of(b) == FlowPart.words;
  final w = math.min(320.0, t.width + (bare ? 40 : 18));
  t.dispose();
  if (w <= b.w + .5) return false;
  final wires = [
    for (final c in page) if (c.type == BlockType.connector && flowTouches(c, b.id)) c
  ];
  Iterable<(Block, String, FlowEnd)> ends() sync* {
    for (final c in wires) {
      for (final (k, e) in [('from', flowFrom(c)), ('to', flowTo(c))]) {
        if (e.id == b.id && e.on != null) yield (c, k, e);
      }
    }
  }

  final all = ends().toList();
  if (all.isNotEmpty && all.every((e) => e.$3.on!.dx > .5)) {
    b.x = math.max(0, b.x + b.w - w);
  }
  b.w = w;
  for (final (c, k, e) in all) {
    c.content = {
      ...c.content,
      k: FlowEnd(
              id: b.id,
              side: e.side,
              at: e.at,
              on: gateLetterEnd(b, left: e.on!.dx < .5, w: w))
          .toJson(c.content[k]),
    };
  }
  return true;
}

/// Move the letters of a diagram of logic gates up or down a little, to be
/// level with where their line goes. Where there is no room for that, not so
/// nearly level with another's line that the two would look like one.
void _levelLetters(List<Block> arrows, Map<String, Block> by,
    Rect Function(Block) rectOf, void Function(Block, double, double) move) {
  // How high each way in and out is, and what it is on.
  final ways = [
    for (final b in by.values)
      if (FlowPart.of(b) case final part? when part.isGate)
        for (final p in part.ports()!) (b.id, rectOf(b).top + p.dy * rectOf(b).height)
  ];
  for (final b in by.values) {
    if (b.locked || !isGateLetter(b)) continue;
    final to = {
      for (final c in arrows)
        for (final (e, o) in [(flowFrom(c), flowTo(c)), (flowTo(c), flowFrom(c))])
          if (e.id == b.id) o
    };
    final r = rectOf(b), own = <double>[];
    for (final o in to) {
      final on = by[o.id]!, part = FlowPart.of(on), at = rectOf(on);
      if (part == null || !part.isGate) continue;
      final out = part.isWayOut(o, first: true)!;
      own.addAll([
        for (final p in part.ports()!)
          if ((p.dx > .5) == out) at.top + p.dy * at.height
      ]);
    }
    own.sort((x, y) => (x - r.center.dy).abs().compareTo((y - r.center.dy).abs()));
    final others = [
      for (final o in by.values) if (o.id != b.id && !isFrame(o)) rectOf(o)
    ];
    final tries = [
      if (to.length == 1)
        for (final y in own) if ((y - r.center.dy).abs() < 40) y - r.center.dy,
      for (final d in const [0.0, 6.0, -6.0, 12.0, -12.0, 18.0, -18.0, 24.0, -24.0]) d
    ];
    for (final (i, d) in tries.indexed) {
      final at = r.shift(Offset(0, d));
      if (at.top < 0 || others.any(at.overlaps)) continue;
      final level = i < tries.length - 9;
      if (!level &&
          ways.any((w) {
            final far = (w.$2 - at.center.dy).abs();
            return far < 8 && far > .1;
          })) {
        continue;
      }
      if (d != 0) move(b, 0, d);
      break;
    }
  }
}

/// Put the ends of [arrows] where gates have them, and each line in a lane of
/// its own. Of the two that go in one gate, the higher goes in the higher way:
/// it is the same gate either way about.
void _wireUp(List<Block> arrows, Map<String, Block> by, Rect Function(Block) rectOf) {
  final into = <String, List<(Block, String, double)>>{};
  for (final c in arrows) {
    final back = _goesBack(c, by);
    final (out, to) = back ? ('to', 'from') : ('from', 'to');
    final a = FlowEnd.of(c.content[out]), b = FlowEnd.of(c.content[to]);
    final source = by[a.id]!, target = by[b.id]!;
    Map<String, dynamic> end(Block s, FlowEnd e, {required bool leaving}) {
      final ports = FlowPart.of(s)?.ports(FlowPart.turnOf(s));
      return FlowEnd(
              id: s.id,
              at: Offset.zero,
              side: leaving ? FlowSide.right : FlowSide.left,
              on: isGateLetter(s)
                  ? gateLetterEnd(s, left: !leaving)
                  : ports == null
                      ? null
                      : leaving
                          ? ports.last
                          : e.on ?? ports.first)
          .toJson();
    }

    c.content = {
      ...c.content,
      out: end(source, a, leaving: true),
      to: end(target, b, leaving: false),
    }
      ..remove('bends')
      ..remove('label');
    (into[target.id] ??= []).add((c, to, rectOf(source).center.dy));
  }
  for (final MapEntry(key: id, value: run) in into.entries) {
    final ports = FlowPart.of(by[id]!)?.ports();
    if (ports == null || ports.length != 3 || run.length != 2) continue;
    if (!FlowPart.of(by[id]!)!.isGate) continue;
    run.sort((a, b) => a.$3.compareTo(b.$3));
    for (final (i, (c, k, _)) in run.indexed) {
      c.content = {
        ...c.content,
        k: FlowEnd(id: id, side: FlowSide.left, at: Offset.zero, on: ports[i]).toJson(),
      };
    }
  }
  final own = [
    for (final c in arrows)
      if (FlowRoute.of(c.content['route']) == FlowRoute.elbow) c
  ];
  final scene = FlowScene.of(by.values, rectOf);
  final lanes = wireLanes([
    for (final c in own)
      () {
        final path = scene.pathOf(c), back = _goesBack(c, by);
        final a = back ? flowTo(c) : flowFrom(c), b = back ? flowFrom(c) : flowTo(c);
        return (
          net: a.id!,
          a: a.id!,
          b: b.id!,
          from: back ? path.end : path.start,
          to: back ? path.start : path.end
        );
      }()
  ], {
    for (final b in by.values) if (!isFrame(b)) b.id: rectOf(b)
  });
  for (final (i, c) in own.indexed) {
    final way = lanes[i];
    if (way == null || way.length < 3) continue;
    c.content = {
      ...c.content,
      'bends': flowBends(_goesBack(c, by) ? way.reversed.toList() : way),
    };
  }
}

/// A new [part] in [r], [turn] quarters round.
Block flowPartBlock(FlowPart part, Rect r, [int turn = 0]) =>
    flowShapeBlock(part.kind, r)
      ..content.addAll({
        if (part.isSymbol) 'color': part.color,
        ...part.look(part.color, turn),
      });

Block flowShapeBlock(FlowShape kind, Rect r) => Block(
    type: BlockType.shape,
    x: r.left,
    y: r.top,
    w: r.width,
    h: r.height,
    content: {
      'shape': kind.wire,
      'text': '',
      if (kind.color.isNotEmpty) 'color': kind.color,
    });

bool isFrame(Block b) =>
    b.type == BlockType.shape && FlowShape.ofBlock(b) == FlowShape.frame;

void _putAt(Block b, Rect r) => b
  ..x = r.left
  ..y = r.top
  ..w = r.width
  ..h = r.height;

/// [l] as handwriting, moved [by].
Block? _inkOf(PlanLine l, Offset by) {
  if (l.points.length < 2) return null;
  final at = [for (final p in l.points) p + by];
  var r = at.first & Size.zero;
  for (final p in at) {
    r = r.expandToInclude(p & Size.zero);
  }
  final stroke = Stroke(
      tool: 'pen',
      colorHex: l.color == null ? 'auto' : '#${l.color}',
      size: l.width,
      x: [for (final p in at) p.dx],
      y: [for (final p in at) p.dy],
      p: List.filled(at.length, .5),
      t: List.filled(at.length, 0),
      strokeStart: 0);
  return Block(
      type: BlockType.ink,
      x: r.left,
      y: r.top,
      w: math.max(1, r.width),
      h: math.max(1, r.height),
      content: {
        'strokes': [stroke.toJson()]
      });
}

/// How big a shape has to be for what it says: as it arrives if that will
/// do, else wider, up to twice, before it is made taller.
Size flowSizeFor(FlowShape kind, String words) {
  final size = kind.size;
  if (words.trim().isEmpty) return size;
  final text = _written(words, kFlowFontPx);
  if (kind == FlowShape.entity) {
    // A list: each of its lines kept on one, and no taller than it is long.
    text.layout();
    final w = (text.width + size.width - flowTextWidth(kind, size.width) + 4)
        .clamp(110.0, 420.0);
    text.layout(maxWidth: flowTextWidth(kind, w));
    final h = flowHeightFor(kind, text.height + 2);
    text.dispose();
    return Size(w, math.max(34, h));
  }
  final lines = plainTextOf(words).trim().split('\n').length;
  for (final by in const [1.0, 1.25, 1.6, 2.0]) {
    final w = size.width * by;
    // As much as the page has for them.
    final room = flowTextWidth(kind, w) - kCentredInset.horizontal - .5;
    text.layout(maxWidth: room);
    final h = flowHeightFor(kind, text.height + 2);
    // Wider is no help to words that are on lines of their own already.
    final whole = text.computeLineMetrics().length == lines;
    if (by == 2 ||
        ((h <= size.height || whole) && text.minIntrinsicWidth <= room)) {
      text.dispose();
      return Size(w, math.max(size.height, h));
    }
  }
  return size;
}

/// As big as [words] need in a circle.
Size _roundFor(String words) {
  final t = _written(words, kFlowFontPx)..layout(maxWidth: 150);
  final d = math.max(56.0, Offset(t.width + 10, t.height + 6).distance);
  t.dispose();
  return Size.square(d.ceilToDouble());
}

/// The least a frame round something is: as wide as its name.
Size _leastFrame(String name) {
  final t = _written(name, kFlowFontPx)..layout();
  final w = math.min(t.width, 360.0) + 26;
  t.dispose();
  return Size(w, 0);
}

/// Words that are bold at the start of a line are wider all along it.
final _bold = RegExp(r'^\W{0,3}\*\*', multiLine: true);

TextPainter _written(String words, double font,
        [double? high, bool mono = false]) =>
    TextPainter(
    text: TextSpan(
        text: plainTextOf(words).trim(),
        style: TextStyle(
            fontFamily: mono ? 'JetBrains Mono' : 'Inter',
            // As the page has them: a word in Chinese is in one of these.
            fontFamilyFallback: onoteFontFallback,
            fontSize: font,
            fontWeight: _bold.hasMatch(words) ? FontWeight.w600 : null,
            height: high ?? kFlowLineHeight)),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr);

/// [b], made from [s], with words that were written in another app's font
/// made to fit where they were put: smaller where they have to be, and only
/// then in more room.
Block _fitted(PlanShape s, Block b) {
  final box = s.box, words = s.words.trim();
  if (box == null || words.isEmpty) return b;
  final mono = b.content['font'] == 'mono';
  final high = (b.content['lineHeight'] as num?)?.toDouble();
  var font = (b.content['fontSize'] as num?)?.toDouble() ?? kFlowFontPx;
  // As small as it is made. Smaller than this cannot be read, unless it was.
  final least = math.min(6.0, font);
  var text = _written(words, font, high, mono)..layout();
  if (s.picture != null) {
    // Its name goes under it.
    b.h = box.height + text.height + 14;
    final w = math.max(box.width, math.min(text.width + 22, box.width * 2));
    b
      ..x = box.center.dx - w / 2
      ..w = w;
    text.dispose();
    return b;
  }
  if (s.wraps && s.extra?['turn'] == null) {
    final wide = Size(box.width + 100, box.height);
    final look = FlowLook.of(b), inset = wide.width - look.textRoom(wide);
    // A little over, so that what fits here is sure to fit there.
    const over = 6.5;
    text.layout(maxWidth: box.width);
    // A line more than there was is letters that are wider than theirs.
    while (text.height > box.height + 2 && font > least) {
      font = math.max(least, font - .5);
      text.dispose();
      text = _written(words, font, high, mono)..layout(maxWidth: box.width);
    }
    final w = box.width + inset + over;
    // What is kept clear at the edge they are against.
    final edge = (look.pad?.dx ?? 10) - kFlowLineEnds;
    b
      ..content['fontSize'] = font
      ..x = switch (s.align) {
        -1 => box.left - edge,
        1 => box.right - w + edge,
        _ => box.center.dx - w / 2,
      }
      ..w = w
      ..h = look.heightFor(text.height)
      ..y = box.top;
    text.dispose();
    return b;
  }
  if (s.kind == FlowShape.words && s.extra?['turn'] == null) {
    final most = math.max(box.width * 1.35, box.width + 16);
    // There was only room for the lines they have, so none of them ran on
    // there: one that would here is in a font a lot wider than the one we lack.
    final lines = words.split('\n').length;
    if (text.width > most && box.height < text.height * (lines + .6) / lines) {
      font = math.max(least, (font * most / text.width * 10).floor() / 10);
      b.content['fontSize'] = font;
      text.dispose();
      text = _written(words, font, high, mono)..layout();
    }
    final w = text.width + 22 + kCentredInset.horizontal;
    if (text.width <= most) {
      b
        ..x = switch (s.align) {
          -1 => box.left - 10,
          1 => box.right - w + 10,
          _ => box.center.dx - w / 2,
        }
        ..w = w;
      final h = text.height + 14;
      b
        ..y = box.center.dy - h / 2
        ..h = h;
      text.dispose();
      return b;
    }
  }
  final look = FlowLook.of(b), room = look.textRoom(box.size) - 6.5;
  // Another app's letters are narrower or wider than these. Words that were on
  // one line there are kept on one here, by being a little smaller.
  final whole = text.width <= room * 1.2;
  // Its longest word. Once it is laid out in too little room, it says less.
  final word = text.minIntrinsicWidth / font;
  while (true) {
    text.layout(maxWidth: room);
    final need = look.turned ? text.height : look.heightFor(text.height);
    final fits = need <= (look.turned ? box.width : box.height) + 1 &&
        word * font <= room &&
        (!whole || text.computeLineMetrics().length <= words.split('\n').length);
    if (fits || font <= least) {
      if (!fits && !look.turned && need > box.height) {
        b
          ..y = box.center.dy - need / 2
          ..h = need;
      }
      break;
    }
    text.dispose();
    font = math.max(least, font - .5);
    text = _written(words, font, high, mono);
  }
  text.dispose();
  if (font != kFlowFontPx) {
    b.content['fontSize'] = font;
  } else {
    b.content.remove('fontSize');
  }
  return b;
}

/// [_sidesFor] for each of [arrows], and then no two ways out of a question by
/// one corner where another is free, nor a way back round a loop by the corner
/// something else goes out of.
List<(FlowSide?, FlowSide?)> _allSides(
    List<(DiagramLayout, Block, Block)> arrows, Rect Function(Block) rectOf) {
  final out = [
    for (final (how, a, b) in arrows) _sidesFor(how, a, rectOf(a), rectOf(b))
  ];
  bool asks(Block b) => FlowShape.ofBlock(b) == FlowShape.decision;
  // Which corners of the questions are used, but not by [but].
  Set<FlowSide> used(Block b, int but) => {
        for (final (i, (_, x, y)) in arrows.indexed)
          if (i != but) ...[
            if (x.id == b.id) if (out[i].$1 case final s?) s,
            if (y.id == b.id) if (out[i].$2 case final s?) s,
          ]
      };
  bool upright(DiagramLayout l) => l == DiagramLayout.down || l == DiagramLayout.up;
  final ways = <String, List<int>>{};
  final back = <int>[];
  for (final (i, (how, a, b)) in arrows.indexed) {
    if (!upright(how) || a.id == b.id) continue;
    if (out[i].$1 == out[i].$2 && out[i].$1 != null) {
      back.add(i);
      out[i] = (null, null);
    } else if (asks(a) && out[i].$1?.out.dx == 0) {
      (ways[a.id] ??= []).add(i);
    }
  }
  FlowSide? free(Set<FlowSide> taken, double dx) {
    final first = dx < 0 ? FlowSide.left : FlowSide.right;
    return !taken.contains(first)
        ? first
        : !taken.contains(first.opposite)
            ? first.opposite
            : null;
  }

  double off(int i) =>
      rectOf(arrows[i].$3).center.dx - rectOf(arrows[i].$2).center.dx;
  for (final mine in ways.values) {
    if (mine.length < 2) continue;
    double far(int i) =>
        (rectOf(arrows[i].$3).center.dy - rectOf(arrows[i].$2).center.dy).abs() +
        off(i).abs();
    mine.sort((x, y) {
      final d = far(x).compareTo(far(y));
      return d != 0 ? d : x - y;
    });
    // The nearest goes straight on.
    for (final i in mine.skip(1)) {
      final side = free(used(arrows[i].$2, i), off(i));
      if (side != null) out[i] = (side, out[i].$2);
    }
  }
  for (final i in back) {
    final (how, a, b) = arrows[i];
    final mine = asks(a) ? used(a, i) : const <FlowSide>{};
    final theirs = asks(b) ? used(b, i) : const <FlowSide>{};
    // Straight over it, the side that is free at both ends.
    final dx = off(i).abs() > kFlowLevel
        ? -off(i)
        : theirs.contains(FlowSide.right) || mine.contains(FlowSide.right)
            ? -1.0
            : 1.0;
    final side = free(mine, dx) ?? (dx < 0 ? FlowSide.left : FlowSide.right);
    out[i] = (
      side,
      theirs.contains(side)
          ? (how == DiagramLayout.up ? FlowSide.bottom : FlowSide.top)
          : side
    );
  }
  return out;
}

/// Which sides an arrow leaves by and arrives at, so that everything out of
/// one shape leaves it together. Null where the arrow can find its own way.
(FlowSide?, FlowSide?) _sidesFor(
    DiagramLayout how, Block from, Rect a, Rect b) {
  switch (how) {
    case DiagramLayout.down:
      if (b.bottom <= a.top) return (FlowSide.right, FlowSide.right);
      if (b.top < a.bottom) return (null, null);
      // The ways out of a question go to its sides, as they are drawn.
      final dx = b.center.dx - a.center.dx;
      return (
        FlowShape.ofBlock(from) == FlowShape.decision &&
                dx.abs() > a.width / 2
            ? (dx > 0 ? FlowSide.right : FlowSide.left)
            : FlowSide.bottom,
        FlowSide.top
      );
    case DiagramLayout.up || DiagramLayout.left:
      // The other way round, turned over.
      final up = how == DiagramLayout.up;
      Rect over(Rect r) => up
          ? Rect.fromLTRB(r.left, -r.bottom, r.right, -r.top)
          : Rect.fromLTRB(-r.right, r.top, -r.left, r.bottom);
      FlowSide? back(FlowSide? s) =>
          s != null && (s.out.dy != 0) == up ? s.opposite : s;
      final (out, into) = _sidesFor(
          up ? DiagramLayout.down : DiagramLayout.right,
          from, over(a), over(b));
      return (back(out), back(into));
    case DiagramLayout.right:
      if (b.right <= a.left) return (FlowSide.bottom, FlowSide.bottom);
      return b.left < a.right
          ? (null, null)
          : (FlowSide.right, FlowSide.left);
    case DiagramLayout.mind:
      if (b.left >= a.right) return (FlowSide.right, FlowSide.left);
      if (b.right <= a.left) return (FlowSide.left, FlowSide.right);
      return (null, null);
    case DiagramLayout.ring:
      return (null, null);
  }
}

/// The nearest place to [r], down or to a side, that is on none of [taken].
Rect _clearOf(List<Rect> taken, Rect r) {
  bool free(Rect at) => !taken.any(at.inflate(12).overlaps);
  if (free(r)) return r;
  for (var step = 1; step < 200; step++) {
    for (final d in const [Offset(1, 0), Offset(-1, 0), Offset(0, 1), Offset(0, -1)]) {
      final at = r.shift(d * (step * 24.0));
      if (at.left >= 0 && free(at)) return at;
    }
  }
  return r;
}

/// Which way [all] is lined up when nobody says.
DiagramLayout layoutOf(List<Block> all, Rect Function(Block) rectOf) => _layoutOf(
    [for (final b in all) if (b.type == BlockType.shape) b],
    {for (final b in all) if (b.type == BlockType.shape) b.id: rectOf(b)},
    [
      for (final c in all)
        if (c.type == BlockType.connector) (flowFrom(c).id!, flowTo(c).id!)
    ]);

/// What a diagram is lined up as: what it was made as, or else the way most
/// of its arrows already go.
DiagramLayout _layoutOf(List<Block> shapes, Map<String, Rect> rects,
    List<(String, String)> joins) {
  for (final b in shapes) {
    final l = DiagramLayout.of(b.content['layout']);
    if (l != null) return l;
  }
  var across = 0;
  for (final (a, b) in joins) {
    final d = rects[b]!.center - rects[a]!.center;
    across += d.dx.abs() > d.dy.abs() * 1.5 ? 1 : -1;
  }
  return across > 0 ? DiagramLayout.right : DiagramLayout.down;
}

