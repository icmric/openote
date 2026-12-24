/// Drawing a flowchart: every change to a shape or an arrow that a person can
/// make, each one step of undo. The canvas, the keyboard and the menus all
/// come through here.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../model/diagram_kinds.dart';
import '../model/diagram_layout.dart';
import '../model/diagram_plan.dart';
import '../model/diagram_starters.dart';
import '../model/diagram_walk.dart';
import '../model/flow_code.dart';
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../store/repository.dart' show Repository;
import '../study/flashcards.dart' show shapeAnswer;
import 'app_state.dart';
import 'diagram_blocks.dart';

/// Between a shape and the next one made from it.
const double kFlowGap = 56;

/// And with a word on the arrow, so that some of the line still shows.
const double _kFlowSaidGap = 92;

extension FlowchartOps on AppState {
  /// A new diagram with its top-left at [at], its first shape ready to type
  /// in. One step of undo.
  Block insertDiagram(DiagramKind kind, Offset at) {
    final l = strings;
    if (!kind.isPlaced) {
      return insertPlan(
          DiagramPlan.starter(kind, yes: l.flowYes, no: l.flowNo), at);
    }
    final first = insertPlan(
        placedStarter(kind, swot: [
          l.swotStrengths, l.swotWeaknesses, l.swotOpportunities, l.swotThreats, //
        ]),
        at);
    // Its first box is to be written in, where that is what it starts with.
    if (const {
      DiagramKind.process, DiagramKind.timeline, DiagramKind.criticalPath, //
      DiagramKind.journey, DiagramKind.venn, DiagramKind.fishbone,
      DiagramKind.sequence, DiagramKind.system, DiagramKind.forces,
    }.contains(kind)) {
      writeOver(first);
    }
    return first;
  }

  /// Put [plan] on the page with its top-left at [at]. One step of undo.
  Block insertPlan(DiagramPlan plan, Offset at) {
    pushUndo();
    final put = blocksOfPlan(plan, (all) => _wholeOnPage(all, at), said: _saidIn);
    final added = [
      for (final b in put)
        addBlock(
            b.type == BlockType.connector
                ? framedArrow(b, flow.pathOf(b))
                : b,
            recordUndo: false,
            exact: put.length > 1)
    ];
    final first = added.firstWhere((b) => b.type == BlockType.shape,
        orElse: () => added.first);
    if (plan.shapes.firstOrNull?.words.isEmpty ?? false) {
      plan.placed ? select(first.id) : writeOver(first);
    } else if (plan.placed) {
      selectMany({for (final b in added) b.id});
    } else {
      select(first.id);
    }
    return first;
  }

  /// [s]'s words, under its picture if that could be stored.
  String _saidIn(PlanShape s) {
    final p = s.picture;
    if (p == null) return s.words;
    final hash = tryAddBlob(p.bytes, Repository.sniffMime(p.bytes));
    if (hash == null) return s.words;
    final size = ' =${p.size.width.round()}x${p.size.height.round()}';
    return ['![](sha256:$hash$size)', if (s.words.isNotEmpty) s.words]
        .join('\n');
  }

  /// How far to move [boxes] so that the first starts at [at], or as near as
  /// keeps them all on the page together.
  Offset _wholeOnPage(List<Rect> boxes, Offset at) {
    final box = boxes.reduce((a, b) => a.expandToInclude(b));
    final whole = Block(
        type: BlockType.shape,
        x: at.dx,
        y: at.dy,
        w: box.width,
        h: box.height);
    clampBlockToPage(whole);
    return Offset(whole.x, whole.y) - box.topLeft;
  }

  List<Block> wholeDiagram(Iterable<Block> from) => wholeDiagramIn(blocks, from);

  /// Whether [chosen] are part of something there is a way to line up.
  bool canTidy(List<Block> chosen) =>
      chosen.isNotEmpty &&
      !chosen.any(isPlaced) &&
      wholeDiagram(chosen)
              .where((b) => b.type == BlockType.shape)
              .take(2)
              .length >
          1;

  /// Go through the diagram [chosen] is in from its start, or from [from].
  /// Nothing happens where there is no arrow to follow.
  /// One with sums in it is run, and that is always from its start: a sum half
  /// way down needs the ones before it.
  void walkDiagram(List<Block> chosen, {Block? from}) {
    final pageId = this.pageId;
    final all = wholeDiagram(chosen), start = walkStart(all);
    if (start == null || pageId == null) return;
    select(null);
    final run = FlowProgram.of(all, start.id);
    diagramWalk.value = DiagramWalk.from(
        pageId, (run == null ? from ?? start : start).id, run);
  }

  /// Whether going through the diagram [chosen] is in works something out.
  bool canRun(List<Block> chosen) {
    final all = wholeDiagram(chosen), start = walkStart(all);
    return start != null && FlowProgram.of(all, start.id) != null;
  }

  /// Put [code] on the page beside the diagram the shape [id] is in.
  void addFlowCode(String id, String code) {
    final shape = blockById(id);
    if (shape == null) return;
    var r = blockRect(shape);
    for (final b in wholeDiagram([shape])) {
      if (b.type == BlockType.shape) r = r.expandToInclude(blockRect(b));
    }
    var at = Offset(r.right + 48, r.top);
    final size = Size(400, 40 + 19.0 * code.split('\n').length);
    if (blocks.any((b) =>
        b.type != BlockType.connector && blockRect(b).overlaps(at & size))) {
      at = Offset(r.left,
          blocks.fold(r.bottom, (m, b) => math.max(m, blockRect(b).bottom)) + 32);
    }
    diagramWalk.value = null;
    final b = addBlock(Block(
        type: BlockType.code,
        x: at.dx,
        y: at.dy,
        w: size.width,
        content: {'language': 'python', 'source': code}));
    select(b.id);
  }

  /// The shapes that flashcards are made from when [chosen] is: those there are
  /// several of, or else every one in the diagram that says something.
  List<Block> cardShapes(List<Block> chosen) {
    List<Block> saying(Iterable<Block> of) =>
        [for (final b in of) if (shapeAnswer(b).isNotEmpty) b];
    final some = saying(chosen);
    return some.length > 1 ? some : saying(wholeDiagram(chosen));
  }

  /// Study the words of [shapes] as flashcards, or no longer.
  void setShapeCards(List<Block> shapes, bool on) {
    pushUndo();
    for (final b in shapes) {
      final c = {...b.content};
      on ? c['card'] = true : c.remove('card');
      b.content = c;
      updateBlock(b);
    }
  }

  bool canWalk(List<Block> chosen) =>
      chosen.isNotEmpty && walkStart(wholeDiagram(chosen)) != null;

  /// Line up the whole of the diagram [chosen] is in, about where it is now.
  /// A pinned shape stays where it is and the rest go round it.
  void tidyDiagram(Iterable<Block> chosen) {
    final all = wholeDiagram(chosen);
    if (!canTidyBlocks(all)) return;
    pushUndo();
    for (final b in tidyBlocks(blocks, all,
        rectOf: blockRect,
        place: _wholeOnPage,
        move: moveBy,
        settle: clampBlockToPage)) {
      if (b.type == BlockType.connector) framedArrow(b, flow.pathOf(b));
      updateBlock(b);
    }
  }

  /// The next shape out of [side] of [from], joined to it, ready to type in.
  /// [beside] puts it next to a shape already joined to [from], that shape's
  /// [along] side, and makes it one more of the same.
  Block? addFlowShape(Block from, FlowSide side,
      {FlowShape? kind, Offset? centre, Block? beside, FlowSide? along}) {
    if (from.type != BlockType.shape) return null;
    if (isPlaced(from) && centre == null && kind == null) {
      return _onePlaced(from, side);
    }
    pushUndo();
    // In a mind map or a database the next one is one more of the same: like
    // the last thing out of this one, or else like this one. In a flowchart
    // it is a step.
    final layout = from.content['layout'];
    Block? like = beside;
    if (kind == null && like == null && isPlaced(from)) {
      like = from;
    } else if (kind == null && like == null && layout != null) {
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
    final at = beside != null
        ? _roomBeside(kind, blockRect(beside), along!)
        : centre == null
        ? _roomFor(kind, blockRect(from), side,
            gap: side.out.dx != 0 && _answerOf(from).isNotEmpty
                ? _kFlowSaidGap
                : kFlowGap)
        : _onPage(kind, Rect.fromCenter(
            center: centre, width: kind.size.width, height: kind.size.height));
    final next = flowShapeBlock(kind, at);
    // Part of the same diagram, so lined up as it is.
    if (layout != null) next.content['layout'] = layout;
    if (like?.content['color'] case final c?) next.content['color'] = c;
    addBlock(next, recordUndo: false, exact: true);
    _join(from, side, next);
    writeOver(next);
    return next;
  }

  /// One more in a diagram whose places mean something: made just as [from]
  /// is, where the next of its kind goes.
  Block? _onePlaced(Block from, FlowSide side) {
    final across = side.out.dx != 0;
    if (from.content['layout'] == kLifelineLayout) {
      final all = _lifelinesWith(from), i = all.indexOf(from);
      if (!across) {
        if (side != FlowSide.bottom || all.length < 2) return null;
        final c = _say(from, all[i + 1 < all.length ? i + 1 : i - 1]);
        select(c.id, edit: true);
        return c;
      }
      pushUndo();
      final last = all.last;
      final step = all.length > 1 ? last.x - all[all.length - 2].x : last.w + 70;
      return _alike(last, Offset(math.max(step, last.w + 20), 0), all.length);
    }
    if (from.content['layout'] == kLineLayout && across) {
      if (_oneAlong(from) case final next?) return next;
    }
    final r = blockRect(from);
    pushUndo();
    // Straight out, or else a row over: never on top of anything.
    final taken = [
      for (final b in blocks)
        if (b.type == BlockType.shape && !isFrame(b)) blockRect(b)
    ];
    final aside = across ? Offset(0, r.height + 24) : Offset(r.width + 24, 0);
    final out = Offset(side.out.dx * (r.width + kFlowGap),
        side.out.dy * (r.height + kFlowGap));
    var by = out;
    for (var i = 0; i < 12; i++) {
      by = out + aside * i.toDouble();
      final to = r.shift(by);
      if (to.left >= 0 && to.top >= 0 && !taken.any(to.inflate(4).overlaps)) break;
    }
    final next = _alike(from, by, null);
    addBlock(
        _arrow(from, side, next, {
          for (final e in _arrowLike(from.id)?.content.entries ??
              const <MapEntry<String, dynamic>>[])
            if (const {'route', 'heads', 'color', 'lineWidth', 'tips', 'radius'}
                .contains(e.key))
              e.key: e.value,
        }),
        recordUndo: false,
        exact: true);
    return next;
  }

  /// Another [b], [by] from it and with nothing written in it. The [nth] of a
  /// row has the colour that is next.
  Block _alike(Block b, Offset by, int? nth) {
    final r = blockRect(b).shift(by);
    final next = flowShapeBlock(FlowShape.ofBlock(b), r)
      ..content = {
        ...b.content,
        'text': '',
        if (nth != null) 'color': kPlacedColours[nth % kPlacedColours.length],
      };
    next.content.remove('card');
    addBlock(next, recordUndo: false, exact: true);
    writeOver(next);
    return next;
  }

  /// One more along the line [from] is joined to: after the last there is, on
  /// the other side of it, and the line made longer when it runs out.
  Block? _oneAlong(Block from) {
    bool onLine(Block c) =>
        c.type == BlockType.connector &&
        flowTo(c).on != null &&
        flowFrom(c).id != null;
    final mine = blocks.where((c) => onLine(c) && flowFrom(c).id == from.id).firstOrNull;
    final line = mine == null ? null : blockById(flowTo(mine).id ?? '');
    if (line == null || !FlowLook.of(line).hasOwnPath) return null;
    final along = [
      for (final c in blocks)
        if (onLine(c) && flowTo(c).id == line.id)
          if (blockById(flowFrom(c).id!) case final b?) (box: b, arrow: c)
    ]..sort((a, b) => a.box.x.compareTo(b.box.x));
    final l = blockRect(line), last = along.last, at = blockRect(last.box);
    bool over(Block b) => blockRect(b).center.dy < l.center.dy;
    final xs = {for (final a in along) a.box.x.round()}.toList()..sort();
    final step = xs.length > 1
        ? (xs.last - xs[xs.length - 2]).toDouble()
        : at.width + 12;
    // Two to a place, as a fish has bones, or one after another.
    final paired = along.length > xs.length;
    final here = along.where((a) => a.box.x.round() == xs.last).length;
    final fill = paired && here == 1;
    final dx = fill ? 0.0 : step;
    final top = paired && !fill || !over(last.box);
    final beside = along.where((a) => over(a.box) == top).lastOrNull;
    final y = beside != null
        ? blockRect(beside.box).top
        : 2 * l.center.dy - at.bottom;
    pushUndo();
    final met = l.left + flowTo(last.arrow).on!.dx * l.width;
    final more = met + dx + math.min(l.right - met, step) - l.right;
    if (more > 0) {
      for (final c in blocks) {
        if (c.type != BlockType.connector || flowFrom(c).id != line.id) continue;
        final end = blockById(flowTo(c).id ?? '');
        if (end == null || (flowFrom(c).on?.dx ?? 0) < .99) continue;
        moveBy(end, more, 0);
        updateBlock(end);
      }
      _stretch(line, more, 0);
    }
    final next = _alike(last.box, Offset(dx, y - at.top), along.length);
    final c = Block(type: BlockType.connector, x: 0, y: 0, content: {
      ...last.arrow.content,
      'text': '',
      if (last.arrow.content['color'] == last.box.content['color'])
        'color': next.content['color'],
      'from': FlowEnd(
              id: next.id, at: Offset.zero, on: Offset(flowFrom(last.arrow).on?.dx ?? .5, top ? 1 : 0))
          .toJson(),
      'to': FlowEnd(
              id: line.id,
              at: Offset.zero,
              on: Offset((met + dx - line.x) / line.w, .5))
          .toJson(),
    });
    addBlock(framedArrow(c, flow.pathOf(c)), recordUndo: false, exact: true);
    return next;
  }

  /// Make [b] larger by [w] and [h], with every arrow on it still where it is.
  /// One at its very end stays at the end.
  void _stretch(Block b, double w, double h) {
    final r = blockRect(b);
    b
      ..w = r.width + w
      ..h = r.height + h;
    updateBlock(b);
    double at(double v, double was, double now) => v > .99 ? v : v * was / now;
    for (final c in blocks) {
      if (c.type != BlockType.connector || !flowTouches(c, b.id)) continue;
      c.content = {
        ...c.content,
        for (final (k, e) in [('from', flowFrom(c)), ('to', flowTo(c))])
          if (e.id == b.id && e.on != null)
            k: FlowEnd(
                    id: e.id,
                    side: e.side,
                    at: e.at,
                    on: Offset(at(e.on!.dx, r.width, b.w), at(e.on!.dy, r.height, b.h!)))
                .toJson(),
      };
      framedArrow(c, flow.pathOf(c));
      updateBlock(c);
    }
  }

  /// Everybody in the sequence diagram [one] is in, from the left: those whose
  /// lines start where its line does.
  List<Block> _lifelinesWith(Block one) => [
        for (final b in blocks)
          if (b.type == BlockType.shape &&
              b.content['layout'] == kLifelineLayout &&
              (blockRect(b).top - blockRect(one).top).abs() < 60)
            b
      ]..sort((a, b) => a.x.compareTo(b.x));

  /// The next thing [a] says to [b], under all that was said before.
  Block _say(Block a, Block b) {
    const apart = 45.0;
    pushUndo();
    final all = _lifelinesWith(a), ids = {for (final x in all) x.id};
    var last = blockRect(a).top + (FlowLook.of(a).stem ?? 0);
    for (final c in blocks) {
      if (c.type != BlockType.connector || !ids.contains(flowFrom(c).id)) continue;
      last = math.max(last, flow.pathOf(c).start.dy);
    }
    final y = last + apart;
    for (final x in all) {
      final more = y + apart - blockRect(x).bottom;
      if (more > 0) _stretch(x, 0, more);
    }
    FlowEnd on(Block x) => FlowEnd(
        id: x.id,
        at: Offset.zero,
        on: Offset(.5, (y - blockRect(x).top) / blockRect(x).height));
    final c = Block(type: BlockType.connector, x: 0, y: 0, content: {
      'from': on(a).toJson(),
      'to': on(b).toJson(),
      'text': '',
      'route': 'straight',
      'heads': 'end',
    });
    return addBlock(framedArrow(c, flow.pathOf(c)), recordUndo: false, exact: true);
  }

  /// Write in [b] while the arrow keys still draw ([flowThroughId]).
  void writeOver(Block b) {
    select(b.id, edit: true);
    flowThroughId = b.id;
  }

  /// What an arrow key does out of [from]: the next shape that way. In a mind
  /// map or a tree the way across is one more beside it, out of the same shape
  /// as this one, and the way back is the shape it came from.
  Block? flowNext(Block from, FlowSide side) {
    final layout = DiagramLayout.of(from.content['layout']);
    final into = blocks
        .where((c) => c.type == BlockType.connector && flowTo(c).id == from.id)
        .firstOrNull;
    final parent = into == null ? null : blockById(flowFrom(into).id ?? '');
    final tree = switch (layout) {
      DiagramLayout.mind || DiagramLayout.down || DiagramLayout.up => true,
      DiagramLayout.left || DiagramLayout.right => parent != null &&
          FlowShape.ofBlock(parent) == FlowShape.decision,
      _ => false,
    };
    if (!tree) return addFlowShape(from, side);
    if (parent == null) {
      return addFlowShape(
          from,
          layout == DiagramLayout.mind && side.out.dy != 0
              ? FlowSide.right
              : side);
    }
    final out = switch (layout!) {
      DiagramLayout.up => FlowSide.top,
      DiagramLayout.right => FlowSide.right,
      DiagramLayout.left => FlowSide.left,
      DiagramLayout.mind =>
        blockRect(from).center.dx < blockRect(parent).center.dx
            ? FlowSide.left
            : FlowSide.right,
      _ => FlowSide.bottom,
    };
    if (side == out) return addFlowShape(from, side);
    if (side == out.opposite) {
      select(parent.id);
      return parent;
    }
    return addFlowShape(parent, out, beside: from, along: side);
  }

  /// Take away a shape nothing was written in, and go back to the one it came
  /// from. Not one that other shapes hang on: that takes Delete.
  void takeBackFlow(Block b) {
    if (!canTakeBackFlow(b)) return;
    final on = _arrowsOn(b).firstOrNull;
    final back = on == null ? null : blockById(flowFrom(on).id ?? '');
    select(b.id);
    removeSelected();
    select(back?.id);
  }

  bool canTakeBackFlow(Block b) {
    if (b.type != BlockType.shape ||
        '${b.content['text'] ?? ''}'.trim().isNotEmpty) {
      return false;
    }
    final on = _arrowsOn(b);
    return on.isEmpty || on.length == 1 && flowTo(on.single).id == b.id;
  }

  List<Block> _arrowsOn(Block b) => [
        for (final c in blocks)
          if (c.type == BlockType.connector && flowTouches(c, b.id)) c
      ];

  /// Where [way] goes from [at], a shape or an arrow: out of a shape along the
  /// arrow on that side, and from an arrow on to the shape it leads to. Null
  /// with nothing that way.
  Block? flowStop(Block at, FlowSide way) {
    double along(Offset v) => v.dx * way.out.dx + v.dy * way.out.dy;
    double across(Offset v) => (v.dx * way.out.dy).abs() + (v.dy * way.out.dx).abs();
    // The nearest of [all] that is more that way than it is to a side.
    Block? nearest(Offset from, Iterable<(Block, Offset)> all,
        {bool wide = false}) {
      Block? best;
      var score = double.infinity;
      for (final (b, to) in all) {
        final v = to - from, on = along(v), off = across(v);
        if (on <= 1 || !wide && off > on) continue;
        if (on + 2 * off < score) {
          score = on + 2 * off;
          best = b;
        }
      }
      return best;
    }

    final arrows = [
      for (final c in blocks)
        if (c.type == BlockType.connector && c.id != at.id) c
    ];
    (Block, Offset) shape(Block b) => (b, blockRect(b).center);
    if (at.type == BlockType.connector) {
      final path = flow.pathOf(at), from = path.middle;
      final ends = {flowFrom(at).id, flowTo(at).id}..remove(null);
      final joined = [
        for (final id in ends)
          if (blockById(id!) case final b?) shape(b)
      ];
      return nearest(from, joined) ??
          nearest(from, [
            for (final c in arrows)
              if (ends.any((id) => flowTouches(c, id!)))
                (c, flow.pathOf(c).middle)
          ]) ??
          nearest(from, joined, wide: true);
    }
    final from = blockRect(at).center;
    final out = <(Block, Offset)>[], round = <(Block, Offset)>[];
    for (final c in arrows) {
      if (!flowTouches(c, at.id)) continue;
      final path = flow.pathOf(c), starts = flowFrom(c).id == at.id;
      final leaves = -(starts ? path.startDirection : path.endDirection);
      (along(leaves) > .7 ? out : round).add((c, path.middle));
    }
    return nearest(from, out, wide: true) ??
        nearest(from, round) ??
        nearest(from, [
          for (final b in blocks)
            if (b.id != at.id &&
                b.type != BlockType.connector &&
                b.type != BlockType.ink &&
                !b.locked)
              shape(b)
        ], wide: true);
  }

  /// Start joining [from] to a shape already there ([flowJoin]), with the
  /// nearest it is not joined to picked. False with no other shape.
  bool startFlowJoin(Block from) {
    final at = blockRect(from).center;
    double far(Block b) => (blockRect(b).center - at).distance;
    final others = [
      for (final b in blocks)
        if (_joinable(b, from.id)) b
    ]..sort((a, b) => far(a).compareTo(far(b)));
    if (others.isEmpty) return false;
    final loose = others.where((b) => !blocks.any((c) =>
        c.type == BlockType.connector &&
        flowTouches(c, b.id) &&
        flowTouches(c, from.id)));
    select(from.id);
    flowJoin.value = (from: from.id, to: (loose.firstOrNull ?? others.first).id);
    return true;
  }

  bool _joinable(Block b, String from) =>
      b.type == BlockType.shape && b.id != from && !b.locked;

  /// Pick another shape to join, [way] from the one picked now.
  void aimFlowJoin(FlowSide way) {
    final j = flowJoin.value, now = blockById(j?.to ?? '');
    if (j == null || now == null) return;
    final from = blockRect(now).center;
    Block? best;
    var score = double.infinity;
    for (final b in blocks) {
      if (b.id == j.to || !_joinable(b, j.from)) continue;
      final v = blockRect(b).center - from;
      final on = v.dx * way.out.dx + v.dy * way.out.dy;
      if (on <= 1) continue;
      final s = on + 2 * ((v.dx * way.out.dy).abs() + (v.dy * way.out.dx).abs());
      if (s < score) {
        score = s;
        best = b;
      }
    }
    if (best != null) flowJoin.value = (from: j.from, to: best.id);
  }

  void finishFlowJoin() {
    final j = flowJoin.value;
    flowJoin.value = null;
    final from = blockById(j?.from ?? ''), to = blockById(j?.to ?? '');
    if (from != null && to != null) connectFlow(from, null, to);
  }

  /// Join two shapes. Asked for an arrow that is already there, it picks that
  /// one up rather than drawing a second on top of it.
  /// With no [side] it leaves by whichever is nearest.
  Block? connectFlow(Block from, FlowSide? side, Block to) {
    if (from.id == to.id ||
        from.type != BlockType.shape ||
        to.type != BlockType.shape) {
      return null;
    }
    if (from.content['layout'] == kLifelineLayout &&
        to.content['layout'] == kLifelineLayout) {
      final c = _say(from, to);
      select(c.id);
      return c;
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

  Block _join(Block from, FlowSide? side, Block to) {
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
    final b = flowShapeBlock(kind, r);
    clampBlockToPage(b);
    return Rect.fromLTWH(b.x, b.y, b.w, b.h!);
  }

  /// Straight out from [side] if there is room, else the nearest place beside
  /// that. A chart grows without anybody clearing space for it first.
  Rect _roomFor(FlowShape kind, Rect from, FlowSide side,
      {double gap = kFlowGap}) {
    final size = kind.size, out = side.out;
    final centre = from.center +
        Offset(out.dx * (from.width / 2 + gap + size.width / 2),
            out.dy * (from.height / 2 + gap + size.height / 2));
    final step = Offset(out.dy.abs() * (size.width + 40),
        out.dx.abs() * (size.height + 40));
    return _firstFree(kind, [
      for (final i in const [0, 1, -1, 2, -2, 3, -3, 4, 5, 6])
        centre + step * i.toDouble()
    ]);
  }

  /// Next to [by] on its [side], past whatever is there already.
  Rect _roomBeside(FlowShape kind, Rect by, FlowSide side) {
    final size = kind.size, out = side.out;
    final first = by.center +
        Offset(out.dx * (by.width / 2 + 40 + size.width / 2),
            out.dy * (by.height / 2 + 40 + size.height / 2));
    final step = Offset(out.dx * (size.width + 40), out.dy * (size.height + 40));
    return _firstFree(
        kind, [for (var i = 0; i < 12; i++) first + step * i.toDouble()]);
  }

  /// [kind] at the first of [centres] that is on nothing else.
  Rect _firstFree(FlowShape kind, List<Offset> centres) {
    final size = kind.size;
    final taken = [
      for (final b in blocks)
        if (b.type != BlockType.connector &&
            b.type != BlockType.ink &&
            !b.locked &&
            !isFrame(b))
          blockRect(b)
    ];
    Rect? first;
    for (final centre in centres) {
      final r = _onPage(
          kind,
          Rect.fromCenter(
              center: centre,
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
  void setFlowShape(List<Block> shapes, FlowShape kind, {bool undo = true}) {
    if (undo) pushUndo();
    for (final b in shapes) {
      if (b.type != BlockType.shape) continue;
      final old = FlowShape.ofBlock(b), was = old.size, r = blockRect(b);
      b.content = {
        for (final e in b.content.entries)
          if (!kFlowShapeKeys.contains(e.key)) e.key: e.value,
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
  /// route, heads or dashes. What another app said about the same thing in
  /// more detail goes with it.
  void setFlowStyle(List<Block> of, String key, Object? value,
          {bool undo = true}) =>
      setFlowLook(of, {key: value}, undo: undo);

  /// The same for several things at once.
  void setFlowLook(List<Block> of, Map<String, Object?> look,
      {bool undo = true}) {
    if (of.isEmpty) return;
    if (undo) pushUndo();
    final over = {
      ...look.keys,
      for (final key in look.keys)
        ...switch (key) {
          'color' => const {...kFlowColourKeys, 'exact'},
          'heads' => const {'tips', 'tipSize'},
          'route' => const {'bends', 'label', 'radius'},
          'dash' => const {'dashes'},
          _ => const <String>{},
        }
    };
    for (final b in of) {
      b.content = {
        for (final e in b.content.entries)
          if (!over.contains(e.key)) e.key: e.value,
        for (final e in look.entries)
          if (e.value != null) e.key: e.value,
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
    }
      ..remove('bends')
      ..remove('label');
    framedArrow(c, flow.pathOf(c));
    updateBlock(c);
  }
}
