/// How one shape or arrow looks where that is not simply what its kind looks
/// like: what it was drawn with in another app, kept so that it is the same
/// picture here. (Data Model Spec §4.3.)
///
/// Every part is optional in the file, and a shape made in Openote has none.
/// The page, a window onto it, a saved picture and paper all ask here, so a
/// shape cannot come to look one way in one and another way in the next.
library;

import 'dart:math' as math;
import 'dart:ui';

import 'drawing.dart' show Dash, PathMark, Tint, kDash, tracedPath;
import 'flowchart.dart';
import 'models.dart';

/// The weight of a shape's outline and an arrow's line.
const double kFlowLine = 1.6;

/// What is on a shape's content only to say how it looks. Choosing a colour
/// for it, or another kind of shape, puts them aside: it is then drawn as any
/// other shape of Openote's.
const kFlowColourKeys = {
  'fill', 'fillAlpha', 'textColor', 'bandFill', 'lineWidth', //
};
const kFlowShapeKeys = {
  'path', 'radius', 'band', 'turn', 'pad', 'align', 'valign', 'symbol', 'quarter', //
};

final _hex = RegExp(r'^[0-9a-fA-F]{6}$');

/// Whether [tint] is a colour of somebody's own, and not one of the app's.
bool isOwnTint(String tint) => _hex.hasMatch(tint);

/// How light [tint] (`RRGGBB`) is to the eye, 0 to 1.
double tintLight(String tint) {
  final v = int.parse(tint, radix: 16);
  double c(int shift) {
    final x = (v >> shift & 255) / 255;
    return x <= .04045 ? x / 12.92 : math.pow((x + .055) / 1.055, 2.4).toDouble();
  }

  return .2126 * c(16) + .7152 * c(8) + .0722 * c(0);
}

double? _number(Object? v, double least, double most) =>
    v is num && v.isFinite ? v.toDouble().clamp(least, most) : null;

/// `dash` says that it is dashed, and `dashes` how long they are.
Dash? _dashOf(Map<String, dynamic> c) {
  if (c['dash'] != true) return null;
  final d = c['dashes'];
  if (d is List && d.length == 2) {
    final on = _number(d[0], .1, 200), off = _number(d[1], .5, 200);
    if (on != null && off != null) return (on, off);
  }
  return kDash;
}

String? _tint(Object? v) => v is String && v.isNotEmpty ? v : null;

class FlowLook {
  static final _picture = RegExp(r'^!\[[^\]]*\]\([^()]*\)$');
  FlowLook._(this.kind, this._c);
  factory FlowLook.of(Block b) => FlowLook._(FlowShape.ofBlock(b), b.content);
  final FlowShape kind;
  final Map<String, dynamic> _c;

  // ── Colours, as [Tint]s ────────────────────────────────────────────────

  late final String _own = _tint(_c['color']) ?? '';

  /// The outline's.
  String get line => _own.isEmpty ? Tint.soft : _own;

  /// What it is filled with, over the page, or over what is under it where it
  /// is [clear]. Null for nothing.
  late final ({String tint, double alpha, bool clear})? fill = () {
    final f = _tint(_c['fill']);
    if (f == 'none') return null;
    if (f != null) {
      final a = _number(_c['fillAlpha'], 0, 1);
      return (tint: f, alpha: a ?? 1.0, clear: a != null);
    }
    if (flowIsHollow(kind)) return null;
    return _own.isEmpty
        ? (tint: Tint.page, alpha: 1.0, clear: false)
        : (tint: _own, alpha: .14, clear: false);
  }();

  /// What the strip its name is in is filled with.
  String? get bandFill => _tint(_c['bandFill']);

  /// What its words are on, when that is a colour of its own.
  String? get _under {
    final f = kind == FlowShape.frame && band != null
        ? bandFill ?? fill?.tint
        : fill?.tint;
    return f != null && isOwnTint(f) && fill?.alpha == 1 ? f : null;
  }

  /// The words'. On a filling of its own they are dark or light by it, and
  /// not by the theme.
  late final String text = _tint(_c['textColor']) ??
      switch (_under) {
        final u? => tintLight(u) > .3 ? '211F1B' : 'FFFFFF', // stays-english: a colour
        _ => Tint.text,
      };

  /// Its colours were chosen for what it stands on, so no theme changes them.
  late final bool exact = _c['exact'] == true || _under != null;

  // ── Lines ──────────────────────────────────────────────────────────────

  /// 0 for no outline.
  late final double width = flowHasOutline(kind) || hasOwnPath
      ? _number(_c['lineWidth'], 0, 40) ?? kFlowLine
      : 0;

  Dash? get dash => _dashOf(_c);

  /// How deep the strip for its name is: along the top, or with its words
  /// [turned] down its left.
  late final double? band = _number(_c['band'], 4, 400);

  /// Its words run up the page and not across it.
  bool get turned => _c['turn'] == 270;

  /// Outlines of its own, each a run of points from (0, 0) to (100, 100)
  /// across its box, closed when it ends where it began.
  late final List<List<Offset>>? _paths = () {
    final raw = _c['path'];
    if (raw is! List) return null;
    final out = <List<Offset>>[];
    for (final run in raw) {
      if (run is! List || run.length < 4 || run.length > 8000) continue;
      final n = [for (final v in run) v is num && v.isFinite ? v.toDouble() : 0.0];
      out.add([
        for (var i = 0; i + 1 < n.length; i += 2) Offset(n[i], n[i + 1]),
      ]);
    }
    return out.isEmpty ? null : out;
  }();

  bool get hasOwnPath => _paths != null || stem != null;

  /// How tall its outline is, where a line hangs from the middle of that down
  /// the rest of it: somebody in a sequence diagram, and their line.
  late final double? stem = _number(_c['stem'], 1, 400);

  /// The points of an outline of its own in [r], and whether each run of them
  /// comes round to where it began. Null for a kind's own outline.
  List<({List<Offset> points, bool closed})>? runsIn(Rect r) {
    if (stem case final s? when s < r.height) {
      final top = Rect.fromLTWH(r.left, r.top, r.width, s);
      return [
        ..._runs(top) ?? tracedPath(_plain(top)),
        (points: [top.bottomCenter, r.bottomCenter], closed: false),
      ];
    }
    return _runs(r);
  }

  List<({List<Offset> points, bool closed})>? _runs(Rect r) {
    final paths = _paths;
    if (paths == null) return null;
    Offset at(Offset o) =>
        Offset(r.left + o.dx / 100 * r.width, r.top + o.dy / 100 * r.height);
    return [
      for (final run in paths)
        if ((run.first - run.last).distance < .01 && run.length > 3)
          (points: [for (final o in run.take(run.length - 1)) at(o)], closed: true)
        else
          (points: [for (final o in run) at(o)], closed: false)
    ];
  }

  /// The outline in [r], filled and stroked.
  Path outline(Rect r) {
    if (runsIn(r) case final runs?) {
      final p = Path();
      for (final run in runs) {
        p.addPolygon(run.points, run.closed);
      }
      return p;
    }
    return _plain(r);
  }

  /// The outline of its kind.
  Path _plain(Rect r) {
    final round = _number(_c['radius'], 0, 1000);
    if (round != null && _boxy) {
      return Path()
        ..addRRect(RRect.fromRectAndRadius(
            r, Radius.circular(math.min(round, r.shortestSide / 2))));
    }
    return flowOutline(kind, r);
  }

  bool get _boxy => const {
        FlowShape.step, FlowShape.sub, FlowShape.entity, //
        FlowShape.frame, FlowShape.words,
      }.contains(kind);

  /// Lines inside the outline, stroked only.
  Path? inner(Rect r) {
    if (hasOwnPath) return null;
    final b = band;
    if (b == null || !(kind == FlowShape.frame || kind == FlowShape.entity)) {
      return flowInnerLines(kind, r);
    }
    return turned
        ? (Path()
          ..moveTo(r.left + b, r.top)
          ..lineTo(r.left + b, r.bottom))
        : (Path()
          ..moveTo(r.left, r.top + b)
          ..lineTo(r.right, r.top + b));
  }

  /// The strip for its name, to be filled with [bandFill].
  Path? bandOf(Rect r) {
    if (kind == FlowShape.jump || kind == FlowShape.ellipse) {
      // In something round it is the middle: where a state diagram ends.
      return bandFill == null
          ? null
          : (Path()
            ..addOval(Rect.fromCenter(
                center: r.center, width: r.width * .5, height: r.height * .5)));
    }
    final b = band ?? (kind == FlowShape.entity ? kFlowEntityHead : null);
    if (b == null || bandFill == null) return null;
    return Path.combine(
        PathOperation.intersect,
        outline(r),
        Path()
          ..addRect(turned
              ? Rect.fromLTWH(r.left, r.top, b, r.height)
              : Rect.fromLTWH(r.left, r.top, r.width, b)));
  }

  // ── Words ──────────────────────────────────────────────────────────────

  bool get _fromTop => flowTextFromTop(kind);

  /// -1 for words against the left, 0 in the middle, 1 against the right.
  late final int align = switch (_c['align']) {
    'left' => -1,
    'center' => 0,
    'right' => 1,
    _ => _fromTop ? -1 : 0,
  };

  /// The same, up and down.
  late final int valign = switch (_c['valign']) {
    'top' => -1,
    'middle' => 0,
    'bottom' => 1,
    _ => _fromTop ? -1 : 0,
  };

  /// How far the words are kept from the edges they are against.
  late final Offset? pad = () {
    final p = _c['pad'];
    if (p is! List || p.length != 2) return null;
    final x = _number(p[0], 0, 2000), y = _number(p[1], 0, 2000);
    return x == null || y == null ? null : Offset(x, y);
  }();

  /// The part of a shape as big as [box] that its words are in.
  Rect _room(Size box) {
    if (stem case final s?) {
      return Rect.fromLTWH(0, 0, box.width, math.min(s, box.height));
    }
    final b = kind == FlowShape.frame ? band : null;
    if (b == null) return Offset.zero & box;
    return turned
        ? Rect.fromLTWH(0, 0, b, box.height)
        : Rect.fromLTWH(0, 0, box.width, b);
  }

  /// A picture by itself has no edge to be kept from.
  late final bool _isPicture = kind == FlowShape.words &&
      !turned &&
      _picture.hasMatch('${_c['text'] ?? ''}'.trim());

  /// How long a line of its words may be.
  double textRoom(Size box) {
    // All of it, and what is kept clear at the ends of a line.
    if (_isPicture) return box.width + 2 * kFlowLineEnds;
    final r = _room(box);
    final long = turned ? r.height : r.width;
    if (pad case final p?) {
      // Only the edge they are against is kept so far from.
      return math.max(12, long - p.dx - (align == 0 ? p.dx : math.min(p.dx, 4)));
    }
    return turned ? math.max(12, long - 8) : flowTextWidth(kind, long);
  }

  /// How tall it has to be for words [textH] tall.
  double heightFor(double textH) {
    // Nothing written in it needs no room, so an icon can be a small one.
    if ('${_c['text'] ?? ''}'.trim().isEmpty) return 0;
    if (_isPicture) return textH;
    if (turned || stem != null || kind == FlowShape.frame && band != null) return 0;
    if (pad case final p?) return textH + p.dy * (valign == 0 ? 2 : 1);
    return hasOwnPath ? textH : flowHeightFor(kind, textH);
  }

  /// Where words that come out as big as [text] go in a shape as big as [box].
  Offset textAt(Size box, Size text) {
    final r = _room(box), p = pad ?? const Offset(10, 7);
    if (turned) {
      return r.center - Offset(text.width / 2, text.height / 2);
    }
    return Offset(
        switch (align) {
          -1 => r.left + p.dx,
          1 => r.right - p.dx - text.width,
          _ => r.center.dx - text.width / 2,
        },
        switch (kind == FlowShape.frame && band != null ? 0 : valign) {
          -1 => r.top + p.dy,
          1 => r.bottom - p.dy - text.height,
          _ => r.center.dy -
              text.height / 2 +
              (pad == null && (!hasOwnPath || kind == FlowShape.data)
                  ? flowTextShift(kind, box.width, box.height)
                  : 0),
        });
  }
}

/// [path] as a shape's `path` says it, for a shape whose box is [r].
List<List<double>> flowPathIn(Path path, Rect r) => [
      for (final run in tracedPath(path))
        if (run.points.length > 1)
          flowRunIn(
              [...run.points, if (run.closed) run.points.first], r)
    ];

/// The same of one run of points.
List<double> flowRunIn(List<Offset> run, Rect r) {
  double n(double v) => (v * 100).roundToDouble() / 100;
  return [
    for (final p in run) ...[
      n((p.dx - r.left) / math.max(r.width, .01) * 100),
      n((p.dy - r.top) / math.max(r.height, .01) * 100),
    ]
  ];
}

// ── Arrows ───────────────────────────────────────────────────────────────

/// What is drawn at one end of an arrow. [name] is what a file says.
enum FlowTip {
  none,

  /// A filled triangle.
  arrow,

  /// Two strokes.
  open,
  hollow,
  diamond,
  hollowDiamond,
  dot,
  hollowDot,
  bar,
  cross,

  /// How many there are of what is at this end, as a database's diagram says
  /// it.
  one,
  onlyOne,
  many,
  oneMany,
  zeroOne,
  zeroMany;

  static FlowTip? of(Object? wire) => values.asNameMap()[wire];

  bool get isHollow => this == hollow || this == hollowDiamond || this == hollowDot;
}

/// Both ends of an arrow.
class FlowTips {
  const FlowTips(this.start, this.end, [this.size = kFlowHead]);

  /// The four an arrow can be given in Openote.
  factory FlowTips.heads(FlowHeads h) => switch (h) {
        FlowHeads.end => const FlowTips(FlowTip.none, FlowTip.arrow),
        FlowHeads.both => const FlowTips(FlowTip.arrow, FlowTip.arrow),
        FlowHeads.none => const FlowTips(FlowTip.none, FlowTip.none),
        FlowHeads.many => const FlowTips(FlowTip.none, FlowTip.many),
      };

  /// [Block.content]'s `tips` where it has them, and otherwise its `heads`.
  factory FlowTips.of(Map<String, dynamic>? c) {
    final t = c?['tips'];
    if (t is List && t.length == 2) {
      final a = FlowTip.of(t[0]), b = FlowTip.of(t[1]);
      if (a != null && b != null) {
        return FlowTips(a, b, _number(c!['tipSize'], 3, 80) ?? kFlowHead);
      }
    }
    return FlowTips.heads(FlowHeads.of(c?['heads']));
  }

  final FlowTip start, end;
  final double size;

  /// The nearest of the four, for a reader that knows only those.
  FlowHeads get heads {
    if (start == FlowTip.none && end == FlowTip.none) return FlowHeads.none;
    const crows = {FlowTip.many, FlowTip.oneMany, FlowTip.zeroMany};
    if (crows.contains(end) && !crows.contains(start)) return FlowHeads.many;
    const plain = {
      FlowTip.none, FlowTip.one, FlowTip.onlyOne, //
      FlowTip.zeroOne, FlowTip.bar};
    if (plain.contains(start) && plain.contains(end)) return FlowHeads.none;
    return plain.contains(start) ? FlowHeads.end : FlowHeads.both;
  }

  @override
  bool operator ==(Object other) =>
      other is FlowTips &&
      other.start == start &&
      other.end == end &&
      other.size == size;

  @override
  int get hashCode => Object.hash(start, end, size);

  /// How much of the line is under a [tip].
  double under(FlowTip tip) => switch (tip) {
        FlowTip.arrow => size - 1,
        FlowTip.hollow || FlowTip.dot || FlowTip.hollowDot => size,
        FlowTip.diamond || FlowTip.hollowDiamond => size * 1.8,
        _ => 0,
      };

  /// What to draw with the line, what to fill with its colour, and what to
  /// fill with the page's, first.
  ({Path strokes, Path fills, Path holes}) marks(FlowPath path) {
    final strokes = Path(), fills = Path(), holes = Path();
    void at(FlowTip tip, Offset p, Offset d) {
      final n = Offset(-d.dy, d.dx), L = size;
      Offset on(double back, [double side = 0]) => p - d * back + n * side;
      void run(Path to, List<Offset> pts, {bool close = false}) =>
          to.addPolygon(pts, close);
      void bar(double back) => run(strokes, [on(back, 6), on(back, -6)]);
      void ring(double back) {
        final o = Rect.fromCircle(center: on(back), radius: 4);
        holes.addOval(o);
        strokes.addOval(o);
      }

      void crow() => run(strokes, [on(0, 6), on(12), on(0, -6)]);
      switch (tip) {
        case FlowTip.none:
          break;
        case FlowTip.arrow:
          run(fills, [p, on(L, L * 5 / 9), on(L, -L * 5 / 9)], close: true);
        case FlowTip.open:
          run(strokes, [on(L, L * .38), p, on(L, -L * .38)]);
        case FlowTip.hollow:
          run(strokes, [p, on(L, L * .6), on(L, -L * .6)], close: true);
        case FlowTip.diamond || FlowTip.hollowDiamond:
          run(tip == FlowTip.diamond ? fills : strokes,
              [p, on(L * .9, L * .55), on(L * 1.8), on(L * .9, -L * .55)],
              close: true);
        case FlowTip.dot || FlowTip.hollowDot:
          (tip == FlowTip.dot ? fills : strokes)
              .addOval(Rect.fromCircle(center: on(L / 2), radius: L / 2));
        case FlowTip.bar:
          run(strokes, [on(0, L * .6), on(0, -L * .6)]);
        case FlowTip.cross:
          run(strokes, [on(L * .3, L * .4), on(L * 1.1, -L * .4)]);
          run(strokes, [on(L * .3, -L * .4), on(L * 1.1, L * .4)]);
        case FlowTip.one:
          bar(8);
        case FlowTip.onlyOne:
          bar(6);
          bar(10);
        case FlowTip.many:
          crow();
        case FlowTip.oneMany:
          crow();
          bar(15);
        case FlowTip.zeroOne:
          bar(6);
          ring(14);
        case FlowTip.zeroMany:
          crow();
          ring(16);
      }
    }

    at(end, path.end, path.endDirection);
    at(start, path.start, path.startDirection);
    return (strokes: strokes, fills: fills, holes: holes);
  }
}

/// How an arrow looks.
/// How an arrow's line is drawn, of the ones Openote offers.
enum FlowLine {
  solid({}),
  thick({'lineWidth': 3}),
  dashed({'dash': true}),
  dotted({
    'dash': true,
    'dashes': [1, 5]
  });

  const FlowLine(this._said);
  final Map<String, Object> _said;

  /// What says so in a block's content. Null takes away what said otherwise.
  Map<String, Object?> get content => {
        for (final k in const ['dash', 'dashes', 'lineWidth']) k: _said[k],
      };

  /// The nearest to how [a] is drawn.
  static FlowLine of(ArrowLook a) {
    final d = a.dash;
    if (d != null) return d.$1 <= math.max(2, a.width * 1.2) ? dotted : dashed;
    return a.width >= 2.5 ? thick : solid;
  }
}

/// A line and its ends together: what Shift with left and right goes through.
/// [forData] ones are only for tables and classes: how many there are at the
/// far end.
enum ArrowStyle {
  solid(FlowLine.solid),
  thick(FlowLine.thick),
  dashed(FlowLine.dashed),
  dotted(FlowLine.dotted),
  plain(FlowLine.solid, heads: 'none', ends: FlowTips(FlowTip.none, FlowTip.none)),
  both(FlowLine.solid, heads: 'both', ends: FlowTips(FlowTip.arrow, FlowTip.arrow)),
  one(FlowLine.solid, tips: ['none', 'one'], forData: true,
      ends: FlowTips(FlowTip.none, FlowTip.one)),
  many(FlowLine.solid, heads: 'many', forData: true,
      ends: FlowTips(FlowTip.none, FlowTip.many));

  const ArrowStyle(this.line,
      {this.heads,
      this.tips,
      this.ends = const FlowTips(FlowTip.none, FlowTip.arrow),
      this.forData = false});
  final FlowLine line;
  final String? heads;
  final List<String>? tips;
  final FlowTips ends;
  final bool forData;

  Map<String, Object?> get content =>
      {...line.content, 'heads': heads, 'tips': tips, 'tipSize': null};

  /// The one [a] has, or null for none of them.
  static ArrowStyle? of(ArrowLook a) {
    final line = FlowLine.of(a), t = a.tips;
    return values
        .where((s) =>
            s.line == line && s.ends.start == t.start && s.ends.end == t.end)
        .firstOrNull;
  }
}

class ArrowLook {
  ArrowLook._(this._c);
  factory ArrowLook.of(Block b) => ArrowLook._(b.content);
  final Map<String, dynamic> _c;

  late final FlowTips tips = FlowTips.of(_c);
  Dash? get dash => _dashOf(_c);
  late final double width = _number(_c['lineWidth'], .2, 40) ?? kFlowLine;

  /// How round its corners are. Null for as Openote does them.
  late final double? radius = _number(_c['radius'], 0, 100);

  String get line => _tint(_c['color']) ?? Tint.soft;
  bool get exact => _c['exact'] == true;

  /// What is behind its words.
  String get under => _tint(_c['fill']) ?? Tint.page;
  late final String text = _tint(_c['textColor']) ??
      (isOwnTint(under)
          ? tintLight(under) > .3
              ? '211F1B'
              : 'FFFFFF' // stays-english: a colour
          : Tint.text);

  /// Where the middle of its words is: `label` says how far along, from 0 to
  /// 1, and how far off the line.
  Offset labelAt(FlowPath path) {
    final l = _c['label'];
    if (l is! List || l.length != 3) return path.middle;
    double n(int i) => _number(l[i], -4000, 4000) ?? 0;
    return path.along(n(0).clamp(0.0, 1.0)) + Offset(n(1), n(2));
  }
}

// ── As marks, for a picture and for paper ────────────────────────────────

/// Everything of a shape in [r] but its words.
List<PathMark> shapeMarks(Block b, Rect r) {
  final look = FlowLook.of(b);
  final on = r.deflate(look.hasOwnPath ? 0 : look.width / 2);
  final outline = look.outline(on), fill = look.fill, band = look.bandOf(on);
  return [
    if (fill != null) ...[
      // A tint is over the page, not over what is under the shape.
      if (fill.alpha < 1 && !fill.clear) PathMark(outline, fill: Tint.page),
      PathMark(outline, fill: fill.tint, alpha: fill.alpha),
    ],
    if (band != null) PathMark(band, fill: look.bandFill),
    if (look.width > 0) ...[
      PathMark(outline,
          stroke: look.line, width: look.width, dash: look.dash),
      if (look.inner(on) case final p?)
        PathMark(p, stroke: look.line, width: look.width),
    ],
  ];
}

/// Everything of an arrow but its words.
List<PathMark> arrowMarks(Block c, FlowPath path) {
  final look = ArrowLook.of(c);
  final m = look.tips.marks(path);
  bool some(Path p) => p.computeMetrics().isNotEmpty;
  return [
    PathMark(path.line(look.tips, radius: look.radius),
        stroke: look.line, width: look.width, dash: look.dash),
    if (some(m.holes)) PathMark(m.holes, fill: look.under),
    if (some(m.strokes))
      PathMark(m.strokes, stroke: look.line, width: look.width),
    if (some(m.fills)) PathMark(m.fills, fill: look.line),
  ];
}

/// Where a page's arrows go among its boxes, [back] to front: over the frames,
/// which can be filled, and under everything that goes in one.
int flowArrowsAt(List<Block> back) {
  final at = back.indexWhere((b) =>
      b.type == BlockType.shape && FlowShape.ofBlock(b) != FlowShape.frame);
  return at < 0 ? back.length : at;
}
