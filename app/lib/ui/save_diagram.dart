/// Save as, for a diagram: a picture, or a file another diagram app opens.
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../diagram/diagram_file.dart';
import '../diagram/drawio.dart';
import '../diagram/excalidraw.dart';
import '../diagram/json_canvas.dart';
import '../diagram/mermaid.dart';
import '../export/diagram_drawing.dart';
import '../export/drawing_svg.dart';
import '../l10n/l10n.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../state/diagram_blocks.dart' show isPlaced;
import '../state/flowchart_ops.dart';
import 'save_picture.dart';

/// What a diagram can be saved as. [label] is a name: the same in every
/// language.
enum DiagramFormat {
  png('PNG', 'png'),
  svg('SVG', 'svg'),
  drawio('draw.io', 'drawio'),
  excalidraw( // stays-english: names of apps
      'Excalidraw', 'excalidraw'),
  canvas('Obsidian', 'canvas'), // stays-english
  mermaid( // stays-english
      'Mermaid', 'mmd');

  const DiagramFormat(this.label, this.ext);
  final String label, ext;
}

/// Everything that is saved with the boxes chosen: all that is joined to them,
/// and the frames round it.
List<Block> diagramOf(AppState app) {
  final chosen = app.selectedIds;
  final ids = {
    for (final b in app.wholeDiagram(app.flowSelection)) b.id,
    for (final b in app.blocks)
      if (chosen.contains(b.id) &&
          (b.type.isFlow || b.type == BlockType.chart || b.type == BlockType.ink))
        b.id,
  };
  final in_ = [for (final b in app.blocks) if (ids.contains(b.id)) b];
  for (final f in app.blocks) {
    if (f.type != BlockType.shape || FlowShape.ofBlock(f) != FlowShape.frame) {
      continue;
    }
    final has = inFrame(f, app.blocks);
    if (ids.contains(f.id) || inFrame(f, in_).isNotEmpty) {
      ids
        ..add(f.id)
        ..addAll([
          for (final b in has)
            if (b.type.isFlow || b.type == BlockType.chart) b.id
        ]);
    }
  }
  for (final c in app.blocks) {
    if (c.type == BlockType.connector &&
        ids.contains(flowFrom(c).id) &&
        ids.contains(flowTo(c).id)) {
      ids.add(c.id);
    }
  }
  return [
    for (final b in app.blocks)
      if (ids.contains(b.id)) app.standaloneCopy(b)
  ];
}

/// The formats [of] can be saved as.
List<DiagramFormat> formatsFor(List<Block> of) => [
      for (final f in DiagramFormat.values)
        if (switch (f) {
          DiagramFormat.mermaid => _mermaid(of) != null,
          DiagramFormat.canvas => canvasHolds(of),
          _ => true,
        })
          f
    ];

String? _mermaid(List<Block> of) => of.length == 1 && of.single.type == BlockType.chart
    ? chartToMermaid(of.single)
    : of.any((b) => b.type == BlockType.chart)
        ? null
        // Where a thing is means something there, which a flowchart would lose.
        : of.any(isPlaced)
            ? sequenceToMermaid(of)
            : flowToMermaid(of);

/// [of] as a [format] file. Null when there is nothing to draw.
Future<Uint8List?> diagramAs(
    AppState app, List<Block> of, DiagramFormat format, L l) async {
  Uint8List text(String s) => Uint8List.fromList(utf8.encode(s));
  switch (format) {
    case DiagramFormat.png || DiagramFormat.svg:
      final d = await diagramDrawing(app, of, l);
      if (d == null) return null;
      final own = [for (final b in of) if (b.type != BlockType.ink) b];
      // Only when all of it would come back.
      final carried = own.length == of.length ? carriedBy(own, app.blob) : null;
      if (format == DiagramFormat.svg) {
        return text(drawingToSvg(d, carried: carried));
      }
      final png = await drawingToPng(d);
      if (png == null) return null;
      final bytes = Uint8List.fromList(png);
      return carried == null ? bytes : pngCarrying(bytes, carried);
    case DiagramFormat.mermaid:
      final t = _mermaid(of);
      return t == null ? null : text(t);
    case DiagramFormat.drawio || DiagramFormat.excalidraw || DiagramFormat.canvas:
      final pictures = <String, Uint8List>{};
      for (final b in of) {
        // What the other app has nothing like is a picture there.
        if (b.type != BlockType.chart &&
            !(b.type == BlockType.shape && flowPictureIn(b) != null)) {
          continue;
        }
        final d = await diagramDrawing(app, [b], l,
            edge: 0, page: b.type == BlockType.chart);
        final png = d == null ? null : await drawingToPng(d);
        if (png != null) pictures[b.id] = Uint8List.fromList(png);
      }
      return text(switch (format) {
        DiagramFormat.drawio => writeDrawio(of, pictures: pictures),
        DiagramFormat.canvas => writeJsonCanvas(of, pictures: pictures),
        _ => writeExcalidraw(of, pictures: pictures),
      });
  }
}

/// Save the diagram the chosen boxes are part of.
Future<void> saveDiagram(
    BuildContext context, AppState app, DiagramFormat format) async {
  final l = L.of(context);
  final bytes = await diagramAs(app, diagramOf(app), format, l);
  if (bytes == null || !context.mounted) return;
  await saveBytesAs(
      context, bytes, '${l.insertDiagram.toLowerCase()}.${format.ext}');
}
