/// A diagram's plan as boxes, and lining up the boxes of one that is there:
/// the work behind the Diagram window, a dropped file, Tidy and the API, with
/// nothing about which page is open.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../model/block_metrics.dart' show kFlowFontPx, kFlowLineHeight;
import '../model/diagram_layout.dart';
import '../model/diagram_plan.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;

Rect _rect(Block b) => Rect.fromLTWH(b.x, b.y, b.w, b.h ?? 60);

/// The boxes of [plan], in the order they go on a page. [place] says how far
/// all of them move from where they were worked out, and [said] what a shape
/// says, for one with a picture to store. An arrow's own box is not worked
/// out: that takes the page it is on ([framedArrow]).
List<Block> blocksOfPlan(DiagramPlan plan, Offset Function(List<Rect>) place,
    {String Function(PlanShape) said = _words}) {
  final made = [
    for (final s in plan.shapes)
      _fitted(s, flowShapeBlock(s.kind, s.box ?? Offset.zero & _sizeFor(s.kind, s.words))
        ..content.addAll({
          'text': said(s),
          if (s.color != null) 'color': s.color,
          // What Tidy lines it up as, and what is added to it is part of.
          if (plan.keep && !plan.placed) 'layout': plan.layout.name,
          ...?s.extra,
        }))
  ];
  if (!plan.placed) {
    final rects = layOutFramed({
      for (final b in made) b.id: Size(b.w, b.h!)
    }, [
      for (final j in plan.arrows)
        if (j.from != null && j.to != null)
          (made[j.from!].id, made[j.to!].id)
    ], plan.layout, {
      for (final (i, s) in plan.shapes.indexed)
        if (s.within case final f?) made[i].id: made[f].id
    });
    for (final b in made) {
      _putAt(b, rects[b.id]!);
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
  final added = <Block>[];
  for (final l in plan.lines) {
    if (_inkOf(l, by) case final ink?) added.add(ink);
  }
  for (final b in made) {
    b
      ..x += by.dx
      ..y += by.dy;
  }
  // A frame goes behind all there is, so the largest is put down last.
  final frames = [for (final b in made) if (isFrame(b)) b]
    ..sort((a, b) => (a.w * a.h!).compareTo(b.w * b.h!));
  for (final b in [...made.where((b) => !isFrame(b)), ...frames]) {
    added.add(b);
  }
  for (final j in plan.arrows) {
    final a = j.from == null ? null : made[j.from!];
    final b = j.to == null ? null : made[j.to!];
    final (out, into) = plan.placed || a == null || b == null
        ? (j.leaves, j.arrives)
        : _sidesFor(plan.layout, a, _rect(a), _rect(b));
    FlowEnd end(Block? on, FlowSide? side, Offset? loose) => FlowEnd(
        id: on?.id, side: side, at: loose == null ? Offset.zero : loose + by);
    added.add(Block(type: BlockType.connector, x: 0, y: 0, content: {
      'from': end(a, out, j.start).toJson(),
      'to': end(b, into, j.end).toJson(),
      'text': j.words,
      if (j.route != null) 'route': j.route,
      if (j.heads != null) 'heads': j.heads,
      if (j.color != null) 'color': j.color,
      if (j.dashed) 'dash': true,
    }));
  }
  return added;
}

String _words(PlanShape s) => s.words;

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

/// Whether the diagram [all] has anything in it that Tidy could move.
bool canTidyBlocks(List<Block> all) {
  final shapes = all.where((b) => b.type == BlockType.shape);
  return shapes.length > 1 && !shapes.every((b) => b.locked);
}

/// Line up [all], a whole diagram on [page], and return what changed. An
/// arrow's box is left to the caller, as in [blocksOfPlan].
List<Block> tidyBlocks(List<Block> page, List<Block> all,
    {required Rect Function(Block) rectOf,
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
          !shapes.contains(b)) {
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
  final joins = [
    for (final c in arrows) (flowFrom(c).id!, flowTo(c).id!)
  ];
  final how = _layoutOf(shapes, rects, joins);
  final tidy = layOutFramed({
    for (final b in shapes)
      b.id: pinned.isEmpty && isFrame(b)
          ? const Size(160, 0)
          : rects[b.id]!.size
  }, joins, how, pinned.isEmpty ? within : const {});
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
  final now = {for (final b in shapes) b.id: b};
  for (final c in arrows) {
    // Which side an arrow leaves by was right for where things were.
    final a = now[flowFrom(c).id]!, b = now[flowTo(c).id]!;
    final (out, into) = _sidesFor(how, a, rectOf(a), rectOf(b));
    c.content = {
      ...c.content,
      'from': FlowEnd(id: a.id, side: out, at: Offset.zero).toJson(),
      'to': FlowEnd(id: b.id, side: into, at: Offset.zero).toJson(),
    };
    changed.add(c);
  }
  return changed;
}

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
Size _sizeFor(FlowShape kind, String words) {
  final size = kind.size;
  if (words.trim().isEmpty) return size;
  final text = _written(words, kFlowFontPx);
  for (final by in const [1.0, 1.25, 1.6, 2.0]) {
    final w = size.width * by;
    final room = flowTextWidth(kind, w);
    text.layout(maxWidth: room);
    final h = flowHeightFor(kind, text.height + 2);
    if (by == 2 || (h <= size.height && text.minIntrinsicWidth <= room)) {
      text.dispose();
      return Size(w, math.max(size.height, h));
    }
  }
  return size;
}

TextPainter _written(String words, double font) => TextPainter(
    text: TextSpan(
        text: plainTextOf(words).trim(),
        style: TextStyle(
            fontFamily: 'Inter',
            fontSize: font,
            height: kFlowLineHeight)),
    textAlign: TextAlign.center,
    textDirection: TextDirection.ltr);

/// [b], made from [s], with words that were written in another app's font
/// made to fit where they were put: smaller where they have to be, and only
/// then in more room.
Block _fitted(PlanShape s, Block b) {
  final box = s.box, words = s.words.trim();
  if (box == null || words.isEmpty || s.kind == FlowShape.frame) return b;
  var font = (b.content['fontSize'] as num?)?.toDouble() ?? kFlowFontPx;
  var text = _written(words, font)..layout();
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
  if (s.kind == FlowShape.words) {
    final w = text.width + 22;
    if (w <= box.width * 1.35 + 22) {
      b
        ..x = switch (s.align) {
          -1 => box.left - 11,
          1 => box.right - w + 11,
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
  final room = flowTextWidth(s.kind, box.width);
  while (true) {
    text.layout(maxWidth: room);
    final high = flowHeightFor(s.kind, text.height);
    final fits = high <= box.height + 8 && text.minIntrinsicWidth <= room;
    if (fits || font <= 8) {
      if (!fits) {
        b
          ..y = box.center.dy - high / 2
          ..h = high;
      }
      break;
    }
    text.dispose();
    font = math.max(8, font - 1);
    text = _written(words, font);
  }
  text.dispose();
  if (font != kFlowFontPx) b.content['fontSize'] = font;
  return b;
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

