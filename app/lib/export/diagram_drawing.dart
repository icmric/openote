/// Diagrams on a page as one [Drawing], for saving as a picture.
library;

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart' show SvgBytesLoader, vg;

import '../canvas/drawing_view.dart';
import '../canvas/flow_view.dart';
import '../core/picture_bytes.dart' show looksLikeSvg, svgToDraw;
import '../editor/chart_block_view.dart' show chartDrawing;
import '../ink/ink_storage.dart';
import '../l10n/l10n.dart';
import '../editor/onote_text_editor.dart' show kCentredInset;
import '../model/block_metrics.dart';
import '../model/drawing.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import '../state/app_state.dart';
import '../state/chart_ops.dart' show kChartSize;
import '../theme/onote_theme.dart';
import 'widget_raster.dart';

const double _edge = 16;

/// [of] (shapes, arrows and charts) with [_edge] of empty page round them.
/// Colours are paper's. Null when there is nothing among them to draw.
Future<Drawing?> diagramDrawing(AppState app, List<Block> of, L l,
    {double edge = _edge}) async {
  final scene = flowSceneOf(of);
  final under = <Mark>[], over = <Mark>[];
  Rect? all;
  void cover(Rect r) => all = all?.expandToInclude(r) ?? r;

  for (final b in of) {
    switch (b.type) {
      case BlockType.connector:
        final path = scene.pathOf(b);
        final heads = FlowHeads.of(b.content['heads']);
        final c = _colour(b);
        cover(path.bounds.inflate(8));
        under.add(PathMark(path.line(heads),
            stroke: c, width: kFlowLine, dash: b.content['dash'] == true));
        if (path.headLines(heads) case final p?) {
          under.add(PathMark(p, stroke: c, width: kFlowLine));
        }
        if (heads != FlowHeads.none) {
          under.add(PathMark(path.headShapes(heads), fill: c));
        }
        final lines = _wrapped(b, 220);
        if (lines.isEmpty && !_rich(b)) continue;
        final words = await _words(app, b, 220, (size) {
          return Rect.fromCenter(
              center: path.middle, width: size.width, height: size.height);
        });
        cover(words.$1.inflate(6));
        over
          ..add(PathMark(Path()..addRect(words.$1.inflate(3)), fill: Tint.page))
          ..addAll(words.$2);
      case BlockType.shape:
        final kind = FlowShape.ofBlock(b), r = flowRectOf(b);
        cover(r);
        final inside = r.deflate(kFlowLine / 2);
        final outline = flowOutline(kind, inside), c = _colour(b);
        if (!flowIsHollow(kind)) over.add(PathMark(outline, fill: Tint.page));
        if (!flowIsHollow(kind) && '${b.content['color'] ?? ''}'.isNotEmpty) {
          over.add(PathMark(outline, fill: c, alpha: .14));
        }
        if (flowHasOutline(kind)) {
          over.add(PathMark(outline, stroke: c, width: kFlowLine));
        }
        if (flowInnerLines(kind, inside) case final p?) {
          over.add(PathMark(p, stroke: c, width: kFlowLine));
        }
        final (_, marks) = await _words(app, b, flowTextWidth(kind, r.width), (s) {
          final shift = flowTextShift(kind, r.width, r.height);
          return flowTextFromTop(kind)
              ? Rect.fromLTWH(
                  r.center.dx - s.width / 2, r.top + 7, s.width, s.height)
              : Rect.fromCenter(
                  center: r.center.translate(0, shift),
                  width: s.width,
                  height: s.height);
        });
        over.addAll(marks);
      case BlockType.chart:
        final r = Rect.fromLTWH(b.x, b.y, b.w, b.h ?? kChartSize.height);
        cover(r);
        for (final m in chartDrawing(b, r.size, l).marks) {
          over.add(_moved(m, r.topLeft));
        }
      case BlockType.ink:
        // Lines that came with it, or were drawn on it.
        for (final j in InkStorage.strokesOf(b.content)) {
          final s = Stroke.fromJson((j as Map).cast<String, dynamic>());
          if (s.x.isEmpty) continue;
          final line = Path()..moveTo(s.x.first, s.y.first);
          for (var i = 1; i < s.x.length; i++) {
            line.lineTo(s.x[i], s.y[i]);
          }
          cover(line.getBounds().inflate(s.size));
          final c = s.colorHex.replaceFirst('#', '');
          over.add(PathMark(line,
              stroke: RegExp(r'^[0-9a-fA-F]{6}').stringMatch(c) ?? Tint.text,
              width: s.size));
        }
      default:
        break;
    }
  }
  final box = all?.inflate(edge);
  if (box == null) return null;
  return Drawing(box.size, [
    PathMark(Path()..addRect(Offset.zero & box.size), fill: Tint.page),
    for (final m in under) _moved(m, -box.topLeft),
    for (final m in over) _moved(m, -box.topLeft),
  ]);
}

String _colour(Block b) {
  final c = b.content['color'];
  return c is String && c.isNotEmpty ? c : Tint.soft;
}

Mark _moved(Mark m, Offset by) => switch (m) {
      PathMark() => PathMark(m.path.shift(by),
          fill: m.fill,
          alpha: m.alpha,
          stroke: m.stroke,
          width: m.width,
          dash: m.dash),
      WordMark() => WordMark(m.words, m.at + by,
          size: m.size,
          align: m.align,
          color: m.color,
          bold: m.bold,
          turn: m.turn),
      PictureMark() => PictureMark(m.png, m.at.shift(by)),
    };

String _textOf(Block b) => '${b.content['text'] ?? ''}'.trim();

/// Whether what it says is more than plain words: bold, a list, an equation.
bool _rich(Block b) {
  final t = _textOf(b);
  return t.isNotEmpty && plainTextOf(t).trim() != t;
}

TextStyle _style(Block b) => TextStyle(
    fontFamily: 'Inter',
    fontSize: (b.content['fontSize'] as num?)?.toDouble() ?? kFlowFontPx,
    height: kFlowLineHeight);

/// The words of [b] in lines no wider than [room].
List<String> _wrapped(Block b, double room) {
  final text = plainTextOf(_textOf(b)).trim();
  if (text.isEmpty) return const [];
  final p = TextPainter(
      text: TextSpan(text: text, style: _style(b)),
      textDirection: TextDirection.ltr)
    ..layout(maxWidth: room);
  final out = <String>[];
  for (var at = 0; at < text.length;) {
    final r = p.getLineBoundary(TextPosition(offset: at));
    out.add(text.substring(r.start, r.end).trimRight());
    // Past the line's own end, which it does not count.
    at = math.max(r.end, at + 1);
    if (r.end < text.length && text[r.end] == '\n') at = r.end + 1;
  }
  p.dispose();
  return out;
}

/// [bytes] as something a canvas draws, or null when it is not a picture: a
/// drawing made of lines is painted [size] big.
Future<Uint8List?> _drawable(Uint8List? bytes, Size size) async {
  if (bytes == null) return null;
  try {
    if (!looksLikeSvg(bytes)) {
      (await ui.instantiateImageCodec(bytes)).dispose();
      return bytes;
    }
    final info = await vg.loadPicture(SvgBytesLoader(svgToDraw(bytes)), null);
    const sharp = 3.0;
    final recorder = ui.PictureRecorder();
    Canvas(recorder)
      ..scale(size.width * sharp / info.size.width,
          size.height * sharp / info.size.height)
      ..drawPicture(info.picture);
    info.picture.dispose();
    final image = await recorder.endRecording().toImage(
        (size.width * sharp).ceil(), (size.height * sharp).ceil());
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    return data?.buffer.asUint8List();
  } catch (_) {
    return null;
  }
}

/// What [b] says, in the box [place] gives for its size: plain words as words,
/// anything more as a picture of what is on the page.
Future<(Rect, List<Mark>)> _words(AppState app, Block b, double room,
    Rect Function(Size) place) async {
  if (flowPictureIn(b) case final p?) {
    final size = p.size ?? Size(room, room);
    final shown = size.width > room
        ? Size(room, size.height * room / size.width)
        : size;
    final png = await _drawable(app.blob(p.hash), shown);
    final under = Block.fromJson(b.toJson())
      ..content = {...b.content, 'text': p.words};
    var words = const <Mark>[];
    late Rect all;
    await _words(app, under, room, (s) {
      all = place(Size(math.max(shown.width, s.width),
          shown.height + (p.words.isEmpty ? 0 : s.height)));
      return Rect.fromLTWH(all.center.dx - s.width / 2,
          all.top + shown.height, s.width, s.height);
    }).then((w) => words = w.$2);
    return (
      all,
      [
        if (png != null)
          PictureMark(
              png,
              Rect.fromLTWH(all.center.dx - shown.width / 2, all.top,
                  shown.width, shown.height)),
        ...words,
      ]
    );
  }
  final lines = _wrapped(b, room);
  if (_rich(b)) {
    const sharp = 3.0;
    final png = await rasteriseOffscreen(
        Theme(
          data: onoteTheme(Brightness.light),
          child: Builder(
              builder: (context) => b.type == BlockType.connector
                  ? IntrinsicWidth(child: flowWords(context, b))
                  : SizedBox(width: room, child: flowWords(context, b))),
        ),
        maxWidth: room,
        pixelRatio: sharp);
    if (png != null) {
      final d = await ui.instantiateImageCodec(png);
      final image = (await d.getNextFrame()).image;
      final size = Size(image.width / sharp, image.height / sharp);
      image.dispose();
      final at = place(size);
      return (at, [PictureMark(png, at)]);
    }
  }
  if (lines.isEmpty) return (place(Size.zero), const <Mark>[]);
  final size = _style(b).fontSize!, high = size * kFlowLineHeight;
  final fromLeft =
      b.type == BlockType.shape && flowTextFromTop(FlowShape.ofBlock(b));
  final wide = lines.fold(
      0.0, (w, t) => math.max(w, measureWords(t, size, false)));
  final at = place(Size(fromLeft ? room : wide, high * lines.length));
  return (
    at,
    [
      for (final (i, t) in lines.indexed)
        if (t.isNotEmpty)
          WordMark(
              t,
              Offset(fromLeft ? at.left + kCentredInset.left : at.center.dx,
                  at.top + high * (i + .5)),
              size: size,
              align: fromLeft ? -1 : 0)
    ]
  );
}

/// [d] as a PNG, [sharp] dots to the page's one.
Future<List<int>?> drawingToPng(Drawing d, {double sharp = 3}) async {
  // No longer on a side than a picture may be.
  final most = math.max(d.size.width, d.size.height);
  final by = math.min(sharp, 8000 / math.max(1, most));
  final pictures = <PictureMark, ui.Image>{};
  for (final m in d.marks.whereType<PictureMark>()) {
    final codec = await ui.instantiateImageCodec(m.png);
    pictures[m] = (await codec.getNextFrame()).image;
  }
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..scale(by);
  paintDrawing(canvas, d, paperTint, pictures: pictures);
  final picture = recorder.endRecording();
  final image = await picture.toImage(
      (d.size.width * by).ceil(), (d.size.height * by).ceil());
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  for (final i in pictures.values) {
    i.dispose();
  }
  return data?.buffer.asUint8List();
}
