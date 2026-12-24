/// Pieces of a drawing made in another app, put together as a diagram.
///
/// Drawing apps let words lie loose over a box, an arrow end beside a shape
/// without being on it, and a box stand round others without saying so. To a
/// person those are a shape with words in it, a join and a frame, so that is
/// what they are here.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../model/block_metrics.dart' show kFlowFontPx;
import '../model/diagram_plan.dart';
import '../model/flowchart.dart';

class LooseBox {
  LooseBox(this.id, this.kind, this.at,
      {this.words = '',
      this.color,
      this.font,
      this.picture,
      this.align = 0,
      this.holds = false});
  final String id;
  FlowShape kind;
  Rect at;
  String words;
  String? color;

  /// The size of its words, when it says.
  double? font;
  PlanPicture? picture;

  /// -1 for words against its left, 1 against its right.
  final int align;

  /// It says itself that it goes round others.
  final bool holds;
}

class LooseArrow {
  LooseArrow(
      {this.from,
      this.to,
      this.start,
      this.end,
      this.words = '',
      this.color,
      this.heads = 'end',
      this.route = 'straight',
      this.dashed = false,
      this.leaves,
      this.arrives});
  String? from, to;
  Offset? start, end;
  String words;
  final String? color, heads, route;
  final bool dashed;
  final FlowSide? leaves, arrives;
}

DiagramPlan planOf(List<LooseBox> boxes, List<LooseArrow> arrows,
    [List<PlanLine> lines = const []]) {
  final shapes = [for (final b in boxes) if (b.kind != FlowShape.words) b];
  double area(LooseBox b) => b.at.width * b.at.height;
  bool inside(Rect a, Rect b) =>
      b.inflate(2).contains(a.topLeft) && b.inflate(2).contains(a.bottomRight);

  // A box round others is a frame. Something with a place of its own to be
  // written in is not: a circle round a word is a circle.
  for (final b in shapes) {
    if (b.kind == FlowShape.entity) continue;
    if (b.kind != FlowShape.step && !b.holds) continue;
    final has = shapes.any((o) =>
        o != b && inside(o.at, b.at) && area(o) < area(b) * .9);
    if (b.holds || has) b.kind = FlowShape.frame;
  }

  // Words over a shape are the shape's, unless it has its own.
  final gone = <LooseBox>{};
  final over = <LooseBox, List<LooseBox>>{};
  for (final t in boxes) {
    if (t.kind != FlowShape.words || t.picture != null || t.words.isEmpty) {
      continue;
    }
    LooseBox? best;
    for (final s in shapes) {
      if (s.words.isNotEmpty || s.picture != null) continue;
      if (!s.at.contains(t.at.center)) continue;
      // Wider than what it is over: a caption that happens to cross it.
      if (t.at.width > s.at.width * 1.25) continue;
      if (best == null || area(s) < area(best)) best = s;
    }
    if (best == null) continue;
    // Only what is along a frame's top is its name.
    if (best.kind == FlowShape.frame && t.at.top > best.at.top + 34) continue;
    (over[best] ??= []).add(t);
  }
  for (final MapEntry(key: s, value: words) in over.entries) {
    words.sort((a, b) {
      final dy = a.at.center.dy - b.at.center.dy;
      return dy.abs() > math.min(a.at.height, b.at.height) / 2
          ? dy.sign.toInt()
          : a.at.left.compareTo(b.at.left);
    });
    if (s.kind == FlowShape.frame) words.removeRange(1, words.length);
    // Two columns are not one run of words.
    final columns = words.length > 1 &&
        [for (var i = 1; i < words.length; i++) (words[i - 1], words[i])].any(
            (p) => (p.$1.at.center.dy - p.$2.at.center.dy).abs() <
                math.min(p.$1.at.height, p.$2.at.height) / 2);
    if (columns) {
      if (s.kind == FlowShape.step) s.kind = FlowShape.frame;
      continue;
    }
    s
      ..words = words.map((t) => t.words).join('\n')
      ..font = words.map((t) => t.font ?? kFlowFontPx).reduce(math.min);
    gone.addAll(words);
  }
  final kept = [for (final b in boxes) if (!gone.contains(b)) b];
  final place = {for (final (i, b) in kept.indexed) b.id: i};

  /// The shape an end at [p] is at the edge of, for an end that names none.
  String? near(Offset? p) {
    if (p == null) return null;
    LooseBox? best;
    var least = 14.0;
    for (final s in shapes) {
      if (s.kind == FlowShape.frame) continue;
      final d = _fromEdge(s.at, p);
      if (d < least) {
        least = d;
        best = s;
      }
    }
    return best?.id;
  }

  final joins = <PlanArrow>[];
  for (final a in arrows) {
    var from = place[a.from ?? near(a.start)];
    var to = place[a.to ?? near(a.end)];
    // Back to where it came from is a loop, which arrows here cannot draw.
    if (from != null && from == to) {
      if (a.start == null || a.end == null) continue;
      from = to = null;
    }
    final start = from == null ? a.start : null;
    final end = to == null ? a.end : null;
    if (from == null && start == null || to == null && end == null) continue;
    joins.add(PlanArrow(from, to,
        words: a.words,
        color: a.color,
        heads: a.heads == 'end' ? null : a.heads,
        route: a.route == 'elbow' ? null : a.route,
        dashed: a.dashed,
        leaves: from == null ? null : a.leaves,
        arrives: to == null ? null : a.arrives,
        start: start,
        end: end));
  }
  return DiagramPlan([
    for (final b in kept)
      PlanShape(b.kind, b.words,
          color: b.kind == FlowShape.words ? null : b.color ?? '',
          box: b.at,
          picture: b.picture,
          align: b.align,
          extra: {
            if (b.font case final f? when (f - kFlowFontPx).abs() >= 1)
              'fontSize': f.clamp(8, 72).roundToDouble(),
          }),
  ], joins, keep: false, lines: lines);
}

double _fromEdge(Rect r, Offset p) {
  if (r.contains(p)) {
    return [p.dx - r.left, r.right - p.dx, p.dy - r.top, r.bottom - p.dy]
        .reduce(math.min);
  }
  final dx = math.max(math.max(r.left - p.dx, p.dx - r.right), 0.0);
  final dy = math.max(math.max(r.top - p.dy, p.dy - r.bottom), 0.0);
  return math.sqrt(dx * dx + dy * dy);
}

/// One colour for a shape from the two another app gave it: its line's, or its
/// filling's when the line is only black or there is none. Null for a shape
/// with no colour to speak of. Never paler than can be seen as a line.
String? oneColour(String? line, String? fill) {
  for (final c in [_rgb(line), _rgb(fill)]) {
    if (c == null) continue;
    final hsl = _hsl(c);
    if (hsl.$2 < .12 || hsl.$3 < .08 || hsl.$3 > .97) continue;
    final to = hsl.$3 > .58 ? _fromHsl(hsl.$1, math.max(.35, hsl.$2), .45) : c;
    return (to & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase();
  }
  return null;
}

/// `#abc`, `#aabbcc`, `rgb(1, 2, 3)`; null for none and for anything else.
int? _rgb(String? s) {
  final t = s?.trim().toLowerCase() ?? '';
  final hex = RegExp(r'^#?([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$').firstMatch(t);
  if (hex != null) {
    var h = hex.group(1)!;
    if (h.length == 3) h = [for (final c in h.split('')) '$c$c'].join();
    return int.parse(h.substring(0, 6), radix: 16);
  }
  final m = RegExp(r'rgba?\(\s*(\d+)\D+(\d+)\D+(\d+)').firstMatch(t);
  if (m == null) return null;
  int n(int i) => int.parse(m.group(i)!).clamp(0, 255);
  return n(1) << 16 | n(2) << 8 | n(3);
}

(double, double, double) _hsl(int c) {
  final r = (c >> 16 & 255) / 255, g = (c >> 8 & 255) / 255, b = (c & 255) / 255;
  final hi = math.max(r, math.max(g, b)), lo = math.min(r, math.min(g, b));
  final l = (hi + lo) / 2, d = hi - lo;
  if (d == 0) return (0, 0, l);
  final s = d / (1 - (2 * l - 1).abs());
  final h = hi == r
      ? ((g - b) / d) % 6
      : hi == g
          ? (b - r) / d + 2
          : (r - g) / d + 4;
  return (h * 60, s, l);
}

int _fromHsl(double h, double s, double l) {
  final c = (1 - (2 * l - 1).abs()) * s;
  final x = c * (1 - ((h / 60) % 2 - 1).abs()), m = l - c / 2;
  final (r, g, b) = switch (h ~/ 60) {
    0 => (c, x, 0.0),
    1 => (x, c, 0.0),
    2 => (0.0, c, x),
    3 => (0.0, x, c),
    4 => (x, 0.0, c),
    _ => (c, 0.0, x),
  };
  int n(double v) => ((v + m) * 255).round().clamp(0, 255);
  return n(r) << 16 | n(g) << 8 | n(b);
}
