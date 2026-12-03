import 'save_where.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:file_selector/file_selector.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../state/app_state.dart';
import 'md_common.dart';
import '../store/atomic_write.dart';

/// A photograph of the open page, fitted to its content, at 2×.
typedef PagePicture = ({Uint8List png, int width, int height});

/// Photograph the page that is open on screen: no selection chrome, fitted to
/// its content. Null when the canvas is not on screen to be photographed.
///
/// Used by the picture export, and by the vector export as its fallback for a
/// page it cannot draw (`buildPagesPdf`).
Future<PagePicture?> captureOpenPage(AppState app) async {
  if (app.pageId == null) return null;
  final ctx = app.canvasKey.currentContext;
  if (ctx == null) return null;

  // **Put the selection back afterwards.** The view was restored and the
  // selection was not, so exporting a PDF quietly threw away whatever the
  // student had picked out — they asked for a file, not to be deselected.
  final wasSelected = app.selectedIds.toList();
  app.select(null);
  final c = app.canvas;
  final oldScale = c.scale;
  final oldOffset = c.offset;
  c.fitTo(app.contentBounds().inflate(24));
  await WidgetsBinding.instance.endOfFrame;
  // The canvas can go away across that frame — the user navigates, or the
  // notebook closes — and `findRenderObject` on an unmounted element throws
  // rather than returning null. Nothing was exported at this point, so
  // abandoning quietly is the right outcome.
  ui.Image? image;
  try {
    if (!ctx.mounted) return null;
    final boundary = ctx.findRenderObject() as RenderRepaintBoundary;
    image = await boundary.toImage(pixelRatio: 2.0);
  } catch (_) {
    return null;
  } finally {
    c.jumpTo(oldScale, oldOffset); // always restore the user's view
    if (wasSelected.isNotEmpty) app.selectMany(wasSelected);
  }
  final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
  final w = image.width, h = image.height;
  image.dispose(); // release the GPU-backed capture; bytes are copied out
  if (byteData == null) return null;
  return (png: byteData.buffer.asUint8List(), width: w, height: h);
}

/// Page → PDF export as a picture: fit the view to the page content,
/// photograph the canvas at 2×, and emit a single-page PDF sized to match.
Future<String?> exportPagePdf(AppState app) async {
  if (app.pageId == null) return null;
  final page = app.nodes.firstWhere((n) => n.id == app.pageId);
  final pic = await captureOpenPage(app);
  if (pic == null) return null;

  final location = await chooseSaveLocation(
    suggestedName: '${safeFilename(page.title, fallback: 'page')}.pdf',
    acceptedTypeGroups: const [
      XTypeGroup(label: 'PDF', extensions: ['pdf'])
    ],
  );
  if (location == null) return null;

  final doc = pw.Document(title: page.title, creator: 'Openote');
  doc.addPage(pictureSheet(pic));
  await atomicWriteBytes(location.path, await doc.save());
  return finishSave(location.path);
}

/// One PDF sheet holding [pic], sized to it.
pw.Page pictureSheet(PagePicture pic, {List<pw.Widget> marks = const []}) {
  final mem = pw.MemoryImage(pic.png);
  // Points at 0.5 px/pt keeps the page dimensioned like the 2x capture.
  return pw.Page(
    pageFormat: PdfPageFormat(pic.width / 2, pic.height / 2),
    margin: pw.EdgeInsets.zero,
    build: (_) => pw.Stack(children: [
      ...marks,
      pw.Positioned.fill(child: pw.Image(mem, fit: pw.BoxFit.contain)),
    ]),
  );
}
