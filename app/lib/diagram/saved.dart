/// What a shape or an arrow of Openote's looks like, in the terms other
/// drawing apps have: hex colours on white paper, and boxes along the middle
/// of an outline. Both of the writers start from this.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/painting.dart' show TextPainter, TextSpan, TextStyle;

import '../canvas/drawing_view.dart' show paperTint;
import '../ink/ink_storage.dart';
import '../model/block_metrics.dart' show kFlowFontPx, kFlowLineHeight;
import '../model/drawing.dart' show Dash, Tint, tracedPath;
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import '../theme/onote_theme.dart' show onoteFontFallback;
import 'loose.dart';

/// [tint] as `#rrggbb`, with [alpha] of it over the page.
String paperHex(String tint, [double alpha = 1]) {
  final c = Color.alphaBlend(
      paperTint(tint).withValues(alpha: alpha), paperTint(Tint.page));
  return '#${[
    for (final v in [c.r, c.g, c.b])
      (v * 255).round().toRadixString(16).padLeft(2, '0')
  ].join()}';
}

/// A name for [s] that changes when anything in it does: whether another app
/// has changed something is told by it, so that what it changed is what is
/// read and what it did not is exactly what it was.
String sumOf(String s) {
  var h = 0x811c9dc5;
  for (final c in utf8.encode(s)) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return h.toRadixString(16);
}

double _size(Block b) =>
    (b.content['fontSize'] as num?)?.toDouble() ?? kFlowFontPx;
double _high(Block b) =>
    (b.content['lineHeight'] as num?)?.toDouble() ?? kFlowLineHeight;

/// The words of [b] with their marks gone.
String plainWordsOf(Block b) => unmarked(
    '${b.content['text'] ?? ''}'.trim(), (l) => plainTextOf(l).trim());

/// The words of [b] in lines no wider than [room], as they are on the page.
List<String> flowLinesOf(Block b, double room) {
  final text = plainWordsOf(b);
  if (text.isEmpty) return const [];
  final p = TextPainter(
      text: TextSpan(
          text: text,
          style: TextStyle(
              fontFamily: b.content['font'] == 'mono' ? 'JetBrains Mono' : 'Inter',
              fontFamilyFallback: onoteFontFallback,
              fontSize: _size(b),
              height: _high(b))),
      textDirection: TextDirection.ltr)
    ..layout(maxWidth: room);
  final out = <String>[];
  for (var at = 0; at < text.length;) {
    final r = p.getLineBoundary(TextPosition(offset: at));
    out.add(text.substring(r.start, r.end).trimRight());
    // Past the line's own end, which it does not count.
    at = math.max(r.end, at + 1);
    if (r.end < text.length && text[r.end] == '\n') at = r.end + 1;
  }
  p.dispose();
  return out;
}

/// One shape, as another app would be told of it.
class SavedShape {
  SavedShape(this.b)
      : look = FlowLook.of(b),
        box = flowRectOf(b);
  final Block b;
  final FlowLook look;

  /// Its own box, and the middle of its outline, which is what others mean by
  /// a box.
  final Rect box;
  late final Rect at = box.deflate(insetOf(look));

  /// How far the middle of an outline is inside its box.
  static double insetOf(FlowLook look) => look.hasOwnPath ? 0 : look.width / 2;

  FlowShape get kind => look.kind;

  /// Null for none. Where it is seen through, [alpha] is how much there is.
  late final String? fill = switch (look.fill) {
    null => null,
    (:final tint, :final alpha, :final clear) =>
      paperHex(tint, clear ? 1 : alpha),
  };
  late final double alpha =
      look.fill?.clear == true ? look.fill!.alpha : 1;
  late final String? line = look.width == 0 ? null : paperHex(look.line);
  late final String text = paperHex(look.text);

  late final double font = _size(b), lineHeight = _high(b);
  bool get mono => b.content['font'] == 'mono';

  /// How round the corners of one with straight sides are. Null for one that
  /// has none.
  late final double? radius = () {
    if (look.hasOwnPath) return null;
    final own = b.content['radius'];
    final short = at.shortestSide;
    final most = switch (kind) {
      FlowShape.start => short / 2,
      FlowShape.step => math.min(8.0, short / 4),
      FlowShape.sub => math.min(3.0, short / 6),
      FlowShape.entity || FlowShape.frame => math.min(6.0, short / 4),
      _ => null,
    };
    if (most == null || kind == FlowShape.start || own is! num) return most;
    return math.min(own.toDouble(), short / 2);
  }();

  /// The strip its name is in, which is filled with [bandFill].
  late final String? bandFill =
      look.bandFill == null ? null : paperHex(look.bandFill!);

  /// The runs of points it is drawn along, and whether each comes round.
  late final List<({List<Offset> points, bool closed})> outline =
      look.runsIn(at) ?? tracedPath(look.outline(at));
  late final List<({List<Offset> points, bool closed})> inner = [
    if (look.inner(at) case final p?) ...tracedPath(p)
  ];
  late final List<({List<Offset> points, bool closed})> band = [
    if (look.bandOf(at) case final p?) ...tracedPath(p)
  ];

  bool get closed => outline.any((r) => r.closed);

  /// What is written in it, where: the box its lines fill.
  late final List<String> lines = flowLinesOf(b, look.textRoom(box.size));
  late final Rect wordsAt = () {
    final high = lines.length * font * lineHeight;
    final wide = look.textRoom(box.size);
    final long = look.turned ? Size(high, wide) : Size(wide, high);
    return box.topLeft + look.textAt(box.size, long) & long;
  }();
}

/// How dashes of ours, whose ends are round, are said where they are square.
(double, double) squareDash(Dash d, double width) =>
    (d.$1 + width, math.max(1, d.$2 - width));

/// [p] of [r], from (0, 0) to (1, 1).
Offset partOf(Rect r, Offset p) => Offset(
    r.width == 0 ? .5 : (p.dx - r.left) / r.width,
    r.height == 0 ? .5 : (p.dy - r.top) / r.height);

/// Lines drawn by hand among [of]: their points, colour and width.
Iterable<(Block, List<Offset>, String, double)> inkIn(List<Block> of) sync* {
  for (final b in of) {
    if (b.type != BlockType.ink) continue;
    for (final j in InkStorage.strokesOf(b.content)) {
      final s = Stroke.fromJson((j as Map).cast<String, dynamic>());
      if (s.x.length < 2) continue;
      final c = RegExp(r'^#?([0-9a-fA-F]{6})').firstMatch(s.colorHex)?.group(1);
      yield (
        b,
        [for (var i = 0; i < s.x.length; i++) Offset(s.x[i], s.y[i])],
        paperHex(c ?? Tint.text),
        s.size
      );
    }
  }
}

/// Where a dot is, when that is all that a line this wide comes to: others draw
/// nothing for a line that goes nowhere.
Rect? dotOf(List<Offset> points, double width) =>
    points.every((p) => (p - points.first).distance < width / 4)
        ? Rect.fromCenter(center: points.first, width: width, height: width)
        : null;

/// How an arrow of Openote's is joined, and where it ran when it was saved:
/// what tells whether it has been moved since.
Map<String, Object> endsOf(FlowEnd from, FlowEnd to) => {
      'ends': [
        for (final e in [from, to])
          {
            if (e.side != null) 'side': e.side!.name,
            if (e.on != null) 'on': [e.on!.dx, e.on!.dy],
          }
      ]
    };

List<List<double>> alongOf(List<Offset> run) => [
      for (final p in run)
        [
          for (final v in [p.dx - run.first.dx, p.dy - run.first.dy])
            (v * 10).roundToDouble() / 10
        ]
    ];

/// The arrow [own] says it was, for one that still runs along [run] from
/// [from] to [to]. Null where it has been moved.
LooseArrow? savedArrow(Map<String, dynamic> own, List<Offset> run,
    {required String? from, required String? to, required int order}) {
  final was = own['along'], content = own['content'], ends = own['ends'];
  if (was is! List || was.length != run.length || content is! Map) return null;
  for (final (i, p) in run.indexed) {
    final at = was[i];
    if (at is! List || at.length != 2 || at[0] is! num || at[1] is! num) return null;
    final by = p - run.first - Offset((at[0] as num).toDouble(), (at[1] as num).toDouble());
    if (by.distance > 1.5) return null;
  }
  final [a, b] = [
    for (final i in [0, 1])
      FlowEnd.of(ends is List && ends.length == 2 && ends[i] is Map
          ? {...ends[i] as Map}
          : null)
  ];
  return LooseArrow(
      from: from,
      to: to,
      start: run.first,
      end: run.last,
      leaves: a.side,
      arrives: b.side,
      order: order)
    ..onStart = a.on
    ..onEnd = b.on
    ..keep = content.cast<String, dynamic>();
}
