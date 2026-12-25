/// **Two devices and the line between them** (style guide §7j-4): dashed while
/// somebody still has to say yes, solid once both are the person's own. Always
/// under a title that says so in words, never the line alone.
library;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../theme/tokens.dart';

/// The picture for a device: by what it runs, since that is all it says.
IconData deviceIcon(String? platform) => switch (platform) {
      'macos' => Icons.laptop_mac_outlined,
      'windows' => Icons.desktop_windows_outlined,
      'linux' => Icons.computer_outlined,
      'android' || 'ios' => Icons.smartphone_outlined,
      _ => Icons.devices_outlined,
    };

typedef ShownDevice = ({String name, String? platform, String detail});

class DeviceLine extends StatelessWidget {
  const DeviceLine(this.a, this.b, {super.key, required this.solid});
  final ShownDevice a, b;
  final bool solid;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final ink = Theme.of(context).colorScheme.primary;
    Widget device(ShownDevice d, double w) => SizedBox(
          width: w,
          child: Column(children: [
            Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: s.chrome2,
                  border: Border.all(color: s.border),
                  borderRadius: OnoteRadius.mdAll),
              child: Icon(deviceIcon(d.platform), size: 28, color: ink),
            ),
            const SizedBox(height: 6),
            Text(d.name,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            Text(d.detail,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: s.textSecondary)),
          ]),
        );
    return Semantics(
      container: true,
      label: solid
          ? l.deviceLineYours(a.name, b.name)
          : l.deviceLineAsking(a.name, b.name),
      child: ExcludeSemantics(
        child: LayoutBuilder(builder: (context, box) {
          final w = ((box.maxWidth - 40) / 2).clamp(56.0, 132.0);
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            device(a, w),
            Expanded(
              child: SizedBox(
                  height: 56,
                  child: CustomPaint(
                      painter: _Line(ink, solid, (w - 56) / 2 - 8))),
            ),
            device(b, w),
          ]);
        }),
      ),
    );
  }
}

class _Line extends CustomPainter {
  _Line(this.color, this.solid, this.out);
  final Color color;
  final bool solid;

  /// How far past its own ends it reaches: each box sits in the middle of a
  /// wider column.
  final double out;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final from = -out, to = size.width + out;
    final y = size.height / 2;
    if (solid) return canvas.drawLine(Offset(from, y), Offset(to, y), p);
    for (var x = from; x < to; x += 10) {
      canvas.drawLine(Offset(x, y), Offset((x + 5).clamp(from, to), y), p);
    }
  }

  @override
  bool shouldRepaint(_Line old) => 
      old.color != color || old.solid != solid || old.out != out;
}

/// The tinted note with a shield that these screens and the join box share.
class ShieldNote extends StatelessWidget {
  const ShieldNote(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration:
          BoxDecoration(color: s.chrome2, borderRadius: OnoteRadius.mdAll),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.shield_outlined, size: OnoteIcon.sm, color: s.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text,
              style: TextStyle(
                  fontSize: 13, height: 1.45, color: s.textSecondary)),
        ),
      ]),
    );
  }
}
