/// The choices for a flowchart's shape or arrow, as icons: the bar beside the
/// one that is chosen, and the same rows at the top of its right-click menu.
///
/// Built from one list ([flowChoices]), so the two cannot come to offer
/// different things. Every icon has its name as a tooltip and no words beside
/// it (style guide §8.1).
library;

import 'dart:async';

import 'package:flutter/material.dart';

import '../canvas/flow_view.dart';
import '../l10n/l10n.dart';
import '../model/arrow_sorts.dart';
import '../model/chart.dart';
import '../model/diagram_kinds.dart' show DiagramKind;
import '../model/flow_look.dart';
import '../model/flow_parts.dart';
import '../model/flowchart.dart';
import '../model/inline_atom.dart' show TableData;
import '../model/models.dart';
import '../model/number_line.dart';
import '../model/page_stats.dart' show plainTextOf;
import '../state/app_state.dart';
import '../state/chart_ops.dart';
import '../state/flowchart_ops.dart';
import '../state/number_line_ops.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'color_picker.dart';
import 'diagram_picker.dart' show DiagramPicture, diagramNames;
import 'line_icons.dart';
import 'notebook_details.dart' show colourName;

const double kFlowChoiceWidth = 42, kFlowChoiceHeight = 38;

/// One of the bar's lists, with the arrow that says there is one.
const double _kListWidth = 64;

/// One icon and what it does.
class FlowChoice {
  const FlowChoice(this.label, this.icon, this.pick, {this.on = false});
  final String label;
  final Widget icon;
  final FutureOr<void> Function() pick;
  final bool on;
}

/// A row of choices about one thing.
class FlowChoices {
  const FlowChoices(this.id, this.label, this.items,
      {this.columns = 1, this.shown});
  final String id;
  final String label;
  final List<FlowChoice> items;
  final int columns;

  /// What the bar's button shows: the choice in force.
  FlowChoice get now => items.where((i) => i.on).firstOrNull ?? items.first;

  /// What the button shows instead, for something that can be none of these.
  final Widget? shown;
}

/// What every one of [shapes] could be instead. Empty where one of them is not
/// one of several things, or they are in different kinds of diagram.
List<FlowPart> partsForAll(Iterable<Block> shapes) {
  List<FlowPart>? all;
  for (final b in shapes) {
    final one = partsFor(b);
    if (one.isEmpty || all != null && !identical(all, one)) return const [];
    all = one;
  }
  return all ?? const [];
}

/// What can be chosen for [blocks], all shapes and arrows. [context] outlives
/// whatever shows the choices, because the colour picker opens over it. Without
/// [undo] a pick joins the step of undo before it.
List<FlowChoices> flowChoices(
    BuildContext context, AppState app, List<Block> blocks,
    {bool undo = true}) {
  final l = L.of(context);
  final shapes = [for (final b in blocks) if (b.type == BlockType.shape) b];
  final arrows = [for (final b in blocks) if (b.type == BlockType.connector) b];
  // Looked up again when picked: another device's change replaces the boxes.
  List<Block> live(List<Block> of) => [
        for (final b in of)
          if (app.blockById(b.id) case final now?) now
      ];
  T? shared<T>(List<Block> of, T Function(Block) read) {
    final v = {for (final b in of) read(b)};
    return v.length == 1 ? v.first : null;
  }

  FlowChoices arrow<T>(String id, String label, T Function(Block) read,
          List<(T, Object?, String, LineGlyph)> all) =>
      FlowChoices(id, label, [
        for (final (value, wire, name, glyph) in all)
          FlowChoice(name, LineIcon(glyph),
              () => app.setFlowStyle(live(arrows), id, wire, undo: undo),
              on: shared(arrows, read) == value),
      ]);

  final colour = shared(blocks, (b) => b.content['color']);
  final own = colour is String && onoteColorFromHex(colour) != null;
  return [
    if (shapes.isNotEmpty) ...[
      if (partsForAll(shapes) case final parts when parts.isNotEmpty)
        FlowChoices('shape', l.flowShape, columns: flowColumns(parts.length), [
          for (final p in parts)
            FlowChoice(flowPartName(l, p, diagramKindOf(shapes.first)), FlowPartIcon(p),
                () => app.setFlowPart(live(shapes), p, undo: undo),
                on: shared(shapes, FlowPart.of) == p),
        ]),
      if (_scaleOf(app, shapes) case (final axis, final scale)?)
        FlowChoices('scale', l.numberLineStep, columns: 4,
            shown: _stepName(scale, scale.step), [
              for (final s in kLineSteps)
                FlowChoice(scale.say(s), _stepName(scale, s), () {
                  if (app.blockById(axis.id) case final now?) app.setNumberStep(now, s);
                }, on: s == scale.step),
            ]),
    ] else ...[
      arrow('route', l.flowRoute, (b) => FlowRoute.of(b.content['route']), [
        (FlowRoute.elbow, null, l.flowRouteElbow, LineGlyph.routeElbow),
        (FlowRoute.straight, 'straight', l.flowRouteStraight,
          LineGlyph.routeStraight),
        (FlowRoute.curve, 'curve', l.flowRouteCurve, LineGlyph.routeCurve),
      ]),
      if (_hasEnds(app, arrows)) _ends(l, app, arrows, live, undo),
      if (_kindOf(app, arrows) == DiagramKind.database)
        for (final i in _leftFirst(app, arrows)) _howMany(l, app, arrows, live, i, undo),
      if (arrowSortsFor(_kindOf(app, arrows)).first.dash == null) FlowChoices('line', l.flowLine, [
        for (final v in FlowLine.values)
          FlowChoice(flowLineName(l, v), FlowLineIcon(v),
              () => app.setFlowLook(live(arrows), v.content, undo: undo),
              on: shared(arrows, (b) => FlowLine.of(ArrowLook.of(b))) == v),
      ]),
    ],
    FlowChoices('color', l.navColour, columns: 5, [
      FlowChoice(l.flowColourNone, const _Swatch(null),
          () => app.setFlowStyle(live(blocks), 'color', null, undo: undo),
          on: colour == null),
      for (final h in sectionPalette)
        FlowChoice(
            colourName(l, h.token),
            _Swatch(sectionColorIn(context, h.token)),
            () => app.setFlowStyle(live(blocks), 'color', h.token, undo: undo),
            on: colour == h.token),
      FlowChoice(
          l.colourMore,
          own ? _Swatch(onoteColorFromHex(colour)) : const Icon(Icons.add, size: OnoteIcon.lg),
          () async {
        final hex = await showOnoteColorPicker(context, app,
            initial: own ? colour : null,
            kind: ColourFor.background,
            title: l.navColour);
        if (hex == null) return;
        app.setFlowStyle(
            live(blocks), 'color', hex == kColourNone ? null : hex);
      }, on: own),
    ]),
  ];
}

/// The number line [shapes] are a line of, or numbers on one.
(Block, LineScale)? _scaleOf(AppState app, List<Block> shapes) {
  if (shapes.any((b) => !const {'axis', 'number'}.contains(lineRole(b)))) return null;
  final axis = app.numberLineOf(shapes.first);
  final scale = axis == null ? null : LineScale.of(axis);
  return scale == null ? null : (axis!, scale);
}

Widget _stepName(LineScale scale, double step) =>
    Text(scale.say(step), maxLines: 1, softWrap: false);

/// The kind of diagram all of [arrows] are in, or null.
DiagramKind? _kindOf(AppState app, List<Block> arrows) {
  final kinds = {for (final a in arrows) arrowKind(a, app.blockById)};
  return kinds.length == 1 ? kinds.single : null;
}

/// Whether there is anything to choose about the ends of [arrows]: more than
/// one thing they can be, or one that is not what it would be here.
bool _hasEnds(AppState app, List<Block> arrows) {
  final sorts = arrowSortsFor(_kindOf(app, arrows));
  return sorts.length > 1 ||
      arrows.any((a) => !sorts.single.isOf(ArrowLook.of(a)));
}

/// Whether [arrows] all run from right to left: their pictures then do too.
bool _backwards(AppState app, List<Block> arrows) => arrows.every((a) {
      final p = app.flow.pathOf(a);
      return p.start.dx > p.end.dx;
    });

/// The ends of [arrows], 0 for the start, the one on the left first.
List<int> _leftFirst(AppState app, List<Block> arrows) =>
    _backwards(app, arrows) ? const [1, 0] : const [0, 1];

FlowTips _swapped(FlowTips t) => FlowTips(t.end, t.start, t.size);

String arrowSortName(L l, ArrowSort s) => switch (s) {
      ArrowSort.end || ArrowSort.sequenceFlow => l.flowHeadsEnd,
      ArrowSort.both => l.flowHeadsBoth,
      ArrowSort.none => l.flowHeadsNone,
      ArrowSort.oneToOne => l.flowHeadsOne,
      ArrowSort.oneToMany => l.flowHeadsMany,
      ArrowSort.manyToMany => l.arrowManyToMany,
      ArrowSort.inheritance => l.arrowInheritance,
      ArrowSort.realisation => l.arrowRealisation,
      ArrowSort.association => l.arrowAssociation,
      ArrowSort.directed => l.arrowDirected,
      ArrowSort.dependency => l.arrowDependency,
      ArrowSort.aggregation => l.arrowAggregation,
      ArrowSort.composition => l.arrowComposition,
      ArrowSort.call => l.arrowCall,
      ArrowSort.signal => l.arrowSignal,
      ArrowSort.reply => l.arrowReply,
      ArrowSort.lost => l.arrowLost,
      ArrowSort.message => l.arrowMessage,
      ArrowSort.dot => l.arrowDot,
    };

FlowLine _lineOf(ArrowSort s) => s.dash == true ? FlowLine.dashed : FlowLine.solid;

/// What the arrows of this kind of diagram can say.
FlowChoices _ends(L l, AppState app, List<Block> arrows,
    List<Block> Function(List<Block>) live, bool undo) {
  final kind = _kindOf(app, arrows), sorts = arrowSortsFor(kind);
  final looks = [for (final a in arrows) ArrowLook.of(a)];
  final back = kind == DiagramKind.database && _backwards(app, arrows);
  FlowTips drawn(FlowTips t) => back ? _swapped(t) : t;
  final same = looks.every((a) =>
      a.tips.start == looks.first.tips.start &&
      a.tips.end == looks.first.tips.end &&
      FlowLine.of(a) == FlowLine.of(looks.first));
  final lopsided = looks.any((a) => a.tips.start != a.tips.end);
  return FlowChoices('heads', l.flowHeads,
      columns: flowColumns(sorts.length + (lopsided ? 1 : 0)),
      shown: same
          ? FlowLineIcon(FlowLine.of(looks.first), ends: drawn(looks.first.tips))
          : null,
      [
        for (final s in sorts)
          FlowChoice(arrowSortName(l, s), FlowLineIcon(_lineOf(s), ends: drawn(s.tips)),
              () => app.setFlowLook(live(arrows), s.content, undo: undo),
              on: looks.every(s.isOf)),
        if (lopsided)
          FlowChoice(l.arrowSwap, const Icon(Icons.swap_horiz, size: OnoteIcon.lg),
              () {
            for (final (i, a) in live(arrows).indexed) {
              final t = ArrowLook.of(a).tips;
              app.setFlowLook([a], tipsSaid(t.end, t.start), undo: undo && i == 0);
            }
          }),
      ]);
}

/// How many there are at one end of a database's arrow, 0 for its start. Its
/// name is that of the table there.
FlowChoices _howMany(L l, AppState app, List<Block> arrows,
    List<Block> Function(List<Block>) live, int which, bool undo) {
  FlowTip at(Block a) {
    final t = ArrowLook.of(a).tips;
    return which == 0 ? t.start : t.end;
  }

  final left = _leftFirst(app, arrows).first == which;
  Widget icon(FlowTip t) => FlowLineIcon(FlowLine.solid,
      ends: left ? FlowTips(t, FlowTip.none) : FlowTips(FlowTip.none, t));
  final tables = {
    for (final a in arrows)
      if (app.blockById((which == 0 ? flowFrom(a) : flowTo(a)).id ?? '') case final b?)
        plainTextOf('${b.content['text'] ?? ''}').split('\n').first.trim()
  };
  final now = {for (final a in arrows) at(a)};
  return FlowChoices(
      which == 0 ? 'start' : 'end',
      tables.length == 1 && tables.single.isNotEmpty
          ? tables.single
          : which == 0
              ? l.arrowStart
              : l.arrowEnd,
      columns: 2,
      shown: now.length == 1 ? icon(now.single) : null,
      [
        for (final t in kHowMany)
          FlowChoice(
              switch (t) {
                FlowTip.onlyOne => l.arrowExactlyOne,
                FlowTip.zeroOne => l.arrowZeroOrOne,
                FlowTip.oneMany => l.arrowOneOrMany,
                _ => l.arrowZeroOrMany,
              },
              icon(t), () {
            for (final (i, a) in live(arrows).indexed) {
              final was = ArrowLook.of(a).tips;
              app.setFlowLook([a],
                  which == 0 ? tipsSaid(t, was.end) : tipsSaid(was.start, t),
                  undo: undo && i == 0);
            }
          }, on: now.length == 1 && now.single == t),
      ]);
}

/// How many icons go in a row, for a list with nothing left over where it can.
int flowColumns(int n) => n <= 4 ? n : n <= 10 ? (n / 2).ceil() : n % 7 == 0 ? 7 : 6;

/// What Shift with the arrow keys goes through for [blocks]: left and right,
/// then up and down. Null when there is nothing of the kind to change.
({FlowChoices? across, FlowChoices down})? lookChoices(
    BuildContext context, AppState app, List<Block> blocks,
    {bool undo = true}) {
  if (blocks.isEmpty) return null;
  final l = L.of(context);
  if (blocks.length == 1 && blocks.single.type == BlockType.chart) {
    final all = chartChoices(context, app, blocks.single, undo: undo);
    return (across: all.first, down: all.last);
  }
  if (!blocks.every((b) => b.type.isFlow)) return null;
  final all = flowChoices(context, app, blocks, undo: undo);
  final colours = all.last;
  // Without the last, which opens a window.
  final down = FlowChoices(colours.id, colours.label,
      colours.items.sublist(0, colours.items.length - 1));
  if (const {'shape', 'scale'}.contains(all.first.id)) return (across: all.first, down: down);
  if (blocks.any((b) => b.type == BlockType.shape)) {
    return (across: null, down: down);
  }
  final kind = _kindOf(app, blocks), sorts = arrowSortsFor(kind);
  if (!identical(sorts, arrowSortsFor(null))) {
    final ends = _ends(l, app, blocks, (of) => [
          for (final b in of)
            if (app.blockById(b.id) case final now?) now
        ], undo);
    // What it can say, without turning it round; and where the line says
    // nothing, that.
    final lines = all.where((c) => c.id == 'line').firstOrNull;
    return (
      across: sorts.length > 1
          ? FlowChoices('style', ends.label, ends.items.sublist(0, sorts.length))
          : lines,
      down: down
    );
  }
  final styles = {for (final b in blocks) ArrowStyle.of(ArrowLook.of(b))};
  return (
    across: FlowChoices('style', l.flowLine, [
      for (final s in ArrowStyle.values)
          FlowChoice(
              switch (s) {
                ArrowStyle.plain => l.flowHeadsNone,
                ArrowStyle.both => l.flowHeadsBoth,
                _ => flowLineName(l, s.line),
              },
              FlowLineIcon(s.line, ends: s.ends),
              () => app.setFlowLook([
                    for (final b in blocks)
                      if (app.blockById(b.id) case final now?) now
                  ], s.content, undo: undo),
              on: styles.length == 1 && styles.single == s),
    ]),
    down: down
  );
}

/// What can be chosen for a chart: the kinds its numbers can be drawn as, and
/// the colour they start with.
/// [part] is the one the colours are for, when it is not all of it.
List<FlowChoices> chartChoices(BuildContext context, AppState app, Block chart,
    {bool undo = true, String? part}) {
  final l = L.of(context);
  final fits = chartsFor(TableData.from(chart.content).cells);
  final kind = ChartKind.of(chart.content['kind']);
  final all = fits.isEmpty
      ? ChartKind.values
      : [...fits, if (!fits.contains(kind)) kind];
  void change(void Function(Block) by) {
    if (app.blockById(chart.id) case final now?) by(now);
  }

  return [
    FlowChoices('kind', l.chartKind, [
      for (final k in all)
        FlowChoice(
            diagramNames(l, k).$1,
            FittedBox(child: DiagramPicture(k)),
            () => change((b) => app.setChartKind(b, k, undo: undo)),
            on: k == kind),
    ]),
    FlowChoices('color', l.navColour, columns: 4, [
      for (final t in kChartColours)
        FlowChoice(colourName(l, t), _Swatch(sectionColorIn(context, t)),
            () => change((b) => app.setChartColour(b, t, part: part, undo: undo)),
            on: part == null
                ? chartColours(chart.content['color']).first == t
                : partColours(chart.content)[part] == t),
    ]),
  ];
}

String flowLineName(L l, FlowLine v) => switch (v) {
      FlowLine.solid => l.flowLineSolid,
      FlowLine.thick => l.flowLineThick,
      FlowLine.dashed => l.flowLineDashed,
      FlowLine.dotted => l.flowLineDotted,
    };

/// A short piece of a line as it is drawn, with [ends] an arrow of it.
class FlowLineIcon extends StatelessWidget {
  const FlowLineIcon(this.line, {super.key, this.ends});
  final FlowLine line;
  final FlowTips? ends;

  @override
  Widget build(BuildContext context) {
    final look = ArrowLook.of(
        Block(type: BlockType.connector, x: 0, y: 0, content: {...line.content}));
    // Room for what both ends can say, drawn a little smaller for it.
    final size = Size(ends == null ? 28 : 46, 22), y = size.height / 2;
    final picture = CustomPaint(
      size: size,
      painter: FlowArrowPainter([
        (
          path: flowRoute(FlowSpot.at(Offset(1, y)),
              FlowSpot.at(Offset(size.width - 1, y)), FlowRoute.straight),
          tips: ends == null
              ? const FlowTips(FlowTip.none, FlowTip.none)
              : FlowTips(ends!.start, ends!.end, 7),
          dash: look.dash == null
              ? null
              : line == FlowLine.dotted
                  ? (.6, 5)
                  : (5, 4.5),
          color: IconTheme.of(context).color ?? context.surfaces.textPrimary,
          under: context.surfaces.raised,
          width: line == FlowLine.thick ? 4.2 : 2.2,
          radius: null,
          halo: null,
        )
      ]),
    );
    return ends == null
        ? picture
        : SizedBox(width: 36, height: 22, child: FittedBox(child: picture));
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch(this.hue);
  final Color? hue;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: hue == null ? s.canvas : flowFill(hue!, s.canvas),
        border: Border.all(color: hue ?? s.textSecondary, width: 1.8),
        borderRadius: OnoteRadius.smAll,
      ),
    );
  }
}

/// The raised ground the bar and its lists stand on.
class FlowPanel extends StatelessWidget {
  const FlowPanel({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Material(
        elevation: 2,
        color: context.surfaces.raised,
        shape: RoundedRectangleBorder(
          borderRadius: OnoteRadius.lgAll,
          side: BorderSide(color: context.surfaces.border),
        ),
        child: Padding(padding: const EdgeInsets.all(3), child: child),
      );
}

/// One icon, 42 by 38. [caret] says a list opens under it.
class FlowChoiceButton extends StatelessWidget {
  const FlowChoiceButton(
      {super.key,
      required this.label,
      required this.icon,
      required this.onPressed,
      this.on = false,
      this.caret = false,
      this.keys,
      this.focusable = false});
  final String label;

  /// The keys that do the same, said with its name.
  final String? keys;
  final Widget icon;
  final VoidCallback onPressed;
  final bool on, caret;

  /// In a menu the arrow keys walk the icons. Beside the shape they must not
  /// take the keyboard from the words being typed in it.
  final bool focusable;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = on ? scheme.primary : context.surfaces.textPrimary;
    return Tooltip(
      message: keys == null ? label : '$label  $keys',
      child: Semantics(
        button: true,
        selected: on,
        label: label,
        excludeSemantics: true,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          canRequestFocus: focusable,
          borderRadius: OnoteRadius.mdAll,
          onTap: onPressed,
          child: Container(
            constraints: const BoxConstraints(minWidth: kFlowChoiceWidth),
            height: kFlowChoiceHeight,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: on ? scheme.primary.withValues(alpha: .13) : null,
              borderRadius: OnoteRadius.mdAll,
            ),
            child: IconTheme(
              data: IconThemeData(size: 24, color: color),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  icon,
                  if (caret) Icon(Icons.arrow_drop_down, size: OnoteIcon.sm, color: color),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// [of]'s icons in rows, as the bar's lists and the menu show them.
class FlowChoiceGrid extends StatelessWidget {
  const FlowChoiceGrid(this.of,
      {super.key, this.onPicked, this.columns, this.focusable = false});
  final FlowChoices of;
  final int? columns;
  final bool focusable;

  /// Told before the choice is carried out, so what shows it can close.
  final VoidCallback? onPicked;

  @override
  Widget build(BuildContext context) {
    final n = columns ?? of.columns;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < of.items.length; i += n)
        Row(mainAxisSize: MainAxisSize.min, children: [
          for (final c in of.items.skip(i).take(n))
            FlowChoiceButton(
              label: c.label,
              icon: c.icon,
              on: c.on,
              focusable: focusable,
              onPressed: () {
                onPicked?.call();
                c.pick();
              },
            ),
          // A short last row still lines up with the ones above it.
          for (var j = of.items.length - i; j < n; j++)
            const SizedBox(width: kFlowChoiceWidth),
        ]),
    ]);
  }
}

/// The bar beside the chosen shapes and arrows. [actions] are the canvas's
/// own, for anything chosen: group, delete.
class FlowBar extends StatefulWidget {
  const FlowBar(
      {super.key,
      required this.app,
      required this.blocks,
      required this.actions,
      this.up = false});
  final AppState app;
  final List<Block> blocks;
  final List<(IconData, String, VoidCallback)> actions;

  /// Whether its lists open over it rather than under, and the room they need
  /// there.
  final bool up;
  static const double kListRoom = 3 * kFlowChoiceHeight + 14;

  /// How wide the bar for [blocks] is, so the canvas can keep it in view.
  static double widthFor(AppState app, List<Block> blocks, int actions) {
    final shapes = blocks.where((b) => b.type == BlockType.shape);
    final kind = shapes.isEmpty ? _kindOf(app, blocks) : null;
    final lists = shapes.isEmpty
        ? 2 +
            (_hasEnds(app, blocks) ? 1 : 0) +
            (kind == DiagramKind.database ? 2 : 0) +
            (arrowSortsFor(kind).first.dash == null ? 1 : 0)
        : partsForAll(shapes).isEmpty && _scaleOf(app, blocks) == null
            ? 1
            : 2;
    return 8 +
      lists * _kListWidth +
      9 +
      actions * kFlowChoiceWidth;
  }

  @override
  State<FlowBar> createState() => _FlowBarState();
}

class _FlowBarState extends State<FlowBar> {
  /// Which list is open, by [FlowChoices.id].
  String? _open;

  @override
  void didUpdateWidget(FlowBar old) {
    super.didUpdateWidget(old);
    // Another thing chosen: its bar starts closed.
    if (old.blocks.map((b) => b.id).join() !=
        widget.blocks.map((b) => b.id).join()) {
      _open = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final choices = flowChoices(context, widget.app, widget.blocks);
    final up = widget.up;
    final list = [
      for (final (i, c) in choices.indexed)
        if (c.id == _open)
          Padding(
            padding: EdgeInsets.only(
                top: up ? 0 : 6, bottom: up ? 6 : 0, left: i * _kListWidth),
            child: FlowPanel(
                child: FlowChoiceGrid(c,
                    onPicked: () => setState(() => _open = null))),
          ),
    ];
    return TapRegion(
      onTapOutside: _open == null ? null : (_) => setState(() => _open = null),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (up) ...list,
          FlowPanel(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final c in choices)
                SizedBox(
                  width: _kListWidth,
                  child: FlowChoiceButton(
                    label: c.label,
                    icon: c.shown ?? c.now.icon,
                    caret: true,
                    on: _open == c.id,
                    onPressed: () => setState(
                        () => _open = _open == c.id ? null : c.id),
                  ),
                ),
              Container(
                  width: 1,
                  height: 24,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: context.surfaces.border),
              for (final (icon, tip, act) in widget.actions)
                FlowChoiceButton(
                    label: tip, icon: Icon(icon, size: 22), onPressed: act),
            ]),
          ),
          if (!up) ...list,
        ],
      ),
    );
  }
}

/// The same choices as rows of a right-click menu.
class FlowMenuEntry extends PopupMenuEntry<String> {
  const FlowMenuEntry(this.choices, {super.key});
  final List<FlowChoices> choices;

  @override
  double get height => choices.length * kFlowChoiceHeight * 2;

  @override
  bool represents(String? value) => false;

  @override
  State<FlowMenuEntry> createState() => _FlowMenuEntryState();
}

class _FlowMenuEntryState extends State<FlowMenuEntry> {
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (i, c) in widget.choices.indexed) ...[
              if (i > 0) const SizedBox(height: 6),
              FlowChoiceGrid(c,
                  columns: 6,
                  focusable: true,
                  onPicked: () => Navigator.of(context).pop()),
            ],
          ],
        ),
      );
}
