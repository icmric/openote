/// What a number line works out for itself after each change to it, and what
/// can be done to one: made longer or shorter, counted in another step, and
/// given another point.
///
/// Where a point is, is what it says: nothing else is written down, so there is
/// nothing for it to disagree with.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../model/flow_parts.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/number_line.dart';
import 'app_state.dart';
import 'diagram_blocks.dart' show flowPartBlock, flowShapeBlock;
import 'flowchart_ops.dart';

String? lineRole(Block b) => b.content['line'] as String?;

extension NumberLineOps on AppState {
  /// The line [b] is part of. Null for anything else.
  Block? numberLineOf(Block b) => lineRole(b) == null
      ? null
      : _partsOf(b).where((o) => lineRole(o) == 'axis').firstOrNull;

  List<Block> _partsOf(Block b, [String? role]) => [
        for (final o in blocks)
          if (o.content['whole'] == b.content['whole'] &&
              o.content['whole'] != null &&
              lineRole(o) != null &&
              (role == null || lineRole(o) == role))
            o
      ];

  double _gap(Block axis, LineScale s) => axis.w / (s.count + 1);

  /// How many numbers along [x] is: 0 on the first of them.
  double _tickAt(Block axis, LineScale s, double x) =>
      (x - axis.x) / _gap(axis, s) - 1;
  double _xOf(Block axis, LineScale s, double tick) =>
      axis.x + _gap(axis, s) * (tick + 1);
  double _mid(Block b) => blockRect(b).center.dx;

  void _change(Block b, Map<String, dynamic> put) => b
    ..content = {...b.content, ...put}
    ..updatedAt = nowMs();

  void _middle(Block b, Offset at) {
    final r = blockRect(b);
    if ((r.center - at).distanceSquared < .01) return;
    b
      ..x = at.dx - r.width / 2
      ..y = at.dy - r.height / 2
      ..updatedAt = nowMs();
  }

  // ── After each change ──────────────────────────────────────────────────

  void followNumberLine(Block axis) {
    final first = LineScale.of(axis);
    if (first == null || axis.content['whole'] == null) return;
    var scale = first;
    final parts = _partsOf(axis);
    List<Block> all(String role) => [
          for (final b in parts)
            if (lineRole(b) == role) b
        ];
    final numbers = all('number');
    int tickOf(Block b) => b.content['tick'] is num ? (b.content['tick'] as num).toInt() : -1;
    // Null while it is being written in, or where it still says what was
    // written there for it.
    double? wrote(Block b) {
      final text = '${b.content['text'] ?? ''}';
      if (b.id == editingBlockId) {
        waitingToFollow = b.id;
        return null;
      }
      return text == b.content['said'] ? null : numberIn(text);
    }

    for (final b in numbers) {
      final v = wrote(b);
      if (v == null || tickOf(b) < 0) continue;
      final comma = '${b.content['text']}';
      scale = scale.written(tickOf(b), v).copyWith(
          comma: comma.contains(',') || scale.comma && !comma.contains('.'));
      _change(b, {'said': b.content['text']});
    }
    if ('${scale.toJson()}' != '${first.toJson()}') {
      _change(axis, {'scale': scale.toJson()});
    }
    final line = blockRect(axis), y = line.top + kLineDown;
    final ruled = numberLinePath(line.width, line.height, scale.count);
    if ('${axis.content['path']}' != '$ruled') _change(axis, {'path': ruled});

    for (final b in numbers) {
      final tick = tickOf(b);
      if (tick < 0) continue;
      final says = scale.say(scale.at(tick.toDouble()));
      // Words of somebody's own are theirs.
      if (b.id != editingBlockId &&
          b.content['text'] == b.content['said'] &&
          b.content['text'] != says) {
        _change(b, {'text': says, 'said': says});
      }
      final x = _xOf(axis, scale, tick.toDouble());
      _middle(b, numberBox(line, x, blockRect(b).size).center);
    }

    final points = [
      for (final b in all('point'))
        if (b.type == BlockType.shape) b
    ]..sort((a, b) => _mid(a).compareTo(_mid(b)));
    final values = all('value')
      ..sort((a, b) => _mid(a).compareTo(_mid(b)));
    // A value written over puts its point there.
    final off = [for (final p in points) if (!_onNumber(axis, scale, p)) p];
    for (final (i, b) in values.indexed) {
      final v = wrote(b);
      if (v == null) continue;
      _change(b, {'said': b.content['text']});
      if (i < off.length) {
        _middle(off[i], Offset(_xOf(axis, scale, (v - scale.from) / scale.step), y));
      }
    }
    for (final p in points) {
      _middle(p, Offset(_mid(p).clamp(line.left, line.right), y));
    }
    _spans(axis, points);
    _values(axis, scale, points, values, y);
  }

  bool _onNumber(Block axis, LineScale s, Block point) {
    final t = _tickAt(axis, s, _mid(point));
    return (t - t.round()).abs() * _gap(axis, s) < .5 ||
        // By an arrowhead there is no number to say.
        t < -.5 ||
        t > s.count - .5;
  }

  /// What joins two points goes from the edge of one to the edge of the other,
  /// whichever is first, and one that goes on for ever points away from it.
  void _spans(Block axis, List<Block> points) {
    final at = {for (final p in points) p.id: p};
    final away = <String, bool>{};
    for (final c in blocks) {
      if (c.type != BlockType.connector) continue;
      final a = at[flowFrom(c).id], b = at[flowTo(c).id];
      if (a == null || b == null) continue;
      final right = _mid(b) >= _mid(a);
      away[a.id] = !right;
      away[b.id] = right;
      Map<String, dynamic> end(Block p, bool right) {
        final r = blockRect(p);
        // Under the head of an arrow, but not under a ring.
        final reach = FlowPart.of(p) == FlowPart.pointOn ? 0.0 : 6.5;
        final on = Offset(.5 + (right ? reach : -reach) / r.width, .5);
        return FlowEnd(
                id: p.id,
                at: r.topLeft + Offset(on.dx * r.width, on.dy * r.height),
                on: on)
            .toJson();
      }

      final from = end(a, right), to = end(b, !right);
      if (lineRole(c) != 'span' ||
          '${c.content['from']}${c.content['to']}' != '$from$to') {
        c.content = {
          for (final e in c.content.entries)
            if (e.key != 'bends') e.key: e.value,
        };
        _change(c, {
          'line': 'span',
          'whole': axis.content['whole'],
          'route': 'straight',
          'from': from,
          'to': to,
        });
        framedArrow(c, flow.pathOf(c));
      }
    }
    for (final p in points) {
      if (FlowPart.of(p) != FlowPart.pointOn) continue;
      final right = away[p.id] ?? _mid(p) >= blockRect(axis).center.dx;
      final path = [
        for (final run in FlowPart.pointOn.pathAt()!)
          [for (final (i, v) in run.indexed) i.isEven && !right ? 100 - v : v]
      ];
      if ('${p.content['path']}' != '$path') _change(p, {'path': path});
    }
  }

  /// Over each point that is not on a number, what it is on.
  void _values(Block axis, LineScale scale, List<Block> points,
      List<Block> values, double y) {
    final off = [for (final p in points) if (!_onNumber(axis, scale, p)) p];
    for (final (i, p) in off.indexed) {
      final says = scale.say(scale.at(_tickAt(axis, scale, _mid(p))));
      final Block b;
      if (i < values.length) {
        b = values[i];
      } else {
        final like = _partsOf(axis, 'number').firstOrNull;
        b = flowShapeBlock(FlowShape.words, const Rect.fromLTWH(0, 0, 60, 33))
          ..z = p.z
          ..content = {
            ...?like?.content,
            'shape': FlowShape.words.wire,
            for (final k in const ['layout', 'diagram', 'whole'])
              if (axis.content[k] case final v?) k: v,
            'line': 'value',
            'text': says,
            'said': says,
          }
          ..content.remove('tick');
        blocks.insert(blocks.indexOf(p) + 1, b);
      }
      if (b.id != editingBlockId &&
          b.content['text'] == b.content['said'] &&
          b.content['text'] != says) {
        _change(b, {'text': says, 'said': says});
      }
      _middle(b, Offset(_mid(p), y - 27));
    }
    final spare = {
      for (final b in values.skip(off.length))
        // Nor is one somebody has written in taken away.
        if (b.id != editingBlockId && b.content['text'] == b.content['said']) b.id
    };
    if (spare.isEmpty) return;
    blocks.removeWhere((b) => spare.contains(b.id));
    selectedIds.removeAll(spare);
    if (spare.contains(selectedBlockId)) selectedBlockId = selectedIds.firstOrNull;
  }

  // ── What can be done to one ────────────────────────────────────────────

  /// A point taken along the line: onto a number when it is near one.
  void snapToNumber(Block point) {
    final axis = numberLineOf(point), scale = axis == null ? null : LineScale.of(axis);
    if (scale == null) return;
    final t = _tickAt(axis!, scale, _mid(point));
    final near = t.roundToDouble().clamp(-1.0, scale.count.toDouble());
    // To what can be read off it otherwise: tenths.
    final to = (t - near).abs() * _gap(axis, scale) * canvas.scale < 9
        ? near
        : (t * 10).round() / 10;
    point.x = _xOf(axis, scale, to) - blockRect(point).width / 2;
  }

  /// Give [axis] [left] more numbers at its start and [right] at its end, or
  /// take that many away. No point is ever left off it, nor any of it off the
  /// page. How many it was given at each end.
  (int, int) growNumberLine(Block axis, {int left = 0, int right = 0}) {
    final scale = LineScale.of(axis);
    if (scale == null) return (0, 0);
    final gap = _gap(axis, scale), n = scale.count;
    final points = [for (final p in _partsOf(axis, 'point')) if (p.type == BlockType.shape) _mid(p)];
    if (points.isNotEmpty) {
      final first = points.reduce(math.min), last = points.reduce(math.max);
      left = math.max(left, -((first - axis.x) / gap + .01).floor());
      right = math.max(right, -((axis.x + axis.w - last) / gap + .01).floor());
    }
    if (left > 0) left = math.min(left, kMostNumbers - n);
    if (right > 0) right = math.min(right, kMostNumbers - n);
    if (left < 0) left = math.max(left, kLeastNumbers - n);
    if (right < 0) right = math.max(right, kLeastNumbers - n);
    if (n + left + right < kLeastNumbers || left == 0 && right == 0) return (0, 0);
    // No room to the left of it: all of it goes along.
    final short = 4 - (axis.x - gap * left);
    if (left > 0 && short > 0) {
      for (final b in blocks) {
        if (b.content['whole'] == axis.content['whole']) moveBy(b, short, 0);
      }
    }
    final count = n + left + right;
    axis
      ..x -= gap * left
      ..w += gap * (left + right);
    _change(axis, {
      'scale': scale
          .copyWith(from: scale.from - scale.step * left, count: count)
          .toJson(),
    });
    final numbers = _partsOf(axis, 'number'), like = numbers.firstOrNull;
    final gone = <String>{};
    for (final b in numbers) {
      final tick = (b.content['tick'] as num? ?? 0).toInt() + left;
      if (tick < 0 || tick >= count) {
        gone.add(b.id);
      } else if (left != 0) {
        _change(b, {'tick': tick});
      }
    }
    if (like != null) {
      final i = blocks.indexOf(like);
      final size = blockRect(like).size;
      blocks.insertAll(i + 1, [
        for (var t = 0; t < count; t++)
          if (t < left || t >= n + left)
            Block(
                type: BlockType.shape,
                x: 0,
                y: 0,
                w: size.width,
                h: size.height,
                z: like.z,
                content: {
                  ...like.content,
                  'tick': t,
                  'text': '',
                  'said': '',
                })
      ]);
    }
    blocks.removeWhere((b) => gone.contains(b.id));
    markDirty();
    return (left, right);
  }

  /// Count along [axis] in steps of [step]. 0 stays where it is.
  void setNumberStep(Block axis, double step) {
    final scale = LineScale.of(axis);
    if (scale == null) return;
    final zero = (-scale.from / scale.step).round();
    final hold = zero >= 0 && zero < scale.count ? zero : 0;
    pushUndo();
    _change(axis, {
      'scale': scale
          .copyWith(step: step, from: scale.at(hold.toDouble()) - step * hold)
          .toJson(),
    });
    updateBlock(axis);
  }

  /// One more point on [axis], at [x] on the page or else on the first number
  /// from the middle that has none.
  Block? addNumberPoint(Block axis, {double? x, FlowPart part = FlowPart.pointIn}) {
    final scale = LineScale.of(axis);
    if (scale == null) return null;
    pushUndo();
    final points = _partsOf(axis, 'point');
    final size = part.sizeAt();
    var at = x;
    if (at == null) {
      final mid = (scale.count - 1) ~/ 2;
      final free = [
        for (var i = 0; i < scale.count; i++)
          if (!points.any((p) => (_mid(p) - _xOf(axis, scale, i.toDouble())).abs() < 1))
            i
      ]..sort((a, b) => (a - mid).abs().compareTo((b - mid).abs()));
      at = _xOf(axis, scale, (free.firstOrNull ?? mid).toDouble());
    }
    final like = points.lastOrNull;
    final color = like?.content['color'] ?? 'ink';
    final b = flowPartBlock(
        part,
        Rect.fromCenter(
            center: Offset(at, blockRect(axis).top + kLineDown),
            width: size.width,
            height: size.height));
    b.content = {
      ...b.content,
      for (final k in const ['layout', 'diagram', 'whole'])
        if (axis.content[k] case final v?) k: v,
      'color': color,
      ...part.look('$color'),
      'line': 'point',
      'text': '',
    };
    addBlock(b, recordUndo: false, exact: true);
    if (x != null) {
      snapToNumber(b);
      updateBlock(b);
    }
    select(b.id);
    return b;
  }

  /// The + on a side of part of a number line: a longer line, one more point on
  /// it, or everything from a point as far as another.
  Block? addToNumberLine(Block from, FlowSide side) {
    final axis = numberLineOf(from), scale = axis == null ? null : LineScale.of(axis);
    if (scale == null) return null;
    final way = side.out.dx.round();
    if (from == axis) {
      if (side == FlowSide.top) return addNumberPoint(axis!);
      if (way == 0) return null;
      pushUndo();
      growNumberLine(axis!, left: way < 0 ? 1 : 0, right: way > 0 ? 1 : 0);
      return axis;
    }
    if (lineRole(from) != 'point' || way == 0) return null;
    final here = _tickAt(axis!, scale, _mid(from));
    final next = way > 0 ? (here + .01).floor() + 1.0 : (here - .01).ceil() - 1.0;
    if (next < 0 || next > scale.count - 1) return null;
    final like = _partsOf(axis, 'span').firstOrNull;
    final b = addNumberPoint(axis, x: _xOf(axis, scale, next));
    if (b == null) return null;
    final c = Block(type: BlockType.connector, x: 0, y: 0, content: {
      ...?like?.content,
      if (like == null) ...{...kSpanLook, 'color': 'ink', 'heads': 'none'},
      'text': '',
      'route': 'straight',
      'from': FlowEnd(id: from.id, at: Offset.zero, on: const Offset(.5, .5)).toJson(),
      'to': FlowEnd(id: b.id, at: Offset.zero, on: const Offset(.5, .5)).toJson(),
    });
    addBlock(framedArrow(c, flow.pathOf(c)), recordUndo: false, exact: true);
    return b;
  }

  /// A press on part of a number line that is chosen already, [x] on the page:
  /// the line gets a point there, and a point is changed for the next of what
  /// it can be. False where a press means what it does anywhere else.
  bool pressNumberLine(Block b, double x) {
    switch (lineRole(b)) {
      case 'axis' when LineScale.of(b) != null:
        addNumberPoint(b, x: x);
        return true;
      case 'point' when b.type == BlockType.shape:
        final now = FlowPart.of(b);
        setFlowPart([b], now == FlowPart.pointIn ? FlowPart.pointOut : FlowPart.pointIn);
        return true;
      default:
        return false;
    }
  }
}
