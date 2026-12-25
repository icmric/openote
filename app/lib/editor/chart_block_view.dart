/// A chart on the page: its numbers, drawn. While it is being edited, the
/// numbers themselves are under it.
library;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/material.dart';

import '../canvas/drawing_view.dart';
import '../core/pen_buttons.dart' show PenButtons;
import '../l10n/formats.dart' show daysIn, decimalsIn;
import '../l10n/l10n.dart';
import '../model/chart.dart';
import '../model/chart_drawing.dart';
import '../model/drawing.dart';
import '../model/inline_atom.dart' show TableData;
import '../model/models.dart';
import '../state/app_state.dart';
import '../state/chart_ops.dart';
import '../theme/tokens.dart';
import '../ui/context_menus.dart' show showBlockMenu;
import '../ui/diagram_picker.dart' show diagramNames;
import 'inline_table.dart';

/// [b] drawn at [size], its numbers written the way the reader's language
/// writes them. [keep] is the scale to stay with, while a part is being pulled.
Drawing chartDrawing(Block b, Size size, L l,
    {List<List<double>> keep = const []}) {
  final titles = axisTitles(b.content, chartData(b));
  return drawChart(
      ChartKind.of(b.content['kind']), TableData.from(b.content).cells, size,
      title: '${b.content['title'] ?? ''}',
      color: chartColours(b.content['color']).first,
      across: titles.across,
      up: titles.up,
      own: partColours(b.content),
      keep: keep,
      measure: measureWords,
      format: decimalsIn(l),
      day: daysIn(l));
}

class ChartBlockView extends StatefulWidget {
  const ChartBlockView(
      {super.key, required this.block, this.app, this.dark = false});
  final Block block;

  /// Null where a chart can only be looked at.
  final AppState? app;
  final bool dark;

  @override
  State<ChartBlockView> createState() => _ChartBlockViewState();
}

class _ChartBlockViewState extends State<ChartBlockView> {
  Object? _key;
  Drawing? _drawn;

  /// What is being pulled: which grip, as it was when it was taken hold of, how
  /// far, and the scale it had then.
  ({int n, Grip grip, List<List<double>> scale})? _held;
  Offset _by = Offset.zero;
  bool _undoKept = false;

  void _pull(Offset by) {
    final held = _held, b = widget.app?.blockById(widget.block.id);
    if (held == null || b == null) return;
    _by += by;
    final to = held.grip.pull(_by);
    final was = '${b.content['cells']}';
    widget.app!.setChartCells(b, to, undo: !_undoKept);
    _undoKept |= '${b.content['cells']}' != was;
  }

  void _letGo() => setState(() => _held = null);

  Drawing _draw(Size size, L l) {
    final c = widget.block.content;
    // Worked out again only when something in it changed: every keystroke on
    // the page comes by here.
    final key = (c['kind'], c['title'], c['color'], '${c['cells']}', size, l.localeName,
        '${c['xTitle']}\n${c['yTitle']}\n${c['colors']}', _held?.scale);
    if (key != _key) {
      _key = key;
      _drawn = chartDrawing(widget.block, size, l, keep: _held?.scale ?? const []);
    }
    return _drawn!;
  }

  /// [d] with what can be done to it: its numbers pulled, while it is the one
  /// chosen, and a part's own colour on a right click.
  Widget _touched(Drawing d) {
    final app = widget.app, b = widget.block;
    if (app == null) return DrawingView(d);
    final held = _held;
    final on = held != null && held.n < d.grips.length ? d.grips[held.n].at : null;
    final chosen = app.selectedIds.length == 1 &&
        app.selectedIds.contains(b.id) &&
        !b.locked;
    return GestureDetector(
      onSecondaryTapUp: PenButtons.suppressesMenu(app.penButton)
          ? null
          : (e) => showBlockMenu(context, app, b, e.globalPosition,
              part: d.parts
                  .where((p) => p.area.contains(e.localPosition))
                  .lastOrNull
                  ?.name),
      child: Stack(clipBehavior: Clip.none, children: [
        Positioned.fill(child: DrawingView(d, at: on)),
        if (chosen && d.grips.length <= _kMostGrips)
          for (final (i, g) in d.grips.indexed)
            Positioned.fromRect(
              key: ValueKey(i),
              rect: g.area,
              child: _GripView(
                way: g.way,
                dot: g.dot,
                at: g.at - g.area.topLeft,
                held: held?.n == i,
                onStart: () => setState(() {
                  _held = (n: i, grip: g, scale: d.scale);
                  _by = Offset.zero;
                  _undoKept = false;
                }),
                onPull: _pull,
                onEnd: _letGo,
              ),
            ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context), b = widget.block, app = widget.app;
    final chart = LayoutBuilder(builder: (context, room) {
      final d = _draw(room.biggest, l);
      return d.marks.isEmpty
          ? Center(
              child: Text(l.chartNothing,
                  style: TextStyle(color: context.surfaces.textSecondary)))
          : _touched(d);
    });
    if (app == null || app.editingBlockId != b.id) return chart;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: b.h ?? kChartSize.height, child: chart),
        _Numbers(
            key: ValueKey(b.id), id: b.id, app: app, dark: widget.dark),
      ],
    );
  }
}

/// More than this are too close together to take hold of one.
const _kMostGrips = 80;

/// A dot on the end of a bar, or on a point, to take hold of it by.
class _GripView extends StatefulWidget {
  const _GripView(
      {required this.way,
      required this.dot,
      required this.at,
      required this.held,
      required this.onStart,
      required this.onPull,
      required this.onEnd});
  final GripWay way;
  final Offset at;
  final bool dot, held;
  final VoidCallback onStart, onEnd;
  final ValueChanged<Offset> onPull;

  @override
  State<_GripView> createState() => _GripViewState();
}

class _GripViewState extends State<_GripView> {
  bool _over = false;

  @override
  Widget build(BuildContext context) {
    final lit = _over || widget.held;
    final r = lit ? 6.0 : 4.0;
    return MouseRegion(
      cursor: switch (widget.way) {
        GripWay.up => SystemMouseCursors.resizeUpDown,
        GripWay.along => SystemMouseCursors.resizeLeftRight,
        GripWay.any => SystemMouseCursors.move,
      },
      opaque: false,
      onEnter: (_) => setState(() => _over = true),
      onExit: (_) => setState(() => _over = false),
      child: GestureDetector(
        // Taken from where it was pressed, not from where it was noticed that
        // it is a pull: the number is where the pointer is.
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (_) => widget.onStart(),
        onPanUpdate: (e) => widget.onPull(e.delta),
        onPanEnd: (_) => widget.onEnd(),
        onPanCancel: widget.held ? widget.onEnd : null,
        behavior: HitTestBehavior.opaque,
        child: Stack(clipBehavior: Clip.none, children: [
          if (widget.dot) Positioned(
            left: widget.at.dx - r,
            top: widget.at.dy - r,
            width: 2 * r,
            height: 2 * r,
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.surfaces.canvas,
                border: Border.all(
                    color: Theme.of(context).colorScheme.primary, width: 1.6),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

/// A chart's title and numbers, to be typed over.
class _Numbers extends StatefulWidget {
  const _Numbers(
      {super.key, required this.id, required this.app, required this.dark});
  final String id;
  final bool dark;
  final AppState app;

  @override
  State<_Numbers> createState() => _NumbersState();
}

class _NumbersState extends State<_Numbers> {
  AppState get app => widget.app;

  /// The chart as the page holds it now: an undo or a pull replaces it.
  Block? get _live => app.blockById(widget.id);

  /// What can be written on it, by where it is kept: the title, and along each
  /// axis.
  late final _titles = {
    for (final k in const ['title', 'yTitle', 'xTitle'])
      k: TextEditingController(text: '${_live?.content[k] ?? ''}')
  };

  /// Which of them has had its step of undo.
  String? _undoKept;
  bool _placed = false;

  @override
  void initState() {
    super.initState();
    app.addListener(_changed);
  }

  /// An undo, or another device, changed the title.
  void _changed() {
    for (final MapEntry(key: k, value: field) in _titles.entries) {
      final now = '${_live?.content[k] ?? ''}';
      if (now.trim() == field.text.trim()) continue;
      field.text = now;
      _undoKept = null;
    }
  }

  @override
  void dispose() {
    app.removeListener(_changed);
    for (final t in _titles.values) {
      t.dispose();
    }
    super.dispose();
  }

  void _write(void Function(Map<String, dynamic>) by, {required bool undo}) {
    final b = _live;
    if (b == null) return;
    if (undo) app.pushUndo();
    by(b.content);
    b.updatedAt = nowMs();
    app.markDirty();
  }

  Widget _field(String key, String hint, {IconData? icon}) => TextField(
        key: ValueKey('chart-$key'),
        controller: _titles[key],
        decoration: InputDecoration(
          isDense: true,
          hintText: hint,
          prefixIcon: icon == null ? null : Icon(icon, size: OnoteIcon.sm),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 30, minHeight: 0),
        ),
        onChanged: (t) {
          _write((c) => t.trim().isEmpty ? c.remove(key) : c[key] = t.trim(),
              undo: _undoKept != key);
          _undoKept = key;
        },
      );

  @override
  Widget build(BuildContext context) {
    final l = L.of(context), s = context.surfaces;
    // What the table says is there already.
    final c = _live?.content ?? const <String, dynamic>{};
    final auto = axisTitles(
        {...c}..remove('xTitle')..remove('yTitle'),
        ChartData.of(TableData.from(c).cells));
    return Container(
      decoration:
          BoxDecoration(border: Border(top: BorderSide(color: s.border))),
      padding: const EdgeInsets.all(8),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            _field('title', l.chartTitle),
            if (hasAxes(ChartKind.of(_live?.content['kind']))) ...[
              const SizedBox(height: 6),
              Row(children: [
                Expanded(
                    child: _field('yTitle', auto.up.isEmpty ? l.chartAxisUp : auto.up,
                         icon: Icons.swap_vert)),
                const SizedBox(width: 6),
                Expanded(
                    child: _field('xTitle',
                        auto.across.isEmpty ? l.chartAxisAcross : auto.across,
                         icon: Icons.swap_horiz)),
              ]),
            ],
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, room) => InlineTable(
                binding: TableBinding(
                  read: () => TableData.from(_live?.content ?? const {}),
                  write: (next, {required pushUndo}) => _write((c) {
                    carryColours(c, TableData.from(c).cells, next.cells);
                    c.addAll(next.toContent());
                    if (next.colWidths.isEmpty) c.remove('colWidths');
                  }, undo: pushUndo),
                  undo: app.undo,
                  redo: app.redo,
                ),
                editable: true,
                style: const TextStyle(fontSize: 13),
                dark: widget.dark,
                revision: app,
                maxWidth: room.maxWidth,
                takeInitialCell: () {
                  if (_placed) return null;
                  _placed = true;
                  return (row: 0, col: 0);
                },
              ),
            ),
          ]),
    );
  }
}

/// What a screen reader says for a chart: its kind, then its title, or its
/// first few names and numbers.
String chartLabel(L l, Block b) {
  final title = '${b.content['title'] ?? ''}'.trim();
  final d = chartData(b), kind = ChartKind.of(b.content['kind']);
  final format = decimalsIn(l);
  return l.a11yChart(
      title.isNotEmpty
          ? title
          : kind == ChartKind.gantt
              ? [
                  for (final t in tasksIn(TableData.from(b.content).cells).tasks.take(12))
                    t.name
                ].join(', ')
              : [
              for (var i = 0; i < d.rows && i < 12; i++)
                [
                  d.labels[i],
                  for (final s in d.series)
                    if (s.values[i] case final v?)
                      '${d.before}${format(v)}${d.after}'
                ].join(' ')
            ].join(', '),
      diagramNames(l, kind).$1);
}
