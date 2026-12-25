/// The picture of a diagram that goes back to an AI helper, so that it can see
/// what it made.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show debugPrint;

import '../export/diagram_drawing.dart';
import '../model/models.dart';
import '../state/app_state.dart';

/// No longer on a side than AI helpers look at: more would only be made smaller.
const double _kSide = 1500;

/// Some helpers refuse an answer over 1 MB, and as text a picture is a third
/// bigger.
const int kDiagramImageBytes = 700 * 1024;

/// [of], from a page of the notebook [nb], as a PNG. Null when there is nothing
/// to draw or it could not be drawn: the picture is extra, so it never makes a
/// change that was made look like one that failed.
Future<Uint8List?> diagramImage(
    AppState app, String nb, List<Block> of) async {
  try {
    return await _draw(app, nb, of).timeout(const Duration(seconds: 20));
  } catch (e) {
    debugPrint('[openote/mcp] no picture: $e');
    return null;
  }
}

Future<Uint8List?> _draw(AppState app, String nb, List<Block> of) async {
  final d = await diagramDrawing(app, of, app.strings,
      blob: nb == app.notebookId ? null : (hash) => app.blobOf(nb, hash));
  if (d == null) return null;
  var sharp = math.min(
      2.0, _kSide / math.max(1, math.max(d.size.width, d.size.height)));
  for (var tries = 0; tries < 6; tries++) {
    final png = await drawingToPng(d, sharp: sharp);
    if (png == null) return null;
    if (png.length <= kDiagramImageBytes) return Uint8List.fromList(png);
    sharp *= .7;
  }
  return null;
}
