/// The Diagram window: a search box over pictures of every diagram, with the
/// ones used lately at the top.
///
/// The same window as choosing a code language ([CodeLanguagePicker]), with
/// tiles for rows: typing narrows it to one list, best match first, and Enter
/// takes the first. Tab and the arrow keys move through the tiles, and Enter
/// or Space on one picks it.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../canvas/flow_view.dart' show flowFill;
import '../canvas/drawing_view.dart';
import '../l10n/l10n.dart';
import '../model/chart.dart';
import '../model/chart_picture.dart';
import '../model/diagram_kinds.dart';
import '../model/flowchart.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';
import 'placed_picture.dart';

/// Opens the window. Null when it is closed without a choice. [only] is what
/// is offered, the likeliest first, when it is not everything.
Future<AnyDiagram?> showDiagramPicker(BuildContext context,
        {List<String> recent = const [], List<AnyDiagram>? only}) =>
    showOnoteDialog<AnyDiagram>(
        context: context,
        builder: (_) => DiagramPicker(recent: recent, only: only));

/// Everything the window offers, in its order: shapes and arrows, charts, plans
/// and comparing, then the ones for a subject.
final List<AnyDiagram> allDiagrams = [
  for (final (_, of) in _headings) ...of,
];

final List<(String Function(L), List<AnyDiagram>)> _headings = [
  ((l) => l.diagramGroupShapes, _in(DiagramGroup.shapes)),
  (
    (l) => l.diagramGroupCharts,
    [
      for (final k in ChartKind.values)
        if (!_elsewhere.contains(k)) k
    ]
  ),
  ((l) => l.diagramGroupPlans, [
    DiagramKind.timeline,
    ChartKind.gantt,
    ..._in(DiagramGroup.plans).where((k) => k != DiagramKind.timeline),
  ]),
  ((l) => l.diagramGroupComparing, [
    ..._in(DiagramGroup.comparing),
    ChartKind.pyramid,
    ChartKind.funnel,
  ]),
  ((l) => l.diagramGroupComputing, _in(DiagramGroup.computing)),
  ((l) => l.diagramGroupScience, _in(DiagramGroup.science)),
];

/// Drawn from numbers, but looked for under what they are for.
const _elsewhere = {ChartKind.pyramid, ChartKind.funnel, ChartKind.gantt};

List<AnyDiagram> _in(DiagramGroup g) =>
    [for (final k in DiagramKind.values) if (k.group == g) k];

/// A diagram's name, and other words somebody may look for it by.
(String, String) diagramNames(L l, AnyDiagram k) => switch (k) {
      ChartKind.bar => (l.chartBar, l.chartBarWords),
      ChartKind.line => (l.chartLine, l.chartLineWords),
      ChartKind.pie => (l.chartPie, l.chartPieWords),
      ChartKind.scatter => (l.chartScatter, l.chartScatterWords),
      ChartKind.stacked => (l.chartStacked, l.chartStackedWords),
      ChartKind.area => (l.chartArea, l.chartAreaWords),
      ChartKind.histogram => (l.chartHistogram, l.chartHistogramWords),
      ChartKind.box => (l.chartBox, l.chartBoxWords),
      ChartKind.radar => (l.chartRadar, l.chartRadarWords),
      ChartKind.heatmap => (l.chartHeatmap, l.chartHeatmapWords),
      ChartKind.treemap => (l.chartTreemap, l.chartTreemapWords),
      ChartKind.sankey => (l.chartSankey, l.chartSankeyWords),
      ChartKind.pyramid => (l.chartPyramid, l.chartPyramidWords),
      ChartKind.funnel => (l.chartFunnel, l.chartFunnelWords),
      DiagramKind.flowchart => (l.insertFlowchart, l.diagramFlowchartWords),
      DiagramKind.mindMap => (l.diagramMindMap, l.diagramMindMapWords),
      DiagramKind.orgChart => (l.diagramOrgChart, l.diagramOrgChartWords),
      DiagramKind.decisionTree => (
          l.diagramDecisionTree,
          l.diagramDecisionTreeWords
        ),
      DiagramKind.conceptMap => (l.diagramConceptMap, l.diagramConceptMapWords),
      DiagramKind.familyTree => (l.diagramFamilyTree, l.diagramFamilyTreeWords),
      DiagramKind.cycle => (l.diagramCycle, l.diagramCycleWords),
      DiagramKind.database => (l.diagramDatabase, l.diagramDatabaseWords),
      DiagramKind.classes => (l.diagramClasses, l.diagramClassesWords),
      DiagramKind.state => (l.diagramState, l.diagramStateWords),
      DiagramKind.network => (l.diagramNetwork, l.diagramNetworkWords),
      DiagramKind.foodWeb => (l.diagramFoodWeb, l.diagramFoodWebWords),
      DiagramKind.process => (
          l.diagramProcess,
          l.diagramProcessWords
        ),
      DiagramKind.timeline => (
          l.diagramTimeline,
          l.diagramTimelineWords
        ),
      DiagramKind.criticalPath => (
          l.diagramCriticalPath,
          l.diagramCriticalPathWords
        ),
      DiagramKind.journey => (
          l.diagramJourney,
          l.diagramJourneyWords
        ),
      DiagramKind.venn => (
          l.diagramVenn,
          l.diagramVennWords
        ),
      DiagramKind.quadrant => (
          l.diagramQuadrant,
          l.diagramQuadrantWords
        ),
      DiagramKind.swot => (
          l.diagramSwot,
          l.diagramSwotWords
        ),
      DiagramKind.fishbone => (
          l.diagramFishbone,
          l.diagramFishboneWords
        ),
      DiagramKind.sequence => (
          l.diagramSequence,
          l.diagramSequenceWords
        ),
      DiagramKind.system => (
          l.diagramSystem,
          l.diagramSystemWords
        ),
      DiagramKind.logicGates => (
          l.diagramLogicGates,
          l.diagramLogicGatesWords
        ),
      DiagramKind.git => (
          l.diagramGit,
          l.diagramGitWords
        ),
      DiagramKind.circuit => (
          l.diagramCircuit,
          l.diagramCircuitWords
        ),
      DiagramKind.forces => (
          l.diagramForces,
          l.diagramForcesWords
        ),
      DiagramKind.rays => (
          l.diagramRays,
          l.diagramRaysWords
        ),
      DiagramKind.energyLevels => (
          l.diagramEnergyLevels,
          l.diagramEnergyLevelsWords
        ),
      DiagramKind.pedigree => (
          l.diagramPedigree,
          l.diagramPedigreeWords
        ),
      DiagramKind.punnett => (
          l.diagramPunnett,
          l.diagramPunnettWords
        ),
      DiagramKind.numberLine => (
          l.diagramNumberLine,
          l.diagramNumberLineWords
        ),
      ChartKind.gantt => (l.chartGantt, l.chartGanttWords),
      _ => (k.name, ''),
    };

/// The diagrams [query] finds, best first: a name that is the query, then one
/// with it for a word, then one that starts with it, then a later word of the name, then another word for
/// it, then anything that holds it. Within each, the order of [from].
List<AnyDiagram> searchDiagrams(String query, L l, [List<AnyDiagram>? from]) {
  final q = query.trim().toLowerCase();
  if (q.isEmpty) return const [];
  int rank(AnyDiagram k) {
    final (name, words) = diagramNames(l, k);
    final n = name.toLowerCase();
    final others = [
      for (final w in words.split(RegExp('[,、，]'))) w.trim().toLowerCase()
    ];
    if (n == q) return 0;
    if (n.split(' ').contains(q)) return 1;
    if (n.startsWith(q)) return 2;
    if (n.split(' ').skip(1).any((w) => w.startsWith(q))) return 3;
    if (others.any((w) => w.startsWith(q))) return 4;
    if (n.contains(q) || others.any((w) => w.contains(q))) return 5;
    return -1;
  }

  final ranked = [
    for (final (i, k) in (from ?? allDiagrams).indexed)
      if (rank(k) case final r when r >= 0) (r, i, k)
  ]..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
  return [for (final r in ranked) r.$3];
}

class DiagramPicker extends StatefulWidget {
  const DiagramPicker({super.key, this.recent = const [], this.only});

  /// Names of the ones used lately, newest first.
  final List<String> recent;

  /// Offered instead of everything, under no heading.
  final List<AnyDiagram>? only;

  @override
  State<DiagramPicker> createState() => _DiagramPickerState();
}

class _DiagramPickerState extends State<DiagramPicker> {
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  final List<FocusNode> _tileFocus = [];

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    for (final f in _tileFocus) {
      f.dispose();
    }
    super.dispose();
  }

  /// The headings and what is under each. While searching, one list and no
  /// heading.
  List<(String?, List<AnyDiagram>)> _groups(L l) {
    if (_search.text.trim().isNotEmpty) {
      return [(null, searchDiagrams(_search.text, l, widget.only))];
    }
    if (widget.only case final only?) return [(null, only)];
    final recent = [
      for (final r in widget.recent)
        for (final k in allDiagrams)
          if (k.name == r) k
    ];
    return [
      if (recent.isNotEmpty) (l.codeGroupRecent, recent),
      for (final (name, of) in _headings) (name(l), of),
    ];
  }

  /// Kept across rebuilds, so focus is not lost while the tiles are walked.
  FocusNode _nodeFor(int i) {
    while (_tileFocus.length <= i) {
      _tileFocus.add(FocusNode());
    }
    return _tileFocus[i];
  }

  KeyEventResult _onSearchKey(KeyEvent e, int count) {
    if (e is KeyUpEvent ||
        e.logicalKey != LogicalKeyboardKey.arrowDown ||
        count == 0) {
      return KeyEventResult.ignored;
    }
    _nodeFor(0).requestFocus();
    return KeyEventResult.handled;
  }

  /// [rows] holds each row's first tile and how many it has.
  KeyEventResult _onTileKey(int i, List<(int, int)> rows, KeyEvent e) {
    if (e is KeyUpEvent) return KeyEventResult.ignored;
    final row = rows.indexWhere((r) => i < r.$1 + r.$2);
    void to(int r) {
      if (r < 0) return _searchFocus.requestFocus();
      if (r >= rows.length) return;
      final (first, n) = rows[r];
      _nodeFor(first + (i - rows[row].$1).clamp(0, n - 1)).requestFocus();
    }

    switch (e.logicalKey) {
      case LogicalKeyboardKey.arrowDown:
        to(row + 1);
      case LogicalKeyboardKey.arrowUp:
        to(row - 1);
      case LogicalKeyboardKey.arrowRight:
        final (first, n) = rows.last;
        if (i + 1 < first + n) _nodeFor(i + 1).requestFocus();
      case LogicalKeyboardKey.arrowLeft:
        i == 0 ? _searchFocus.requestFocus() : _nodeFor(i - 1).requestFocus();
      default:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final groups = _groups(l);
    final all = [for (final (_, of) in groups) ...of];
    final searching = _search.text.trim().isNotEmpty;
    final screen = MediaQuery.sizeOf(context);
    final width = (screen.width - 112).clamp(200.0, 372.0);
    final columns = width ~/ 88;

    final rows = <(int, int)>[];
    final children = <Widget>[];
    var n = 0;
    for (final (heading, of) in groups) {
      if (heading != null) children.add(_Heading(heading));
      for (var at = 0; at < of.length; at += columns) {
        final some = of.skip(at).take(columns).toList();
        rows.add((n, some.length));
        children.add(Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final (j, k) in some.indexed)
                Expanded(child: _tile(l, k, n + j, rows, searching)),
              for (var j = some.length; j < columns; j++) const Spacer(),
            ]));
        n += some.length;
      }
    }

    return AlertDialog(
      title: Text(l.insertDiagram),
      contentPadding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      content: SizedBox(
        width: width,
        height: (screen.height * .7).clamp(240.0, 560.0),
        child: Column(children: [
          Focus(
            onKeyEvent: (_, e) => _onSearchKey(e, all.length),
            child: TextField(
              controller: _search,
              focusNode: _searchFocus,
              autofocus: true,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search, size: 18),
                hintText: l.diagramSearch,
              ),
              onChanged: (_) => setState(() {}),
              onSubmitted: (_) => searching && all.isNotEmpty
                  ? Navigator.pop(context, all.first)
                  : _searchFocus.requestFocus(),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: all.isEmpty
                ? Center(
                    child: Text(l.diagramNoMatch,
                        style:
                            TextStyle(color: context.surfaces.textSecondary)))
                : FocusTraversalGroup(
                    child:
                        ListView(padding: EdgeInsets.zero, children: children)),
          ),
        ]),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.commonCancel)),
      ],
    );
  }

  Widget _tile(
          L l, AnyDiagram k, int i, List<(int, int)> rows, bool searching) =>
      Focus(
        skipTraversal: true,
        onKeyEvent: (_, e) => _onTileKey(i, rows, e),
        child: _Tile(
          kind: k,
          name: diagramNames(l, k).$1,
          // While searching, the one Enter would take looks ready to be taken.
          top: searching && i == 0,
          focusNode: _nodeFor(i),
          onPick: () => Navigator.pop(context, k),
        ),
      );
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 2),
        child: Text(text,
            style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: context.surfaces.textDisabled)),
      );
}

class _Tile extends StatelessWidget {
  const _Tile(
      {required this.kind,
      required this.name,
      required this.top,
      required this.focusNode,
      required this.onPick});
  final AnyDiagram kind;
  final String name;
  final bool top;
  final FocusNode focusNode;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      focusNode: focusNode,
      mouseCursor: WidgetStateMouseCursor.clickable,
      borderRadius: OnoteRadius.mdAll,
      // One reached by Tab or an arrow scrolls into view.
      onFocusChange: (on) {
        if (!on) return;
        for (final p in const [
          ScrollPositionAlignmentPolicy.keepVisibleAtEnd,
          ScrollPositionAlignmentPolicy.keepVisibleAtStart,
        ]) {
          Scrollable.ensureVisible(context, alignmentPolicy: p);
        }
      },
      onTap: onPick,
      child: Ink(
        decoration: BoxDecoration(
          color: top ? scheme.primary.withValues(alpha: .08) : null,
          borderRadius: OnoteRadius.mdAll,
        ),
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
        child: Column(children: [
          DiagramPicture(kind),
          const SizedBox(height: 6),
          Text(name,
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 12.5,
                  height: 1.2,
                  color: top ? scheme.primary : null)),
        ]),
      ),
    );
  }
}

/// A small picture of a kind of diagram.
class DiagramPicture extends StatelessWidget {
  const DiagramPicture(this.kind, {super.key});
  final AnyDiagram kind;

  static const size = kDiagramPictureSize;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return CustomPaint(
      size: size,
      painter: switch (kind) {
        final DiagramKind k when k.isPlaced =>
          DrawingPainter(placedPicture(k), tintsIn(context), s),
        final DiagramKind k => _PicturePainter(k, s.textSecondary, s.canvas, [
            for (final c in _colours) sectionColorIn(context, c),
          ]),
        final ChartKind k => DrawingPainter(
            chartPicture(k), tintsIn(context), s),
        _ => null,
      },
    );
  }
}

const _colours = ['ink', 'sky', 'fern', 'brass', 'coral', 'rose', 'orchid'];

/// A picture: the shapes by left, top, width, height and colour, and the lines
/// under them as points joined up.
typedef _Picture = (
  List<(FlowShape, double, double, double, double, String)>,
  List<List<(double, double)>>,
);

_Picture _picture(DiagramKind k) => switch (k) {
      DiagramKind.flowchart => (
          [
            (FlowShape.start, 4, 1, 26, 12, 'fern'),
            (FlowShape.decision, 4, 22, 26, 20, 'brass'),
            (FlowShape.step, 46, 25, 28, 14, 'ink'),
          ],
          [
            [(17, 13), (17, 22)],
            [(30, 32), (46, 32)],
          ]
        ),
      DiagramKind.mindMap => (
          [
            (FlowShape.start, 25, 16, 26, 14, 'ink'),
            (FlowShape.start, 1, 2, 17, 9, 'fern'),
            (FlowShape.start, 58, 2, 17, 9, 'sky'),
            (FlowShape.start, 1, 35, 17, 9, 'coral'),
            (FlowShape.start, 58, 35, 17, 9, 'brass'),
          ],
          [
            [(18, 6.5), (30, 18)],
            [(58, 6.5), (46, 18)],
            [(18, 39.5), (30, 28)],
            [(58, 39.5), (46, 28)],
          ]
        ),
      DiagramKind.orgChart => (
          [
            (FlowShape.step, 25, 3, 26, 12, 'ink'),
            (FlowShape.step, 1, 31, 20, 12, 'sky'),
            (FlowShape.step, 28, 31, 20, 12, 'sky'),
            (FlowShape.step, 55, 31, 20, 12, 'sky'),
          ],
          [
            [(38, 15), (38, 31)],
            [(11, 31), (11, 23), (65, 23), (65, 31)],
          ]
        ),
      DiagramKind.decisionTree => (
          [
            (FlowShape.decision, 0, 13, 24, 20, 'brass'),
            (FlowShape.step, 50, 1, 24, 11, 'fern'),
            (FlowShape.step, 50, 17.5, 24, 11, 'fern'),
            (FlowShape.step, 50, 34, 24, 11, 'coral'),
          ],
          [
            [(24, 23), (50, 23)],
            [(50, 6.5), (37, 6.5), (37, 39.5), (50, 39.5)],
          ]
        ),
      DiagramKind.conceptMap => (
          [
            (FlowShape.start, 26, 4, 24, 12, 'ink'),
            (FlowShape.start, 1, 30, 24, 12, 'fern'),
            (FlowShape.start, 51, 30, 24, 12, 'brass'),
          ],
          [
            [(33, 16), (17, 30)],
            [(43, 16), (59, 30)],
          ]
        ),
      DiagramKind.familyTree => (
          [
            (FlowShape.step, 6, 3, 18, 12, 'sky'),
            (FlowShape.step, 52, 3, 18, 12, 'rose'),
            (FlowShape.step, 6, 31, 18, 12, 'sky'),
            (FlowShape.step, 52, 31, 18, 12, 'rose'),
          ],
          [
            [(24, 9), (52, 9)],
            [(38, 9), (38, 23)],
            [(15, 31), (15, 23), (61, 23), (61, 31)],
          ]
        ),
      DiagramKind.cycle => (
          [
            (FlowShape.jump, 32, 1, 12, 12, 'ink'),
            (FlowShape.jump, 53, 17, 12, 12, 'sky'),
            (FlowShape.jump, 32, 33, 12, 12, 'fern'),
            (FlowShape.jump, 11, 17, 12, 12, 'brass'),
          ],
          [
            [(44, 8), (54, 12), (58, 17)],
            [(58, 29), (54, 34), (44, 39)],
            [(32, 39), (22, 34), (18, 29)],
            [(18, 17), (22, 12), (32, 8)],
          ]
        ),
      DiagramKind.database => (
          [
            (FlowShape.entity, 2, 5, 26, 36, 'sky'),
            (FlowShape.entity, 48, 5, 26, 36, 'orchid'),
          ],
          [
            [(28, 26), (48, 26)],
            [(48, 21), (41, 26), (48, 31)],
          ]
        ),
      DiagramKind.classes => (
          [
            (FlowShape.entity, 25, 0, 26, 19, 'orchid'),
            (FlowShape.entity, 4, 28, 24, 18, 'orchid'),
            (FlowShape.entity, 48, 28, 24, 18, 'orchid'),
          ],
          [
            [(38, 19), (38, 24)],
            [(16, 28), (16, 24), (60, 24), (60, 28)],
          ]
        ),
      DiagramKind.state => (
          [
            (FlowShape.start, 0, 17, 20, 12, 'fern'),
            (FlowShape.start, 28, 17, 20, 12, 'ink'),
            (FlowShape.start, 56, 17, 20, 12, 'sky'),
          ],
          [
            [(20, 23), (28, 23)],
            [(38, 17), (42, 9), (62, 9), (66, 17)],
            [(38, 29), (42, 37), (62, 37), (66, 29)],
          ]
        ),
      DiagramKind.network => (
          [
            (FlowShape.data, 28, 0, 20, 18, 'orchid'),
            (FlowShape.step, 2, 32, 18, 12, 'sky'),
            (FlowShape.step, 29, 32, 18, 12, 'sky'),
            (FlowShape.step, 56, 32, 18, 12, 'sky'),
          ],
          [
            [(38, 18), (38, 32)],
            [(30, 17), (11, 32)],
            [(46, 17), (65, 32)],
          ]
        ),
      DiagramKind.foodWeb => (
          [
            (FlowShape.ellipse, 4, 34, 24, 11, 'fern'),
            (FlowShape.ellipse, 48, 34, 24, 11, 'fern'),
            (FlowShape.ellipse, 4, 17, 24, 11, 'brass'),
            (FlowShape.ellipse, 48, 17, 24, 11, 'brass'),
            (FlowShape.ellipse, 26, 0, 24, 11, 'coral'),
          ],
          [
            [(16, 34), (16, 28)],
            [(52, 36), (25, 26)],
            [(60, 34), (60, 28)],
            [(18, 17), (32, 10)],
            [(58, 17), (44, 10)],
          ]
        ),
      // The rest are drawn from what they start as ([placedPicture]).
      _ => (const [], const []),
    };

class _PicturePainter extends CustomPainter {
  _PicturePainter(this.kind, this.line, this.page, this.hues);
  final DiagramKind kind;
  final Color line, page;
  final List<Color> hues;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeJoin = StrokeJoin.round
      ..color = line;
    final (shapes, lines) = _picture(kind);
    for (final points in lines) {
      canvas.drawPath(
          Path()
            ..addPolygon([for (final (x, y) in points) Offset(x, y)], false),
          pen);
    }
    for (final (shape, x, y, w, h, colour) in shapes) {
      final hue = hues[_colours.indexOf(colour)];
      final r = Rect.fromLTWH(x, y, w, h);
      final tiny = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = hue;
      final outline = flowOutline(shape, r);
      canvas
        ..drawPath(outline, Paint()..color = flowFill(hue, page))
        ..drawPath(outline, tiny);
      final inner = flowInnerLines(shape, r);
      if (inner != null) canvas.drawPath(inner, tiny);
    }
  }

  @override
  bool shouldRepaint(_PicturePainter old) =>
      old.kind != kind || old.line != line || old.page != page;
}
