/// Words in another app's shapes: lines of runs that each have a look, put in
/// the shape, or beside it where one shape could not hold them as they are.
library;

import 'dart:math' as math;
import 'dart:ui';

import '../canvas/drawing_view.dart' show measureWords;
import '../model/flowchart.dart';
import '../model/page_stats.dart' show plainTextOf;
import 'loose.dart';

/// One line of a label, as Markdown, with what is the same all along it.
/// [color] is null for the label's own.
typedef SaidLine = ({
  String words,
  double size,
  String? color,
  bool bold,
  bool mono,
  bool rule,

  /// The size of letter it is as tall as, and the room kept under it.
  double strut,
  double under
});

typedef SaidLook = ({
  double size, String? color,
  bool bold,
  bool italic,
  bool under,
  bool mono
});

SaidLine blankLine(double size) => (
      words: '',
      size: size,
      color: null,
      bold: false,
      mono: false,
      rule: false,
      strut: size,
      under: 0.0
    );

/// [runs] as one line, with what is above and below it at least as far off as
/// letters of [strut] put it.
SaidLine saidLine(List<(String, SaidLook)> runs, double strut) {
  // What most of it is, is the line's. A word of another colour says so.
  final most = <Object?, int>{}, sizes = <double, int>{};
  for (final (t, l) in runs) {
    most[l.color] = (most[l.color] ?? 0) + t.trim().length;
    sizes[l.size] = (sizes[l.size] ?? 0) + t.trim().length;
  }
  T top<T>(Map<T, int> m) =>
      m.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  final colour = top(most) as String?, size = top(sizes);
  final joined = <(String, SaidLook)>[];
  for (final (t, l) in runs) {
    if (joined.isNotEmpty && joined.last.$2 == l) {
      joined.last = (joined.last.$1 + t, l);
    } else {
      joined.add((t, l));
    }
  }
  final out = StringBuffer();
  for (final (i, (t, l)) in joined.indexed) {
    final bare = t.trim();
    if (bare.isEmpty) {
      out.write(t.isEmpty ? '' : ' ');
      continue;
    }
    // A mark at the end of this can begin something with what is after it.
    final more = i + 1 < joined.length && bare.endsWith(t[t.length - 1]);
    var w = plainly('${i == 0 ? '' : '.'}$bare${more ? '.' : ''}');
    w = w.substring(i == 0 ? 0 : 1, w.length - (more ? 1 : 0));
    final list = i == 0 && w.startsWith('• ');
    if (list) w = w.substring(2);
    if (l.under) w = '++$w++';
    if (l.italic) w = '*$w*';
    if (l.bold) w = '**$w**';
    if (l.color != colour && l.color != null) w = '{{#${l.color!.toLowerCase()} $w}}';
    if (list) w = '• $w';
    if (t.startsWith(' ')) out.write(' ');
    out.write(w);
    if (t.endsWith(' ')) out.write(' ');
  }
  return (
    words: out.toString().trim().replaceAll(RegExp(' +'), ' '),
    size: size,
    color: colour,
    bold: runs.first.$2.bold,
    mono: runs.every((r) => r.$2.mono),
    rule: false,
    strut: sizes.keys.fold(strut, math.max),
    under: 0.0,
  );
}

/// The colour of all of [lines], when it is one.
String? colourOf(List<SaidLine> lines) =>
    lines.every((l) => l.words.isEmpty || l.color == lines.first.color)
        ? lines.firstOrNull?.color
        : null;

String markdownOf(List<SaidLine> lines) {
  final color = colourOf(lines);
  return [
    for (final l in lines)
      if (!l.rule)
        l.color == color || l.color == null || l.words.isEmpty
            ? l.words
            : '{{#${l.color!.toLowerCase()} ${l.words}}}'
  ].join('\n').trim();
}

/// Put [b] down in [boxes]. What it says, [lines], is a box of its own where it
/// is outside the shape, to the side [out], or in more than one size. Lines are
/// [by] times their letters apart, and one that is no more than [slack] times
/// too long for its line is still one line: these letters are wider than most.
void putSaid(List<LooseBox> boxes, LooseBox b, List<SaidLine> lines,
    {Offset out = Offset.zero, double by = 1.2, double slack = 1.15}) {
  boxes.add(b);
  if (b.words.isEmpty) return;
  final sizes = {for (final l in lines) (l.size, l.mono || l.words.isEmpty && b.mono)};
  if (out == Offset.zero && !b.isWords && sizes.length < 2 && !lines.any((l) => l.rule)) return;
  double tall(SaidLine l) => l.rule ? 6 : l.strut * by;
  double wide(SaidLine l) =>
      l.mono
          ? plainTextOf(l.words).trim().length * l.size * .6
          : measureWords(plainTextOf(l.words).trim(), l.size, l.bold);
  // What is much too long for its line runs on to others.
  int rows(SaidLine l) => out != Offset.zero || b.at.width < l.size * 2 || wide(l) <= b.at.width * slack
      ? 1
      : (wide(l) / math.max(b.at.width - 2, 8)).ceil();
  final high = lines.fold(0.0, (h, l) => h + tall(l) * rows(l) + l.under);
  final pad = b.pad ?? const Offset(2, 2);
  final at = b.at.translate(b.at.width * out.dx, b.at.height * out.dy);
  var y = switch (out.dy != 0 ? -out.dy.sign : b.valign) {
    -1 => at.top + math.max(pad.dy, 2),
    1 => at.bottom - high - math.max(pad.dy, 2),
    _ => at.center.dy - high / 2,
  };
  final align = out.dx != 0 ? -out.dx.toInt() : b.align;
  final id = b.id;
  if (b.isWords && b.picture == null) {
    boxes.remove(b); // Its words are all there is of it.
  } else {
    b
      ..words = ''
      ..group = id;
  }
  final alone = b.isWords && b.picture == null;
  // Lines of one size together.
  var first = true;
  for (var i = 0; i < lines.length;) {
    final l = lines[i];
    if (l.rule) {
      final r = Rect.fromLTWH(at.left, y + 2.5, at.width, 1);
      boxes.add(LooseBox('$id/$i', FlowShape.words, r,
          path: [[0, 0, 100, 0]], open: true, line: b.line ?? '808080',
          order: b.order + 1, group: id));
      y += tall(l);
      i++;
      continue;
    }
    if (l.words.isEmpty) {
      y += tall(l) + l.under;
      i++;
      continue;
    }
    var k = i + 1;
    while (k < lines.length &&
        lines[k - 1].under == 0 &&
        lines[k].strut == l.strut &&
        !lines[k].rule &&
        lines[k].size == l.size &&
        lines[k].mono == l.mono &&
        lines[k].color == l.color) {
      k++;
    }
    final run = lines.sublist(i, k);
    final w = math.max(8.0, run.map(wide).reduce(math.max));
    var h = run.fold(0.0, (h, l) => h + tall(l) * rows(l));
    // What would not fit across is left to run on in the shape's own width.
    // Too narrow for even two letters, nobody meant it to run on.
    final fits = out != Offset.zero || at.width < l.size * 2 || w <= at.width * slack;
    // These letters are wider than most, so it can be a line longer here. It
    // is made to fit where it did there, when it nearly does.
    final left = at.bottom - y;
    if (!fits && h > left && h * .7 < left) h = left;
    final x = switch (align) {
      -1 => at.left + pad.dx,
      1 => at.right - pad.dx - w,
      _ => at.center.dx - w / 2,
    };
    boxes.add(LooseBox(alone && first ? id : '$id/$i', FlowShape.words,
        fits ? Rect.fromLTWH(x, y, w, h) : Rect.fromLTWH(at.left, y, at.width, h),
        words: [for (final l in run) l.words].join('\n'),
        text: l.color ?? b.text,
        font: l.size,
        lineHeight: l.strut * by / l.size,
        mono: l.mono,
        align: align,
        valign: fits ? 0 : -1,
        pad: fits ? null : Offset(pad.dx, 0),
        wraps: !fits,
        order: b.order + 1,
        // On its own it can go in a shape that it is over.
        group: alone && run.length == lines.length ? null : id));
    first = false;
    y += h + run.last.under;
    i = k;
  }
}
