/// **Putting what was read from ink on the page, in the ink's place.**
///
/// `ink/sketch.dart` says what a drawing is. This decides what that becomes: a
/// neat stroke in the same pen, or, where it belongs to a diagram, a real
/// shape or arrow of it. A reader of anything else (writing, maths) would hand
/// its boxes to the same [_swap].
library;

import 'dart:math' as math;

import 'package:flutter/painting.dart';

import '../canvas/ink_ops.dart' show refitInkBounds, strokeInShape;
import '../core/ids.dart' show newId;
import '../ink/ink_storage.dart';
import '../ink/sketch.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import 'app_state.dart';
import 'diagram_blocks.dart' show flowShapeBlock, isFrame;

/// How near a drawn box has to be to a diagram's shape to be the next one of
/// it: a little over two of the gaps the + leaves.
const double kSketchBeside = 130;

/// Past this many strokes a selection is a page of writing, not a sketch.
const int _mostStrokes = 600;

/// A stroke on the page, by the box that holds it and its place in there.
typedef _At = ({Block block, int index});

/// One shape read from the page, and what it is going to be.
class _Piece {
  _Piece(this.from, this.shape, this.pen);
  final List<_At> from;
  final SketchShape shape;

  /// The stroke whose pen the shape is drawn with.
  final Stroke pen;

  /// The diagram shape it would make, whether or not it is part of one.
  late final FlowShape? box = _boxOf(this);

  /// It is a shape of a diagram.
  bool shaped = false;

  /// It is an arrow of a diagram. The ends are a [_Piece], a shape's [Block],
  /// or null for one that is on nothing.
  bool joined = false;
  Object? start, end;

  bool get inDiagram => shaped || joined;
}

FlowShape? _boxOf(_Piece p) {
  if (p.pen.tool != 'pen' || !p.shape.upright) return null;
  final r = p.shape.bounds;
  if (r.width < 36 || r.height < 24) return null;
  return switch (p.shape.kind) {
    SketchKind.rectangle => FlowShape.step,
    SketchKind.diamond => FlowShape.decision,
    SketchKind.ellipse => FlowShape.ellipse,
    _ => null,
  };
}

extension SketchOps on AppState {
  /// The stroke [ink] holds has just been drawn, and is [shape]. One undo puts
  /// the stroke back.
  ///
  /// An arrowhead drawn on the end of a line that is already there comes with
  /// a null [shape]. False when it is not that either, and nothing is done.
  bool neatenDrawn(Block ink, SketchShape? shape) {
    final from = (block: ink, index: 0);
    final pen = _strokeAt(from);
    var piece = shape == null ? null : _Piece([from], shape, pen);
    if (shape == null || shape.bounds.longestSide < 60) {
      piece = _headOnLine(from, pen) ?? piece;
    }
    if (piece == null) return false;
    _place([piece]);
    if (!_changes(piece)) return false;
    pushUndo();
    _swap([piece]);
    return true;
  }

  /// Whether there is a shape in the chosen ink that is not already as neat as
  /// it gets.
  bool get canMakeShapes => _chosen().any(_changes);

  /// Every shape in the chosen ink made neat, and boxes joined by arrows made
  /// into a diagram. What is not a shape is left as it was. One undo.
  void makeShapes() {
    final pieces = _chosen().where(_changes).toList();
    if (pieces.isEmpty) return;
    final chosen = {...selectedIds};
    pushUndo();
    final made = _swap(pieces, keepTogether: chosen);
    selectMany({
      for (final b in blocks)
        if (chosen.contains(b.id) || made.contains(b.id)) b.id
    });
  }

  // ── Reading ────────────────────────────────────────────────────────────

  Stroke _strokeAt(_At at) => Stroke.fromJson(
      (InkStorage.strokesOf(at.block.content)[at.index] as Map)
          .cast<String, dynamic>());

  List<_Piece> _chosen() {
    final at = <_At>[
      for (final b in blocks)
        if (b.type == BlockType.ink && !b.locked && selectedIds.contains(b.id))
          for (var i = 0; i < InkStorage.strokesOf(b.content).length; i++)
            (block: b, index: i)
    ];
    if (at.isEmpty || at.length > _mostStrokes) return const [];
    final strokes = [for (final a in at) _strokeAt(a)];
    final pieces = [
      for (final f in readSketch([for (final s in strokes) _points(s)]))
        // The highlighter marks what is there. Its lines are not joined up
        // with the pen's into one shape.
        if (f.strokes.every((i) => strokes[i].tool == strokes[f.strokes.first].tool))
          _Piece([for (final i in f.strokes) at[i]], f.shape,
              // The longest is the shaft of an arrow, and any side of a box.
              strokes[f.strokes.reduce((a, b) =>
                  strokes[b].x.length > strokes[a].x.length ? b : a)])
    ];
    _place(pieces);
    return pieces;
  }

  static List<Offset> _points(Stroke s) => [
        for (var i = 0; i < math.min(s.x.length, s.y.length); i++)
          Offset(s.x[i], s.y[i])
      ];

  /// The line that the stroke at [head] is an arrowhead on.
  _Piece? _headOnLine(_At head, Stroke drawn) {
    if (drawn.tool != 'pen') return null;
    final near = blockRect(head.block).inflate(30);
    for (final b in blocks.reversed) {
      if (b.type != BlockType.ink || b.id == head.block.id || b.locked) {
        continue;
      }
      // A line in a group is part of something somebody has put together.
      if (InkStorage.strokesOf(b.content).length != 1) continue;
      if (!blockRect(b).inflate(1).overlaps(near)) continue;
      final at = (block: b, index: 0), line = _strokeAt(at);
      if (line.tool != 'pen' || line.colorHex != drawn.colorHex) continue;
      final shaft = readStroke(_points(line));
      if (shaft == null) continue;
      final arrow = headFor(shaft, {0: _points(drawn)});
      if (arrow != null) return _Piece([at, head], arrow.shape, line);
    }
    return null;
  }

  // ── Deciding ───────────────────────────────────────────────────────────

  /// Settle which of [pieces] belong to a diagram: boxes with a line between
  /// them, and what is drawn on to a diagram already there.
  void _place(List<_Piece> pieces) {
    final shapes = [
      for (final b in blocks)
        if (b.type == BlockType.shape && !isFrame(b)) b
    ];
    final frames = [for (final b in blocks) if (isFrame(b)) blockRect(b)];
    // A shape is filled in, so it never goes over something on the page.
    final taken = [
      for (final b in blocks)
        if (b.type != BlockType.ink &&
            b.type != BlockType.connector &&
            !isFrame(b))
          blockRect(b).deflate(4)
    ];
    final boxes = [
      for (final p in pieces)
        if (p.box != null && !taken.any(p.shape.bounds.overlaps)) p
    ];
    // One drawn round others is a ring round them.
    boxes.removeWhere((p) => boxes.any((q) =>
        q != p && p.shape.bounds.contains(q.shape.bounds.center) &&
        p.shape.bounds.longestSide > q.shape.bounds.longestSide));

    Rect rectOf(Object on) =>
        on is Block ? blockRect(on) : (on as _Piece).shape.bounds;
    Object? on(Offset p, double reach, Iterable<Object> all) {
      Object? best;
      var least = reach;
      for (final o in all) {
        final d = _apart(p & Size.zero, rectOf(o));
        if (d <= least) {
          least = d;
          best = o;
        }
      }
      return best;
    }

    double reachOf(_Piece p) {
      final c = p.shape.corners;
      return ((c.last - c.first).distance * .35).clamp(20.0, 48.0);
    }

    final lines = [
      for (final p in pieces)
        if (p.shape.isLine && p.pen.tool == 'pen') p
    ];
    for (final p in lines) {
      final a = on(p.shape.corners.first, reachOf(p), [...boxes, ...shapes]);
      final b = on(p.shape.corners.last, reachOf(p), [...boxes, ...shapes]);
      if (a == null || b == null || identical(a, b)) continue;
      p
        ..joined = true
        ..start = a
        ..end = b;
      for (final e in [a, b]) {
        if (e is _Piece) e.shaped = true;
      }
    }
    final loose = [
      for (final c in blocks)
        if (c.type == BlockType.connector)
          for (final e in [flowFrom(c), flowTo(c)])
            if (e.id == null) e.at
    ];
    var more = true;
    while (more) {
      more = false;
      for (final p in boxes) {
        if (p.shaped) continue;
        final r = p.shape.bounds;
        if (shapes.any((b) => _apart(r, blockRect(b)) <= kSketchBeside) ||
            boxes.any((q) =>
                q.shaped && _apart(r, q.shape.bounds) <= kSketchBeside) ||
            frames.any((f) => f.contains(r.topLeft) && f.contains(r.bottomRight)) ||
            loose.any((at) => _apart(at & Size.zero, r) <= 24)) {
          p.shaped = more = true;
        }
      }
    }
    // An arrow out of a diagram to where nothing is yet: the next box drawn at
    // its end is joined to it. A plain line there is only a line.
    final there = [...shapes, ...boxes.where((p) => p.shaped)];
    for (final p in lines) {
      if (p.joined || p.shape.kind != SketchKind.arrow) continue;
      final a = on(p.shape.corners.first, reachOf(p), there);
      final b = on(p.shape.corners.last, reachOf(p), there);
      // Both ends on one shape is a mark on it.
      if ((a == null) == (b == null)) continue;
      p
        ..joined = true
        ..start = a
        ..end = b;
    }
  }

  bool _changes(_Piece p) {
    if (p.inDiagram || p.from.length > 1) return true;
    final neat = p.shape.outline;
    for (final q in _points(p.pen)) {
      var off = double.infinity;
      for (var i = 1; i < neat.length; i++) {
        final d = neat[i] - neat[i - 1], l2 = d.distanceSquared;
        final v = q - neat[i - 1];
        final t = l2 == 0
            ? 0.0
            : ((v.dx * d.dx + v.dy * d.dy) / l2).clamp(0.0, 1.0);
        off = math.min(off, (v - d * t).distance);
      }
      if (off > 1) return true;
    }
    return false;
  }

  // ── Doing ──────────────────────────────────────────────────────────────

  /// Take each piece's strokes off the page and put what it is there instead.
  /// The caller has made the undo step. Returns the ids of new boxes.
  ///
  /// Ink among [keepTogether] that lies in a new shape is grouped with it, so
  /// a label somebody wrote in a box, and chose with it, goes where it goes.
  Set<String> _swap(List<_Piece> pieces, {Set<String> keepTogether = const {}}) {
    // Everything that will be drawn first, while each stroke is still where it
    // was said to be.
    final edits = <Block, Map<int, Map<String, dynamic>?>>{};
    for (final p in pieces) {
      for (final (i, at) in p.from.indexed) {
        (edits[at.block] ??= {})[at.index] =
            i == 0 && !p.inDiagram ? strokeInShape(p.pen, p.shape).toJson() : null;
      }
    }
    for (final MapEntry(key: b, value: change) in edits.entries) {
      final was = InkStorage.strokesOf(b.content);
      final now = [
        for (final (i, s) in was.indexed)
          if (!change.containsKey(i)) s else if (change[i] case final n?) n
      ];
      if (now.isEmpty) {
        removeBlock(b.id, recordUndo: false);
        continue;
      }
      b.content = {
        for (final e in b.content.entries)
          if (e.key != 'turn') e.key: e.value,
        kStrokesKey: now,
      };
      refitInkBounds(b);
      updateBlock(b);
    }

    final made = <_Piece, Block>{};
    for (final p in pieces) {
      if (!p.shaped) continue;
      final b = flowShapeBlock(p.box!, p.shape.bounds);
      b.content.remove('color');
      if (_colour(p.pen) case final c?) b.content['color'] = c;
      // Lined up by Tidy with the diagram it was drawn beside.
      final beside = [
        for (final s in blocks)
          if (s.type == BlockType.shape && s.content['layout'] != null) s
      ]..sort((x, y) => _apart(blockRect(x), p.shape.bounds)
          .compareTo(_apart(blockRect(y), p.shape.bounds)));
      if (beside.firstOrNull case final s?
          when _apart(blockRect(s), p.shape.bounds) <= kSketchBeside) {
        b.content['layout'] = s.content['layout'];
      }
      made[p] = addBlock(b, recordUndo: false, exact: true);
    }
    for (final p in pieces) {
      if (!p.joined) continue;
      FlowEnd end(Object? on, Offset at) =>
          FlowEnd(id: on is Block ? on.id : made[on]?.id, at: at);
      final c = Block(type: BlockType.connector, x: 0, y: 0, content: {
        'from': end(p.start, p.shape.corners.first).toJson(),
        'to': end(p.end, p.shape.corners.last).toJson(),
        'text': '',
        'route': FlowRoute.straight.name,
        'heads': (p.shape.kind == SketchKind.arrow
                ? FlowHeads.end
                : FlowHeads.none)
            .name,
        if (_colour(p.pen) case final hue?) 'color': hue,
      });
      made[p] = addBlock(framedArrow(c, flow.pathOf(c)),
          recordUndo: false, exact: true);
    }
    for (final MapEntry(key: p, value: b) in made.entries) {
      if (!p.shaped) continue;
      _takeLooseEnds(b);
      _keepLabels(b, keepTogether);
    }
    return {for (final b in made.values) b.id};
  }

  /// Arrows that stop at [shape] and are on nothing are joined to it.
  void _takeLooseEnds(Block shape) {
    final r = blockRect(shape);
    for (final c in blocks) {
      if (c.type != BlockType.connector) continue;
      final from = flowFrom(c), to = flowTo(c);
      for (final (key, e, other) in [('from', from, to), ('to', to, from)]) {
        if (e.id != null || other.id == shape.id) continue;
        if (_apart(e.at & Size.zero, r) > 24) continue;
        c.content = {
          ...c.content,
          key: FlowEnd(id: shape.id, at: e.at).toJson(c.content[key]),
        };
        framedArrow(c, flow.pathOf(c));
        updateBlock(c);
        break;
      }
    }
  }

  void _keepLabels(Block shape, Set<String> chosen) {
    final r = blockRect(shape).inflate(4);
    final inside = [
      for (final b in blocks)
        if (b.type == BlockType.ink &&
            !b.locked &&
            chosen.contains(b.id) &&
            r.contains(blockRect(b).topLeft) &&
            r.contains(blockRect(b).bottomRight))
          b
    ];
    if (inside.isEmpty) return;
    final id = newId();
    for (final b in [shape, ...inside]) {
      b.groupId = id;
      updateBlock(b);
    }
  }

  /// The pen's colour as a diagram keeps one. Null for the pen that follows
  /// the theme, as a shape with no colour of its own does.
  String? _colour(Stroke pen) {
    final hex = pen.colorHex.replaceFirst('#', '');
    return RegExp(r'^[0-9a-fA-F]{6}$').hasMatch(hex) ? hex : null;
  }
}

double _apart(Rect a, Rect b) {
  final x = math.max(0.0, math.max(a.left - b.right, b.left - a.right));
  final y = math.max(0.0, math.max(a.top - b.bottom, b.top - a.bottom));
  return Offset(x, y).distance;
}
