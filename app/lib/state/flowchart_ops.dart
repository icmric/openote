/// Drawing a flowchart: every change to a shape or an arrow that a person can
/// make, each one step of undo. The canvas, the keyboard and the menus all
/// come through here.
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../model/arrow_sorts.dart';
import '../model/diagram_kinds.dart';
import '../model/diagram_layout.dart';
import '../model/diagram_plan.dart';
import '../model/diagram_starters.dart';
import '../model/diagram_walk.dart';
import '../model/flow_code.dart';
import '../model/answers.dart';
import '../model/flow_look.dart';
import '../model/flow_parts.dart';
import '../model/logic_run.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import '../store/repository.dart' show Repository;
import '../study/flashcards.dart' show shapeAnswer;
import 'app_state.dart';
import 'number_line_ops.dart';
import 'diagram_blocks.dart';

/// Between a shape and the next one made from it.
const double kFlowGap = 56;

/// And with a word on the arrow, so that some of the line still shows.
const double _kFlowSaidGap = 92;

/// What a shape was before it was gone through the others from, so that coming
/// back round to that is coming back to exactly it.
final _changed = Expando<
    ({
      FlowPart? was,
      Map<String, dynamic> content,
      Rect rect,
      Offset put,
      FlowPart? part,

      /// The ends that were on it, by their arrow.
      Map<String, (Object?, Object?)> ends,
    })>();

/// A way in or [out] of the logic gate [gate] that nothing is on: which of its
/// ports it is, and where on the page a switch or a lamp for it goes.
typedef GateEnd = ({String gate, Offset port, bool out, Rect at});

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
    diagramsHeld = true;
    final added = [
      for (final b in put)
        addBlock(
            b.type == BlockType.connector
                ? framedArrow(b, flow.pathOf(b))
                : b,
            recordUndo: false,
            exact: put.length > 1)
    ];
    diagramsHeld = false;
    markDirty();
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
      canTidyBlocks(wholeDiagram(chosen)) &&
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
    if (pageId == null) return;
    if (LogicRun.of(all) case final gates?) {
      select(null);
      logicPlay.value = LogicPlay(pageId, gates.inputs.first, const {}, gates.solve(const {}));
      return;
    }
    if (start == null) return;
    select(null);
    final run = FlowProgram.of(all, start.id);
    diagramWalk.value = DiagramWalk.from(
        pageId, (run == null ? from ?? start : start).id, run);
  }

  /// Whether going through the diagram [chosen] is in works something out.
  bool canRun(List<Block> chosen) {
    final all = wholeDiagram(chosen), start = walkStart(all);
    if (LogicRun.of(all) != null) return true;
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

  bool canWalk(List<Block> chosen) {
    if (chosen.isEmpty) return false;
    final all = wholeDiagram(chosen);
    return LogicRun.of(all) != null || walkStart(all) != null;
  }

  /// Line up the whole of the diagram [chosen] is in, about where it is now.
  /// A pinned shape stays where it is and the rest go round it. One that is
  /// lined up already is turned to go the other way: across, or down again.
  void tidyDiagram(Iterable<Block> chosen) {
    final all = wholeDiagram(chosen);
    if (!canTidyBlocks(all)) return;
    pushUndo();
    final shapes = [for (final b in all) if (b.type == BlockType.shape) b];
    final was = [for (final b in shapes) blockRect(b).topLeft];
    List<Block> tidy([DiagramLayout? as]) => tidyBlocks(blocks, all,
        as: as,
        rectOf: blockRect,
        place: _wholeOnPage,
        move: moveBy,
        settle: clampBlockToPage);
    var changed = tidy();
    final still = [
      for (final (i, b) in shapes.indexed) (blockRect(b).topLeft - was[i]).distance
    ].every((d) => d < 1);
    final now = layoutOf(all, blockRect);
    final mind = shapes.any((b) => diagramKindOf(b) == DiagramKind.mindMap);
    // Gates only ever go across: what comes out of one is on its right.
    final next = shapes.any((b) => FlowPart.of(b)?.isGate ?? false) ? null : switch (now) {
      DiagramLayout.ring => null,
      DiagramLayout.down || DiagramLayout.up =>
        mind ? DiagramLayout.mind : DiagramLayout.right,
      DiagramLayout.right || DiagramLayout.left => DiagramLayout.down,
      DiagramLayout.mind => DiagramLayout.down,
    };
    if (still && next != null) {
      for (final b in shapes) {
        if (b.content['layout'] != null) b.content = {...b.content, 'layout': next.name};
      }
      changed = {...changed, ...tidy(next)}.toList();
    }
    for (final b in changed) {
      if (b.type == BlockType.connector) framedArrow(b, flow.pathOf(b));
      updateBlock(b);
    }
  }

  /// The next shape out of [side] of [from], joined to it, ready to type in.
  /// [beside] puts it next to a shape already joined to [from], that shape's
  /// [along] side, and makes it one more of the same.
  Block? addFlowShape(Block from, FlowSide side,
      {FlowPart? part, Offset? centre, Block? beside, FlowSide? along, Offset? port}) {
    if (from.type != BlockType.shape) return null;
    if (isPlaced(from) && centre == null && part == null) {
      return _onePlaced(from, side);
    }
    pushUndo();
    // In a mind map or a database the next one is one more of the same: like
    // the last thing out of this one, or else like this one. In a flowchart
    // it is a step.
    final layout = from.content['layout'];
    Block? like = beside;
    if (part == null && like == null && isPlaced(from)) {
      like = from;
    } else if (part == null && like == null && layout != null) {
      final last = blocks
          .where((c) =>
              c.type == BlockType.connector && flowFrom(c).id == from.id)
          .lastOrNull;
      like = blocks
              .where((b) => last != null && b.id == flowTo(last).id)
              .firstOrNull ??
          (FlowShape.ofBlock(from) == FlowShape.decision ? null : from);
    }
    part ??= like == null ? FlowPart.step : FlowPart.of(like) ?? FlowPart.step;
    final turn = part.wired ? FlowPart.turnOf(from) : 0, size = part.sizeAt(turn);
    final at = beside != null
        ? _roomBeside(size, blockRect(beside), along!)
        : centre == null
        ? _roomFor(size, blockRect(from), side,
            gap: side.out.dx != 0 && _answerOf(from).isNotEmpty
                ? _kFlowSaidGap
                : kFlowGap)
        : _onPage(
            Rect.fromCenter(center: centre, width: size.width, height: size.height));
    final next = flowPartBlock(part, at, turn);
    // Part of the same diagram, so lined up as it is.
    for (final k in const ['layout', 'diagram', 'whole']) {
      if (from.content[k] case final v?) next.content[k] = v;
    }
    if (like != null && _plainOf(like.content)['color'] != null) {
      next.content['color'] = _plainOf(like.content)['color'];
    }
    addBlock(next, recordUndo: false, exact: true);
    // What goes in is what the line comes from.
    final into = FlowPart.of(next) == FlowPart.gateIn || _feeds(from, side, next);
    final c = into ? _join(next, FlowSide.right, from) : _join(from, side, next);
    if (port != null) {
      c.content = {
        ...c.content,
        into ? 'to' : 'from': FlowEnd(id: from.id, at: Offset.zero, on: port).toJson(),
      };
      updateBlock(framedArrow(c, flow.pathOf(c)));
    }
    if (_letterFor(next) case final said?) {
      next.content = {...next.content, 'text': said, 'auto': said};
      updateBlock(next);
      select(next.id);
      return next;
    }
    writeOver(next);
    return next;
  }

  /// Whether [next], put on the left of the gate [from], is a gate that goes in
  /// to it.
  bool _feeds(Block from, FlowSide side, Block next) =>
      side == FlowSide.left &&
      (FlowPart.of(from)?.isGate ?? false) &&
      (FlowPart.of(next)?.isGate ?? false);

  /// One more in a diagram whose places mean something: made just as [from]
  /// is, where the next of its kind goes.
  Block? _onePlaced(Block from, FlowSide side) {
    if (numberLineOf(from) != null) return addToNumberLine(from, side);
    final across = side.out.dx != 0;
    if (isGateLetter(from)) {
      return side == FlowSide.right
          ? addFlowShape(from, side, part: FlowPart.and)
          : null;
    }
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
    final into = _feeds(from, side, next);
    addBlock(
        _arrow(into ? next : from, into ? FlowSide.right : side, into ? from : next, {
          for (final e in _plainOf(_arrowLike(from.id)?.content).entries)
            if (const {'route', 'heads', 'color', 'lineWidth', 'tips', 'radius'}
                .contains(e.key))
              e.key: e.value,
        }),
        recordUndo: false,
        exact: true);
    return next;
  }

  /// Every way in and out of the gates among [diagram] that nothing is on, and
  /// where the switch or the lamp for it goes.
  List<GateEnd> openGateEnds(Iterable<Block> diagram) {
    final gates = [
      for (final b in diagram)
        if (b.type == BlockType.shape && !b.locked && (FlowPart.of(b)?.isGate ?? false)) b
    ];
    if (gates.isEmpty) return const [];
    final on = <String, List<(FlowEnd, bool)>>{};
    for (final c in blocks) {
      if (c.type != BlockType.connector) continue;
      final a = flowFrom(c), b = flowTo(c);
      if (a.id case final id?) (on[id] ??= []).add((a, true));
      if (b.id case final id?) (on[id] ??= []).add((b, false));
    }
    final taken = [
      for (final b in blocks)
        if (b.type != BlockType.connector && !isFrame(b)) blockRect(b)
    ];
    final size = FlowPart.gateIn.sizeAt(), out = <GateEnd>[];
    for (final g in gates) {
      final r = blockRect(g), part = FlowPart.of(g)!, ports = part.ports()!;
      final has = on[g.id] ?? const [];
      final ways = [
        for (final (i, p) in ports.indexed)
          if (!has.any((h) => h.$1.on == null
              ? i == ports.length - 1 && part.isWayOut(h.$1, first: h.$2)!
              : (h.$1.on! - p).distance < .05))
            (p, i == ports.length - 1)
      ];
      final free = ways.where((w) => !w.$2).length;
      for (final (i, (p, leaves)) in ways.indexed) {
        // Two of them are further apart than the ways in they are for.
        final aside = leaves || free < 2 ? 0.0 : i == 0 ? -9.0 : 9.0;
        final from = r.topLeft + Offset(p.dx * r.width, p.dy * r.height);
        Rect at(double far, double down) => Rect.fromCenter(
            center: from +
                Offset((leaves ? 1 : -1) * (far + size.width / 2), aside + down),
            width: size.width,
            height: size.height);
        for (final (far, down) in const [
          (60.0, 0.0), (60.0, 18.0), (60.0, -18.0), (32.0, 0.0), (90.0, 0.0), //
          (60.0, 40.0), (60.0, -40.0), (90.0, 40.0), (90.0, -40.0),
        ]) {
          final to = at(far, down);
          if (to.left < 0 || to.top < AppState.contentTop || taken.any(to.inflate(3).overlaps)) continue;
          taken.add(to);
          out.add((gate: g.id, port: p, out: leaves, at: to));
          break;
        }
      }
    }
    return out;
  }

  /// Put a switch or a lamp on [end], joined and with a name to type over.
  Block? addGateEnd(GateEnd end) {
    final gate = blockById(end.gate);
    if (gate == null) return null;
    return addFlowShape(gate, end.out ? FlowSide.right : FlowSide.left,
        part: end.out ? FlowPart.gateOut : FlowPart.gateIn,
        centre: end.at.center,
        port: end.port);
  }

  /// What the letter [b] is called when nobody has said: the next that its
  /// diagram has not used, from Q for what comes out. Null for anything else.
  String? _letterFor(Block b) {
    if (!isGateLetter(b) || '${b.content['text'] ?? ''}'.trim().isNotEmpty) return null;
    final whole = wholeDiagram([b]);
    FlowPart? part(FlowEnd e) => switch (blockById(e.id ?? '')) {
          final Block on => FlowPart.of(on),
          _ => null,
        };
    final ends = whole.any((c) {
      if (c.type != BlockType.connector || !flowTouches(c, b.id)) return false;
      final from = flowFrom(c), to = flowTo(c);
      return wireGoesOn(part(from), from, part(to), to) == (to.id == b.id);
    });
    final used = {
      for (final o in whole)
        if (isGateLetter(o)) plainTextOf('${o.content['text'] ?? ''}').trim().toUpperCase()
    };
    const all = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ'; // stays-english: names of signals
    return (ends ? '${all.substring(16)}${all.substring(0, 16)}' : all)
        .split('')
        .where((c) => !used.contains(c))
        .firstOrNull;
  }

  /// What a new shape or arrow takes from one that is [c]: how it looks, but not
  /// what only that one is.
  Map<String, dynamic> _plainOf(Map<String, dynamic>? c) {
    final long = c?['critical'] == true;
    return {
      for (final e in (c ?? const <String, dynamic>{}).entries)
        if (!const {
              'card', 'ray', 'optics', 'critical', 'plain', 'byHand', 'auto', //
              'line', 'scale', 'tick', 'said',
            }.contains(e.key) &&
            !(long && const {'color', 'lineWidth'}.contains(e.key)))
          e.key: e.value,
      if (long && c?['plain'] != null) 'color': c!['plain'],
    };
  }

  /// Another [b], [by] from it and with nothing written in it. The [nth] of a
  /// row has the colour that is next.
  Block _alike(Block b, Offset by, int? nth) {
    final r = blockRect(b).shift(by);
    final next = flowShapeBlock(FlowShape.ofBlock(b), r)
      ..content = {
        ..._plainOf(b.content),
        'text': '',
        if (nth != null) 'color': kPlacedColours[nth % kPlacedColours.length],
      };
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
      ..._plainOf(last.arrow.content),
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
      ...ArrowSort.call.fresh,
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

  /// Put [made], just added out of [from], down a slant instead: [way] is 1 or
  /// -1 across and down. A straight arrow at 45 degrees joins the two. No step
  /// of undo of its own, as it is the end of adding it.
  bool slantFlow(Block from, Block made, Offset way) {
    final arrow = blocks
        .where((c) => c.type == BlockType.connector && flowTo(c).id == made.id)
        .firstOrNull;
    if (arrow == null || isPlaced(from) || made.id == from.id) return false;
    final a = blockRect(from), b = blockRect(made);
    final out = math.max((a.width + b.width) / 2,
        (a.height + b.height) / 2 + kFlowGap);
    final to = _firstFree(b.size, [
      for (final by in const [1.0, 1.5, 2.0, 2.5, 3.0]) a.center + way * (out * by)
    ], except: made.id);
    made
      ..x = to.left
      ..y = to.top;
    updateBlock(made);
    FlowEnd end(Block s, Rect r, Offset towards) => FlowEnd(
        id: s.id, at: Offset.zero, on: flowOutlineOn(FlowLook.of(s).outline(r), r, towards - r.center));
    arrow.content = {
      ...arrow.content,
      'from': end(from, a, to.center).toJson(),
      'to': end(made, to, a.center).toJson(),
      'route': FlowRoute.straight.name,
    }
      ..remove('bends')
      ..remove('label');
    updateBlock(framedArrow(arrow, flow.pathOf(arrow)));
    return true;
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

  /// As [flowStop], down a slant: only what is close to 45 degrees that way.
  Block? flowSlantStop(Block at, Offset way) {
    bool slants(Offset v) => v != Offset.zero && (v.dx * way.dx + v.dy * way.dy) / v.distance > 1.3;
    if (at.type == BlockType.connector) {
      final middle = flow.pathOf(at).middle;
      for (final id in [flowFrom(at).id, flowTo(at).id]) {
        final b = blockById(id ?? '');
        if (b != null && slants(blockRect(b).center - middle)) return b;
      }
      return null;
    }
    for (final c in blocks) {
      if (c.type != BlockType.connector || !flowTouches(c, at.id)) continue;
      final path = flow.pathOf(c);
      if (slants(-(flowFrom(c).id == at.id ? path.startDirection : path.endDirection))) {
        return c;
      }
    }
    return null;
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
  Block? connectFlow(Block from, FlowSide? side, Block to, {FlowEnd? on}) {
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
    if (on != null) {
      c.content = {...c.content, 'to': on.toJson()};
      framedArrow(c, flow.pathOf(c));
      updateBlock(c);
    }
    select(c.id);
    return c;
  }

  Block _join(Block from, FlowSide? side, Block to) {
    final near = _arrowLike(from.id);
    final like = _plainOf(near?.content), says = _answerOf(from);
    final c = _arrow(from, side, to, {
      'text': says,
      if (says.isNotEmpty) 'auto': says,
      if (from.content['whole'] case final w?) 'whole': w,
      if (like['radius'] case final r?) 'radius': r,
      // Not from one that is straight because it slants.
      if (like['route'] case final r?
          when r != FlowRoute.straight.name || flowFrom(near!).on == null)
        'route': r,
    });
    c.content = {...c.content, ..._endsLike(near, c)};
    return addBlock(framedArrow(c, flow.pathOf(c)),
        recordUndo: false, exact: true);
  }

  /// What a new arrow [c] says at its ends: what the one beside it says, and in
  /// a kind of diagram with arrows of its own never another's.
  Map<String, dynamic> _endsLike(Block? near, Block c) {
    final nearKind = near == null ? null : arrowKind(near, blockById);
    final kind = near != null && flowTouches(near, flowFrom(c).id!)
        ? nearKind
        : arrowKind(c, blockById);
    final sorts = arrowSortsFor(kind);
    // Of what is said in turn, the next is said and not answered.
    if (near == null || nearKind != kind || kind == DiagramKind.sequence) {
      return sorts.first.fresh;
    }
    return {
      for (final k in [
        'heads', 'tips', 'tipSize', //
        if (sorts.first.dash != null) ...['dash', 'dashes'],
      ])
        if (near.content[k] case final v?) k: v
    };
  }

  Block _arrow(
      Block from, FlowSide? side, Block to, Map<String, dynamic> content,
      {FlowSide? into}) {
    final c = Block(type: BlockType.connector, x: 0, y: 0, content: {
      'from': _endOn(from, side).toJson(),
      'to': _endOn(
              to,
              into ??
                  // Drawn back from a way in to the letter that goes in there.
                  (side == FlowSide.left &&
                          isGateLetter(to) &&
                          (FlowPart.of(from)?.isGate ?? false)
                      ? FlowSide.right
                      : null),
              arriving: true)
          .toJson(),
      'text': '',
      ...content,
    });
    return framedArrow(c, flow.pathOf(c));
  }

  /// The end of a new arrow on [b]'s [side]. A symbol has only so many places
  /// for one, and those nothing is on go first.
  FlowEnd _endOn(Block b, FlowSide? side, {bool arriving = false}) {
    final part = FlowPart.of(b), ports = part?.ports(FlowPart.turnOf(b));
    if (isGateLetter(b) && side?.out.dy != -1 && side?.out.dy != 1) {
      return FlowEnd(
          id: b.id,
          at: Offset.zero,
          on: gateLetterEnd(b,
              left: switch (part) {
                FlowPart.gateIn => false,
                FlowPart.gateOut => true,
                _ => side == null ? arriving : side == FlowSide.left,
              }));
    }
    if (ports == null) return FlowEnd(id: b.id, side: side, at: Offset.zero);
    final taken = {
      for (final c in blocks)
        if (c.type == BlockType.connector)
          for (final e in [flowFrom(c), flowTo(c)])
            if (e.id == b.id && e.on != null) e.on!
    };
    bool free(Offset p) => !taken.any((t) => (t - p).distance < .05);
    // A gate's way out is its last.
    final gate = !part!.wired && ports.length > 1;
    final can = [
      for (final p in ports)
        if (side == null || FlowSide.nearest(p) == side)
          if (side != null || !gate || (p == ports.last) != arriving) p
    ];
    final of = can.isEmpty ? ports : can;
    return FlowEnd(
        id: b.id, at: Offset.zero, on: of.firstWhere(free, orElse: () => of.first));
  }

  /// The sides of [b] that something can be added on.
  Set<FlowSide> sidesOf(Block b) {
    if (b.content['ray'] != null) return const {};
    if (numberLineOf(b) != null) {
      return switch (lineRole(b)) {
        'axis' => const {FlowSide.left, FlowSide.top, FlowSide.right},
        'point' => const {FlowSide.left, FlowSide.right},
        _ => const {},
      };
    }
    // What goes in goes on to a gate, and so can what comes out.
    if (FlowPart.of(b) == FlowPart.gateOut) return const {};
    if (isGateLetter(b)) return const {FlowSide.right};
    final ports = FlowPart.of(b)?.ports(FlowPart.turnOf(b));
    // What holds a drawing together, such as the line of a timeline, has
    // nothing out of it.
    if (isPlaced(b) && (FlowPart.of(b) == null || kOptics.contains(FlowPart.of(b)))) {
      return const {};
    }
    return ports == null || ports.length == 1
        ? FlowSide.values.toSet()
        : {for (final p in ports) FlowSide.nearest(p)};
  }

  /// What the next arrow out of a decision says: Yes, then No. Nothing once
  /// both are there, or when the arrows already say something else, which is
  /// somebody with a question of another kind.
  String _answerOf(Block from) {
    if (FlowShape.ofBlock(from) != FlowShape.decision) return '';
    final said = {
      for (final c in blocks)
        if (c.type == BlockType.connector && flowFrom(c).id == from.id)
          '${c.content['text'] ?? ''}'.trim()
    };
    final yes = strings.flowYes;
    if (said.isEmpty) return yes;
    if (said.length > 1) return '';
    return oppositeOf(said.single, yes: yes) ?? '';
  }

  /// The newest arrow, one on [shapeId] if there is one: somebody who made that
  /// one curved is drawing a curved chart, and should say so once.
  Block? _arrowLike(String shapeId) {
    final arrows = blocks.where((b) => b.type == BlockType.connector);
    return arrows.where((c) => flowTouches(c, shapeId)).lastOrNull ??
        arrows.lastOrNull;
  }

  /// [r] kept on the page, by the rule every box is kept there by.
  Rect _onPage(Rect r) {
    final b = flowShapeBlock(FlowShape.step, r);
    clampBlockToPage(b);
    return Rect.fromLTWH(b.x, b.y, b.w, b.h!);
  }

  /// Straight out from [side] if there is room, else the nearest place beside
  /// that. A chart grows without anybody clearing space for it first.
  Rect _roomFor(Size size, Rect from, FlowSide side,
      {double gap = kFlowGap}) {
    final out = side.out;
    final centre = from.center +
        Offset(out.dx * (from.width / 2 + gap + size.width / 2),
            out.dy * (from.height / 2 + gap + size.height / 2));
    final step = Offset(out.dy.abs() * (size.width + 40),
        out.dx.abs() * (size.height + 40));
    return _firstFree(size, [
      for (final i in const [0, 1, -1, 2, -2, 3, -3, 4, 5, 6])
        centre + step * i.toDouble()
    ]);
  }

  /// Next to [by] on its [side], past whatever is there already.
  Rect _roomBeside(Size size, Rect by, FlowSide side) {
    final out = side.out;
    final first = by.center +
        Offset(out.dx * (by.width / 2 + 40 + size.width / 2),
            out.dy * (by.height / 2 + 40 + size.height / 2));
    final step = Offset(out.dx * (size.width + 40), out.dy * (size.height + 40));
    return _firstFree(
        size, [for (var i = 0; i < 12; i++) first + step * i.toDouble()]);
  }

  /// Room for something as big as [size] at the first of [centres] that is on
  /// nothing else.
  Rect _firstFree(Size size, List<Offset> centres, {String? except}) {
    final taken = [
      for (final b in blocks)
        if (b.type != BlockType.connector &&
            b.type != BlockType.ink &&
            !b.locked &&
            b.id != except &&
            !isFrame(b))
          blockRect(b)
    ];
    Rect? first;
    for (final centre in centres) {
      final r = _onPage(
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

  /// Change every shape in [shapes] to [part]. One still at the size it came
  /// at takes the new one's size, and one somebody has sized keeps it. The same
  /// goes for its colour. Its top left stays where it is, and going back to
  /// what it was is going back to exactly that.
  void setFlowPart(List<Block> shapes, FlowPart part, {bool undo = true}) {
    if (undo) pushUndo();
    for (final b in shapes) {
      if (b.type != BlockType.shape) continue;
      final r = blockRect(b), old = FlowPart.of(b);
      if (old == part) continue;
      var from = _changed[b];
      if (from == null || from.put != r.topLeft || from.part != old) {
        from = (
          was: old,
          content: b.content,
          rect: r,
          put: r.topLeft,
          part: old,
          ends: {
            for (final c in blocks)
              if (c.type == BlockType.connector && flowTouches(c, b.id))
                c.id: (c.content['from'], c.content['to'])
          },
        );
      }
      final turn = part.wired ? FlowPart.turnOf(b) : 0;
      final back = from.was == part;
      final letter = part == FlowPart.gateIn || part == FlowPart.gateOut;
      final size = back
          ? from.rect.size
          : letter
              ? part.sizeAt()
              : _sizeAs(from.was, from.rect.size, part, turn, b);
      // A symbol is where its lines are.
      final to = letter && !back
          ? Offset(part == FlowPart.gateIn ? from.rect.right - size.width : from.rect.left,
                  from.rect.center.dy - size.height / 2) &
              size
          : part.isSymbol && !back
              ? Rect.fromCenter(center: from.rect.center, width: size.width, height: size.height)
              : from.rect.topLeft & size;
      final own = b.content['color'] != (old?.color ?? b.content['color']);
      final color = own
          ? b.content['color']
          : back
              ? from.content['color']
              : part.color;
      final symbols = part.isSymbol || (old?.isSymbol ?? true);
      _portsTo(b, from.was, part, turn, from.ends, letter);
      b.content = {
        for (final e in b.content.entries)
          if (!kFlowShapeKeys.contains(e.key) &&
              !(symbols && const {'fill', 'fillAlpha', 'lineWidth', 'bandFill'}.contains(e.key)))
            e.key: e.value,
        'shape': part.kind.wire,
        if (color != null) 'color': color,
        ...part.look('${color ?? ''}', turn),
        if (back)
          for (final e in from.content.entries)
            if (kFlowShapeKeys.contains(e.key)) e.key: e.value,
      };
      // A letter nobody wrote goes when it is not one any more.
      if (_letterFor(b) case final said?) {
        b.content = {...b.content, 'text': said, 'auto': said};
      } else if (!letter && b.content['auto'] != null) {
        b.content = {
          ...b.content,
          if (b.content['text'] == b.content['auto']) 'text': '',
        }..remove('auto');
      }
      b
        ..x = to.left
        ..y = to.top
        ..w = to.width
        ..h = to.height;
      clampBlockToPage(b);
      _changed[b] = (
        was: from.was,
        content: from.content,
        rect: from.rect,
        put: Offset(b.x, b.y),
        part: part,
        ends: from.ends,
      );
      updateBlock(b);
    }
  }

  /// How big [b] is as a [to], when as a [was] it was [size].
  Size _sizeAs(FlowPart? was, Size size, FlowPart to, int turn, Block b) {
    final had = was?.sizeAt(was.wired ? FlowPart.turnOf(b) : 0), now = to.sizeAt(turn);
    if (had == null) return now;
    if (to.isSymbol || was!.isSymbol) {
      final by = to.isSymbol && was!.isSymbol ? size.width / had.width : 1.0;
      return now * by;
    }
    // As wide as it came, it is taller only for its words, and will be again.
    final asItCame = size.width == had.width && size.height >= had.height - 1;
    if (to.kind == FlowShape.jump) {
      return asItCame ? now : Size.square(math.max(now.width, size.shortestSide));
    }
    if (was.kind == FlowShape.jump && size.width == size.height) return now;
    return asItCame ? now : size;
  }

  /// Whether [shapes] are all symbols on a wire.
  bool canTurn(List<Block> shapes) =>
      shapes.isNotEmpty &&
      shapes.every((b) =>
          b.type == BlockType.shape && !b.locked && (FlowPart.of(b)?.wired ?? false));

  /// Turn [shapes] a quarter round.
  void turnFlowParts(List<Block> shapes) {
    pushUndo();
    for (final b in shapes) {
      final part = FlowPart.of(b);
      if (part == null || !part.wired) continue;
      final was = FlowPart.turnOf(b), turn = (was + 1) % 4, r = blockRect(b);
      Offset middle(int t) => t.isEven ? const Offset(.5, .72) : const Offset(.2, .5);
      final a = part.sizeAt(was), by = r.width / a.width;
      final size = part.sizeAt(turn) * by;
      final at = r.topLeft + Offset(middle(was).dx * r.width, middle(was).dy * r.height);
      _portsTo(b, part, part, turn);
      b
        ..content = {
          for (final e in b.content.entries)
            if (!kFlowShapeKeys.contains(e.key)) e.key: e.value,
          ...part.look('${b.content['color'] ?? ''}', turn),
        }
        ..x = at.dx - middle(turn).dx * size.width
        ..y = at.dy - middle(turn).dy * size.height
        ..w = size.width
        ..h = size.height;
      clampBlockToPage(b);
      updateBlock(b);
    }
  }

  /// Every arrow on [b], put where the same place is on a [to]. The place is
  /// where it was in [ends], when [b] was a [was]: gone through one with fewer,
  /// it is not lost.
  void _portsTo(Block b, FlowPart? was, FlowPart to, int turn,
      [Map<String, (Object?, Object?)> ends = const {}, bool letter = false]) {
    final before = was?.ports(FlowPart.turnOf(b)), after = to.ports(turn);
    if (before == null && after == null && ends.isEmpty) return;
    for (final c in blocks) {
      if (c.type != BlockType.connector || !flowTouches(c, b.id)) continue;
      final had = ends[c.id] ?? (c.content['from'], c.content['to']);
      c.content = {
        ...c.content,
        for (final (k, now, e) in [
          ('from', flowFrom(c), FlowEnd.of(had.$1)),
          ('to', flowTo(c), FlowEnd.of(had.$2)),
        ])
          if (now.id == b.id && e.id == b.id)
            k: () {
              if (ends.isNotEmpty && was == to || before == null && after == null) {
                return e;
              }
              final p = e.on ??
                  switch (e.side) {
                    FlowSide.top => const Offset(.5, 0),
                    FlowSide.bottom => const Offset(.5, 1),
                    FlowSide.left => const Offset(0, .5),
                    _ => const Offset(1, .5),
                  };
              if (letter) {
                return FlowEnd(id: b.id, at: e.at, on: after!.single);
              }
              if (after == null) {
                return FlowEnd(id: b.id, side: FlowSide.nearest(p), at: e.at);
              }
              double far(Offset q) => (q - p).distance;
              final i = before == null ? -1 : before.indexWhere((q) => far(q) < .06);
              final on = i >= 0 && i == before!.length - 1
                  ? after.last
                  : i >= 0
                      ? after[math.min(i, math.max(0, after.length - 2))]
                      : after.reduce((a, z) => far(z) < far(a) ? z : a);
              return FlowEnd(id: b.id, at: e.at, on: on);
            }()
                .toJson(c.content[k]),
      };
      updateBlock(c);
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
      if (look.containsKey('color')) {
        final part = b.type == BlockType.shape ? FlowPart.of(b) : null;
        if (part != null && part.isSymbol) {
          b.content.addAll(part.filling('${look['color'] ?? ''}'));
        }
        // What is worked out leaves alone what somebody chose. No colour is
        // leaving it to be worked out.
        b.content
          ..remove('critical')
          ..remove('plain');
        if (diagramKindOf(b) == DiagramKind.criticalPath ||
            flowEndsIn(b, DiagramKind.criticalPath)) {
          look['color'] == null
              ? b.content.remove('byHand')
              : b.content['byHand'] = true;
        }
      }
      updateBlock(b);
    }
  }

  /// Whether [c] is an arrow between two shapes of a [kind].
  bool flowEndsIn(Block c, DiagramKind kind) =>
      c.type == BlockType.connector &&
      [flowFrom(c).id, flowTo(c).id].any((id) {
        final b = blockById(id ?? '');
        return b != null && diagramKindOf(b) == kind;
      });

  /// Choose all of the diagram [b] is in, to be moved as one.
  void selectWhole(Block b) => selectMany(wholeIds(blocks, [b]));

  /// Put one end of an arrow somewhere else: onto [to], or loose at [at]. [on]
  /// is where on it, for one put at a place of its own.
  void moveFlowEnd(Block c,
      {required bool start, Block? to, FlowEnd? on, required Offset at}) {
    final key = start ? 'from' : 'to';
    // Both ends on one shape is an arrow to nowhere.
    if (to != null && (start ? flowTo(c) : flowFrom(c)).id == to.id) return;
    pushUndo();
    c.content = {
      ...c.content,
      key: (on ?? (to == null ? FlowEnd(at: at) : _endOn(to, null, arriving: !start)))
          .toJson(c.content[key]),
    }
      ..remove('bends')
      ..remove('label');
    framedArrow(c, flow.pathOf(c));
    updateBlock(c);
  }
}
