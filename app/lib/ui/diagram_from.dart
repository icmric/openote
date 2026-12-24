/// Turning something already on the page into a diagram: the Diagram row on
/// the right-click menu, and what it does.
///
/// The menu asks only [tableFits] or [wordsFit], which look at a little of
/// what was clicked. What there is to choose from is worked out after the row
/// is pressed.
library;

import 'package:flutter/rendering.dart' show HitTestResult, RenderMetaData;
import 'package:flutter/widgets.dart';

import '../model/chart.dart';
import '../model/diagram_kinds.dart';
import '../model/diagram_plan.dart';
import '../model/inline_atom.dart' show InlineAtom, TableData;
import '../model/models.dart';
import '../model/outline.dart';
import '../state/app_state.dart';
import '../state/chart_ops.dart';
import '../state/flowchart_ops.dart';
import 'diagram_picker.dart';

/// Whether anything can be drawn from a table of [cells].
bool tableFits(List<List<String>> cells) => chartsFor([
      for (final r in cells.take(50)) r.take(8).toList(),
    ]).isNotEmpty;

/// Whether anything can be drawn from the writing [text].
bool wordsFit(String text) =>
    text.length < 20000 &&
    text.trim().contains('\n') &&
    (cellsInText(text) != null || outlineIn(text) != null);

/// What Diagram on the right-click menu of [b] would draw, clicked at [at]
/// while the box is only being read. Null when nothing fits, and no row is
/// shown.
Future<void> Function(BuildContext)? diagramForBox(
    BuildContext context, AppState app, Block b, Offset at) {
  Map<String, dynamic>? table;
  String? atom;
  if (b.type == BlockType.table) {
    table = b.content;
  } else if (b.type == BlockType.text) {
    final hit = HitTestResult();
    WidgetsBinding.instance
        .hitTestInView(hit, at, View.of(context).viewId);
    for (final e in hit.path) {
      if (e.target case RenderMetaData(metaData: (table: final String id))) {
        atom = id;
        table = InlineAtom.allIn(b.content)[id]?.content;
        break;
      }
    }
  }
  if (table != null) {
    final cells = TableData.from(table).cells;
    return tableFits(cells)
        ? (context) =>
            diagramFromTable(context, app, (block: b.id, atom: atom), cells)
        : null;
  }
  final text = b.type == BlockType.text ? '${b.content['text'] ?? ''}' : '';
  return wordsFit(text)
      ? (context) => diagramFromWords(context, app, b.id, text)
      : null;
}

/// Pick a chart for the table at [place] and put it beside its box, following
/// the table.
Future<void> diagramFromTable(BuildContext context, AppState app,
    TablePlace place, List<List<String>> cells) async {
  final page = app.openKey;
  final kind = await showDiagramPicker(context, only: chartsFor(cells));
  if (kind is! ChartKind || !app.stillOpen(page)) return;
  app.insertChart(kind, cells, app.besideBlock(place.block), from: place);
}

/// Pick a diagram for the writing [text] in [block] and put it beside that.
Future<void> diagramFromWords(
    BuildContext context, AppState app, String block, String text) async {
  final page = app.openKey;
  final cells = cellsInText(text), list = outlineIn(text);
  final kind = await showDiagramPicker(context, only: [
    if (cells != null) ...chartsFor(cells),
    if (list != null) ...DiagramPlan.kindsFor(list),
  ]);
  if (kind == null || !app.stillOpen(page)) return;
  final at = app.besideBlock(block);
  switch (kind) {
    case ChartKind():
      app.insertChart(kind, cells!, at);
    case DiagramKind():
      app.insertPlan(DiagramPlan.fromOutline(kind, list!), at);
  }
}

/// Draw the numbers of [chart] another way.
Future<void> changeChartKind(
    BuildContext context, AppState app, Block chart) async {
  final page = app.openKey;
  final fits = chartsFor(TableData.from(chart.content).cells);
  final kind = await showDiagramPicker(context,
      only: fits.isEmpty ? ChartKind.values : fits);
  // Another device's change replaces the box while the window is open.
  final now = app.stillOpen(page) ? app.blockById(chart.id) : null;
  if (kind is ChartKind && now != null) app.setChartKind(now, kind);
}
