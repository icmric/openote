/// Pieces of a drawing made in another app, put together as a diagram that
/// looks as it did there.
///
/// Drawing apps let words lie loose over a box, an arrow end beside a shape
/// without being on it, and a box stand round others without saying so. To a
/// person those are a shape with words in it, a join and a frame, so that is
/// what they are here, but only where nothing moves by it: words that a shape
/// could not hold just where they are stay words, picked up with the shape.
library;

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../core/picture_bytes.dart' show looksWhole, missingPictureLines;
import '../model/block_metrics.dart' show kFlowFontPx;
import '../model/diagram_plan.dart';
import '../model/drawing.dart' show Dash, kDash;
import '../model/flow_look.dart';
import '../model/flowchart.dart';

/// Colours are `RRGGBB`, and null for none.
class LooseBox {
  LooseBox(this.id, this.kind, this.at,
      {this.words = '',
      this.fill,
      this.line,
      this.width = 1,
      this.dash,
      this.alpha = 1,
      this.text,
      this.font,
      this.lineHeight,
      this.mono = false,
      this.align = 0,
      this.valign = 0,
      this.pad,
      this.radius,
      this.path,
      this.open = false,
      this.wraps = false,
      this.turned = false,
      this.band,
      this.bandFill,
      this.picture,
      this.holds = false,
      this.order = 0,
      this.group});
  final String id;
  FlowShape kind;
  Rect at;
  String words;
  String? fill, line, bandFill;
  double width;
  Dash? dash;

  /// How much of [fill] there is over what is under it.
  double alpha;

  /// The words': their colour, size, how far apart their lines are, and which
  /// edges they are against, as [FlowLook] says them.
  String? text;
  double? font, lineHeight;
  bool mono;
  int align, valign;
  Offset? pad;
  bool turned;
  double? radius, band;
  List<List<double>>? path;

  /// Its [path] is only lines: nothing can be in it or under it.
  bool open;
  PlanPicture? picture;

  /// Its words go on to another line where they are too long for it, and are
  /// not brought onto one.
  bool wraps;

  /// It is where a [missingPicture] would be: words over it stay over it.
  bool standsIn = false;

  /// It says itself that it goes round others.
  bool holds;

  /// Its place among everything, back to front.
  int order;
  Object? group;

  /// For one that is exactly as Openote wrote it: all it had on the page.
  Map<String, dynamic>? keep;

  bool get isWords => kind == FlowShape.words && path == null;

  /// Whether anything can be seen to be in it.
  bool get _solid => !isWords && !open;
}

/// What stands where a picture would be when the file only has a link to it, or
/// what it has is no picture: still there, as big as it was, with its arrows
/// on it. [bare] is for one with words of its own in it.
LooseBox missingPicture(String id, Rect at, {int order = 0, bool bare = false}) =>
    LooseBox(id, FlowShape.step, at,
        path: [
          for (final run in missingPictureLines(at, bare: bare)) flowRunIn(run, at)
        ],
        fill: 'FFFFFF', line: '9E9E9E', order: order) // stays-english: colours
      ..standsIn = !bare;

/// The picture in [url], when it is there and is one.
Uint8List? pictureIn(String url) {
  final comma = url.indexOf(',');
  if (comma < 0 || !url.startsWith('data:')) return null;
  final data = url.substring(comma + 1);
  try {
    final bytes = url.substring(0, comma).contains('base64')
        ? base64.decode(base64.normalize(data))
        : utf8.encode(Uri.decodeComponent(data));
    return looksWhole(bytes) ? bytes : null;
  } on FormatException {
    return null;
  } on ArgumentError {
    return null; // A `%` with nothing after it.
  }
}

/// What a picture is of, going by the name of its [file] or of an icon:
/// `img/azure/Virtual_Machine.svg` is `Virtual machine`. Null when that says
/// nothing, as a number does.
String? calledAfter(String file) {
  if (file.startsWith('data:')) return null;
  var name = file.split(RegExp(r'[?#]')).first.split(RegExp(r'[/\\:]')).last;
  try {
    name = Uri.decodeComponent(name);
  } on ArgumentError {
    // It stays as it is.
  }
  name = name
      .replaceFirst(RegExp(r'\.\w{2,4}$'), '')
      .replaceFirst(RegExp(r'^fa-'), '')
      .replaceAll(RegExp(r'[_\-+.\s]+'), ' ')
      .trim();
  if (name.length < 2 ||
      name.length > 40 ||
      RegExp(r'\d.*\d.*\d').hasMatch(name) ||
      RegExp(r'^[0-9a-f ]{6,}$', caseSensitive: false).hasMatch(name) ||
      !RegExp(r'^[\p{L}\p{M}\d ()&]+$', unicode: true).hasMatch(name) ||
      RegExp(r'^(image|img|picture|pic|photo|icon|logo|download|untitled|file|unnamed)s?\W*\d*$',
              caseSensitive: false)
          .hasMatch(name)) {
    return null;
  }
  return name[0].toUpperCase() + name.substring(1);
}

class LooseArrow {
  LooseArrow(
      {this.from,
      this.to,
      this.start,
      this.end,
      this.bends,
      this.words = '',
      this.color,
      this.width = 1,
      this.text,
      this.font,
      this.label,
      this.tips = const FlowTips(FlowTip.none, FlowTip.arrow),
      this.route = 'straight',
      this.radius,
      this.dash,
      this.leaves,
      this.arrives,
      this.order = 0});
  String? from, to;

  /// Where its ends are, when that is known, and between them. [bends] is null
  /// for a line that was left to find its own way.
  Offset? start, end;
  List<Offset>? bends;
  String words;
  final String? color, text, route;
  final double width;
  final double? font, radius;

  /// How far along its words are, from 0 to 1, and how far off the line.
  final (double, Offset)? label;
  final FlowTips tips;
  final Dash? dash;
  final FlowSide? leaves, arrives;
  final int order;

  /// Exactly where on its shapes its ends are, for one that is Openote's own.
  Offset? onStart, onEnd;

  /// As for a [LooseBox].
  Map<String, dynamic>? keep;
}

/// Words another app wrote as they stand, so that nothing in them is taken for
/// Markdown: something that is not seen goes where a mark would begin.
String plainly(String words) => words.split('\n').map((l) {
      if (RegExp(r'^\s*(?:#{1,6}\s|-\s|[*+>]|\d{1,9}[.)]\s)').hasMatch(l)) l = '$_joiner$l';
      if (!l.contains(RegExp(r'[*_`~=^$\[{]|\+\+'))) return l;
      // A mark cannot begin with a space after it, which is what this counts
      // as. Two that are only a mark together are parted by it.
      return l.replaceAllMapped(
          RegExp(r'[*~^$](?=[^\s\u2060])|(?<!\w)_(?=\S)|=(?==)|\+(?=\+)|\[(?=\[)|\{(?=\{)'),
          (m) => '${m[0]}$_space');
    }).join('\n');

const _joiner = '\u2060', _space = '\ufeff';

/// A mark that is only a letter, for words that say which of theirs are.
String kept(String mark) => mark == '#' || mark == '-' || mark == '>' || mark == '+'
    ? '$_joiner$mark'
    : r'*_`~=^$[{'.contains(mark)
        ? '$mark$_space'
        : mark;

/// [words] with a `\\` before what [plainly] keeps from being a mark, for an
/// app that has it so.
String escaped(String words) => words
    .replaceAllMapped(RegExp('(.)$_space'), (m) => '\\${m[1]}')
    .replaceAllMapped(RegExp('$_joiner(\\d{1,9})?(.)'), (m) => '${m[1] ?? ''}\\${m[2]}');

/// [words] without what [plainly] put in them.
String unplain(String words) => words.replaceAll(RegExp('[$_joiner$_space]'), '');

/// Words with their marks gone, for an app that has none. Bullets and numbers
/// stay: they are part of what is read.
String unmarked(String markdown, String Function(String) plain) =>
    unplain(markdown).split('\n').map((l) {
      final m = RegExp(r'^\s*(?:([-*+])|(\d{1,9}[.)]))\s+').firstMatch(l);
      final words = plain(m == null ? l : l.substring(m.end)).trim();
      return m == null ? words : '${m[2] ?? '•'} $words';
    }).join('\n').trim();

/// More shapes and arrows than this is not a drawing anybody made. Working out
/// which is inside which, and what lies over what, takes far longer than the
/// number grows (a few thousand shapes drawn over each other take a minute),
/// so a file that holds more is kept as a file instead of being read.
const int kDiagramMostParts = 2000;

/// A drawing holds more than [kDiagramMostParts]: [readDiagram] keeps it as a
/// file and says so.
class DiagramTooBig implements Exception {
  const DiagramTooBig();
}

DiagramPlan planOf(List<LooseBox> boxes, List<LooseArrow> arrows,
    {List<PlanLine> lines = const [], String? page}) {
  if (boxes.length + arrows.length > kDiagramMostParts) {
    throw const DiagramTooBig();
  }
  boxes = [...boxes]..sort((a, b) => a.order.compareTo(b.order));
  double area(LooseBox b) => b.at.width * b.at.height;
  bool inside(Rect a, Rect b) =>
      b.inflate(2).contains(a.topLeft) && b.inflate(2).contains(a.bottomRight);
  final shapes = [for (final b in boxes) if (b._solid) b];

  // A box round others is a frame. Something with a place of its own to be
  // written in is not: a circle round a word is a circle.
  for (final b in shapes) {
    if (b.keep != null || b.kind == FlowShape.entity || b.path != null) continue;
    if (b.kind != FlowShape.step && !b.holds) continue;
    if (b.holds ||
        shapes.any((o) =>
            o != b && inside(o.at, b.at) && area(o) < area(b) * .9) ||
        boxes.where((t) => t.isWords && inside(t.at, b.at)).length > 5 ||
        // Arrows are over frames and under everything else.
        b.fill != null &&
            arrows.any((a) =>
                a.order > b.order &&
                a.from != b.id &&
                a.to != b.id &&
                _runsIn(a, b.at.deflate(4)))) {
      b.kind = FlowShape.frame;
    }
  }

  /// What is coloured in between two places in the order things are drawn.
  bool covered(Rect r, int from, int to) => boxes.any((o) =>
      o.fill != null &&
      o._solid &&
      o.kind != FlowShape.frame &&
      o.order > from &&
      o.order < to &&
      o.at.overlaps(r));
  // A frame is under everything, so one drawn over a coloured shape is a
  // shape. In the order they are drawn: this one can be over another such.
  for (final b in shapes) {
    if (b.kind == FlowShape.frame &&
        !b.holds &&
        b.keep == null &&
        covered(b.at.deflate(2), -1, b.order)) {
      b.kind = FlowShape.step;
    }
  }

  // Words over a shape are the shape's, where it can hold them as they are.
  final gone = <LooseBox>{};
  final over = <LooseBox, List<LooseBox>>{};
  for (final t in boxes) {
    if (t.keep != null || !t.isWords && !t.open || t.group != null) continue;
    LooseBox? best;
    for (final s in shapes) {
      if (s.order > t.order && s.fill != null) continue;
      if (s.keep != null || !inside(t.at, s.at.inflate(3))) continue;
      if (best == null || area(s) < area(best)) best = s;
    }
    if (best != null) (over[best] ??= []).add(t);
  }
  for (final MapEntry(key: s, value: all) in over.entries) {
    final words = [
      for (final t in all)
        if (t.isWords && t.picture == null && t.words.isNotEmpty) t
    ];
    final frame = s.kind == FlowShape.frame;
    final free = s.words.isEmpty && s.picture == null && !s.standsIn;
    var run = <LooseBox>[];
    if (free && !frame && words.length == all.length) run = _asOne(words);
    if (free && frame) {
      // Its name is what is along its top.
      words.sort((a, b) => a.at.top.compareTo(b.at.top));
      final t = words.firstOrNull;
      if (t != null &&
          t.at.top - s.at.top < math.max(34, t.at.height * 1.2) &&
          !words.skip(1).any((o) =>
              (o.at.center.dy - t.at.center.dy).abs() < t.at.height / 2)) {
        run = [t];
      }
    }
    // Something drawn over [s] would hide its words, and does not hide these.
    if (run.any((t) => covered(t.at, s.order, t.order))) run = [];
    if (run.isNotEmpty && _hold(s, run)) {
      gone.addAll(run);
    } else if (!frame) {
      s.group ??= s;
      for (final t in all) {
        t.group = s.group;
      }
    }
  }

  final kept = [for (final b in boxes) if (!gone.contains(b)) b];
  if (page != null && page != 'FFFFFF' && kept.isNotEmpty) { // stays-english: a colour
    // A page of another colour comes along as something to stand on.
    var r = kept.first.at;
    for (final b in kept) {
      r = r.expandToInclude(b.at);
    }
    for (final p in [
      for (final a in arrows) ...[a.start, ...?a.bends, a.end],
      for (final l in lines) ...l.points,
    ]) {
      if (p != null) r = r.expandToInclude(p & Size.zero);
    }
    kept.insert(
        0,
        LooseBox('', FlowShape.frame, r.inflate(24),
            fill: page, radius: 0, order: -1));
  }
  for (final (i, b) in kept.indexed) {
    if (b.fill == null || b.alpha >= 1) continue;
    // Seen through where it is half over another. Otherwise it is on one
    // colour, and is what it comes to there.
    if (kept.take(i).any((o) =>
        o.fill != null &&
        o._solid &&
        o.at.overlaps(b.at.deflate(2)) &&
        !inside(b.at, o.at))) {
      continue;
    }
    final on = [
      for (final o in kept.take(i))
        if (o.fill != null && o._solid && inside(b.at, o.at)) o.fill
    ].lastOrNull;
    b
      ..fill = hexOf(b.fill, b.alpha, rgbOf(on) ?? 0xFFFFFF)
      ..alpha = 1;
  }
  // Other apps draw an outline along the edge of a box. Here it is inside it.
  for (final b in kept) {
    if (!b._solid || b.path != null || b.line == null || b.keep != null) continue;
    final by = b.width / 2;
    b.at = b.at.inflate(by);
    if (b.radius case final r? when r > 0) b.radius = r + by;
    if (b.band case final h?) b.band = h + by;
    if (b.pad case final p?) b.pad = p.translate(by, b.valign == 0 ? 0 : by);
  }
  final place = {for (final (i, b) in kept.indexed) b.id: i};

  /// The colour behind [at] for something at [order]. Null for the page.
  String? behind(Offset at, int order) {
    for (final b in kept.reversed) {
      if (b.order >= order || b.fill == null || !b._solid) continue;
      if (b.at.contains(at)) return _isWhite(b.fill!) ? _onPage(b, behind) : b.fill;
    }
    return null;
  }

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
    if (a.keep case final keep?) {
      joins.add(PlanArrow(a.from == null ? null : place[a.from],
          a.to == null ? null : place[a.to],
          words: '${keep['text'] ?? ''}',
          leaves: a.leaves,
          arrives: a.arrives,
          leavesAt: a.onStart,
          arrivesAt: a.onEnd,
          start: a.from == null ? a.start : null,
          end: a.to == null ? a.end : null,
          extra: keep));
      continue;
    }
    // Back to where it came from is a loop. It keeps the way it was drawn,
    // with its ends on nothing.
    if (from != null && from == to) {
      if (a.start == null || a.end == null) continue;
      from = to = null;
    }
    if (from == null && a.start == null || to == null && a.end == null) continue;
    Offset? on(int? i, Offset? p) {
      if (i == null || p == null) return null;
      final r = kept[i].at;
      return Offset(
          (p.dx - r.left) / r.width, (p.dy - r.top) / r.height);
    }

    final run = [
      if (a.start case final p?) p,
      ...?a.bends,
      if (a.end case final p?) p,
    ];
    final mid = run.length > 1
        ? run.length.isEven
            ? Offset.lerp(run[run.length ~/ 2 - 1], run[run.length ~/ 2], .5)!
            : run[run.length ~/ 2]
        : (kept[from ?? to!].at.center + kept[to ?? from!].at.center) / 2;
    final under = behind(mid, a.order);
    final heads = a.tips.heads;
    joins.add(PlanArrow(from, to,
        words: a.words,
        color: a.color,
        heads: heads == FlowHeads.end ? null : heads.name,
        route: a.route == 'elbow' ? null : a.route,
        dashed: a.dash != null,
        leaves: from == null ? null : a.leaves,
        arrives: to == null ? null : a.arrives,
        start: from == null ? a.start : null,
        end: to == null ? a.end : null,
        leavesAt: on(from, a.start),
        arrivesAt: on(to, a.end),
        extra: {
          ..._dashes(a.dash),
          if (a.tips != FlowTips.heads(heads)) ...{
            'tips': [a.tips.start.name, a.tips.end.name],
            if ((a.tips.size - kFlowHead).abs() > .5) 'tipSize': _n(a.tips.size),
          },
          if ((a.width - kFlowLine).abs() > .05) 'lineWidth': _n(a.width),
          if (a.radius case final r? when a.route == 'elbow') 'radius': _n(r),
          if (a.start != null && a.end != null && a.bends != null)
            if (a.bends!.isNotEmpty || a.route != 'elbow')
              if (a.bends!.isNotEmpty)
                'bends': flowBends([a.start!, ...a.bends!, a.end!]),
          if (a.words.isNotEmpty) ...{
            if (a.label case (final t, final off)
                when (t - .5).abs() > .01 || off.distance > 1)
              'label': [_n(t), _n(off.dx), _n(off.dy)],
            if (a.font case final f? when (f - kFlowFontPx).abs() >= .5)
              'fontSize': _n(f.clamp(3, 72).toDouble()),
            if (a.text case final t?) 'textColor': t,
          },
          if (under != null) ...{'exact': true, 'fill': under},
        }));
  }

  final groups = <Object, int>{};
  return DiagramPlan([
    for (final b in kept)
      PlanShape(b.kind, b.words,
          color: b.keep != null ? '${b.keep!['color'] ?? ''}' : b.line ?? '',
          box: b.at,
          asIs: b.keep != null,
          picture: b.picture,
          wraps: b.wraps,
          align: b.align,
          group: b.group == null ? null : groups[b.group!] ??= groups.length,
          extra: b.keep ?? _lookOf(b, behind(b.at.center, b.order))),
  ], joins, keep: false, lines: lines);
}

String? _onPage(LooseBox b, String? Function(Offset, int) behind) =>
    behind(b.at.center, b.order) == null ? null : b.fill;

double _n(double v) => (v * 100).roundToDouble() / 100;

/// What a [FlowLook] has to be told for [b] to look as it did, over [under].
Map<String, dynamic> _lookOf(LooseBox b, String? under) {
  final fill = b.fill == null
      ? null
      : _isWhite(b.fill!) && under == null
          ? 'page'
          : b.fill;
  final top = flowTextFromTop(b.kind);
  final said = b.words.isNotEmpty;
  return {
      if (!(flowIsHollow(b.kind) && fill == null)) 'fill': fill ?? 'none',
      if (fill != null && b.alpha < 1) 'fillAlpha': _n(b.alpha),
      if (!b.isWords) ...{
        if (b.line == null)
          'lineWidth': 0
        else if ((b.width - kFlowLine).abs() > .05)
          'lineWidth': _n(b.width),
      },
      if (b.bandFill case final f?)
        'bandFill': _isWhite(f) && under == null ? 'page' : f,
      if (under != null) 'exact': true,
      if (said && b.text != null) 'textColor': b.text!,
      if (b.radius case final r? when b.path == null) 'radius': _n(r),
      if (b.band case final v?) 'band': _n(v),
    if (b.dash != null) 'dash': true,
    ..._dashes(b.dash),
    if (b.path case final p?) 'path': p,
    if (b.turned) 'turn': 270,
    if (said) ...{
      if (b.pad case final p?) 'pad': [_n(p.dx), _n(p.dy)],
      if (b.align != (top ? -1 : 0))
        'align': const ['left', 'center', 'right'][b.align + 1],
      if (b.valign != (top ? -1 : 0))
        'valign': const ['top', 'middle', 'bottom'][b.valign + 1],
      if (b.lineHeight case final h?) 'lineHeight': _n(h),
      if (b.mono) 'font': 'mono',
    },
    if (b.font case final f? when (f - kFlowFontPx).abs() >= .5)
      'fontSize': _n(f.clamp(3, 96).toDouble()),
  };
}

Map<String, dynamic> _dashes(Dash? d) => d == null || d == kDash
    ? const {}
    : {
        'dashes': [_n(d.$1), _n(d.$2)]
      };

bool _isWhite(String colour) => _hsl(int.parse(colour, radix: 16)).$3 > .99;

/// Whether [a] goes through [r], and not only along its edge.
bool _runsIn(LooseArrow a, Rect r) {
  if (r.isEmpty || a.start == null || a.end == null) return false;
  final run = [a.start!, ...?a.bends, a.end!];
  for (var i = 1; i < run.length; i++) {
    for (var k = 0; k <= 12; k++) {
      if (r.contains(Offset.lerp(run[i - 1], run[i], k / 12)!)) return true;
    }
  }
  return false;
}

/// [words] top to bottom, when they are lines of one piece of writing: alike,
/// under each other and evenly apart. Otherwise none.
List<LooseBox> _asOne(List<LooseBox> words) {
  if (words.length < 2) return words;
  words = [...words]..sort((a, b) => a.at.top.compareTo(b.at.top));
  final a = words.first;
  if (words.any((w) =>
      w.turned ||
      w.words.contains('\n') ||
      w.font != a.font ||
      w.text != a.text ||
      w.mono != a.mono ||
      w.align != a.align)) {
    return const [];
  }
  final pitch = words[1].at.center.dy - a.at.center.dy;
  final size = a.font ?? kFlowFontPx;
  if (pitch < size || pitch > size * 1.7) return const [];
  double edge(LooseBox w) => switch (w.align) {
        -1 => w.at.left,
        1 => w.at.right,
        _ => w.at.center.dx,
      };
  for (var i = 1; i < words.length; i++) {
    if ((words[i].at.center.dy - words[i - 1].at.center.dy - pitch).abs() > 1.5 ||
        (edge(words[i]) - edge(a)).abs() > 2) {
      return const [];
    }
  }
  return words;
}

/// Put [run] in [s] so that it is where it was. False when it cannot be.
bool _hold(LooseBox s, List<LooseBox> run) {
  final a = run.first;
  var r = a.at;
  for (final w in run.skip(1)) {
    r = r.expandToInclude(w.at);
  }
  final box = s.at, many = run.length > 1 || a.words.contains('\n');
  final dx = r.center.dx - box.center.dx, dy = r.center.dy - box.center.dy;
  final level = dy.abs() <= math.max(3, box.height * .03);
  if (a.turned || s.turned || s.band != null) return false;
  final boxy = s.path == null &&
      (s.kind == FlowShape.step || s.kind == FlowShape.frame);
  var align = a.align;
  double x;
  if (dx.abs() <= math.max(3, box.width * .02) && (align == 0 || !many)) {
    align = 0;
    x = math.min(4, math.max(0, (box.width - r.width) / 2));
  } else if (align == 0 && many) {
    return false;
  } else if (align == 1) {
    x = box.right - r.right;
  } else {
    align = -1;
    x = r.left - box.left;
  }
  if (!boxy && (align != 0 || !level)) return false;
  if (x < 0 || !level && r.top < box.top) return false;
  s
    ..words = run.map((t) => t.words).join('\n')
    ..font = a.font
    ..text = a.text
    ..mono = a.mono
    ..align = align
    ..valign = level ? 0 : -1
    ..pad = boxy ? Offset(x, level ? 0 : r.top - box.top) : null
    ..lineHeight = run.length > 1
        ? (run[1].at.center.dy - a.at.center.dy) / (a.font ?? kFlowFontPx)
        : a.lineHeight;
  return true;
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
  for (final c in [rgbOf(line), rgbOf(fill)]) {
    if (c == null) continue;
    final hsl = _hsl(c);
    if (hsl.$2 < .12 || hsl.$3 < .08 || hsl.$3 > .97) continue;
    final to = hsl.$3 > .58 ? _fromHsl(hsl.$1, math.max(.35, hsl.$2), .45) : c;
    return (to & 0xffffff).toRadixString(16).padLeft(6, '0').toUpperCase();
  }
  return null;
}

/// The colours the web has names for, which files can use.
final Map<String, int> _named = {
  for (final n in _names.trim().split(' '))
    n.split(':').first: int.parse(n.split(':').last, radix: 16)
};
const _names =
    'aliceblue:F0F8FF antiquewhite:FAEBD7 aqua:00FFFF aquamarine:7FFFD4 '
    'azure:F0FFFF beige:F5F5DC bisque:FFE4C4 black:000000 '
    'blanchedalmond:FFEBCD blue:0000FF blueviolet:8A2BE2 brown:A52A2A '
    'burlywood:DEB887 cadetblue:5F9EA0 chartreuse:7FFF00 chocolate:D2691E '
    'coral:FF7F50 cornflowerblue:6495ED cornsilk:FFF8DC crimson:DC143C '
    'cyan:00FFFF darkblue:00008B darkcyan:008B8B darkgoldenrod:B8860B '
    'darkgray:A9A9A9 darkgreen:006400 darkgrey:A9A9A9 darkkhaki:BDB76B '
    'darkmagenta:8B008B darkolivegreen:556B2F darkorange:FF8C00 '
    'darkorchid:9932CC darkred:8B0000 darksalmon:E9967A darkseagreen:8FBC8F '
    'darkslateblue:483D8B darkslategray:2F4F4F darkslategrey:2F4F4F '
    'darkturquoise:00CED1 darkviolet:9400D3 deeppink:FF1493 '
    'deepskyblue:00BFFF dimgray:696969 dimgrey:696969 dodgerblue:1E90FF '
    'firebrick:B22222 floralwhite:FFFAF0 forestgreen:228B22 fuchsia:FF00FF '
    'gainsboro:DCDCDC ghostwhite:F8F8FF gold:FFD700 goldenrod:DAA520 '
    'gray:808080 green:008000 greenyellow:ADFF2F grey:808080 '
    'honeydew:F0FFF0 hotpink:FF69B4 indianred:CD5C5C indigo:4B0082 '
    'ivory:FFFFF0 khaki:F0E68C lavender:E6E6FA lavenderblush:FFF0F5 '
    'lawngreen:7CFC00 lemonchiffon:FFFACD lightblue:ADD8E6 '
    'lightcoral:F08080 lightcyan:E0FFFF lightgoldenrodyellow:FAFAD2 '
    'lightgray:D3D3D3 lightgreen:90EE90 lightgrey:D3D3D3 lightpink:FFB6C1 '
    'lightsalmon:FFA07A lightseagreen:20B2AA lightskyblue:87CEFA '
    'lightslategray:778899 lightslategrey:778899 lightsteelblue:B0C4DE '
    'lightyellow:FFFFE0 lime:00FF00 limegreen:32CD32 linen:FAF0E6 '
    'magenta:FF00FF maroon:800000 mediumaquamarine:66CDAA mediumblue:0000CD '
    'mediumorchid:BA55D3 mediumpurple:9370DB mediumseagreen:3CB371 '
    'mediumslateblue:7B68EE mediumspringgreen:00FA9A mediumturquoise:48D1CC '
    'mediumvioletred:C71585 midnightblue:191970 mintcream:F5FFFA '
    'mistyrose:FFE4E1 moccasin:FFE4B5 navajowhite:FFDEAD navy:000080 '
    'oldlace:FDF5E6 olive:808000 olivedrab:6B8E23 orange:FFA500 '
    'orangered:FF4500 orchid:DA70D6 palegoldenrod:EEE8AA palegreen:98FB98 '
    'paleturquoise:AFEEEE palevioletred:DB7093 papayawhip:FFEFD5 '
    'peachpuff:FFDAB9 peru:CD853F pink:FFC0CB plum:DDA0DD powderblue:B0E0E6 '
    'purple:800080 rebeccapurple:663399 red:FF0000 rosybrown:BC8F8F '
    'royalblue:4169E1 saddlebrown:8B4513 salmon:FA8072 sandybrown:F4A460 '
    'seagreen:2E8B57 seashell:FFF5EE sienna:A0522D silver:C0C0C0 '
    'skyblue:87CEEB slateblue:6A5ACD slategray:708090 slategrey:708090 '
    'snow:FFFAFA springgreen:00FF7F steelblue:4682B4 tan:D2B48C teal:008080 '
    'thistle:D8BFD8 tomato:FF6347 turquoise:40E0D0 violet:EE82EE '
    'wheat:F5DEB3 white:FFFFFF whitesmoke:F5F5F5 yellow:FFFF00 '
    'yellowgreen:9ACD32 ';

/// `#abc`, `#aabbcc`, `rgb(1, 2, 3)`, `navy`; null for none and for anything else.
int? rgbOf(String? s) {
  final t = s?.trim().toLowerCase() ?? '';
  if (_named[t] case final c?) return c;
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

/// [s] as `RRGGBB`, thinned by [opacity] over white paper, or [on]. Null for
/// none.
String? hexOf(String? s, [double opacity = 1, int on = 0xFFFFFF]) {
  final v = rgbOf(s);
  if (v == null) return null;
  int n(int shift) {
    final c = v >> shift & 255, b = on >> shift & 255;
    return (b + (c - b) * opacity.clamp(0, 1)).round();
  }

  return (n(16) << 16 | n(8) << 8 | n(0)).toRadixString(16).padLeft(6, '0').toUpperCase();
}

/// How much of itself the colour [s] has, when it is written `#RRGGBBAA` or
/// `rgba(…)`.
double alphaOf(String? s) {
  final t = s?.trim() ?? '';
  if (RegExp(r'^#[0-9a-fA-F]{8}$').hasMatch(t)) {
    return int.parse(t.substring(7), radix: 16) / 255;
  }
  final m = RegExp(r'^rgba\(.*[,/]\s*([\d.]+)\s*\)$').firstMatch(t);
  return double.tryParse(m?.group(1) ?? '')?.clamp(0.0, 1.0) ?? 1;
}

/// Where the line from the middle of a [kind] shape in [r] to [to] crosses its
/// edge.
Offset rimToward(FlowShape kind, Rect r, Offset to) {
  final c = r.center, d = to - c;
  if (d.distance < .01) return Offset(c.dx, r.bottom);
  final x = d.dx.abs() / (r.width / 2), y = d.dy.abs() / (r.height / 2);
  final by = switch (kind) {
    FlowShape.ellipse || FlowShape.jump => math.sqrt(x * x + y * y),
    FlowShape.decision => x + y,
    _ => math.max(x, y),
  };
  return c + d / by;
}
