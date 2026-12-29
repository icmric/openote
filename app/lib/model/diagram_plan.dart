/// A diagram before it is on a page: which shapes, what joins them, and how
/// they are lined up. The Diagram window, a list somebody wrote, a file from
/// another app and the API all end up as one of these, so there is one place
/// that puts a diagram on a page.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'arrow_sorts.dart';
import 'diagram_kinds.dart';
import 'diagram_layout.dart';
import 'flow_parts.dart';
import 'flowchart.dart';
import 'outline.dart';

/// A picture that came with a diagram, and how big it is shown.
typedef PlanPicture = ({Uint8List bytes, Size size});

class PlanShape {
  const PlanShape(this.kind, this.words,
      {this.color,
      this.box,
      this.extra,
      this.picture,
      this.within,
      this.align = 0,
      this.size,
      this.round = false,
      this.asIs = false,
      this.wraps = false,
      this.inner,
      this.group});
  final FlowShape kind;
  final String words;

  /// Null for the kind's own.
  final String? color;

  /// Where it stands, for one that has been placed already.
  final Rect? box;

  /// The frame it is in, by its place in [DiagramPlan.shapes].
  final int? within;

  /// Which edge of [box] words with no outline start from: -1 the left, 1 the
  /// right. Their box is brought in to fit them, which keeps them there.
  final int align;

  /// How big it is, for one that is not as big as its words need.
  final Size? size;

  /// It was Openote's own: [box] is already as big as its words make it.
  final bool asIs;

  /// Words with no outline that go on to another line where [box] ends.
  final bool wraps;

  /// As tall as it is wide, however long its words are.
  final bool round;

  /// The way what is in this frame goes, where that is not the diagram's way.
  final DiagramLayout? inner;

  /// Shown in it, over its words.
  final PlanPicture? picture;

  /// Anything else to keep with it: how it looks (`flow_look.dart`).
  final Map<String, dynamic>? extra;

  /// The shapes with the same number are picked up as one.
  final int? group;
}

class PlanArrow {
  const PlanArrow(this.from, this.to,
      {this.words = '',
      this.color,
      this.route,
      this.heads,
      this.dashed = false,
      this.leaves,
      this.arrives,
      this.start,
      this.end,
      this.leavesAt,
      this.arrivesAt,
      this.extra});

  /// Places in [DiagramPlan.shapes]. Null for an end that is on no shape,
  /// which is then at [start] or [end].
  final int? from, to;
  final Offset? start, end;
  final String words;
  final String? color, route, heads;
  final bool dashed;

  /// The sides it leaves and arrives by, where that was chosen.
  final FlowSide? leaves, arrives;

  /// Exactly where, as [FlowEnd.on] says it.
  final Offset? leavesAt, arrivesAt;

  /// Anything else to keep with it, as for a shape.
  final Map<String, dynamic>? extra;

  /// The same arrow, looking like this.
  PlanArrow dressed(String? color, Map<String, dynamic> look) =>
      PlanArrow(from, to,
          words: words,
          color: color ?? this.color,
          route: route,
          heads: heads,
          dashed: dashed,
          leaves: leaves,
          arrives: arrives,
          start: start,
          end: end,
          leavesAt: leavesAt,
          arrivesAt: arrivesAt,
          extra: {...?extra, ...look});
}

/// A line drawn freely. [color] is `RRGGBB`, or null for the page's own.
typedef PlanLine = ({List<Offset> points, String? color, double width});

class DiagramPlan {
  const DiagramPlan(this.shapes, this.arrows,
      {this.layout = DiagramLayout.down,
      this.keep = true,
      this.title = '',
      this.lines = const [],
      this.kind});

  /// Which of the Diagram window's it is. Null for one from somewhere else.
  final DiagramKind? kind;
  final List<PlanShape> shapes;
  final List<PlanArrow> arrows;
  final DiagramLayout layout;

  /// Written over all of it.
  final String title;

  /// Lines that are nobody's arrow. Put down as ink.
  final List<PlanLine> lines;

  /// Whether Tidy, and what is added later, keep to [layout]. A flowchart does
  /// not: it goes the way its arrows go.
  final bool keep;

  /// The same diagram, being a [kind].
  DiagramPlan copyAs(DiagramKind? kind) => DiagramPlan(shapes, arrows,
      layout: layout, keep: keep, title: title, lines: lines, kind: kind);

  /// The same diagram with [title] over it.
  DiagramPlan titled(String title) {
    if (!placed) {
      return DiagramPlan(shapes, arrows,
          layout: layout, keep: keep, title: title, lines: lines, kind: kind);
    }
    final all = shapes.map((s) => s.box!).reduce((a, b) => a.expandToInclude(b));
    final wide = math.max(all.width, 240.0);
    return DiagramPlan([
      ...shapes,
      PlanShape(FlowShape.words, title,
          color: '',
          box: Rect.fromLTWH(all.center.dx - wide / 2, all.top - 48, wide, 33),
          asIs: true,
          extra: const {'layout': 'placed'}),
    ], arrows, layout: layout, keep: keep, lines: lines, kind: kind);
  }

  /// Every shape says where it stands.
  bool get placed => !isEmpty && shapes.every((s) => s.box != null);

  bool get isEmpty => shapes.isEmpty && arrows.isEmpty && lines.isEmpty;

  /// What [kind] starts as. [yes] and [no] are what its arrows say if it asks
  /// questions.
  factory DiagramPlan.starter(DiagramKind kind,
          {required String yes, required String no}) =>
      DiagramPlan([
        if (kind == DiagramKind.network)
          for (final p in const [
            FlowPart.router, FlowPart.computer, FlowPart.laptop, FlowPart.server, //
          ])
            PlanShape(p.kind, '',
                color: p.color, size: p.sizeAt(), extra: p.look(p.color))
        else
          for (final (i, s) in kind.shapes.indexed)
            PlanShape(s, '', color: kind.colors?[i]),
      ], [
        for (final (i, (a, b)) in kind.joins.indexed)
          PlanArrow(a, b,
              words: kind.answers
                  ? i.isEven ? yes : no
                  : kind.said.elementAtOrNull(i) ?? '',
              extra: kind.answers
                  ? {'auto': i.isEven ? yes : no}
                  : _ownArrow(kind),
              route: kind.route,
              heads: kind.heads),
      ], layout: kind.layout, keep: kind != DiagramKind.flowchart, kind: kind);

  /// [list] as a [kind], which must be one of [kindsFor] it.
  factory DiagramPlan.fromOutline(DiagramKind kind, Outline list) {
    final n = list.words.length;
    if (!_parted.contains(kind)) {
      // One after another, round again for a cycle.
      final ring = kind == DiagramKind.cycle;
      return DiagramPlan([
        for (final (i, w) in list.words.indexed)
          PlanShape(FlowShape.step, w,
              color: ring ? _branches[i % _branches.length] : null),
      ], [
        for (var i = 0; i < (ring ? n : n - 1); i++)
          PlanArrow(i, (i + 1) % n, route: kind.route, heads: kind.heads),
      ], layout: kind.layout, keep: kind != DiagramKind.flowchart, kind: kind);
    }
    // One thing in the middle. Where the list has none, it is left to be
    // written.
    final tops = [for (final (i, p) in list.parents.indexed) if (p == null) i];
    final add = tops.length > 1 ? 1 : 0;
    final shape = kind.shapes.last;
    final colours = <int, String>{};
    String colour(int i) => colours[i] ??= () {
          final p = list.parents[i];
          final under = p == null ? (add == 1 ? -1 : null) : p;
          if (under == null) return kind.colors!.first;
          if (kind != DiagramKind.mindMap) return kind.colors![1];
          final middle = add == 1 ? null : tops.first;
          if (p != middle) return colour(p!);
          final beside = [
            for (final (j, q) in list.parents.indexed) if (q == middle) j
          ];
          return _branches[beside.indexOf(i) % _branches.length];
        }();
    return DiagramPlan([
      if (add == 1) PlanShape(kind.shapes.first, '', color: kind.colors!.first),
      for (var i = 0; i < n; i++)
        PlanShape(shape, list.words[i], color: colour(i)),
    ], [
      for (final (i, p) in list.parents.indexed)
        if (p != null || add == 1)
          PlanArrow(p == null ? 0 : p + add, i + add,
              route: kind.route, heads: kind.heads),
    ], layout: kind.layout, kind: kind);
  }

  /// How a new diagram's arrows look, where that is not a head or none.
  static Map<String, dynamic>? _ownArrow(DiagramKind kind) =>
      kind == DiagramKind.database || kind == DiagramKind.classes
          ? arrowSortsFor(kind).first.fresh
          : null;

  /// What [list] can be drawn as, the likeliest first.
  static List<DiagramKind> kindsFor(Outline list) => [
        if (list.numbered && !list.nested) ...[
          DiagramKind.flowchart,
          if (list.words.length > 2) DiagramKind.cycle,
        ],
        ..._parted,
      ];
}

/// The kinds made of things with parts.
const _parted = [
  DiagramKind.mindMap,
  DiagramKind.orgChart,
  DiagramKind.conceptMap,
];

const _branches = ['fern', 'coral', 'sky', 'brass', 'orchid', 'rose', 'lime'];
