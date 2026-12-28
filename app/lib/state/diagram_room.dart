/// Room for a diagram among what is on the page already, for Tidy.
///
/// It goes by what can be seen in a box, not by its edges: the end of the
/// words, the strokes of a drawing. Lying over the empty part of a box is fine.
/// And it is what is wanted, not a rule: where there is no room near by, it
/// takes the place that covers least for how far it has to go (owner, 28
/// December: always keeping clear "would make it super messy").
library;

import 'dart:math' as math;
import 'dart:ui' show Offset, Rect, Size;

import '../editor/text_block_view.dart';
import '../ink/ink_storage.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import 'diagram_blocks.dart' show isFrame;

/// Kept free round everything.
const double kDiagramRoom = 16;

/// How far it may be moved, and in what steps.
const double _kFar = 720, _kStep = 24;

/// Where there is something to be seen in [b], which is at [r]. Nothing for
/// what the rest is drawn on: a pinned page, a frame round other things.
List<Rect> seenIn(Block b, Rect r, FlowScene scene) {
  if (b.locked || isFrame(b)) return const [];
  switch (b.type) {
    case BlockType.connector:
      return alongPath(scene.pathOf(b));
    case BlockType.ink:
      return [
        for (final j in InkStorage.strokesOf(b.content))
          ..._alongStroke(Stroke.fromJson(j as Map<String, dynamic>))
      ];
    case BlockType.text:
      final text = '${b.content['text'] ?? ''}';
      if (text.trim().isEmpty) return const [];
      // A picture in the words can be as wide as the box.
      if (text.contains('![') || plainTextOf(text).trim().isEmpty) return [r];
      final w = TextBlockView.wordsWidth(b);
      return [w >= r.width ? r : r.topLeft & Size(w, r.height)];
    default:
      return [r];
  }
}

/// [path] as a run of small boxes: the box round a slanted line is mostly
/// nothing.
List<Rect> alongPath(FlowPath path) => _run(path.points, 3);

List<Rect> _alongStroke(Stroke s) => _run([
      for (var i = 0; i < math.min(s.x.length, s.y.length); i++)
        Offset(s.x[i], s.y[i])
    ], s.size / 2);

List<Rect> _run(List<Offset> points, double half) {
  if (points.isEmpty) return const [];
  final out = <Rect>[];
  var r = Rect.fromPoints(points.first, points.first);
  void put(Offset p) {
    final next = r.expandToInclude(Rect.fromPoints(p, p));
    if (next.shortestSide > 24) {
      out.add(r.inflate(half));
      r = Rect.fromPoints(p, p);
    } else {
      r = next;
    }
  }

  for (var i = 0; i < points.length; i++) {
    if (i > 0) {
      final a = points[i - 1], d = points[i] - a;
      final n = d.distance ~/ 24;
      for (var k = 1; k <= n; k++) {
        put(a + d * (k / (n + 1)));
      }
    }
    put(points[i]);
  }
  return out..add(r.inflate(half));
}

/// How far to move [mine] to be off [taken]: not at all if it is, else no
/// further than is worth it. [keep] is where the page lets a move that far go.
Offset clearOf(List<Rect> mine, List<Rect> taken, Offset Function(Offset) keep) {
  if (mine.isEmpty) return Offset.zero;
  final box = mine.reduce((a, b) => a.expandToInclude(b));
  final near = [
    for (final r in taken)
      if (r.inflate(kDiagramRoom) case final t
          when t.overlaps(box.inflate(_kFar))) t
  ];
  if (near.isEmpty) return Offset.zero;

  // Every thing covered counts, and more the more of it there is.
  double covers(Offset by, double most) {
    final here = box.shift(by);
    var sum = 0.0;
    for (final t in near) {
      if (!t.overlaps(here)) continue;
      for (final m in mine) {
        final x = m.shift(by).intersect(t);
        if (x.width <= 0 || x.height <= 0) continue;
        sum += 60 + 2 * math.sqrt(x.width * x.height);
        if (sum >= most) return sum;
      }
    }
    return sum;
  }

  var best = Offset.zero, least = covers(Offset.zero, double.infinity);
  // Nearest first, so that it stops at the first there is nothing on.
  for (final by in _steps) {
    if (by.distance >= least) break;
    final to = keep(by);
    final cost = to.distance + covers(to, least - to.distance);
    if (cost < least) {
      least = cost;
      best = to;
    }
  }
  return best;
}

final List<Offset> _steps = () {
  const n = _kFar ~/ _kStep;
  return [
    for (var x = -n; x <= n; x++)
      for (var y = -n; y <= n; y++)
        if (x != 0 || y != 0) Offset(x * _kStep, y * _kStep)
  ]
    ..removeWhere((o) => o.distance > _kFar)
    ..sort((a, b) => a.distanceSquared.compareTo(b.distanceSquared));
}();
