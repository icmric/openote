/// The small picture of a diagram whose parts each have a place: the diagram
/// itself, made small, so that what is pressed is what arrives.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../model/diagram_kinds.dart';
import '../model/diagram_starters.dart';
import '../model/drawing.dart';
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../state/diagram_blocks.dart';

/// How big the picture of a diagram is.
const Size kDiagramPictureSize = Size(76, 46);

final _made = <DiagramKind, Drawing>{};

Drawing placedPicture(DiagramKind kind) => _made[kind] ??= _picture(kind);

Drawing _picture(DiagramKind kind) {
  const size = kDiagramPictureSize;
  final all = blocksOfPlan(
      placedStarter(kind, swot: const ['', '', '', '']), (_) => Offset.zero);
  final scene = FlowScene.of(all, _rect);
  final paths = {
    for (final c in all)
      if (c.type == BlockType.connector) c: scene.pathOf(c)
  };
  Rect? whole;
  for (final r in [
    for (final b in all)
      if (b.type == BlockType.shape) _rect(b),
    for (final p in paths.values)
      for (final at in p.points) at & Size.zero,
  ]) {
    whole = whole?.expandToInclude(r) ?? r;
  }
  final room = (Offset.zero & size).deflate(1.5);
  final scale = math.min(room.width / whole!.width, room.height / whole.height);
  final by = room.center - whole.center * scale;
  Offset at(Offset p) => p * scale + by;

  final marks = <Mark>[];
  final shapes = [for (final b in all) if (b.type == BlockType.shape) b];
  for (final b in [
    ...shapes.where(isFrame),
    ...shapes.where((b) => !isFrame(b)),
  ]) {
    final r = _rect(b);
    final look = FlowLook.of(Block(type: b.type, x: 0, y: 0, content: {
      ...b.content,
      'radius': math.max(1.5, (_number(b, 'radius') ?? 9) * scale),
      for (final k in const ['stem', 'band'])
        if (_number(b, k) case final v?) k: v * scale,
    }));
    final small = at(r.topLeft) & r.size * scale;
    if (FlowShape.ofBlock(b) == FlowShape.words) continue;
    final fill = look.fill;
    if (fill == null && look.width == 0) continue;
    marks.add(PathMark(look.outline(small),
        fill: fill?.tint,
        alpha: fill?.alpha ?? 1,
        stroke: look.width == 0 ? null : look.line,
        width: isFrame(b) ? .8 : 1.2,
        dash: look.dash == null ? null : (2, 1.5)));
    if (look.inner(small) case final inside?) {
      marks.add(PathMark(inside, stroke: look.line, width: .8));
    }
  }
  for (final MapEntry(key: c, value: path) in paths.entries) {
    final color = '${c.content['color'] ?? ''}';
    final tint = color.isEmpty ? Tint.soft : color;
    final points = [for (final p in path.points) at(p)];
    marks.add(PathMark(Path()..addPolygon(points, false),
        stroke: tint,
        width: 1.2,
        dash: c.content['dash'] == true ? (2, 1.5) : null));
    if (FlowTips.of(c.content).end == FlowTip.none) continue;
    final v = path.endDirection, tip = points.last, side = Offset(-v.dy, v.dx);
    marks.add(PathMark(
        Path()
          ..addPolygon([tip, tip - v * 4 + side * 2, tip - v * 4 - side * 2], true),
        fill: tint));
  }
  return Drawing(size, marks, const []);
}

double? _number(Block b, String key) => switch (b.content[key]) {
      final num v => v.toDouble(),
      _ => null,
    };

Rect _rect(Block b) => Rect.fromLTWH(b.x, b.y, b.w, b.h!);
