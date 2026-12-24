/// Drawing a flowchart: every change to a shape or an arrow that a person can
/// make, each one step of undo. The canvas, the keyboard and the menus all
/// come through here.
library;

import '../model/block_metrics.dart' show kFlowFontPx;
import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../model/diagram_kinds.dart';
import '../model/diagram_layout.dart';
import '../model/diagram_plan.dart';
import '../model/diagram_walk.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import 'app_state.dart';

/// Between a shape and the next one made from it.
const double kFlowGap = 56;

extension FlowchartOps on AppState {
  /// A new diagram with its top-left at [at], its first shape ready to type
  /// in. One step of undo.
  Block insertDiagram(DiagramKind kind, Offset at) => insertPlan(
      DiagramPlan.starter(kind, yes: strings.flowYes, no: strings.flowNo), at);

  /// Put [plan] on the page with its top-left at [at]. One step of undo.
  Block insertPlan(DiagramPlan plan, Offset at) {
    pushUndo();
    final made = [
      for (final s in plan.shapes)
        _shape(s.kind, s.box ?? Offset.zero & _sizeFor(s.kind, s.words))
          ..content.addAll({
            'text': s.words,
            if (s.color != null) 'color': s.color,
            // What Tidy lines it up as, and what is added to it is part of.
            if (plan.keep && !plan.placed) 'layout': plan.layout.name,
            ...?s.extra,
          })
    ];
    final centres = plan.placed
        ? {for (final b in made) b.id: blockRect(b).center}
        : layOutDiagram({
            for (final b in made) b.id: Size(b.w, b.h!)
          }, [
            for (final j in plan.arrows) (made[j.from].id, made[j.to].id)
          ], plan.layout);
    // The page is moved to as one: each shape kept on it by itself would pile
    // them up at the edge.
    final by = _wholeOnPage(made, centres, at);
    for (final b in made) {
      final c = centres[b.id]! + by;
      b
        ..x = c.dx - b.w / 2
        ..y = c.dy - b.h! / 2;
      addBlock(b, recordUndo: false, exact: made.length > 1);
    }
    for (final j in plan.arrows) {
      final a = made[j.from], b = made[j.to];
      final (out, into) = plan.placed
          ? (j.leaves, j.arrives)
          : _sidesFor(plan.layout, a, blockRect(a), blockRect(b));
      addBlock(
          _arrow(a, out, b, into: into, {
            'text': j.words,
            if (j.route != null) 'route': j.route,
            if (j.heads != null) 'heads': j.heads,
            if (j.color != null) 'color': j.color,
            if (j.dashed) 'dash': true,
          }),
          recordUndo: false,
          exact: true);
    }
    select(made.first.id, edit: plan.shapes.first.words.isEmpty);
    return made.first;
  }

  /// How big a shape has to be for what it says: as it arrives if that will
  /// do, else wider, up to twice, before it is made taller.
  static Size _sizeFor(FlowShape kind, String words) {
    final size = kind.size;
    if (words.trim().isEmpty) return size;
    final text = TextPainter(
        text: TextSpan(
            text: plainTextOf(words).trim(),
            style: const TextStyle(
                fontFamily: 'Inter', fontSize: kFlowFontPx, height: 1.35)),
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr);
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

  /// How far to move [centres] so that the shapes start at [at] and stay on
  /// the page together.
  Offset _wholeOnPage(
      List<Block> of, Map<String, Offset> centres, Offset at) {
    var box = Rect.fromCenter(
        center: centres[of.first.id]!, width: of.first.w, height: of.first.h!);
    for (final b in of.skip(1)) {
      box = box.expandToInclude(Rect.fromCenter(
          center: centres[b.id]!, width: b.w, height: b.h!));
    }
    final whole = Block(
        type: BlockType.shape,
        x: at.dx,
        y: at.dy,
        w: box.width,
        h: box.height);
    clampBlockToPage(whole);
    return Offset(whole.x, whole.y) - box.topLeft;
  }

  /// Every shape joined to one of [from], however far off, with the arrows
  /// between them.
  List<Block> wholeDiagram(Iterable<Block> from) {
    final beside = <String, Set<String>>{};
    for (final c in blocks) {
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
      for (final b in blocks)
        if (b.type == BlockType.shape
            ? ids.contains(b.id)
            : b.type == BlockType.connector &&
                ids.contains(flowFrom(b).id) &&
                ids.contains(flowTo(b).id))
          b
    ];
  }

  /// Whether [chosen] are part of something there is a way to line up.
  bool canTidy(List<Block> chosen) =>
      chosen.isNotEmpty &&
      wholeDiagram(chosen)
              .where((b) => b.type == BlockType.shape)
              .take(2)
              .length >
          1;

  /// Go through the diagram [chosen] is in from its start, or from [from].
  /// Nothing happens where there is no arrow to follow.
  void walkDiagram(List<Block> chosen, {Block? from}) {
    final pageId = this.pageId;
    final start = walkStart(wholeDiagram(chosen));
    if (start == null || pageId == null) return;
    select(null);
    diagramWalk.value = DiagramWalk.from(pageId, (from ?? start).id);
  }

  bool canWalk(List<Block> chosen) =>
      chosen.isNotEmpty && walkStart(wholeDiagram(chosen)) != null;

  /// Line up the whole of the diagram [chosen] is in, about where it is now.
  /// A pinned shape stays where it is and the rest go round it.
  void tidyDiagram(Iterable<Block> chosen) {
    final all = wholeDiagram(chosen);
    final shapes = [for (final b in all) if (b.type == BlockType.shape) b]
      ..sort((a, b) {
        final d = a.y.compareTo(b.y);
        return d != 0 ? d : a.x.compareTo(b.x);
      });
    if (shapes.length < 2 || shapes.every((b) => b.locked)) return;
    pushUndo();
    final rects = {for (final b in shapes) b.id: blockRect(b)};
    final arrows = [for (final b in all) if (b.type == BlockType.connector) b];
    final joins = [
      for (final c in arrows) (flowFrom(c).id!, flowTo(c).id!)
    ];
    final how = _layoutOf(shapes, rects, joins);
    final centres = layOutDiagram({
      for (final e in rects.entries) e.key: e.value.size
    }, joins, how);
    final pinned = [for (final b in shapes) if (b.locked) b];
    final Offset by;
    if (pinned.isEmpty) {
      final corner = rects.values.reduce((a, b) => a.expandToInclude(b)).topLeft;
      by = _wholeOnPage([
        for (final b in shapes)
          Block(id: b.id, type: b.type, x: 0, y: 0, w: rects[b.id]!.width, h: rects[b.id]!.height)
      ], centres, corner);
    } else {
      by = pinned.fold(Offset.zero,
              (s, b) => s + rects[b.id]!.center - centres[b.id]!) /
          pinned.length.toDouble();
    }
    final taken = [for (final b in pinned) rects[b.id]!];
    for (final b in shapes) {
      if (b.locked) continue;
      final r = rects[b.id]!;
      var to = Rect.fromCenter(
          center: centres[b.id]! + by, width: r.width, height: r.height);
      if (pinned.isNotEmpty) {
        to = _clearOf(taken, to);
        taken.add(to);
      }
      b
        ..x = to.left
        ..y = to.top;
      clampBlockToPage(b);
      updateBlock(b);
    }
    final now = {for (final b in shapes) b.id: b};
    for (final c in arrows) {
      // Which side an arrow leaves by was right for where things were.
      final a = now[flowFrom(c).id]!, b = now[flowTo(c).id]!;
      final (out, into) = _sidesFor(how, a, blockRect(a), blockRect(b));
      c.content = {
        ...c.content,
        'from': FlowEnd(id: a.id, side: out, at: Offset.zero).toJson(),
        'to': FlowEnd(id: b.id, side: into, at: Offset.zero).toJson(),
      };
      framedArrow(c, flow.pathOf(c));
      updateBlock(c);
    }
  }

  /// Which sides an arrow leaves by and arrives at, so that everything out of
  /// one shape leaves it together. Null where the arrow can find its own way.
  static (FlowSide?, FlowSide?) _sidesFor(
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
  static Rect _clearOf(List<Rect> taken, Rect r) {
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
  static DiagramLayout _layoutOf(List<Block> shapes, Map<String, Rect> rects,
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

  /// The next shape out of [side] of [from], joined to it, ready to type in.
  Block? addFlowShape(Block from, FlowSide side,
      {FlowShape? kind, Offset? centre}) {
    if (from.type != BlockType.shape) return null;
    pushUndo();
    // In a mind map or a database the next one is one more of the same: like
    // the last thing out of this one, or else like this one. In a flowchart
    // it is a step.
    final layout = from.content['layout'];
    Block? like;
    if (kind == null && layout != null) {
      final last = blocks
          .where((c) =>
              c.type == BlockType.connector && flowFrom(c).id == from.id)
          .lastOrNull;
      like = blocks
              .where((b) => last != null && b.id == flowTo(last).id)
              .firstOrNull ??
          (FlowShape.ofBlock(from) == FlowShape.decision ? null : from);
    }
    kind ??= like == null ? FlowShape.step : FlowShape.ofBlock(like);
    final at = centre == null
        ? _roomFor(kind, blockRect(from), side)
        : _onPage(kind, Rect.fromCenter(
            center: centre, width: kind.size.width, height: kind.size.height));
    final next = _shape(kind, at);
    // Part of the same diagram, so lined up as it is.
    if (layout != null) next.content['layout'] = layout;
    if (like?.content['color'] case final c?) next.content['color'] = c;
    addBlock(next, recordUndo: false, exact: true);
    _join(from, side, next);
    select(next.id, edit: true);
    return next;
  }

  /// Join two shapes. Asked for an arrow that is already there, it picks that
  /// one up rather than drawing a second on top of it.
  Block? connectFlow(Block from, FlowSide side, Block to) {
    if (from.id == to.id ||
        from.type != BlockType.shape ||
        to.type != BlockType.shape) {
      return null;
    }
    for (final c in blocks) {
      if (c.type == BlockType.connector &&
          flowFrom(c).id == from.id &&
          flowTo(c).id == to.id) {
        select(c.id);
        return c;
      }
    }
    pushUndo();
    final c = _join(from, side, to);
    select(c.id);
    return c;
  }

  Block _shape(FlowShape kind, Rect r) => Block(
      type: BlockType.shape,
      x: r.left,
      y: r.top,
      w: r.width,
      h: r.height,
      content: {'shape': kind.wire, 'text': '', 'color': kind.color});

  Block _join(Block from, FlowSide side, Block to) {
    final like = _arrowLike(from.id)?.content;
    return addBlock(
        _arrow(from, side, to, {
          'text': _answerOf(from),
          if (like?['route'] case final r?) 'route': r,
          if (like?['heads'] case final h?) 'heads': h,
        }),
        recordUndo: false,
        exact: true);
  }

  Block _arrow(
      Block from, FlowSide? side, Block to, Map<String, dynamic> content,
      {FlowSide? into}) {
    final c = Block(type: BlockType.connector, x: 0, y: 0, content: {
      'from': FlowEnd(id: from.id, side: side, at: Offset.zero).toJson(),
      'to': FlowEnd(id: to.id, side: into, at: Offset.zero).toJson(),
      'text': '',
      ...content,
    });
    return framedArrow(c, flow.pathOf(c));
  }

  /// What the next arrow out of a decision says: Yes, then No. Nothing once
  /// both are there, or when the arrows already say something else, which is
  /// somebody with a question of another kind.
  String _answerOf(Block from) {
    if (FlowShape.ofBlock(from) != FlowShape.decision) return '';
    final said = {
      for (final c in blocks)
        if (c.type == BlockType.connector && flowFrom(c).id == from.id)
          '${c.content['text'] ?? ''}'.trim().toLowerCase()
    };
    final yes = strings.flowYes, no = strings.flowNo;
    if (said.isEmpty) return yes;
    if (said.length > 1) return '';
    if (said.single == yes.toLowerCase()) return no;
    return said.single == no.toLowerCase() ? yes : '';
  }

  /// The newest arrow, one on [shapeId] if there is one: somebody who made that
  /// one curved is drawing a curved chart, and should say so once.
  Block? _arrowLike(String shapeId) {
    final arrows = blocks.where((b) => b.type == BlockType.connector);
    return arrows.where((c) => flowTouches(c, shapeId)).lastOrNull ??
        arrows.lastOrNull;
  }

  /// [r] kept on the page, by the rule every box is kept there by.
  Rect _onPage(FlowShape kind, Rect r) {
    final b = _shape(kind, r);
    clampBlockToPage(b);
    return Rect.fromLTWH(b.x, b.y, b.w, b.h!);
  }

  /// Straight out from [side] if there is room, else the nearest place beside
  /// that. A chart grows without anybody clearing space for it first.
  Rect _roomFor(FlowShape kind, Rect from, FlowSide side) {
    final size = kind.size, out = side.out;
    final centre = from.center +
        Offset(out.dx * (from.width / 2 + kFlowGap + size.width / 2),
            out.dy * (from.height / 2 + kFlowGap + size.height / 2));
    final step = Offset(out.dy.abs() * (size.width + 40),
        out.dx.abs() * (size.height + 40));
    final taken = [
      for (final b in blocks)
        if (b.type != BlockType.connector && b.type != BlockType.ink && !b.locked)
          blockRect(b)
    ];
    Rect? first;
    for (final i in const [0, 1, -1, 2, -2, 3, -3, 4, 5, 6]) {
      final r = _onPage(
          kind,
          Rect.fromCenter(
              center: centre + step * i.toDouble(),
              width: size.width,
              height: size.height));
      first ??= r;
      if (!taken.any(r.inflate(8).overlaps)) return r;
    }
    return first!;
  }

  /// The chosen shapes and arrows, or nothing when anything else is chosen
  /// with them.
  List<Block> get flowSelection {
    final out = [
      for (final b in blocks)
        if (selectedIds.contains(b.id)) b
    ];
    return out.every((b) => b.type.isFlow) ? out : const [];
  }

  /// Change every shape in [shapes] to [kind]. One still at the size its kind
  /// arrives at takes the new kind's size, about the same middle; one somebody
  /// has sized keeps it. The same goes for its colour.
  void setFlowShape(List<Block> shapes, FlowShape kind) {
    pushUndo();
    for (final b in shapes) {
      if (b.type != BlockType.shape) continue;
      final old = FlowShape.ofBlock(b), was = old.size, r = blockRect(b);
      b.content = {
        ...b.content,
        'shape': kind.wire,
        if (b.content['color'] == old.color) 'color': kind.color,
      };
      final w = r.width == was.width ? kind.size.width : r.width;
      final h = r.height == was.height ? kind.size.height : r.height;
      b
        ..x = r.center.dx - w / 2
        ..y = r.center.dy - h / 2
        ..w = w
        ..h = h;
      clampBlockToPage(b);
      updateBlock(b);
    }
  }

  /// Set or, with null, clear one thing about [of]: a colour, an arrow's
  /// route, heads or dashes.
  void setFlowStyle(List<Block> of, String key, Object? value) {
    if (of.isEmpty) return;
    pushUndo();
    for (final b in of) {
      b.content = {
        for (final e in b.content.entries)
          if (e.key != key) e.key: e.value,
        if (value != null) key: value,
      };
      updateBlock(b);
    }
  }

  /// Put one end of an arrow somewhere else: onto [to], or loose at [at].
  void moveFlowEnd(Block c, {required bool start, Block? to, required Offset at}) {
    final key = start ? 'from' : 'to';
    // Both ends on one shape is an arrow to nowhere.
    if (to != null && (start ? flowTo(c) : flowFrom(c)).id == to.id) return;
    pushUndo();
    c.content = {
      ...c.content,
      key: FlowEnd(id: to?.id, at: at).toJson(c.content[key]),
    };
    framedArrow(c, flow.pathOf(c));
    updateBlock(c);
  }
}
