import 'package:flutter/material.dart';

import 'onote_theme.dart';

/// **Seasonal decorations**: small, time-limited touches driven by the device
/// clock, on top of whichever appearance is in use. Not an appearance: the
/// student's colours are never changed, and Settings ▸ Appearance can turn the
/// whole layer off.
///
/// One occasion so far: a small hat on the notebook icon, from a week before
/// Christmas to three days after (18 to 28 December).
enum Festival { christmas }

/// The clock the layer reads. Tests replace it; widgets never call
/// `DateTime.now()` themselves, or the suite would behave differently in
/// December.
DateTime Function() festiveClock = DateTime.now;

/// The occasion on [day], or null.
Festival? festivalOn(DateTime day) =>
    day.month == 12 && day.day >= 18 && day.day <= 28
        ? Festival.christmas
        : null;

/// [child] with the season's decoration on it, or [child] unchanged when the
/// student has turned decorations off or it is not the season.
Widget festiveDecorated({required bool enabled, required Widget child}) {
  if (!enabled || festivalOn(festiveClock()) != Festival.christmas) {
    return child;
  }
  return Stack(
    clipBehavior: Clip.none,
    children: [
      child,
      const Positioned(
        top: -7,
        left: -4,
        child: IgnorePointer(child: ExcludeSemantics(child: SantaHat())),
      ),
    ],
  );
}

/// A small red hat with a white band and pom-pom, about 14 px wide: meant to
/// sit on the corner of an 18 px icon, not to be looked at on its own.
class SantaHat extends StatelessWidget {
  const SantaHat({super.key, this.width = 14});

  final double width;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size(width, width * 0.9),
        painter: _HatPainter(),
      );
}

class _HatPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final red = Paint()..color = OnoteColors.danger;
    final white = Paint()..color = Colors.white;
    // The cone, leaning over to the right.
    final cone = Path()
      ..moveTo(w * 0.08, h * 0.78)
      ..quadraticBezierTo(w * 0.18, h * 0.12, w * 0.78, h * 0.2)
      ..quadraticBezierTo(w * 0.66, h * 0.5, w * 0.94, h * 0.78)
      ..close();
    canvas.drawPath(cone, red);
    // The band along the bottom.
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(0, h * 0.7, w, h * 0.26), Radius.circular(h * 0.13)),
        white);
    // The pom-pom.
    canvas.drawCircle(Offset(w * 0.8, h * 0.18), h * 0.17, white);
    // A faint outline, so the white parts do not vanish on a light page.
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.7
      ..color = Colors.black.withValues(alpha: .28);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(0, h * 0.7, w, h * 0.26), Radius.circular(h * 0.13)),
        edge);
    canvas.drawCircle(Offset(w * 0.8, h * 0.18), h * 0.17, edge);
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}
