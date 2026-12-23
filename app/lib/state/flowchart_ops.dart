/// Drawing a flowchart: every change to a shape or an arrow that a person can
/// make, each one step of undo. The canvas, the keyboard and the menus all
/// come through here.
library;

import 'dart:ui';

import '../model/flowchart.dart';
import '../model/models.dart';
import 'app_state.dart';

/// Between a shape and the next one made from it.
const double kFlowGap = 56;

extension FlowchartOps on AppState {
  /// The first shape of a chart, with its top-left at [at], ready to type in.
  Block insertFlowchart(Offset at) {
    final b = _shape(FlowShape.start, at & FlowShape.start.size);
    addBlock(b);
    select(b.id, edit: true);
    return b;
  }

  /// The next shape out of [side] of [from], joined to it, ready to type in.
  Block? addFlowShape(Block from, FlowSide side,
      {FlowShape kind = FlowShape.step, Offset? centre}) {
    if (from.type != BlockType.shape) return null;
    pushUndo();
    final at = centre == null
        ? _roomFor(kind, blockRect(from), side)
        : _onPage(kind, Rect.fromCenter(
            center: centre, width: kind.size.width, height: kind.size.height));
    final next = _shape(kind, at);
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
    final c = Block(type: BlockType.connector, x: 0, y: 0, content: {
      'from': FlowEnd(id: from.id, side: side, at: Offset.zero).toJson(),
      'to': FlowEnd(id: to.id, at: Offset.zero).toJson(),
      'text': _answerOf(from),
      if (_routeHere(from.id) case final r?) 'route': r,
    });
    framedArrow(c, flow.pathOf(c));
    return addBlock(c, recordUndo: false, exact: true);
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

  /// How the newest arrow runs, one on [shapeId] if there is one: somebody who
  /// made that one curved is drawing a curved chart, and should say so once.
  /// Null for the ordinary way.
  Object? _routeHere(String shapeId) {
    final arrows = blocks.where((b) => b.type == BlockType.connector);
    final like = arrows.where((c) => flowTouches(c, shapeId)).lastOrNull ??
        arrows.lastOrNull;
    return like?.content['route'];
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
