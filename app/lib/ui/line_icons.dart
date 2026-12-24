import 'package:flutter/material.dart';

import '../theme/tokens.dart';

/// Icons drawn as lines, for symbols Material does not have, so they match
/// the design board rather than the nearest Material stand-in (owner, 1 Dec
/// 2026: "we need to be making sure we keep parity here").
///
/// Drawn on a 24-unit square, as Material's icons are, with a 2.4-unit
/// stroke: a touch heavier than a Material outlined icon's 2, because a lone
/// symbol has less ink than an icon with a frame and read thin beside them
/// at 2 (owner, 1 Dec 2026: "still feels a touch thin").
enum LineGlyph {
  plusMinus,
  lessOrEqual,
  integral,
  alpha,
  elementOf,
  function,
  box,

  /// Snap: two corners, one inside the other, and the point they meet at.
  snap,

  /// Subjects (the Equation tab): an open book.
  subjects,

  /// A flowchart's arrow: the way it runs, its heads, and its line.
  routeElbow,
  routeStraight,
  routeCurve,
  headEnd,
  headBoth,
  headMany,
  lineSolid,
  lineDashed,
}

/// [glyph] at the surrounding [IconTheme]'s size and colour, as an `Icon`
/// would be.
class LineIcon extends StatelessWidget {
  const LineIcon(this.glyph, {super.key});
  final LineGlyph glyph;

  @override
  Widget build(BuildContext context) {
    final t = IconTheme.of(context);
    final size = t.size ?? 24;
    return IgnorePointer(
      child: CustomPaint(
        size: Size.square(size),
        painter:
            _LinePainter(glyph, t.color ?? context.surfaces.textPrimary),
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  _LinePainter(this.glyph, this.color);
  final LineGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path();
    switch (glyph) {
      case LineGlyph.plusMinus:
        path
          ..moveTo(6, 10)
          ..lineTo(18, 10)
          ..moveTo(12, 4)
          ..lineTo(12, 16)
          ..moveTo(6, 20)
          ..lineTo(18, 20);
      case LineGlyph.lessOrEqual:
        path
          ..moveTo(18, 4)
          ..lineTo(6, 10)
          ..lineTo(18, 16)
          ..moveTo(6, 20)
          ..lineTo(18, 20);
      case LineGlyph.integral:
        path
          ..moveTo(16.5, 4.5)
          ..cubicTo(15.5, 2.8, 12.5, 3.2, 12.5, 6.5)
          ..lineTo(11.5, 17.5)
          ..cubicTo(11.5, 20.8, 8.5, 21.2, 7.5, 19.5);
      case LineGlyph.alpha:
        path
          ..moveTo(19, 18)
          ..cubicTo(16.5, 18, 15.2, 15, 14.2, 12)
          ..cubicTo(13.2, 9, 11.8, 7, 9.2, 7)
          ..cubicTo(6.6, 7, 5, 9.5, 5, 12.5)
          ..cubicTo(5, 15.5, 6.8, 18, 9.2, 18)
          ..cubicTo(12, 18, 14.5, 14.5, 15.5, 11)
          ..lineTo(16.8, 7);
      case LineGlyph.elementOf:
        path
          ..moveTo(18, 5)
          ..lineTo(12, 5)
          ..arcToPoint(const Offset(12, 19),
              radius: const Radius.circular(7), clockwise: false)
          ..lineTo(18, 19)
          ..moveTo(5.5, 12)
          ..lineTo(16, 12);
      case LineGlyph.function:
        path
          // f
          ..moveTo(6.8, 5)
          ..cubicTo(5.9, 3.8, 4, 4.2, 4, 6.5)
          ..lineTo(4, 19)
          ..moveTo(2, 10)
          ..lineTo(6.2, 10)
          // ( x )
          ..moveTo(11.6, 7)
          ..quadraticBezierTo(9.2, 12.5, 11.6, 18)
          ..moveTo(13.4, 10)
          ..lineTo(17.2, 16)
          ..moveTo(17.2, 10)
          ..lineTo(13.4, 16)
          ..moveTo(19.2, 7)
          ..quadraticBezierTo(21.6, 12.5, 19.2, 18);
      case LineGlyph.box:
        path.addRRect(RRect.fromLTRBR(5, 5, 19, 19, const Radius.circular(2)));
      case LineGlyph.snap:
        // The board's `i-snap`.
        path
          ..moveTo(4, 4)
          ..lineTo(4, 20)
          ..lineTo(20, 20)
          ..moveTo(9, 4)
          ..lineTo(9, 15)
          ..lineTo(20, 15)
          ..addOval(Rect.fromCircle(center: const Offset(9, 15), radius: 1.6));
      case LineGlyph.subjects:
        // The board's `i-subj`: two pages meeting at the spine.
        path
          ..moveTo(4, 5)
          ..lineTo(10, 5)
          ..arcToPoint(const Offset(12, 7), radius: const Radius.circular(2))
          ..lineTo(12, 20)
          ..arcToPoint(const Offset(10, 18),
              radius: const Radius.circular(2), clockwise: false)
          ..lineTo(4, 18)
          ..close()
          ..moveTo(20, 5)
          ..lineTo(14, 5)
          ..arcToPoint(const Offset(12, 7),
              radius: const Radius.circular(2), clockwise: false)
          ..lineTo(12, 20)
          ..arcToPoint(const Offset(14, 18), radius: const Radius.circular(2))
          ..lineTo(20, 18)
          ..close();
      case LineGlyph.routeElbow:
        path
          ..moveTo(4, 5)
          ..lineTo(12, 5)
          ..lineTo(12, 19)
          ..lineTo(20, 19);
      case LineGlyph.routeStraight:
        path
          ..moveTo(4, 19)
          ..lineTo(20, 5);
      case LineGlyph.routeCurve:
        path
          ..moveTo(4, 19)
          ..cubicTo(14, 19, 10, 5, 20, 5);
      case LineGlyph.headEnd:
        path
          ..moveTo(3, 12)
          ..lineTo(20, 12)
          ..moveTo(14, 6)
          ..lineTo(20, 12)
          ..lineTo(14, 18);
      case LineGlyph.headBoth:
        path
          ..moveTo(4, 12)
          ..lineTo(20, 12)
          ..moveTo(15, 7)
          ..lineTo(20, 12)
          ..lineTo(15, 17)
          ..moveTo(9, 7)
          ..lineTo(4, 12)
          ..lineTo(9, 17);
      case LineGlyph.headMany:
        path
          ..moveTo(4, 12)
          ..lineTo(20, 12)
          ..moveTo(20, 6)
          ..lineTo(12, 12)
          ..lineTo(20, 18);
      case LineGlyph.lineSolid:
        path
          ..moveTo(3, 12)
          ..lineTo(21, 12);
      case LineGlyph.lineDashed:
        path
          ..moveTo(3, 12)
          ..lineTo(6, 12)
          ..moveTo(10.5, 12)
          ..lineTo(13.5, 12)
          ..moveTo(18, 12)
          ..lineTo(21, 12);
    }
    canvas.drawPath(path, pen);
  }

  @override
  bool shouldRepaint(_LinePainter old) =>
      old.glyph != glyph || old.color != color;
}
