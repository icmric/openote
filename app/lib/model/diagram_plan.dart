/// A diagram before it is on a page: which shapes, what joins them, and how
/// they are lined up. The Diagram window, a list somebody wrote, a file from
/// another app and the API all end up as one of these, so there is one place
/// that puts a diagram on a page.
library;

import 'dart:ui';

import 'diagram_kinds.dart';
import 'diagram_layout.dart';
import 'flowchart.dart';
import 'outline.dart';

class PlanShape {
  const PlanShape(this.kind, this.words, {this.color, this.box, this.extra});
  final FlowShape kind;
  final String words;

  /// Null for the kind's own.
  final String? color;

  /// Where it stands, for one that has been placed already.
  final Rect? box;

  /// Anything else to keep with it.
  final Map<String, dynamic>? extra;
}

class PlanArrow {
  const PlanArrow(this.from, this.to,
      {this.words = '',
      this.color,
      this.route,
      this.heads,
      this.dashed = false,
      this.leaves,
      this.arrives});

  /// Places in [DiagramPlan.shapes].
  final int from, to;
  final String words;
  final String? color, route, heads;
  final bool dashed;

  /// The sides it leaves and arrives by, where that was chosen.
  final FlowSide? leaves, arrives;
}

class DiagramPlan {
  const DiagramPlan(this.shapes, this.arrows,
      {this.layout = DiagramLayout.down, this.keep = true});
  final List<PlanShape> shapes;
  final List<PlanArrow> arrows;
  final DiagramLayout layout;

  /// Whether Tidy, and what is added later, keep to [layout]. A flowchart does
  /// not: it goes the way its arrows go.
  final bool keep;

  /// Every shape says where it stands.
  bool get placed => shapes.isNotEmpty && shapes.every((s) => s.box != null);

  /// What [kind] starts as. [yes] and [no] are what its arrows say if it asks
  /// questions.
  factory DiagramPlan.starter(DiagramKind kind,
          {required String yes, required String no}) =>
      DiagramPlan([
        for (final (i, s) in kind.shapes.indexed)
          PlanShape(s, '', color: kind.colors?[i]),
      ], [
        for (final (i, (a, b)) in kind.joins.indexed)
          PlanArrow(a, b,
              words: !kind.answers ? '' : i.isEven ? yes : no,
              route: kind.route,
              heads: kind.heads),
      ], layout: kind.layout, keep: kind != DiagramKind.flowchart);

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
      ], layout: kind.layout, keep: kind != DiagramKind.flowchart);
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
    ], layout: kind.layout);
  }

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
