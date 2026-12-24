/// A chart on the page: its numbers, drawn. While it is being edited, the
/// numbers themselves are under it.
library;

import 'package:flutter/material.dart';

import '../canvas/drawing_view.dart';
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
import '../ui/diagram_picker.dart' show diagramNames;
import 'inline_table.dart';

/// [b] drawn at [size], its numbers written the way the reader's language
/// writes them.
Drawing chartDrawing(Block b, Size size, L l) => drawChart(
    ChartKind.of(b.content['kind']), TableData.from(b.content).cells, size,
    title: '${b.content['title'] ?? ''}',
    color: chartColours(b.content['color']).first,
    measure: measureWords,
    format: decimalsIn(l),
    day: daysIn(l));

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

  Drawing _draw(Size size, L l) {
    final c = widget.block.content;
    // Worked out again only when something in it changed: every keystroke on
    // the page comes by here.
    final key = (c['kind'], c['title'], c['color'], '${c['cells']}', size, l.localeName);
    if (key != _key) {
      _key = key;
      _drawn = chartDrawing(widget.block, size, l);
    }
    return _drawn!;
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
          : DrawingView(d);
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

  late final _title =
      TextEditingController(text: '${_live?.content['title'] ?? ''}');
  bool _undoKept = false, _placed = false;

  @override
  void initState() {
    super.initState();
    app.addListener(_changed);
  }

  /// An undo, or another device, changed the title.
  void _changed() {
    final now = '${_live?.content['title'] ?? ''}';
    if (now.trim() != _title.text.trim()) {
      _title.text = now;
      _undoKept = false;
    }
  }

  @override
  void dispose() {
    app.removeListener(_changed);
    _title.dispose();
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

  @override
  Widget build(BuildContext context) {
    final l = L.of(context), s = context.surfaces;
    return Container(
      decoration:
          BoxDecoration(border: Border(top: BorderSide(color: s.border))),
      padding: const EdgeInsets.all(8),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _title,
              decoration:
                  InputDecoration(isDense: true, hintText: l.chartTitle),
              onChanged: (t) {
                _write(
                    (c) => t.trim().isEmpty
                        ? c.remove('title')
                        : c['title'] = t.trim(),
                    undo: !_undoKept);
                _undoKept = true;
              },
            ),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, room) => InlineTable(
                binding: TableBinding(
                  read: () => TableData.from(_live?.content ?? const {}),
                  write: (next, {required pushUndo}) => _write((c) {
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
