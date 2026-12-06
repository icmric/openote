/// **Is this stroke a scribble?** (issue #53, scribble to erase.)
///
/// A scribble is a quick zigzag in one small place: many sharp reversals of
/// direction, and a path much longer than the space it covers. Writing has
/// reversals too (an "m", a "w"), so the test is strict: at least six reversals
/// and a path at least four times as long as the stroke's longer side.
///
/// Points are in screen pixels, so the sizes mean the same at every zoom.
library;

import 'dart:math' as math;
import 'dart:ui' show Offset;

const int kScribbleMinTurns = 6;
const double kScribbleMinRatio = 4.0;
const double kScribbleMaxSize = 260; // longer side, screen px

bool isScribble(List<Offset> pts) {
  if (pts.length < 8) return false;
  // Drop jitter: keep a point only once it is 3 px from the last kept one.
  final p = <Offset>[pts.first];
  for (final q in pts.skip(1)) {
    if ((q - p.last).distance >= 3) p.add(q);
  }
  if (p.length < 8) return false;
  var minX = p.first.dx, maxX = minX, minY = p.first.dy, maxY = minY;
  var length = 0.0;
  for (var i = 0; i < p.length; i++) {
    minX = math.min(minX, p[i].dx);
    maxX = math.max(maxX, p[i].dx);
    minY = math.min(minY, p[i].dy);
    maxY = math.max(maxY, p[i].dy);
    if (i > 0) length += (p[i] - p[i - 1]).distance;
  }
  final side = math.max(maxX - minX, maxY - minY);
  if (side < 20 || side > kScribbleMaxSize) return false;
  if (length < kScribbleMinRatio * side) return false;
  // A reversal: the direction of travel, over two points, turns by more than
  // 120 degrees compared with three steps earlier. A cool-down of four steps
  // makes a rounded turn count once. A circle never turns that sharply.
  final dirs = <Offset>[
    for (var i = 2; i < p.length; i++) p[i] - p[i - 2],
  ];
  var turns = 0, cool = 0;
  for (var i = 3; i < dirs.length; i++) {
    if (cool > 0) {
      cool--;
      continue;
    }
    final a = dirs[i], b = dirs[i - 3];
    if (a.distance < 6 || b.distance < 6) continue;
    final cos = (a.dx * b.dx + a.dy * b.dy) / (a.distance * b.distance);
    if (cos < -0.5) {
      turns++;
      cool = 4;
    }
  }
  return turns >= kScribbleMinTurns;
}
