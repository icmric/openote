/// Puts a [Drawing] on the page.
library;

import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../model/drawing.dart';
import '../theme/onote_theme.dart' show onoteDefaultPrimary, onoteFontFallback;
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import '../ui/color_picker.dart' show onoteColorFromHex;

/// What a drawing's colours are here.
Color Function(String) tintsIn(BuildContext context) {
  final s = context.surfaces, accent = Theme.of(context).colorScheme.primary;
  return (t) => switch (t) {
        Tint.text => s.textPrimary,
        Tint.soft => s.textSecondary,
        Tint.faint => s.border,
        Tint.page => s.canvas,
        Tint.accent => accent,
        _ => onoteColorFromHex(t) ?? sectionColorIn(context, t),
      };
}

/// And on paper, or in a file somebody else will open: the light theme's.
Color paperTint(String t) => switch (t) {
      Tint.text => OnoteSurfaces.light.textPrimary,
      Tint.soft => OnoteSurfaces.light.textSecondary,
      Tint.faint => OnoteSurfaces.light.border,
      Tint.page => OnoteSurfaces.light.canvas,
      Tint.accent => onoteDefaultPrimary(Brightness.light),
      _ => onoteColorFromHex(t) ?? sectionColorFor(t, false),
    };

const _face = TextStyle(
    fontFamily: 'Inter', fontFamilyFallback: onoteFontFallback, height: 1.2);

TextPainter _painted(String words, double size, bool bold, Color? color,
        [bool mono = false]) =>
    TextPainter(
      text: TextSpan(
          text: words,
          style: _face.copyWith(
              fontFamily: mono ? 'JetBrains Mono' : null,
              fontSize: size,
              color: color,
              fontWeight: bold ? FontWeight.w600 : FontWeight.w400)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

final _widths = <(String, double, bool, bool), double>{};

/// The width words come out at. Remembered: a chart asks for the same ones
/// every time a number in it changes.
double measureWords(String words, double size, bool bold,
    {bool mono = false}) {
  if (_widths.length > 4000) _widths.clear();
  return _widths[(words, size, bold, mono)] ??= () {
    final p = _painted(words, size, bold, null, mono);
    final w = p.width;
    p.dispose();
    return w;
  }();
}

/// [line] in dashes, or as it is for no [dash].
Path dashed(Path line, Dash? dash) {
  if (dash == null) return line;
  final (on, off) = dash;
  final out = Path();
  for (final m in line.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += on + off) {
      out.addPath(m.extractPath(d, math.min(d + on, m.length)), Offset.zero);
    }
  }
  return out;
}

/// [pictures] holds each [PictureMark], opened. One that is not there is left
/// out.
void paintDrawing(Canvas canvas, Drawing drawing, Color Function(String) tint,
    {Map<PictureMark, ui.Image> pictures = const {}}) {
  for (final m in drawing.marks) {
    switch (m) {
      case PathMark():
        if (m.fill case final f?) {
          canvas.drawPath(
              m.path, Paint()..color = tint(f).withValues(alpha: m.alpha));
        }
        if (m.stroke case final s?) {
          canvas.drawPath(
              dashed(m.path, m.dash),
              Paint()
                ..color = tint(s)
                ..style = PaintingStyle.stroke
                ..strokeWidth = m.width
                ..strokeCap = StrokeCap.round
                ..strokeJoin = StrokeJoin.round);
        }
      case WordMark():
        final p = _painted(m.words, m.size, m.bold, tint(m.color));
        canvas
          ..save()
          ..translate(m.at.dx, m.at.dy)
          ..rotate(m.turn);
        p.paint(canvas,
            Offset(-p.width * (m.align + 1) / 2, -p.height / 2));
        canvas.restore();
        p.dispose();
      case PictureMark():
        if (pictures[m] case final i?) {
          canvas.drawImageRect(
              i,
              Rect.fromLTWH(0, 0, i.width.toDouble(), i.height.toDouble()),
              m.at,
              Paint()..filterQuality = FilterQuality.medium);
        }
    }
  }
}

class DrawingPainter extends CustomPainter {
  DrawingPainter(this.drawing, this.tint, this.theme);
  final Drawing drawing;
  final Color Function(String) tint;

  /// Stands for [tint], which is a new function each build.
  final Object theme;

  @override
  void paint(Canvas canvas, Size size) => paintDrawing(canvas, drawing, tint);

  @override
  bool shouldRepaint(DrawingPainter old) =>
      !identical(old.drawing, drawing) || old.theme != theme;
}

/// A drawing whose parts say what they are when they are pointed at.
class DrawingView extends StatefulWidget {
  const DrawingView(this.drawing, {super.key, this.at});
  final Drawing drawing;

  /// Says what is here, wherever the pointer is: it is being pulled.
  final Offset? at;

  @override
  State<DrawingView> createState() => _DrawingViewState();
}

class _DrawingViewState extends State<DrawingView> {
  Spot? _on;
  Offset _at = Offset.zero;

  @override
  void didUpdateWidget(DrawingView old) {
    super.didUpdateWidget(old);
    if (!identical(old.drawing, widget.drawing)) _on = null;
    if (widget.at case final at?) {
      _on = widget.drawing.spots.lastWhereOrNull((x) => x.area.contains(at));
      _at = at;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final d = widget.drawing;
    return MouseRegion(
      onHover: (e) {
        // The last drawn is the one on top.
        final on = d.spots
            .lastWhereOrNull((x) => x.area.contains(e.localPosition));
        if (on == null && _on == null) return;
        setState(() {
          _on = on;
          _at = e.localPosition;
        });
      },
      onExit: (_) => setState(() => _on = null),
      child: CustomPaint(
        size: d.size,
        painter: DrawingPainter(d, tintsIn(context), s),
        foregroundPainter: _on == null
            ? null
            : _SayPainter(_on!, _at, d.size, s),
      ),
    );
  }
}

extension<T> on List<T> {
  T? lastWhereOrNull(bool Function(T) test) {
    for (var i = length - 1; i >= 0; i--) {
      if (test(this[i])) return this[i];
    }
    return null;
  }
}

/// The part pointed at, outlined, and what it is beside the pointer.
class _SayPainter extends CustomPainter {
  _SayPainter(this.spot, this.at, this.room, this.s);
  final Spot spot;
  final Offset at;
  final Size room;
  final OnoteSurfaces s;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
        spot.area, Paint()..color = s.textPrimary.withValues(alpha: .07));
    final p = TextPainter(
      text: TextSpan(
          text: spot.says,
          style: _face.copyWith(fontSize: 12, height: 1.4, color: s.raised)),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 220);
    final w = p.width + 16, h = p.height + 10;
    final x = (at.dx + 12 + w > room.width ? at.dx - 12 - w : at.dx + 12)
        .clamp(0.0, math.max(0.0, room.width - w))
        .toDouble();
    final y = (at.dy - h - 8 < 0 ? at.dy + 16 : at.dy - h - 8).toDouble();
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x, y, w, h), const Radius.circular(OnoteRadius.sm)),
        Paint()..color = s.textPrimary);
    p
      ..paint(canvas, Offset(x + 8, y + 5))
      ..dispose();
  }

  @override
  bool shouldRepaint(_SayPainter old) => old.at != at || old.spot != spot;
}
