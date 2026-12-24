/// Charts on the page: making one, keeping it the same as the table it
/// follows, and letting it go its own way.
library;

import 'dart:math' as math;
import 'dart:convert';
import 'dart:ui';

import '../model/chart.dart';
import '../model/inline_atom.dart';
import '../model/models.dart';
import 'app_state.dart';

/// The size a chart arrives at.
const Size kChartSize = Size(400, 280);

/// Where a table is: a box of its own, or inside the box [block] as [atom].
typedef TablePlace = ({String block, String? atom});

Block chartBlock(ChartKind kind, List<List<String>> cells, Offset at) => Block(
        type: BlockType.chart,
        x: at.dx,
        y: at.dy,
        // A plan of work has a line for each piece of it.
        w: kind == ChartKind.gantt ? 520 : kChartSize.width,
        h: kind == ChartKind.gantt
            ? math.max(kChartSize.height, math.min(cells.length, 60) * 26 + 60)
            : kChartSize.height,
        content: {
          'kind': kind.name,
          'cells': [for (final r in cells) [...r]],
        });

extension ChartOps on AppState {
  /// A new chart of [cells] at [at]. With [from] it follows that table, for as
  /// long as the table is on the page.
  Block insertChart(ChartKind kind, List<List<String>> cells, Offset at,
      {TablePlace? from}) {
    final b = addBlock(chartBlock(kind, cells, at)
      ..content.addAll({
        if (from != null) 'table': from.block,
        if (from?.atom != null) 'atom': from!.atom,
      }));
    select(b.id);
    return b;
  }

  /// Beside the box [id]: to its right.
  Offset besideBlock(String id) {
    final b = blockById(id);
    return b == null
        ? canvas.screenToPage(canvas.viewport.center(Offset.zero))
        : Offset(b.x + b.w + 32, b.y);
  }

  /// The box holding the table [chart] follows, and the table. Null when it
  /// follows none, or the table is gone.
  (Block, Map<String, dynamic>)? tableOf(Block chart) {
    final id = chart.content['table'], atom = chart.content['atom'];
    if (id is! String) return null;
    final box = blockById(id);
    if (box != null) {
      if (box.type == BlockType.table) return (box, box.content);
      if (_tableIn(box, atom) case final t?) return (box, t);
    }
    if (atom is! String) return null;
    // Cut from the box it was in, and pasted into another.
    for (final b in blocks) {
      if (_tableIn(b, atom) case final t?) return (b, t);
    }
    return null;
  }

  /// The table [atom] in [b]. With no name for it, the only one there: a table
  /// that was a box of its own when the chart was made, and is now in one.
  static Map<String, dynamic>? _tableIn(Block b, Object? atom) {
    if (b.type != BlockType.text || b.content['atoms'] is! Map) return null;
    final all = InlineAtom.allIn(b.content);
    if (atom is String) {
      final a = all[atom];
      return a?.type == 'table' ? a!.content : null;
    }
    final tables = [for (final a in all.values) if (a.type == 'table') a];
    return tables.length == 1 ? tables.single.content : null;
  }

  /// Bring every chart level with the table it follows. Called for each edit,
  /// so it does nothing at all on a page with no such chart.
  void followTables() {
    for (final c in blocks) {
      if (c.type != BlockType.chart || c.content['table'] == null) continue;
      final from = tableOf(c);
      if (from == null) continue;
      final cells = TableData.from(from.$2).cells;
      if (jsonEncode(cells) == jsonEncode(c.content['cells'])) continue;
      c
        ..content['cells'] = [for (final r in cells) [...r]]
        ..updatedAt = nowMs();
    }
  }

  void _change(Block chart, void Function(Map<String, dynamic>) by,
      {bool undo = true}) {
    if (undo) pushUndo();
    by(chart.content);
    updateBlock(chart);
  }

  void setChartKind(Block chart, ChartKind kind, {bool undo = true}) =>
      _change(chart, (c) => c['kind'] = kind.name, undo: undo);

  /// The colour its first numbers are drawn in. The others follow on.
  void setChartColour(Block chart, String color, {bool undo = true}) =>
      _change(chart, (c) {
        color == kChartColours.first ? c.remove('color') : c['color'] = color;
      }, undo: undo);

  /// From now on [chart] is what it is, whatever happens to the table.
  void separateChart(Block chart) => _change(
      chart,
      (c) => c
        ..remove('table')
        ..remove('atom'));

  void goToTable(Block chart) {
    final box = tableOf(chart)?.$1;
    if (box == null) return;
    select(box.id);
    canvas.centerOn(blockRect(box).center);
  }
}
