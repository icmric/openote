/// Vector PDF export (OPEN-7) — text as text, ink as paths.
///
/// **Why this replaces the raster capture.** Students share notes as PDFs; it is
/// the one export a classmate will actually open. The previous exporter
/// screenshotted the canvas at 2×, which meant the result was unsearchable,
/// unselectable, enormous, and blurry when zoomed — three of the four things
/// people do with a shared PDF. It also made "print revision sheets" pointless.
///
/// So every block is emitted as real PDF content:
///
/// - **text** becomes PDF text runs in the bundled Inter face, so Ctrl+F works
///   in any reader and the file is a few hundred KB rather than tens of MB;
/// - **ink** becomes stroked paths, so a diagram stays crisp at any zoom;
/// - **images** are embedded once, at their stored bytes.
///
/// **Pagination is the other half.** An Openote page is one tall canvas — a PDF
/// printout of a 40-slide deck is metres long — so the canvas is sliced into
/// sheets and every block is drawn into whichever sheets it overlaps, with the
/// clip doing the cutting. A block that straddles a boundary appears on both,
/// cut at the fold, which is what a printer does and what the reader expects.
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:flutter/material.dart' show Colors, SizedBox, TextStyle;
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:pdf/widgets.dart' as pw;

import '../markdown/md_lex.dart' show fenceEnd, openFence;
import '../model/block_metrics.dart' show kFlowFontPx, kTextBlockFontPx;
import '../canvas/flow_view.dart' show kFlowLine;
import '../model/flowchart.dart';
import '../theme/section_palette.dart' show sectionColorFor;
import '../theme/tokens.dart' show OnoteSurfaces;
import '../ui/color_picker.dart' show onoteColorFromHex;
import '../canvas/ink_painter.dart' show colorFromHex;
import '../editor/code_highlight.dart' show highlightCode;
import '../editor/code_languages.dart' show languageFor;
import '../core/picture_bytes.dart' show looksLikeSvg;
import '../math/latex_compat.dart';
import '../l10n/planner_words.dart' show clockIn, dayFullYearIn;
import '../media/pdf_pages.dart';
import '../math/graph_plot.dart';
import '../math/substitute.dart';
import '../canvas/drawing_view.dart';
import '../editor/chart_block_view.dart' show chartDrawing;
import '../model/drawing.dart';
import '../model/models.dart';
import '../model/inline_atom.dart';
import '../state/app_state.dart';
import 'md_common.dart';
import 'widget_raster.dart';

/// A picture for the PDF, raster or vector.
///
/// An SVG blob used to reach `pw.MemoryImage`, fail to decode and be caught by
/// the guard around it — the words survived and the drawing silently did not.
/// `pw.SvgImage` draws it as vector, which is the whole point of having it on
/// the page: it stays sharp at any zoom and in print.
///
/// Null when the bytes are neither, which is what the callers already handle.
pw.Widget? _pdfPicture(Uint8List bytes,
    {double? width,
    double? height,
    pw.BoxFit fit = pw.BoxFit.contain,
    pw.Alignment alignment = pw.Alignment.centerLeft}) {
  try {
    if (looksLikeSvg(bytes)) {
      return pw.SvgImage(
          svg: utf8.decode(bytes, allowMalformed: true),
          width: width,
          height: height,
          fit: fit,
          alignment: alignment);
    }
    return pw.Image(pw.MemoryImage(bytes),
        width: width, height: height, fit: fit, alignment: alignment);
  } catch (_) {
    // A picture the encoder cannot read must not take the words with it.
    return null;
  }
}

/// Page px per PDF point.
///
/// The canvas works in a 120 dpi space (the OneNote importer's unit), and PDF
/// points are 72 dpi, so 120/72 keeps an exported page the physical size it
/// claims to be — an A4-width note comes out A4 width.
const double _basePxPerPoint = 120.0 / 72.0;

/// How much the page being built is scaled up, so its writing fills a sheet.
///
/// **Why a page can be bigger than 1.** A text box a person typed into is 640
/// px wide by default, on a canvas that is wider; exported at its own size it
/// was a column of small type with half of a sheet empty beside it (owner,
/// 25 Nov). A page whose writing is narrower than an A4 sheet is therefore laid
/// out so that the writing, with its margins, is exactly one sheet wide. A page
/// wider than a sheet is not shrunk: its sheet grows instead, as it always did.
///
/// Set for the length of one page's build, which is synchronous, and put back
/// to 1 afterwards; anything that paints later (a stroke painter) must take
/// [_pxPerPoint] when it is made, not when it runs.
double _fit = 1.0;

/// Page px per PDF point at the current [_fit].
double get _pxPerPoint => _basePxPerPoint / _fit;

/// Sheet height, in page px, at the page's own width.
///
/// Derived from the page width so the aspect matches whatever the note is set
/// to rather than forcing everything to A4 portrait: a wide "slides" page
/// paginates into wide sheets. √2 is the ISO ratio, which is what makes an A4
/// note print without scaling.
double _sheetHeight(double widthPx) => widthPx * 1.41421356;

/// Build the PDF bytes for a page.
///
/// Separated from the file-picker half so printing (P13) and annotated-slide
/// re-export can reuse it, and so it is testable without a UI.
Future<Uint8List> buildPagePdf(AppState app, String pageId,
    {required String title}) async {
  final doc = pw.Document(title: title, creator: 'Openote');
  final theme = await _theme();
  await _addPageSheets(doc, app, pageId, theme);
  return doc.save();
}

/// Build one PDF from every page of a section, in navigator order.
Future<Uint8List> buildDeckPdf(AppState app, String sectionId,
    {required String title}) async {
  final doc = pw.Document(title: title, creator: 'Openote');
  final theme = await _theme();
  for (final p in app.pagesOf(sectionId)) {
    await _addPageSheets(doc, app, p.id, theme);
  }
  return doc.save();
}

/// Build one PDF from [pageIds], in the order given: a page group, a group
/// of sections, a whole notebook. [onPage] is told after each page, and may
/// throw to stop (the export's cancel).
///
/// [bookmarks] gives, for a page id, the bookmarks to place where that page
/// starts (see `planBookmarks`): a section, then its pages, so a reader's
/// outline pane shows the notebook's own shape.
///
/// **One page that cannot be drawn does not sink the rest.** The sheets are
/// laid out lazily, so a page the vector path cannot draw may only fail when
/// the whole document is saved. When that happens, the document is built
/// again page by page, each one first tried on its own: those that work go in
/// as they would have, and each one that does not is handed to
/// [fallbackSheet] (a picture of it, when it is the page on screen). When that
/// has nothing either, the page gets a sheet saying it could not be exported,
/// rather than vanishing from the document unannounced. [onFallback] hears of
/// each such page.
Future<Uint8List> buildPagesPdf(AppState app, List<String> pageIds,
    {required String title,
    void Function(int done)? onPage,
    Map<String, List<PdfBookmark>> bookmarks = const {},
    Future<pw.Page?> Function(String pageId, List<pw.Widget> marks)?
        fallbackSheet,
    void Function(String pageId, {required bool pictured})? onFallback}) async {
  // The caller's progress hook may throw to cancel; that must never be
  // mistaken for a page that failed to draw.
  void tick(int done) {
    try {
      onPage?.call(done);
    } catch (e, st) {
      throw _FromCaller(e, st);
    }
  }

  final theme = await _theme();
  try {
    final doc = pw.Document(title: title, creator: 'Openote');
    for (var i = 0; i < pageIds.length; i++) {
      await _addPageSheets(doc, app, pageIds[i], theme,
          marks: bookmarks[pageIds[i]] ?? const []);
      tick(i + 1);
    }
    return await doc.save();
  } on _FromCaller catch (c) {
    Error.throwWithStackTrace(c.error, c.stack);
  } catch (_) {
    if (fallbackSheet == null && onFallback == null) rethrow;
  }

  // The slow road, taken only after the fast one failed.
  final doc = pw.Document(title: title, creator: 'Openote');
  for (var i = 0; i < pageIds.length; i++) {
    final id = pageIds[i];
    final marks = bookmarks[id] ?? const <PdfBookmark>[];
    var drawable = false;
    try {
      final probe = pw.Document();
      await _addPageSheets(probe, app, id, theme);
      await probe.save();
      drawable = true;
    } catch (_) {}
    if (drawable) {
      await _addPageSheets(doc, app, id, theme, marks: marks);
    } else {
      final widgets = _bookmarkWidgets(id, marks);
      final picture = await fallbackSheet?.call(id, widgets);
      doc.addPage(picture ?? _notExportedSheet(app, id, theme, widgets));
      onFallback?.call(id, pictured: picture != null);
    }
    onPage?.call(i + 1);
  }
  return doc.save();
}

/// The cancel (or any error) from the caller's progress hook, carried past the
/// catch that looks for pages that failed to draw.
class _FromCaller {
  _FromCaller(this.error, this.stack);
  final Object error;
  final StackTrace stack;
}

/// A sheet standing in for a page that could not be drawn or photographed:
/// its title, and what to do about it.
pw.Page _notExportedSheet(AppState app, String pageId, pw.ThemeData? theme,
    List<pw.Widget> marks) {
  final node = app.nodes.where((n) => n.id == pageId).firstOrNull;
  final title = (node?.title.trim().isNotEmpty ?? false)
      ? node!.title
      : app.strings.defaultPageName;
  return pw.Page(
    pageFormat: PdfPageFormat.a4,
    theme: theme,
    build: (_) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        ...marks,
        pw.Text(title, style: pw.TextStyle(fontSize: 20)),
        pw.SizedBox(height: 12),
        pw.Text(app.strings.exportPageFailed),
      ],
    ),
  );
}

/// One bookmark in a PDF's outline: its text, and how deep it sits (0 is the
/// top).
typedef PdfBookmark = ({String title, int level});

/// The bookmarks for [marks] on page [pageId], placed where its first sheet
/// starts. Titles that are empty are left out; a name is made unique per page.
List<pw.Widget> _bookmarkWidgets(String pageId, List<PdfBookmark> marks) => [
      for (final (i, m) in marks.indexed)
        if (m.title.trim().isNotEmpty)
          pw.Outline(
            name: 'bm-$pageId-$i',
            title: m.title.trim(),
            level: m.level,
            child: pw.SizedBox(width: 1, height: 1),
          ),
    ];

/// Append one Openote page to [doc] as one or more sheets.
///
/// Reads the page's **own** properties rather than the open page's — exporting
/// a section means most of these pages are closed, and borrowing the open
/// page's width would have laid every one of them out at the wrong size.
/// Pages a test wants the vector path to fail on, to prove the fallback.
@visibleForTesting
final Set<String> debugUndrawablePages = {};

Future<void> _addPageSheets(
    pw.Document doc, AppState app, String pageId, pw.ThemeData? theme,
    {List<PdfBookmark> marks = const []}) async {
  if (debugUndrawablePages.contains(pageId)) {
    throw StateError('this page cannot be drawn (test)');
  }
  final data = app.pageId == pageId ? null : app.readPage(pageId);
  final blocks = withFramedArrows(data?.blocks ?? app.blocks);
  final props = data?.props ?? app.pageProps;
  final flow = flowSceneOf(blocks);

  // Equations are painted BEFORE the document is laid out: rasterising a
  // widget is asynchronous and the sheet builder below is not. One image per
  // math block, keyed by block id. PDF slides join the same map for the same
  // reason — an on-demand slide (storage wave 1c) has no stored pixels until
  // something renders them, and the sheet builder cannot await.
  final maths = await _renderMaths(blocks);
  for (final b in blocks) {
    final pdf = b.content['pdf'];
    if (b.type != BlockType.image || pdf is! String) continue;
    final png = await PdfPages.pageImage(
        app, pdf, (b.content['page'] as num?)?.toInt() ?? 0);
    if (png != null) maths[b.id] = png;
  }

  // Content bounds in page px. The page's own width wins over the content's, so
  // a note narrower than its page still exports at the page size the user set.
  //
  // A PAGED page has a real sheet, and it is not `pageWidth` — that field is
  // the canvas-mode surface width and nothing keeps the two in step. Exporting
  // an A4 page at 1100 px wide is how a sheet the user chose came out the
  // wrong size, and it is why `_sheetHeight`'s root-2 guess is skipped below:
  // guessing the aspect from the width is right for a canvas note and wrong
  // for Letter, Legal or anything landscape.
  final paper = props.isPaged ? props.paper : null;

  // A page of writing laid down one block under another is flowed onto
  // sheets, so nothing is cut through and the writing fills the width. A page
  // whose blocks overlap or sit side by side (writing over a diagram, ink on
  // top of text) keeps its exact layout below.
  final plan = _flowPlan(app, blocks, props);
  if (plan != null &&
      await _addFlowSheets(doc, app, pageId, theme, plan, maths, marks)) {
    return;
  }

  final widthPx = paper?.width ?? props.pageWidth;
  var bottomPx = 0.0;
  for (final b in blocks) {
    final h = b.h ?? app.renderSizes[b.id]?.height ?? app.estimatedHeight(b);
    if (b.y + h > bottomPx) bottomPx = b.y + h;
  }
  if (bottomPx <= 0) bottomPx = _sheetHeight(widthPx);

  // A slide keeps its own shape. An imported deck is one full-width locked
  // background image per page, and forcing that onto an ISO sheet would print
  // a 16:9 slide across the top third of a portrait page with a field of white
  // underneath — which is exactly what makes OneNote's printouts unusable to
  // hand in. The sheet becomes the slide, and anything written past its edge
  // extends the sheet rather than starting a second one, so one slide is always
  // one page of the output.
  final slide = paper == null ? _slideHeight(blocks, widthPx) : null;
  final sheetPx = paper?.height ??
      (slide == null
          ? _sheetHeight(widthPx)
          : (bottomPx > slide ? bottomPx : slide));
  final format = PdfPageFormat(widthPx / _pxPerPoint, sheetPx / _pxPerPoint);
  // Where each sheet starts. A free canvas is cut into sheets, and a cut used
  // to fall wherever the arithmetic put it — through the middle of a line.
  // Now a block that fits on a sheet is never cut: the sheet ends above it and
  // it starts the next. A paged page keeps its own sheet edges, which are what
  // the writer saw.
  final tops = _sheetTops(app, blocks, sheetPx, bottomPx, snap: paper == null);
  final sheets = tops.length;

  for (var sheet = 0; sheet < sheets; sheet++) {
    final top = tops[sheet];
    final bottom = sheet + 1 < sheets ? tops[sheet + 1] : top + sheetPx;
    // Only what this sheet shows. A block straddling the fold is drawn on both
    // sheets and clipped by the page edge, which is how a printout works.
    final visible = [
      for (final b in blocks)
        if (_overlaps(app, b, top, bottom)) b
    ]..sort((a, b) => a.z.compareTo(b.z));
    // Arrows just under the lowest shape, as the page draws them.
    final arrows = [
      for (final b in visible)
        if (b.type == BlockType.connector) b
    ];
    if (arrows.isNotEmpty) {
      visible.removeWhere((b) => b.type == BlockType.connector);
      final at = visible.indexWhere((b) => b.type == BlockType.shape);
      visible.insertAll(at < 0 ? visible.length : at, arrows);
    }
    if (visible.isEmpty && sheet > 0) continue;

    doc.addPage(pw.Page(
      pageFormat: format,
      theme: theme,
      margin: pw.EdgeInsets.zero,
      build: (_) => pw.Stack(
        children: [
          // The title band, on the first sheet only — the same place and the
          // same shape the canvas draws it (page_title_view.dart). The exporter
          // iterates `blocks`, and the title is not a block: it lives on the
          // TreeNode. So a PDF of a note came out with no indication of which
          // note it was, which is most of what you need from a page you have
          // shared or handed in.
          if (sheet == 0) ..._titleBand(app, pageId, widthPx),
          if (sheet == 0)
            for (final w in _bookmarkWidgets(pageId, marks))
              pw.Positioned(left: 0, top: 0, child: w),
          for (final b in visible)
            if (_blockWidget(app, b, top, maths, flow) case final w?) w,
        ],
      ),
    ));
  }
}

/// Where each sheet of a free canvas starts, in page px from the top.
///
/// A sheet is [sheetPx] tall; when [snap] is on, a sheet is ended early rather
/// than let it cut a block that would fit on a sheet of its own. A block taller
/// than a sheet is cut at the sheet edge, as there is no better place.
List<double> _sheetTops(
    AppState app, List<Block> blocks, double sheetPx, double bottomPx,
    {required bool snap}) {
  final tops = <double>[0];
  var top = 0.0;
  double hOf(Block b) =>
      b.h ?? app.renderSizes[b.id]?.height ?? app.estimatedHeight(b);
  while (top + sheetPx < bottomPx - 0.5 && tops.length < 500) {
    var cut = top + sheetPx;
    if (snap) {
      var moved = true;
      while (moved) {
        moved = false;
        for (final b in blocks) {
          // An arrow crosses from one sheet to the next with its chart.
          if (b.type == BlockType.connector) continue;
          final h = hOf(b);
          if (b.y < cut && b.y + h > cut && b.y > top + 1 && h <= sheetPx) {
            cut = b.y;
            moved = true;
          }
        }
      }
    }
    tops.add(cut);
    top = cut;
  }
  return tops;
}

@visibleForTesting
List<double> debugSheetTops(AppState app, List<Block> blocks, double sheetPx,
        double bottomPx) =>
    _sheetTops(app, blocks, sheetPx, bottomPx, snap: true);

// ── Flowing pages ─────────────────────────────────────────────────────────

/// A sheet of A4 is this wide, in points.
const double _a4WidthPt = 595.28;

/// How a page of blocks stacked one under another is laid onto sheets.
class _FlowPlan {
  _FlowPlan(this.ordered, this.minX, this.fit, this.format);

  /// The blocks, top to bottom.
  final List<Block> ordered;

  /// The left edge of the writing, in page px.
  final double minX;

  /// The scale applied to the page so its writing fills the sheet's width.
  final double fit;

  /// The sheet, in points.
  final PdfPageFormat format;
}

double _blockHeightPx(AppState app, Block b) =>
    b.h ?? app.renderSizes[b.id]?.height ?? app.estimatedHeight(b);

/// The flow plan for a page, or null when the page has to keep its exact
/// layout: a paged page (its sheets are what the writer chose), a slide, a
/// page with a background picture, or one whose blocks overlap or sit side by
/// side.
_FlowPlan? _flowPlan(AppState app, List<Block> blocks, PageProps props) {
  if (blocks.isEmpty || props.isPaged) return null;
  if (_slideHeight(blocks, props.pageWidth) != null) return null;
  if (blocks.any((b) => b.content['background'] == true)) return null;
  // A flowchart is where its pieces are.
  if (blocks.any((b) => b.type.isFlow)) return null;
  final ordered = [...blocks]..sort((a, b) {
      final c = a.y.compareTo(b.y);
      return c != 0 ? c : a.x.compareTo(b.x);
    });
  // A height somebody measured or set is trusted; a guess is discounted, so a
  // generous guess cannot make two stacked blocks look as if they overlap.
  double lowH(Block b) =>
      b.h ?? app.renderSizes[b.id]?.height ?? app.estimatedHeight(b) * .75;
  for (var i = 1; i < ordered.length; i++) {
    final prev = ordered[i - 1];
    if (ordered[i].y < prev.y + lowH(prev) - 6) return null;
  }
  var minX = double.infinity, maxRight = 0.0;
  for (final b in ordered) {
    minX = math.min(minX, b.x);
    maxRight = math.max(maxRight, b.x + b.w);
  }
  if (!(maxRight > minX)) return null;
  const margin = AppState.pageLeftMargin;
  final basePt = ((maxRight - minX) + margin * 2) / _basePxPerPoint;
  // Narrow writing is scaled up to a sheet's width; wide writing is not
  // shrunk, its sheet grows. Capped, so a tiny note is not drawn enormous.
  final fit = basePt >= _a4WidthPt ? 1.0 : math.min(_a4WidthPt / basePt, 1.5);
  final wPt = basePt * fit;
  return _FlowPlan(ordered, minX, fit, PdfPageFormat(wPt, wPt * 1.41421356));
}

/// One piece of a block, indented to where the block sits.
///
/// A piece that can break between its own parts — a run of text lines, the
/// rows of a table — is passed through as it is, so a sheet ends between two
/// lines or rows. Anything else is made [pw.Inseparable]: a code box, a
/// picture, a card stays whole and moves to the next sheet when it does not
/// fit. One taller than a sheet is scaled down to fit ([guardPt]) rather than
/// being unprintable.
pw.Widget _placed(pw.Widget piece, pw.EdgeInsets pad, double widthPt,
    {double? guardPt}) {
  final breaks = (piece is pw.RichText && piece.canSpan) || piece is pw.Table;
  var child = piece;
  if (!breaks) {
    if (guardPt != null) {
      child = pw.SizedBox(
          height: guardPt,
          child: pw.FittedBox(
              fit: pw.BoxFit.scaleDown,
              alignment: pw.Alignment.topLeft,
              child: pw.SizedBox(width: widthPt, child: piece)));
    }
    child = pw.Inseparable(child: child);
  }
  return pw.Padding(padding: pad, child: child);
}

/// The pieces of one block for a flowing page.
List<pw.Widget> _flowPieces(AppState app, Block b, double hPx,
    Map<String, Uint8List> maths, _FlowPlan plan, double contentWPt,
    double contentHPt) {
  final ppp = _pxPerPoint;
  final left = (b.x - plan.minX) / ppp;
  final w = b.w / ppp;
  final pad =
      pw.EdgeInsets.only(left: left, right: math.max(0.0, contentWPt - left - w));
  final tooTall = hPx / ppp > contentHPt * .98;
  final guard = contentHPt * .96;

  switch (b.type) {
    case BlockType.text:
      final parts = _flowParts(app, b, maths, maxPicturePt: guard);
      final pieces = parts ??
          [
            if (_plainTextWidget(b, maths: maths, spanning: true) case final t?)
              t
          ];
      return [for (final p in pieces) _placed(p, pad, w)];
    case BlockType.code:
      final code = _codeWidget(b, tooTall: tooTall);
      return [if (code != null) _placed(code, pad, w)];
    case BlockType.table:
      final t = _tableWidget(b);
      return [if (t != null) _placed(t, pad, w)];
    default:
      final c = _blockChild(app, b, hPx, maths);
      return [if (c != null) _placed(c, pad, w, guardPt: tooTall ? guard : null)];
  }
}

/// The page's name and date, as the first thing on the first sheet.
pw.Widget? _flowTitle(AppState app, String pageId, double widthPt) {
  final node = app.node(pageId);
  final title = (node?.title ?? '').trim();
  if (title.isEmpty) return null;
  final ppp = _pxPerPoint;
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.start,
    children: [
      pw.Text(title,
          style: pw.TextStyle(
              fontSize: 26 / ppp, fontWeight: pw.FontWeight.bold)),
      pw.SizedBox(height: 6 / ppp),
      pw.Text(_dateLine(app, node?.createdAt ?? 0),
          style: pw.TextStyle(fontSize: 12 / ppp, color: PdfColors.grey600)),
    ],
  );
}

/// Flow one page onto as many sheets as it needs. False when it cannot be done
/// (the caller then uses the exact layout instead).
Future<bool> _addFlowSheets(pw.Document doc, AppState app, String pageId,
    pw.ThemeData? theme, _FlowPlan plan, Map<String, Uint8List> maths,
    List<PdfBookmark> marks) async {
  List<pw.Widget> build() {
    final before = _fit;
    _fit = plan.fit;
    try {
      final ppp = _pxPerPoint;
      const margin = AppState.pageLeftMargin;
      final contentW = plan.format.width - 2 * margin / ppp;
      final contentH = plan.format.height - 2 * margin / ppp;
      final items = <pw.Widget>[..._bookmarkWidgets(pageId, marks)];
      final title = _flowTitle(app, pageId, contentW);
      if (title != null) items.add(title);
      var prevBottom = AppState.contentTop;
      for (final b in plan.ordered) {
        final h = _blockHeightPx(app, b);
        // The gap the writer left, kept up to a point: a very large one would
        // sit at the top of a sheet it happened to land on.
        final gap = (b.y - prevBottom).clamp(0.0, 96.0) / ppp;
        prevBottom = math.max(prevBottom, b.y + h);
        if (gap > .5) items.add(pw.SizedBox(height: gap));
        items.addAll(_flowPieces(app, b, h, maths, plan, contentW, contentH));
      }
      return items;
    } finally {
      _fit = before;
    }
  }

  pw.MultiPage sheets(List<pw.Widget> items) {
    final ppp = _basePxPerPoint / plan.fit;
    const margin = AppState.pageLeftMargin;
    return pw.MultiPage(
      pageFormat: plan.format,
      theme: theme,
      margin: pw.EdgeInsets.symmetric(
          horizontal: margin / ppp, vertical: margin / ppp),
      maxPages: 2000,
      build: (_) => items,
    );
  }

  // A page with something that cannot be broken and is nearly a sheet tall is
  // laid out once on its own first: a layout that cannot be satisfied throws
  // only when the document is saved, and one page must not take a notebook's
  // export down with it.
  final risky = plan.ordered.any((b) =>
      b.type != BlockType.table &&
      !(b.type == BlockType.text &&
          !('${b.content['text']}'.contains('![')) &&
          !('${b.content['text']}'.contains('```'))));
  if (risky) {
    try {
      final scratch = pw.Document();
      scratch.addPage(sheets(build()));
      await scratch.save();
    } catch (_) {
      return false;
    }
  }
  doc.addPage(sheets(build()));
  return true;
}

/// The height of the slide this page IS, or null if it isn't one.
///
/// "Is a slide" means exactly one locked background image, at the top, filling
/// the page width — which is what `pdf_import` writes for one-page-per-slide.
/// Anything else (a note that happens to contain a picture) is a normal page.
/// What a text block decomposes into, in order: `text`, `image` or `card`.
///
/// Exposed because the thing worth testing — that an in-flow picture becomes a
/// PICTURE rather than being deleted — is not observable in the finished file.
/// Once a TTF is embedded the content stream carries glyph indices, not words,
/// which is why no test in here has ever searched the output for note text.
@visibleForTesting
List<String> debugFlowKinds(AppState app, Block b) {
  final text = b.content['text'] as String? ?? '';
  final atoms = InlineAtom.allIn(b.content);
  final out = <String>[];
  var pendingText = false;
  for (final line in text.split('\n')) {
    // A table in the flow. Mirrors the branch in [_mixedFlow]; a debug seam
    // that did not would report a hole where the printed page has a table,
    // which is worse than having no seam.
    if (InlineAtom.referencesIn(line)
        .any((r) => atoms[r.id]?.type == 'table')) {
      if (pendingText) {
        out.add('text');
        pendingText = false;
      }
      out.add('table');
      continue;
    }
    final img = _imageLineRe.firstMatch(line);
    if (img != null && app.blob(img.group(1)!) != null) {
      if (pendingText) {
        out.add('text');
        pendingText = false;
      }
      out.add('image');
      continue;
    }
    if (InlineAtom.referencesIn(line)
        .any((r) => atoms[r.id]?.type == 'card')) {
      if (pendingText) {
        out.add('text');
        pendingText = false;
      }
      out.add('card');
      continue;
    }
    pendingText = true;
  }
  if (pendingText) out.add('text');
  return out;
}

/// The sheet size the exporter would use for a page, in POINTS.
///
/// Exposed because the defect it guards — "the exported pdf page size doesnt
/// even match the actual page size" — is invisible in the byte stream and
/// trivially checkable here.
@visibleForTesting
PdfPageFormat debugPageFormat(AppState app, String pageId) {
  final data = app.pageId == pageId ? null : app.readPage(pageId);
  final props = data?.props ?? app.pageProps;
  final blocks = data?.blocks ?? app.blocks;
  final flow = _flowPlan(app, blocks, props);
  if (flow != null) return flow.format;
  final paper = props.isPaged ? props.paper : null;
  final widthPx = paper?.width ?? props.pageWidth;
  var bottomPx = 0.0;
  for (final b in blocks) {
    final h = b.h ?? app.renderSizes[b.id]?.height ?? app.estimatedHeight(b);
    if (b.y + h > bottomPx) bottomPx = b.y + h;
  }
  if (bottomPx <= 0) bottomPx = _sheetHeight(widthPx);
  final slide = paper == null ? _slideHeight(blocks, widthPx) : null;
  final sheetPx = paper?.height ??
      (slide == null
          ? _sheetHeight(widthPx)
          : (bottomPx > slide ? bottomPx : slide));
  return PdfPageFormat(widthPx / _pxPerPoint, sheetPx / _pxPerPoint);
}

@visibleForTesting
double? slideHeightOf(List<Block> blocks, double widthPx) =>
    _slideHeight(blocks, widthPx);

double? _slideHeight(List<Block> blocks, double widthPx) {
  Block? found;
  for (final b in blocks) {
    if (b.type != BlockType.image) continue;
    if (b.content['background'] != true || b.content['locked'] != true) continue;
    if (found != null) return null; // two backgrounds: not a slide page
    found = b;
  }
  final h = found?.h;
  if (found == null || h == null) return null;
  if (found.y > 1) return null;
  if ((found.w - widthPx).abs() > 2) return null;
  return found.y + h;
}

bool _overlaps(AppState app, Block b, double top, double bottom) {
  final h = b.h ?? app.renderSizes[b.id]?.height ?? app.estimatedHeight(b);
  return b.y < bottom && b.y + h > top;
}

/// One block, positioned for the sheet starting at [sheetTop].
///
/// Returns null for a block this exporter has nothing useful to say about, so
/// an unknown future block type is skipped rather than drawn as a placeholder.
pw.Widget? _blockWidget(AppState app, Block b, double sheetTop,
    Map<String, Uint8List> maths, FlowScene flow) {
  final h = b.h ?? app.renderSizes[b.id]?.height ?? app.estimatedHeight(b);
  final left = b.x / _pxPerPoint;
  final top = (b.y - sheetTop) / _pxPerPoint;
  final w = b.w / _pxPerPoint;

  final child = switch (b.type) {
    BlockType.shape => _flowShapeWidget(app, b, h, maths),
    BlockType.connector => _flowArrowWidget(b, flow.pathOf(b), maths),
    _ => _blockChild(app, b, h, maths),
  };
  if (child == null) return null;
  return pw.Positioned(
    left: left,
    top: top,
    child: pw.SizedBox(width: w, child: child),
  );
}

/// What one block draws, without saying where.
pw.Widget? _blockChild(
        AppState app, Block b, double h, Map<String, Uint8List> maths) =>
    switch (b.type) {
      BlockType.ink => _inkWidget(b, h),
      BlockType.image => _imageWidget(app, b, h, prerendered: maths[b.id]),
      BlockType.math => _mathWidget(b, maths[b.id]),
      BlockType.code => _codeWidget(b) ?? _plainTextWidget(b),
      BlockType.text => _textWidget(app, b, maths),
      BlockType.table => _tableWidget(b),
      BlockType.embed => _embedWidget(app, b, h),
      BlockType.graph => _graphWidget(b, h),
      BlockType.chart => _chartWidget(app, b, h),
      BlockType.substitute => _substituteWidget(b),
      // A card box, printed as both sides (dropped without a word before).
      BlockType.flashcard => _cardWidget(b.content['front'] as String? ?? '',
          b.content['back'] as String? ?? ''),
      _ => null,
    };

/// A page window (live embed). Print cannot be live, and v1 keeps no
/// snapshot to inline (EMBED-8's fallback), so the export draws the frame
/// with its attribution rather than pretending the content was here.
pw.Widget _embedWidget(AppState app, Block b, double h) {
  final ref = (b.content['ref'] as Map?)?.cast<String, dynamic>();
  final title =
      (app.node(ref?['pageId'] as String? ?? '')?.title ?? '').trim();
  return pw.Container(
    height: h / _pxPerPoint,
    padding: const pw.EdgeInsets.all(4),
    decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: .5)),
    child: pw.Text(
      title.isEmpty
          ? app.strings.windowTitle
          : app.strings.exportWindowOnto(title),
      style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey600),
    ),
  );
}

/// The page's name and when it was made, drawn where the canvas draws them.
///
/// Positions come from the same constants the screen uses
/// (`AppState.pageLeftMargin`, `titleBandHeight`), so the exported band lines
/// up with the content beneath it rather than being a header invented here.
List<pw.Widget> _titleBand(AppState app, String pageId, double widthPx) {
  final node = app.node(pageId);
  final title = (node?.title ?? '').trim();
  if (title.isEmpty) return const [];
  const left = AppState.pageLeftMargin;
  return [
    pw.Positioned(
      left: left / _pxPerPoint,
      top: 20 / _pxPerPoint,
      child: pw.SizedBox(
        width: (widthPx - left * 2) / _pxPerPoint,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(title,
                style: pw.TextStyle(
                    fontSize: 26 / _pxPerPoint,
                    fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 6 / _pxPerPoint),
            pw.Text(_dateLine(app, node?.createdAt ?? 0),
                style: const pw.TextStyle(
                    fontSize: 12 * 72 / 120,
                    color: PdfColors.grey600)),
          ],
        ),
      ),
    ),
  ];
}

/// The same date line as under the page's title on screen
/// (`PageTitleView._dateLine`), in the reader's language and clock.
String _dateLine(AppState app, int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${dayFullYearIn(app.strings, d)}    ${clockIn(app.strings, d)}';
}

/// Text as real text — the whole point of this exporter.
///
/// Markdown markers are stripped rather than styled. Faithful inline styling
/// would mean re-implementing the renderer against the `pdf` package's very
/// different text model; the thing that matters for a shared or printed note is
/// that the words are *there*, selectable and searchable, at roughly the right
/// size. Headings keep their weight because that carries the structure.
pw.Widget? _textWidget(AppState app, Block b,
    [Map<String, Uint8List> maths = const {}]) {
  // A text block is a container of MIXED content (Data Model §5.1): pictures
  // and flashcards live on their own lines inside the prose. The exporter used
  // to delete both — `_stripInline` threw away every `![](sha256:…)` on the
  // grounds that "the image itself is a separate block", which was true before
  // in-flow images existed and has been false since. So a picture you put in
  // the middle of your notes simply was not in the PDF.
  if (b.type == BlockType.text) {
    final mixed = _mixedFlow(app, b, maths);
    if (mixed != null) return mixed;
  }
  return _plainTextWidget(b, maths: maths);
}

/// A block whose text carries in-flow pictures or cards, as a column of real
/// widgets. Null when it is ordinary prose, which is the overwhelming majority
/// and keeps the simple path simple.
pw.Widget? _mixedFlow(AppState app, Block b,
    [Map<String, Uint8List> maths = const {}]) {
  final parts = _flowParts(app, b, maths);
  if (parts == null) return null;
  return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start, children: parts);
}

/// The pieces of a block of prose that holds pictures, tables, cards or fenced
/// code, in order. Null for ordinary prose.
///
/// [maxPicturePt] keeps a picture no taller than a sheet; with it set the runs
/// of text are given as pieces that can break between lines, and a table as one
/// that can break between rows, for a flowing page.
List<pw.Widget>? _flowParts(AppState app, Block b,
    Map<String, Uint8List> maths,
    {double? maxPicturePt}) {
  final text = b.content['text'] as String? ?? '';
  if (!text.contains('![') && !text.contains('```') && !text.contains('~~~')) {
    return null;
  }
  final flowing = maxPicturePt != null;
  final lines = text.split('\n');
  final children = <pw.Widget>[];
  final run = <String>[];

  void flushRun() {
    if (run.isEmpty) return;
    final w = _plainTextWidget(b,
        override: run.join('\n'), maths: maths, spanning: flowing);
    if (w != null) children.add(w);
    run.clear();
  }

  // A fenced block of code inside the prose is drawn as the code box it is on
  // the screen, not as its backticks and lines.
  void flushFence(List<String> body, String lang) {
    final src = body.join('\n');
    if (src.trim().isNotEmpty) children.add(_codeBox(src, lang));
  }

  // The tables this block carries, in the order their references appear.
  final atoms = InlineAtom.allIn(b.content);

  for (var li = 0; li < lines.length; li++) {
    final line = lines[li];
    // Fences are the shared lexer's (`~~~` too, and a longer fence is not
    // closed by a shorter line inside it); an unclosed one runs to the end.
    final open = openFence(line);
    if (open != null) {
      flushRun();
      final e = fenceEnd(lines, li, open);
      flushFence(lines.sublist(li + 1, e.closed ? e.end - 1 : e.end),
          open.info.split(RegExp(r'\s')).first);
      li = e.end - 1;
      continue;
    }
    // **A table in the flow, printed where it sits.** Without this branch the
    // reference prints as literal text — forty characters of URL where the
    // table should be — which is exactly the hole a new atom type leaves in
    // an old surface.
    final refs = InlineAtom.referencesIn(line).toList();
    if (refs.any((r) => atoms[r.id]?.type == 'table')) {
      var at = 0;
      for (final r in refs) {
        final table = atoms[r.id];
        if (table?.type != 'table') continue;
        final before = line.substring(at, r.start);
        at = r.end;
        if (before.trim().isNotEmpty) run.add(before);
        flushRun();
        final grid = _tableGrid(TableData.from(table!.content));
        if (grid != null) {
          // Bare when flowing, so its rows can break across sheets.
          children.add(flowing
              ? grid
              : pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 3), child: grid));
        }
      }
      final after = line.substring(at);
      if (after.trim().isNotEmpty) run.add(after);
      continue;
    }
    final img = _imageLineRe.firstMatch(line);
    if (img != null) {
      final bytes = app.blob(img.group(1)!);
      if (bytes != null) {
        flushRun();
        // The stored ` =WxH` is in page px, like everything else here.
        final wPx = double.tryParse(img.group(2) ?? '');
        final hPx = double.tryParse(img.group(3) ?? '');
        try {
          // A picture with no ` =WxH` has no size in POINTS, and leaving it
          // null lets the encoder read its intrinsic PIXEL dimensions as
          // points — a 600px screenshot drawn 8 inches wide. Falling back to
          // the block's own width is what the screen does too.
          final wPt = (wPx ?? b.w) / _pxPerPoint;
          var hPt = hPx == null ? null : hPx / _pxPerPoint;
          if (hPt != null && maxPicturePt != null && hPt > maxPicturePt) {
            hPt = maxPicturePt;
          }
          final picture = _pdfPicture(bytes,
              width: wPt,
              height: hPt,
              fit: pw.BoxFit.contain);
          if (picture != null) {
            children.add(pw.Padding(
              padding: const pw.EdgeInsets.symmetric(vertical: 2),
              child: picture,
            ));
          }
        } catch (_) {
          // An image the encoder cannot read must not take the words with it.
        }
        continue;
      }
      // No bytes: fall through and let the reference print as text, so the
      // reader can see something is missing rather than nothing at all.
    }
    // **A card in the flow, printed as both sides.** On paper there is nothing
    // to turn over. Without this the reference prints as its placeholder
    // sentence, which is what a card on a printed revision sheet must not be.
    if (refs.any((r) => atoms[r.id]?.type == 'card')) {
      var at = 0;
      for (final r in refs) {
        final card = atoms[r.id];
        if (card?.type != 'card') continue;
        final before = line.substring(at, r.start);
        at = r.end;
        if (before.trim().isNotEmpty) run.add(before);
        flushRun();
        // A code block inside a side prints as the fenced code it is.
        children.add(_cardWidget(
            expandAtoms(card!.content['front'] as String? ?? '', card.content),
            expandAtoms(card.content['back'] as String? ?? '', card.content)));
      }
      final after = line.substring(at);
      if (after.trim().isNotEmpty) run.add(after);
      continue;
    }
    run.add(line);
  }
  flushRun();
  if (children.isEmpty) return null;
  return children;
}

/// Kept textually in step with the renderers' own patterns
/// (`md_render._reImage`, `live_markdown_controller._imageLineRe`).
final _imageLineRe =
    RegExp(r'^\s*!\[[^\]]*\]\(([^)\s]+)(?:\s+=(\d+)x(\d+))?\)\s*$');

/// Paint every equation on the page, once, off screen.
///
/// Returns only what succeeded — a block missing from the map falls back to
/// printing its source, which is what the exporter did for everything before.
Future<Map<String, Uint8List>> _renderMaths(List<Block> blocks) async {
  final out = <String, Uint8List>{};
  final tried = <String>{};
  for (final b in blocks) {
    if (b.type.holdsText) {
      // **Inline maths inside prose** (task #78). `_stripInline` had no `$…$`
      // case, so an equation written into a sentence printed as its raw LaTeX
      // — backslashes and braces in the middle of the words — while only a
      // standalone maths BLOCK was ever typeset. That is why the owner's
      // re-import came out of the PDF full of backslashes, and it stopped
      // being cosmetic the moment the importer started leaving equations
      // where OneNote put them: inline is now the common case, not the rare
      // one.
      for (final line in (b.content['text'] as String? ?? '').split('\n')) {
        if (!line.contains(r'$')) continue;
        for (final run in splitInlineMaths(line)) {
          if (!run.isMaths) continue;
          // Keyed by the LaTeX, not by block id: one page repeating `$\Z$`
          // forty times paints it once. The prefix keeps the key space clear
          // of the block ids this same map carries.
          final key = inlineMathKey(run.text);
          if (!tried.add(key)) continue;
          final png = await _rasteriseTex(run.text, inline: true);
          if (png != null) out[key] = png;
        }
      }
      continue;
    }
    if (b.type != BlockType.math) continue;
    final tex = (b.content['latex'] as String? ?? '').trim();
    if (tex.isEmpty) continue;
    final png = await _rasteriseTex(tex, inline: false);
    if (png != null) out[b.id] = png;
  }
  return out;
}

/// The map key an inline equation's picture is filed under.
@visibleForTesting
String inlineMathKey(String tex) => 'inline-math:$tex';

/// Paint one equation off screen, at [_mathRasterEm] logical pixels per em.
///
/// **Display style, inline or not** — because that is what the screen does
/// now. It used to be TeX's *text* style here, matching both `OnoteMath` and
/// OneNote's own export (whose inline fractions sit at 0.727 of the prose
/// size). The owner overruled that on screen — *"i want it to still be full
/// size even when inlined with text"* — and a printout smaller than the app
/// draws is the same complaint in a different medium. [inline] still says
/// which kind of equation this is, for the caller's layout.
Future<Uint8List?> _rasteriseTex(String tex, {required bool inline}) =>
    // 3x, so the equation is still crisp when the reader zooms in — the whole
    // complaint about the OLD raster exporter was that its output went to mush.
    rasteriseOffscreen(
      // Same rewrite the on-screen renderer applies (math/latex_compat.dart).
      // Without it an `\begin{align}` equation drew on the page and printed as
      // backslashes in the PDF — the export would have been half the fix.
      Math.tex(renderableLatex(tex),
          mathStyle: MathStyle.display,
          textStyle: const TextStyle(fontSize: _mathRasterEm, color: Colors.black),
          onErrorFallback: (_) => const SizedBox.shrink()),
      pixelRatio: _mathPixelRatio,
    );

/// Font size, in logical pixels, every equation is painted at before being
/// scaled to the size of the text it belongs to.
const double _mathRasterEm = 24.0;
const double _mathPixelRatio = 3.0;

/// A text line, cut into the words and the equations it is made of.
///
/// A `\$` is **not** a delimiter: without that, one stray dollar sign ("costs
/// \$5 and \$6 more") swallows the rest of the sentence into an equation that
/// then prints as garbage. Note this is stricter than the app's own inline
/// grammar (`md_syntax.dart`'s `mdInlineRe`, which has no escape at all) —
/// reported upward rather than changed here, because that pattern is shared
/// with the live editor.
///
/// Exposed because the finished PDF cannot be asked what it split: text is
/// written as glyph indices into an embedded font subset.
@visibleForTesting
List<({String text, bool isMaths})> splitInlineMaths(String line) {
  final out = <({String text, bool isMaths})>[];
  final buf = StringBuffer();
  void flush() {
    if (buf.isEmpty) return;
    out.add((text: buf.toString(), isMaths: false));
    buf.clear();
  }

  var i = 0;
  while (i < line.length) {
    if (line[i] == r'\' && i + 1 < line.length && line[i + 1] == r'$') {
      buf.write(r'\$');
      i += 2;
      continue;
    }
    if (line[i] == r'$') {
      final close = _unescapedDollar(line, i + 1);
      // `close > i + 1` rejects an empty `$$`, exactly as the screen's
      // `\$([^$\n]+?)\$` does — an empty equation is two dollar signs the
      // writer typed, not maths.
      if (close > i + 1) {
        flush();
        out.add((text: line.substring(i + 1, close), isMaths: true));
        i = close + 1;
        continue;
      }
    }
    buf.write(line[i]);
    i++;
  }
  flush();
  return out;
}

int _unescapedDollar(String s, int from) {
  for (var i = from; i < s.length; i++) {
    if (s[i] == r'\') {
      i++;
      continue;
    }
    if (s[i] == r'$') return i;
  }
  return -1;
}

/// A PNG's pixel dimensions, straight out of its IHDR.
///
/// The exporter has to know how big the picture is to scale it to the size of
/// the words around it, and decoding the image to ask would mean holding every
/// equation on the page in memory as raw pixels.
({int w, int h})? _pngSize(Uint8List png) {
  if (png.length < 24) return null;
  final b = ByteData.sublistView(png);
  final w = b.getUint32(16);
  final h = b.getUint32(20);
  if (w == 0 || h == 0) return null;
  return (w: w, h: h);
}

/// One equation, as an inline span sized and seated for text of [sizePt].
///
/// **Where it sits.** A `pw.WidgetSpan` with `baseline: 0` puts the picture's
/// BOTTOM on the text baseline, which would hang every fraction off the line.
/// The equation is dropped so its vertical centre lands on the TeX maths axis
/// — 0.25 em above the baseline — which is measured, not chosen: in OneNote's
/// own PDF export of "Finite and Infinite Countable Sets" the inline
/// `f(n) = ⟨cases⟩` is centred on y=404.15 against a prose baseline of
/// y=407.69 at 10.82 pt, i.e. 0.327 em above it. Verified in our own output:
/// the same sentence exports with the picture spanning y 133.14…155.39 beside
/// prose on baseline 146.51 at 9 pt — centred 0.249 em above the line, and
/// starting at x=192.69 where the words end at x=190.15.
///
/// The residual: `rasteriseOffscreen` hands back pixels, not the equation's
/// own baseline, so a SHORT expression with no descender (`$x^2$`) is seated
/// by the same axis rule and lands ~0.12 em low — measured 180.62 against a
/// baseline of 179.50. Fixing that properly means the rasteriser reporting
/// where it put the baseline, which is a change to `widget_raster.dart`.
pw.InlineSpan? _inlineMathSpan(Uint8List? png, double sizePt) {
  if (png == null) return null;
  final size = _pngSize(png);
  if (size == null) return null;
  try {
    final scale = sizePt / _mathRasterEm / _mathPixelRatio;
    final w = size.w * scale;
    final h = size.h * scale;
    return pw.WidgetSpan(
      baseline: -(h / 2 - 0.25 * sizePt),
      child: pw.Image(pw.MemoryImage(png), width: w, height: h),
    );
  } catch (_) {
    // An image the encoder cannot read must not take the sentence with it.
    return null;
  }
}

/// An equation as the picture the app draws, or as its source when that could
/// not be painted.
///
/// A picture, and deliberately: "its fine to rasterise it into an image, it
/// does not need to remain selectable". Nothing else in this exporter is
/// rasterised, and the file stays searchable everywhere else — an equation is
/// the one thing nobody Ctrl+Fs for.
pw.Widget? _mathWidget(Block b, Uint8List? png) {
  if (png == null) return _plainTextWidget(b);
  try {
    return pw.Image(pw.MemoryImage(png),
        fit: pw.BoxFit.contain, alignment: pw.Alignment.centerLeft);
  } catch (_) {
    return _plainTextWidget(b);
  }
}

/// A flashcard, printed as both sides. On paper there is nothing to flip, and
/// a question with its answer withheld is not something anyone can revise from.
pw.Widget _cardWidget(String front, String back) => pw.Container(
      margin: pw.EdgeInsets.symmetric(vertical: 3 * _fit),
      padding: pw.EdgeInsets.all(6 * _fit),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey400, width: 0.7),
        borderRadius: pw.BorderRadius.circular(4 * _fit),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(_stripInline(front),
              style: pw.TextStyle(
                  fontSize: 9 * _fit, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 2 * _fit),
          pw.Text(_stripInline(back),
              style: pw.TextStyle(fontSize: 9 * _fit)),
        ],
      ),
    );

pw.Widget? _plainTextWidget(Block b,
    {String? override,
    Map<String, Uint8List> maths = const {},
    bool spanning = false}) {
  // `source`, not `code`. Nothing in the app has ever written `content['code']`
  // — the code editor reads and writes `source` (code_block_view.dart), as do
  // the Markdown and open-folder exporters — so this key missed, `raw` came
  // back null, and every code block was dropped from the PDF in silence. The
  // same wrong key in `debugPlainText` below is why no test caught it: the
  // oracle repeated the defect.
  //
  // `linearSource` is preferred over `latex` for maths because it is what the
  // user actually typed and reads as an equation; `latex` is the machine form,
  // full of backslashes and braces. Neither is SYMBOLS — see the note on
  // _blockWidget.
  final raw = override ??
      (b.content['text'] ??
      b.content['source'] ??
          b.content['linearSource'] ??
          b.content['latex']) as String?;
  if (raw == null || raw.trim().isEmpty) return null;
  final sizePx = (b.content['fontSize'] as num?)?.toDouble() ??
      (b.type.isFlow ? kFlowFontPx : kTextBlockFontPx);
  final size = sizePx / _pxPerPoint;
  // Code keeps a monospaced face — alignment IS the content in a code block.
  final mono =
      b.type == BlockType.code ? (_mono ?? pw.Font.courier()) : null;

  final spans = <pw.InlineSpan>[];
  for (final line in raw.split('\n')) {
    // Headings are the one piece of Markdown structure worth keeping: it is
    // what makes a printed note skimmable.
    final heading = RegExp(r'^(#{1,3})\s+(.*)$').firstMatch(line);
    final body = heading != null ? heading.group(2)! : line;
    final lineSize =
        heading != null ? size * (1.6 - 0.2 * heading.group(1)!.length) : size;
    final style = pw.TextStyle(
      fontSize: lineSize,
      fontWeight: heading != null ? pw.FontWeight.bold : pw.FontWeight.normal,
      font: mono,
      lineSpacing: size * 0.25,
    );
    // The line is cut on `$…$` FIRST and the words stripped afterwards, one
    // piece at a time. The other order runs `_stripInline` over the LaTeX,
    // where `$a*b*c$` loses its asterisks to the italic rule and the equation
    // silently changes meaning on the way to the printer.
    //
    // Never in a CODE block: `$HOME`, `${x}` and `$(cmd)` are code, and a
    // shell script is not a place to go looking for equations. (Nothing
    // rasterises a code block's maths either — `_renderMaths` only scans text
    // blocks — so this is belt as well as braces.)
    final runs = b.type == BlockType.code
        ? [(text: body, isMaths: false)]
        : splitInlineMaths(body);
    for (final run in runs) {
      if (run.isMaths) {
        final span = _inlineMathSpan(maths[inlineMathKey(run.text)], lineSize);
        if (span != null) {
          spans.add(span);
          continue;
        }
        // Nothing painted: print the source, delimiters and all. That is what
        // a maths BLOCK does when its raster fails, and the equation the
        // student wrote is worth more on the page as backslashes than gone.
        spans.add(pw.TextSpan(text: '\$${run.text}\$', style: style));
        continue;
      }
      final text = _stripInline(run.text);
      if (text.isEmpty) continue;
      spans.add(pw.TextSpan(text: text, style: style));
    }
    // The newline is its own span, as it was when the whole line was one:
    // a blank line between paragraphs is content, and must still take a line.
    spans.add(pw.TextSpan(text: '\n', style: style));
  }
  // Words in the middle of a shape are pushed up by a line that is not there.
  if (b.type.isFlow) spans.removeLast();
  // `span` lets a flowing page break the text between two lines at a sheet's
  // end instead of through one.
  return pw.RichText(
      text: pw.TextSpan(children: spans),
      textAlign: b.type.isFlow ? pw.TextAlign.center : null,
      overflow: spanning ? pw.TextOverflow.span : pw.TextOverflow.visible);
}

/// A code block as it looks on the screen: the pale rounded box, the
/// language's name above, the code in the app's monospace and in its colours
/// (always the light ones, which is what paper is).
///
/// Null for a block with no code in it. [tooTall] draws the code plain, which
/// can break between lines — a box cannot, and one taller than a sheet would
/// be unprintable.
pw.Widget? _codeWidget(Block b, {bool tooTall = false}) {
  final source = b.content['source'] as String? ?? '';
  if (source.trim().isEmpty) return null;
  if (tooTall) return _plainTextWidget(b, spanning: true);
  return _codeBox(source, b.content['language'] as String?);
}

/// The code box's ground: the app's pale paper, in the one case it is always
/// the light one (a printed page).
const PdfColor _codeGround = PdfColor.fromInt(0xFFF2F1ED);

pw.Widget _codeBox(String source, String? languageId) {
  final ppp = _pxPerPoint;
  final lang = languageFor(languageId);
  final size = 13 / ppp;
  final mono = _mono ?? pw.Font.courier();
  PdfColor ink(int argb) => PdfColor.fromInt(argb);
  final spans = <pw.InlineSpan>[];
  for (final s in highlightCode(source, lang.id, false)) {
    final c = s.style?.color;
    spans.add(pw.TextSpan(
      text: s.text,
      style: pw.TextStyle(
        font: mono,
        fontSize: size,
        lineSpacing: size * .12,
        color: c == null ? PdfColors.grey900 : ink(c.toARGB32()),
      ),
    ));
  }
  return pw.Container(
    margin: pw.EdgeInsets.symmetric(vertical: 2 / ppp),
    decoration: pw.BoxDecoration(
      color: _codeGround,
      borderRadius: pw.BorderRadius.circular(11 / ppp),
    ),
    padding: pw.EdgeInsets.fromLTRB(10 / ppp, 5 / ppp, 10 / ppp, 8 / ppp),
    child: pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(lang.name,
            style: pw.TextStyle(
                fontSize: 11 / ppp,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.grey600)),
        pw.SizedBox(height: 3 / ppp),
        pw.RichText(text: pw.TextSpan(children: spans)),
      ],
    ),
  );
}

/// The plain text this exporter will draw for [b].
///
/// Exposed because the PDF itself cannot be checked for it: text is written as
/// hex glyph indices into an embedded Inter subset (with a `/ToUnicode` CMap, so
/// readers search and copy it correctly), which means a byte search for a word
/// finds nothing however right the export is. This is the same string the
/// exporter emits, so pinning it here pins what lands on the page.
@visibleForTesting
String debugPlainText(Block b) {
  final raw =
      // The same wrong key the real path had — see `_textWidget`. Keeping the
      // oracle in step with the exporter is the whole reason it exists.
      (b.content['text'] ??
          b.content['source'] ??
          b.content['linearSource'] ??
          b.content['latex']) as String?;
  if (raw == null) return '';
  return [
    for (final line in raw.split('\n'))
      RegExp(r'^(#{1,3})\s+(.*)$').firstMatch(line)?.group(2) ??
          _plainRuns(line)
  ].join('\n');
}

/// One line, as the exporter's TEXT would read it — equations left as their
/// `$…$` source, which is exactly what the drawing path falls back to when an
/// equation cannot be painted. Split first, strip second, for the reason given
/// in `_plainTextWidget`: stripping the whole line first eats an asterisk out
/// of `$a*b*c$`.
String _plainRuns(String line) => [
      for (final run in splitInlineMaths(line))
        run.isMaths ? '\$${run.text}\$' : _stripInline(run.text)
    ].join();

/// Drop the inline markers, keeping the words.
String _stripInline(String s) {
  var out = s;
  // Until nothing changes: a colour can hold a colour (recolouring part of a
  // coloured phrase), and one lazy pass stops the outer pair at the FIRST
  // `}}`, printing `big {{#b word}}`. Each pass removes a level.
  for (var pass = 0; pass < 8; pass++) {
    final before = out;
    out = _stripOnce(out);
    if (out == before) break;
  }
  // An in-flow image reference has no textual meaning; the image itself is a
  // separate block, so leaving the raw `![](sha256:…)` would just be noise.
  return out.replaceAll(RegExp(r'!\[[^\]]*\]\([^)]*\)'), '');
}

String _stripOnce(String s) {
  var out = s;
  for (final re in [
    RegExp(r'\*\*(.+?)\*\*'),
    RegExp(r'(?<!\*)\*(?!\*)(.+?)(?<!\*)\*(?!\*)'),
    RegExp(r'\+\+(.+?)\+\+'),
    RegExp(r'~~(.+?)~~'),
    RegExp(r'==(.+?)=='),
    RegExp(r'`(.+?)`'),
    RegExp(r'\{\{[#=][0-9A-Fa-f]{6,8} (.+?)\}\}'),
    RegExp(r'\[\[([^\]|]+)(?:\|[^\]]+)?\]\]'),
  ]) {
    out = out.replaceAllMapped(re, (m) => m.group(1) ?? '');
  }
  return out;
}

pw.Widget? _tableWidget(Block b) => _tableGrid(TableData.from(b.content));

/// One grid, whether the table was a block of its own or an atom inside a
/// paragraph — printing must not be able to tell the two apart.
pw.Widget? _tableGrid(TableData t) {
  if (t.cells.isEmpty) return null;
  return pw.Table(
    border: pw.TableBorder.all(width: 0.5, color: PdfColors.grey600),
    children: [
      for (final r in t.cells)
        pw.TableRow(children: [
          for (final c in r)
            pw.Padding(
              padding: pw.EdgeInsets.all(3 * _fit),
              child: pw.Text(_stripInline(c),
                  style: pw.TextStyle(fontSize: 8 * _fit)),
            ),
        ]),
    ],
  );
}

pw.Widget? _imageWidget(AppState app, Block b, double h,
    {Uint8List? prerendered}) {
  final wPt = b.w / _pxPerPoint;
  final hPt = h / _pxPerPoint;

  // The picture, if it can be drawn at all. A missing blob or an image the PDF
  // encoder can't read (an odd PNG variant) must not take the whole export
  // down — and, since the text layer below is independent of it, must not take
  // the slide's *words* with it either. Losing the picture is bad; losing the
  // picture and silently losing everything written on it is worse.
  //
  // [prerendered] is an on-demand PDF slide's pixels, painted in the async
  // pass above; a stored image still reads its own blob here.
  pw.Widget? image;
  final ref = b.content['blob'] as String?;
  final bytes = prerendered ?? (ref == null ? null : app.blob(ref));
  if (bytes != null) {
    image = _pdfPicture(bytes,
        width: wPt, height: hPt, fit: pw.BoxFit.fill);
  }

  // An imported slide carries the text pdfium pulled out of it. Emitting it
  // closes the loop the importer opened: "the slide's text stays searchable"
  // was true inside Openote and stopped being true the moment the annotated
  // deck was exported to hand in — the picture went out, the words did not.
  final source = b.content['sourceText'];
  final searchable = source is String && source.trim().isNotEmpty
      ? _searchableLayer(source, wPt, hPt)
      : null;

  if (image == null) return searchable;
  if (searchable == null) return image;
  return pw.Stack(children: [image, searchable]);
}

/// The slide's text, present to a reader but not to the eye.
///
/// Rendering mode 3 is the PDF standard's own "neither fill nor stroke" — the
/// technique every OCR layer uses. The glyphs are real text operators in the
/// content stream, so Ctrl+F, copy-paste and any indexer see them; nothing is
/// painted, so the slide looks exactly as it did.
///
/// **What this layer is not:** per-word positioned. pdfium hands us the page's
/// text in reading order, not a box per word, so selecting part of the slide
/// gives you the whole slide's text rather than the phrase under the cursor.
/// Searching — which is what the feature promised — works either way, and
/// per-word geometry is a much larger piece of pdfium plumbing.
pw.Widget _searchableLayer(String text, double wPt, double hPt) => pw.SizedBox(
      width: wPt,
      height: hPt,
      child: pw.ClipRect(
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: _invisibleFontSize(wPt, hPt, text.length),
            renderingMode: PdfTextRenderingMode.invisible,
          ),
        ),
      ),
    );

/// A size at which [chars] characters fit inside [wPt]×[hPt].
///
/// Sized to fit rather than fixed, because the layer is clipped to the slide
/// and a font too large for a text-heavy slide would push the tail outside the
/// box — losing exactly the words a search was most likely to be for. Assumes
/// an average glyph around half the point size wide and lines at 1.2×, which is
/// close enough for a bound that only has to avoid overflow.
@visibleForTesting
double invisibleFontSize(double wPt, double hPt, int chars) =>
    _invisibleFontSize(wPt, hPt, chars);

double _invisibleFontSize(double wPt, double hPt, int chars) {
  if (chars <= 0) return 6;
  // capacity(s) ≈ (w / 0.5s) * (h / 1.2s) = w*h / 0.6s²  ⇒  s = √(w*h/0.6n)
  final s = math.sqrt((wPt * hPt) / (0.6 * chars));
  return s.clamp(0.5, 8.0);
}

/// Ink as stroked PDF paths.
///
/// A polyline through the sample points, stroked with a round join and cap,
/// rather than the tessellated variable-width outline the screen uses.
/// Reproducing perfect-freehand's outline as a filled path would be closer to
/// the screen, but it multiplies the point count by ~4 and a 65 000-stroke
/// notebook is already the biggest thing in the file — and at print resolution
/// the difference is a fraction of a millimetre of nib shape.
/// A graph, drawn as REAL PATHS rather than a picture of one.
///
/// The same route ink takes, for the same reason: a curve is a polyline, and a
/// vector PDF that rasterised it would print a blurry graph on a page where
/// everything else is sharp. It also means a printed graph is the same curve
/// the screen drew, sampled at print resolution.
///
/// This case existing at all is the point: five switches in this codebase skip
/// an unhandled block type in silence, and the last type added was left out of
/// three of them for a whole release — a graph would simply have been absent
/// from every PDF and every printout, with nothing to say so.
pw.Widget? _graphWidget(Block b, double h) {
  final latex = b.content['latex'] as String? ?? '';
  final source = graphSourceFromLatex(latex);
  if (!source.isOk) return null;
  // The same window the screen opens at, for a graph nobody has moved.
  final view = b.content['view'] == null
      ? initialViewFor(latex)
      : GraphView.fromJson(b.content['view']);
  final wpt = b.w / _pxPerPoint;
  final hpt = h / _pxPerPoint;
  // Print resolution, not screen: a curve is cheap and the page is not
  // redrawn per frame.
  final plot = source.verticalAt != null
      ? Plot(pieces: const [], view: view)
      : plotFunction(source.fn!, view,
          samples: (b.w * 2).clamp(2, 4000).round(),
          fitY: b.content['fitY'] != false);
  final v = plot.view;
  if (!v.isSane) return null;

  return pw.SizedBox(
    width: wpt,
    height: hpt,
    child: pw.CustomPaint(
      size: PdfPoint(wpt, hpt),
      painter: (canvas, size) {
        double px(double x) => (x - v.x0) / v.width * size.x;
        // PDF's y axis points UP from the bottom-left, which is the direction
        // maths uses — so this one, unlike the screen's, does not flip.
        double py(double y) => (y - v.y0) / v.height * size.y;

        canvas
          ..setStrokeColor(PdfColors.grey400)
          ..setLineWidth(0.3);
        // The same spacing, and the same walk, as the screen. Asking for a
        // flat eight lines printed a different graph from the one on the
        // page; adding the step up as it went could, far enough from zero,
        // fail to advance at all and never finish printing.
        final stepX = gridStep(v.width, target: math.max(3, b.w ~/ 90));
        final stepY = gridStep(v.height, target: math.max(3, h ~/ 60));
        for (final x in ticks(v.x0, v.x1, stepX)) {
          canvas
            ..moveTo(px(x), 0)
            ..lineTo(px(x), size.y);
        }
        for (final y in ticks(v.y0, v.y1, stepY)) {
          canvas
            ..moveTo(0, py(y))
            ..lineTo(size.x, py(y));
        }
        canvas.strokePath();

        canvas
          ..setStrokeColor(PdfColors.grey700)
          ..setLineWidth(0.6)
          ..moveTo(0, py(0).clamp(0, size.y))
          ..lineTo(size.x, py(0).clamp(0, size.y))
          ..moveTo(px(0).clamp(0, size.x), 0)
          ..lineTo(px(0).clamp(0, size.x), size.y)
          ..strokePath();

        canvas
          ..setStrokeColor(const PdfColor(0.11, 0.42, 0.66))
          ..setLineWidth(1)
          ..setLineCap(PdfLineCap.round)
          ..setLineJoin(PdfLineJoin.round);
        if (source.verticalAt != null) {
          canvas
            ..moveTo(px(source.verticalAt!), 0)
            ..lineTo(px(source.verticalAt!), size.y);
        }
        for (final piece in plot.pieces) {
          if (piece.length < 2) continue;
          canvas.moveTo(px(piece.first.dx), py(piece.first.dy));
          for (var k = 1; k < piece.length; k++) {
            canvas.lineTo(px(piece[k].dx), py(piece[k].dy));
          }
        }
        canvas.strokePath();
      },
    ),
  );
}

/// The line a substitute block prints, pulled out pure: PDF text goes in as
/// hex indices into an embedded subset font (see `debugFlowKinds`'s doc
/// comment), so no test in this file can search the finished bytes for a
/// word — this is the one place that string is actually built, and the one
/// a test can check directly.
@visibleForTesting
String substituteLine(Map<String, dynamic> content) {
  final latex = (content['latex'] as String? ?? '').trim();
  final at = substituteProjection(content);
  if (at == null) return latex;
  return '$latex   (${at.given} → ${at.answer})';
}

/// A substitute block, as plain text: the equation, and — once a value has
/// been typed in — what it works out to. The same "cheap and honest" choice
/// a graph's axes get, rather than trying to typeset the equation for a
/// single line that names its own variable anyway.
pw.Widget? _substituteWidget(Block b) {
  final latex = b.content['latex'] as String? ?? '';
  if (latex.isEmpty) return null;
  return pw.Text(substituteLine(b.content),
      style: const pw.TextStyle(fontSize: 10));
}

PdfColor _tint(String t, [double alpha = 1]) {
  final c = paperTint(t);
  return PdfColor(c.r, c.g, c.b, alpha);
}

/// A chart, drawn from the same marks as on the screen: its paths as paths,
/// its words as words.
pw.Widget _chartWidget(AppState app, Block b, double h) {
  final drawn = chartDrawing(b, ui.Size(b.w, h), app.strings);
  final ppp = _pxPerPoint;
  return pw.SizedBox(
    width: b.w / ppp,
    height: h / ppp,
    child: pw.Stack(children: [
      pw.CustomPaint(
        size: PdfPoint(b.w / ppp, h / ppp),
        painter: (canvas, size) {
          for (final m in drawn.marks.whereType<PathMark>()) {
            if (m.fill case final f?) {
              canvas
                ..saveContext()
                ..setGraphicState(PdfGraphicState(fillOpacity: m.alpha))
                ..setFillColor(_tint(f));
              _tracePath(canvas, m.path, ui.Offset.zero, size.y, ppp);
              canvas
                ..fillPath()
                ..restoreContext();
            }
            if (m.stroke case final s?) {
              canvas
                ..setStrokeColor(_tint(s))
                ..setLineWidth(m.width / ppp)
                ..setLineCap(PdfLineCap.round)
                ..setLineJoin(PdfLineJoin.round);
              _tracePath(canvas, m.dash ? dashed(m.path) : m.path,
                  ui.Offset.zero, size.y, ppp);
              canvas.strokePath();
            }
          }
        },
      ),
      for (final m in drawn.marks.whereType<WordMark>()) _chartWords(m, ppp),
    ]),
  );
}

/// Words lined up to a point. Their box is twice as wide as they are with the
/// point in its middle, so that turning it turns them about the point.
pw.Widget _chartWords(WordMark m, double ppp) {
  final wide = measureWords(m.words, m.size, m.bold) * 1.2 + 4;
  final high = m.size * 1.4;
  return pw.Positioned(
    left: (m.at.dx - wide) / ppp,
    top: (m.at.dy - high / 2) / ppp,
    child: pw.Transform.rotate(
      angle: -m.turn,
      child: pw.Container(
        width: wide * 2 / ppp,
        height: high / ppp,
        padding: pw.EdgeInsets.only(
            left: m.align < 0 ? wide / ppp : 0,
            right: m.align > 0 ? wide / ppp : 0),
        alignment: pw.Alignment(m.align.toDouble(), 0),
        child: pw.Text(m.words,
            maxLines: 1,
            style: pw.TextStyle(
                fontSize: m.size / ppp,
                color: _tint(m.color),
                fontWeight:
                    m.bold ? pw.FontWeight.bold : pw.FontWeight.normal)),
      ),
    ),
  );
}

pw.Widget? _inkWidget(Block b, double h) {
  final raw = (b.content['strokes'] as List?) ?? const [];
  if (raw.isEmpty) return null;
  final strokes = <Stroke>[];
  for (final s in raw) {
    if (s is Map) strokes.add(Stroke.fromJson(s.cast<String, dynamic>()));
  }
  if (strokes.isEmpty) return null;

  // Stroke coordinates are page-absolute; the widget is positioned at the
  // block's origin, so draw relative to it.
  final ox = b.x, oy = b.y;
  // Taken now: the painter runs when the document is saved, after the page's
  // scale has been put back.
  final ppp = _pxPerPoint;
  return pw.SizedBox(
    width: b.w / ppp,
    height: h / ppp,
    child: pw.CustomPaint(
      size: PdfPoint(b.w / ppp, h / ppp),
      painter: (canvas, size) {
        for (final s in strokes) {
          if (s.x.length < 2) continue;
          final c = s.colorHex == 'auto'
              ? const PdfColor(0.13, 0.12, 0.11)
              : _pdfColor(s.colorHex);
          canvas
            ..setStrokeColor(c)
            ..setLineWidth(
                (s.size * (s.tool == 'highlighter' ? 3 : 1)) / ppp)
            ..setLineCap(PdfLineCap.round)
            ..setLineJoin(PdfLineJoin.round)
            ..setGraphicState(PdfGraphicState(strokeOpacity: s.opacity));
          // PDF's y axis points UP from the bottom-left; the canvas's points
          // down from the top-left. Flip inside the block's own box.
          double fy(double v) => size.y - (v - oy) / ppp;
          canvas.moveTo((s.x.first - ox) / ppp, fy(s.y.first));
          for (var i = 1; i < s.x.length && i < s.y.length; i++) {
            canvas.lineTo((s.x[i] - ox) / ppp, fy(s.y[i]));
          }
          canvas.strokePath();
        }
      },
    ),
  );
}

// ── Flowcharts ────────────────────────────────────────────────────────────

/// The colour a shape or an arrow is drawn in on paper: the light theme's.
PdfColor _flowColor(Block b) {
  final v = b.content['color'];
  final c = v is! String || v.isEmpty
      ? OnoteSurfaces.light.textSecondary
      : onoteColorFromHex(v) ?? sectionColorFor(v, false);
  return PdfColor(c.r, c.g, c.b);
}

/// Put [path] on a PDF canvas, in the page px it is measured in. [at] is the
/// top-left of the widget drawing it, whose box is [height] points tall.
void _tracePath(
    PdfGraphics canvas, ui.Path path, ui.Offset at, double height, double ppp) {
  // PDF's y points up from the bottom-left.
  double x(ui.Offset p) => (p.dx - at.dx) / ppp;
  double y(ui.Offset p) => height - (p.dy - at.dy) / ppp;
  for (final (:points, :closed) in tracedPath(path)) {
    if (points.isEmpty) continue;
    canvas.moveTo(x(points.first), y(points.first));
    for (final p in points.skip(1)) {
      canvas.lineTo(x(p), y(p));
    }
    if (closed) canvas.closePath();
  }
}

pw.Widget _flowShapeWidget(
    AppState app, Block b, double h, Map<String, Uint8List> maths) {
  final kind = FlowShape.ofBlock(b), ppp = _pxPerPoint;
  final rect = ui.Rect.fromLTWH(0, 0, b.w, h);
  final line = _flowColor(b);
  final words = flowPictureIn(b) != null
      ? _textWidget(app, b, maths)
      : _plainTextWidget(b, maths: maths);
  return pw.SizedBox(
    width: b.w / ppp,
    height: h / ppp,
    child: pw.CustomPaint(
      size: PdfPoint(b.w / ppp, h / ppp),
      painter: (canvas, size) {
        final outline = flowOutline(kind, rect.deflate(kFlowLine / 2));
        final inner = flowInnerLines(kind, rect.deflate(kFlowLine / 2));
        // White, not clear, for a shape without a colour: what runs under it
        // on the page does not show through it there either.
        double tint(double v) => b.content['color'] == null ? 1 : 1 - (1 - v) * .14;
        canvas
          ..setFillColor(
              PdfColor(tint(line.red), tint(line.green), tint(line.blue)))
          ..setStrokeColor(line)
          ..setLineWidth(kFlowLine / ppp)
          ..setLineJoin(PdfLineJoin.round);
        if (!flowHasOutline(kind)) return;
        _tracePath(canvas, outline, ui.Offset.zero, size.y, ppp);
        flowIsHollow(kind) ? canvas.strokePath() : canvas.fillAndStrokePath();
        if (inner != null) {
          _tracePath(canvas, inner, ui.Offset.zero, size.y, ppp);
          canvas.strokePath();
        }
      },
      child: words == null
          ? null
          : pw.Align(
              alignment: flowTextFromTop(kind)
                  ? pw.Alignment.topCenter
                  : pw.Alignment.center,
              child: pw.Transform.translate(
                offset: PdfPoint(0, flowTextFromTop(kind)
                    ? -7 / ppp
                    : -flowTextShift(kind, b.w, h) / ppp),
                child: pw.SizedBox(
                    width: flowTextWidth(kind, b.w) / ppp, child: words),
              ),
            ),
    ),
  );
}

pw.Widget _flowArrowWidget(
    Block b, FlowPath path, Map<String, Uint8List> maths) {
  final ppp = _pxPerPoint, at = ui.Offset(b.x, b.y), h = b.h ?? 0;
  final heads = FlowHeads.of(b.content['heads']);
  final color = _flowColor(b);
  final words = _plainTextWidget(b, maths: maths);
  final arrow = pw.CustomPaint(
    size: PdfPoint(b.w / ppp, h / ppp),
    painter: (canvas, size) {
      canvas
        ..setStrokeColor(color)
        ..setFillColor(color)
        ..setLineWidth(kFlowLine / ppp)
        ..setLineCap(PdfLineCap.round)
        ..setLineJoin(PdfLineJoin.round);
      if (b.content['dash'] == true) {
        canvas.setLineDashPattern([6 / ppp, 5 / ppp]);
      }
      _tracePath(canvas, path.line(heads), at, size.y, ppp);
      canvas
        ..strokePath()
        ..setLineDashPattern();
      final prongs = path.headLines(heads);
      if (prongs != null) {
        _tracePath(canvas, prongs, at, size.y, ppp);
        canvas.strokePath();
      }
      if (heads != FlowHeads.none) {
        _tracePath(canvas, path.headShapes(heads), at, size.y, ppp);
        canvas.fillPath();
      }
    },
  );
  const room = 220.0; // as wide as the words are let run on the page
  final mid = path.middle - at;
  return pw.SizedBox(
    width: b.w / ppp,
    height: h / ppp,
    child: pw.Stack(overflow: pw.Overflow.visible, children: [
      arrow,
      if (words != null)
        pw.Positioned(
          left: (mid.dx - room / 2) / ppp,
          top: (mid.dy - 100) / ppp,
          child: pw.SizedBox(
            width: room / ppp,
            height: 200 / ppp,
            child: pw.Center(
              child: pw.Container(
                color: PdfColors.white,
                padding: pw.EdgeInsets.symmetric(
                    horizontal: 6 / ppp, vertical: 2 / ppp),
                child: words,
              ),
            ),
          ),
        ),
    ]),
  );
}

PdfColor _pdfColor(String hex) {
  final c = colorFromHex(hex);
  return PdfColor(c.r, c.g, c.b);
}

/// The document theme, using the bundled Inter so exported text carries the
/// same glyph coverage the app has — a maths note full of ∀ ∃ ⊆ would otherwise
/// export with holes in it, since the PDF standard fonts are Latin-1 only.
/// The embedded monospace face, once the theme has loaded it. Null in a test
/// harness with no assets, where [_textWidget] falls back to Courier.
pw.Font? _mono;

/// Faces borrowed from the operating system so writing that is not Latin
/// survives the export.
///
/// Inter covers Latin, Greek and Cyrillic and nothing else — so a note with
/// Chinese, Japanese, Korean, Arabic, Hebrew, Thai or Devanagari in it came
/// out blank. The `pdf` package does not substitute for a glyph the embedded
/// font lacks; it has to be handed an alternative.
///
/// BORROWED, not bundled, and that is a trade made deliberately: a CJK face
/// alone is 16 MB or more, which would roughly double an install already
/// larger than the user wants (`docs/planning/archive/install-size-findings.md`).
/// Every desktop that can DISPLAY these scripts already has a font for them, so
/// the export reads one off disk when it needs one and embeds only the glyphs
/// used.
///
/// All best-effort: a missing path, a format the encoder will not read, a
/// locked file — each is skipped. An export that loses a script is bad; one
/// that fails outright because a font moved is worse.
///
/// **What this reaches, and what it does not.** Greek, Cyrillic, Arabic,
/// Hebrew, Thai and the Indic scripts are covered on every desktop. Chinese,
/// Japanese and Korean usually are NOT on Windows or macOS, because the system
/// faces for them are `.ttc` collections the encoder cannot read; on Linux,
/// Noto's plain OTF build does work. Bundling a CJK face would fix it
/// everywhere and cost 16 MB — a decision that belongs with the install-size
/// work, not here.
Future<List<pw.Font>> _systemFallbacks() async {
  final cached = _systemFallbackCache;
  if (cached != null) return cached;
  // **No `.ttc`.** A TrueType Collection holds several faces in one file and
  // the `pdf` package's parser cannot read one — and it fails at LAYOUT, deep
  // inside `Document.save`, not when the bytes are loaded. So a collection in
  // this list does not degrade an export, it destroys it. That rules out most
  // of Windows' and macOS's CJK faces, which are all collections.
  final candidates = <String>[
    // Windows. Tahoma is the wide one: Greek, Cyrillic, Arabic, Hebrew, Thai.
    r'C:\Windows\Fonts\tahoma.ttf',
    r'C:\Windows\Fonts\Nirmala.ttf', // Devanagari and the Indic scripts
    r'C:\Windows\Fonts\malgun.ttf', // Korean
    // macOS.
    '/Library/Fonts/Arial Unicode.ttf',
    '/System/Library/Fonts/Supplemental/Arial Unicode.ttf',
    // Linux, where Noto is the near-universal answer and ships as plain TTF.
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    '/usr/share/fonts/truetype/noto/NotoSansArabic-Regular.ttf',
    '/usr/share/fonts/truetype/noto/NotoSansDevanagari-Regular.ttf',
    '/usr/share/fonts/opentype/noto/NotoSansCJKsc-Regular.otf',
  ];
  final out = <pw.Font>[];
  for (final path in candidates) {
    if (out.length >= 3) break; // enough coverage; each one costs memory
    try {
      if (path.endsWith('.ttc')) continue; // see above
      final f = File(path);
      if (!f.existsSync()) continue;
      out.add(pw.Font.ttf(ByteData.sublistView(await f.readAsBytes())));
    } catch (_) {
      // Unreadable, or a format the encoder rejects — try the next.
    }
  }
  return _systemFallbackCache = out;
}

List<pw.Font>? _systemFallbackCache;

Future<pw.ThemeData?> _theme() async {
  try {
    final regular = pw.Font.ttf(
        await rootBundle.load('assets/fonts/inter/Inter-Regular.ttf'));
    final bold = pw.Font.ttf(
        await rootBundle.load('assets/fonts/inter/Inter-SemiBold.ttf'));
    final italic = pw.Font.ttf(
        await rootBundle.load('assets/fonts/inter/Inter-Italic.ttf'));
    // The app's own code face, embedded. `pw.Font.courier()` is a PDF base-14
    // font and costs no embedding, which is why it was reached for — but it is
    // WinAnsi only, so a code block containing an arrow, an accent or a box
    // character loses those glyphs on the way out. Alignment IS the content in
    // a code block; silently dropping characters from one is worse than the
    // ~270 KB.
    _mono = pw.Font.ttf(await rootBundle
        .load('assets/fonts/jetbrains-mono/JetBrainsMono-Regular.ttf'));
    return pw.ThemeData.withFont(
      base: regular,
      bold: bold,
      italic: italic,
      fontFallback: [if (_mono != null) _mono!, ...await _systemFallbacks()],
    );
  } catch (_) {
    // No bundled font (a test harness without assets): fall back to the PDF
    // standard faces rather than failing the export.
    return null;
  }
}
