/// Where a shape being moved or sized wants to be: straight across or down from
/// what its arrows go to, then level with what is round it.
///
/// Both are found from where the pointer has it, so it comes away again by
/// being taken a little further.
library;

import 'dart:ui';

import '../canvas/align_guides.dart';
import '../model/flowchart.dart';
import '../model/models.dart';

/// How near is near enough, on the screen.
const double kFlowPull = 10, kFlowAlignPull = 6;

/// How far to move something for one of its arrows to be straight, and which
/// way it would be. One for each arrow between what is moving and what is not.
List<(Offset by, bool sideways)> flowStraightens(
  Iterable<Block> page,
  bool Function(String id) moving,
  Rect? Function(String id) rectOf,
) {
  final out = <(Offset, bool)>[];
  Offset? at(FlowEnd e, Rect r, FlowShape kind) => e.on != null
      ? r.topLeft + Offset(e.on!.dx * r.width, e.on!.dy * r.height)
      : e.side != null
          ? flowAnchor(kind, r, e.side!)
          : r.center;
  final shapes = {
    for (final b in page)
      if (b.type == BlockType.shape) b.id: b
  };
  for (final c in page) {
    if (c.type != BlockType.connector) continue;
    var mine = flowFrom(c), other = flowTo(c);
    if (mine.id == null || other.id == null) continue;
    if (!moving(mine.id!)) (mine, other) = (other, mine);
    if (!moving(mine.id!) || moving(other.id!)) continue;
    final a = shapes[mine.id], b = shapes[other.id];
    final ra = rectOf(mine.id!), rb = rectOf(other.id!);
    if (a == null || b == null || ra == null || rb == null) continue;
    final by = at(other, rb, FlowShape.ofBlock(b))! - at(mine, ra, FlowShape.ofBlock(a))!;
    out.add((by, by.dx.abs() > by.dy.abs()));
  }
  return out;
}

typedef FlowPulled = ({Offset by, bool x, bool y, List<AlignGuide> guides});

/// How far to move [moving] from where the pointer has it.
FlowPulled flowPull(Rect moving, List<(Offset by, bool sideways)> arrows,
    Iterable<Rect> others, double scale) {
  double? dx, dy;
  for (final (by, sideways) in arrows) {
    if (sideways) {
      if (by.dy.abs() <= kFlowPull / scale && by.dy.abs() < (dy ?? 1e9).abs()) {
        dy = by.dy;
      }
    } else if (by.dx.abs() <= kFlowPull / scale && by.dx.abs() < (dx ?? 1e9).abs()) {
      dx = by.dx;
    }
  }
  final first = moving.shift(Offset(dx ?? 0, dy ?? 0));
  final level = findAlignment(first, others, threshold: kFlowAlignPull / scale);
  bool has(bool vertical) => level.guides.any((g) => g.vertical == vertical);
  final by = Offset(dx ?? level.offset.dx, dy ?? level.offset.dy);
  final x = dx != null || has(true), y = dy != null || has(false);
  return (
    by: by,
    x: x,
    y: y,
    guides: x || y
        ? findAlignment(moving.shift(by), others, threshold: .4).guides
        : const [],
  );
}
