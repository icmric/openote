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
import '../model/chart.dart';
import '../model/flow_look.dart';
import '../model/flow_parts.dart';
import '../model/flowchart.dart';
import '../model/inline_atom.dart' show TableData;
import '../model/models.dart';
import '../state/app_state.dart';
import '../state/chart_ops.dart';
import '../state/flowchart_ops.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'color_picker.dart';
import 'diagram_picker.dart' show DiagramPicture, diagramNames;
import 'line_icons.dart';
import 'notebook_details.dart' show colourName;

const double kFlowChoiceWidth = 42, kFlowChoiceHeight = 38;

/// One of the bar's lists, with the arrow that says there is one.
const double _kListWidth = 58;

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
  const FlowChoices(this.id, this.label, this.items, {this.columns = 1});
  final String id;
  final String label;
  final List<FlowChoice> items;
  final int columns;

  /// What the bar's button shows: the choice in force.
  FlowChoice get now => items.where((i) => i.on).firstOrNull ?? items.first;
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
    ] else ...[
      arrow('route', l.flowRoute, (b) => FlowRoute.of(b.content['route']), [
        (FlowRoute.elbow, null, l.flowRouteElbow, LineGlyph.routeElbow),
        (FlowRoute.straight, 'straight', l.flowRouteStraight,
          LineGlyph.routeStraight),
        (FlowRoute.curve, 'curve', l.flowRouteCurve, LineGlyph.routeCurve),
      ]),
      arrow('heads', l.flowHeads, (b) => FlowHeads.of(b.content['heads']), [
        (FlowHeads.end, null, l.flowHeadsEnd, LineGlyph.headEnd),
        (FlowHeads.both, 'both', l.flowHeadsBoth, LineGlyph.headBoth),
        (FlowHeads.none, 'none', l.flowHeadsNone, LineGlyph.lineSolid),
        (FlowHeads.many, 'many', l.flowHeadsMany, LineGlyph.headMany),
      ]),
      FlowChoices('line', l.flowLine, [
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
  if (all.first.id == 'shape') return (across: all.first, down: down);
  if (blocks.any((b) => b.type == BlockType.shape)) {
    return (across: null, down: down);
  }
  final styles = {for (final b in blocks) ArrowStyle.of(ArrowLook.of(b))};
  bool table(String? id) {
    final b = app.blockById(id ?? '');
    return b != null && FlowShape.ofBlock(b) == FlowShape.entity;
  }

  final data = blocks.any((c) => table(flowFrom(c).id) || table(flowTo(c).id));
  return (
    across: FlowChoices('style', l.flowLine, [
      for (final s in ArrowStyle.values)
        if (data || !s.forData)
          FlowChoice(
              switch (s) {
                ArrowStyle.plain => l.flowHeadsNone,
                ArrowStyle.both => l.flowHeadsBoth,
                ArrowStyle.one => l.flowHeadsOne,
                ArrowStyle.many => l.flowHeadsMany,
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
    final size = Size(ends == null ? 28 : 34, 22), y = size.height / 2;
    return CustomPaint(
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
  static double widthFor(List<Block> blocks, int actions) {
    final shapes = blocks.where((b) => b.type == BlockType.shape);
    final lists = shapes.isEmpty
        ? 4
        : partsForAll(shapes).isEmpty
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
                    icon: c.now.icon,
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
