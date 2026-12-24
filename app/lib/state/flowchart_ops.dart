/// Drawing a flowchart: every change to a shape or an arrow that a person can
/// make, each one step of undo. The canvas, the keyboard and the menus all
/// come through here.
library;


import 'package:flutter/painting.dart';

import '../model/diagram_kinds.dart';
import '../model/diagram_plan.dart';
import '../model/diagram_walk.dart';
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../store/repository.dart' show Repository;
import 'app_state.dart';
import 'diagram_blocks.dart';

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
      select(first.id, edit: !plan.placed);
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
    final next = flowShapeBlock(kind, at);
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
    final b = flowShapeBlock(kind, r);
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
        if (b.type != BlockType.connector &&
            b.type != BlockType.ink &&
            !b.locked &&
            !isFrame(b))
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
  void setFlowStyle(List<Block> of, String key, Object? value) {
    if (of.isEmpty) return;
    pushUndo();
    final over = switch (key) {
      'color' => const {...kFlowColourKeys, 'exact'},
      'heads' => const {'tips', 'tipSize'},
      'route' => const {'bends', 'label', 'radius'},
      _ => const <String>{},
    };
    for (final b in of) {
      b.content = {
        for (final e in b.content.entries)
          if (e.key != key && !over.contains(e.key)) e.key: e.value,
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
    }
      ..remove('bends')
      ..remove('label');
    framedArrow(c, flow.pathOf(c));
    updateBlock(c);
  }
}
