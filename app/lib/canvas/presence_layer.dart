import 'dart:async';

import 'package:flutter/material.dart';

import '../model/models.dart';
import '../state/app_state.dart';
import '../sync/server_presence.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'canvas_controller.dart';

/// **Other people on the page** (style guide §7m): each one's caret in the
/// box they are writing in, or their pointer, in their own colour, with their
/// name on a small tag that fades after they keep still.
///
/// Drawn over the page in screen space, so a caret and a tag stay the same
/// size at any zoom. It takes no pointer events, and it repaints from
/// [AppState.presenceTick] and the view alone, so someone else moving never
/// rebuilds the page.
class PresenceLayer extends StatefulWidget {
  const PresenceLayer({super.key, required this.app, required this.controller});
  final AppState app;
  final CanvasController controller;

  /// How long a name tag stays after its person last moved.
  static const tagFor = Duration(seconds: 3);

  @override
  State<PresenceLayer> createState() => _PresenceLayerState();
}

class _PresenceLayerState extends State<PresenceLayer> {
  Timer? _fade;

  @override
  void initState() {
    super.initState();
    widget.app.presenceTick.addListener(_changed);
  }

  @override
  void didUpdateWidget(PresenceLayer old) {
    super.didUpdateWidget(old);
    if (old.app != widget.app) {
      old.app.presenceTick.removeListener(_changed);
      widget.app.presenceTick.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _fade?.cancel();
    widget.app.presenceTick.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  /// Rebuild when the next tag is due to fade.
  void _fadeLater(List<Presence> others, DateTime now) {
    _fade?.cancel();
    Duration? next;
    for (final p in others) {
      final left = PresenceLayer.tagFor - now.difference(p.at);
      if (left > Duration.zero && (next == null || left < next)) next = left;
    }
    if (next != null) {
      _fade = Timer(next + const Duration(milliseconds: 20), _changed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final others = widget.app.othersOnPage();
    if (others.isEmpty) return const SizedBox.shrink();
    final now = DateTime.now();
    _fadeLater(others, now);
    final blocks = {for (final b in widget.app.blocks) b.id: b};
    final size = widget.controller.pageSize;
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: PresencePainter(
          controller: widget.controller,
          marks: [
            for (final p in others)
              if (presencePlace(p, blocks, size) case final at?)
                PresenceMark(
                  at: at,
                  caretHeight: p.isCaret && blocks.containsKey(p.box)
                      ? (p.h ?? 18)
                      : null,
                  color: sectionColorIn(context, personHue(p.name ?? p.device)),
                  name: now.difference(p.at) < PresenceLayer.tagFor
                      ? p.name
                      : null,
                ),
          ],
          tagText: context.surfaces.canvas,
          outline: context.surfaces.canvas,
        ),
      ),
    );
  }
}

/// Where on the page someone is, in page units. A caret in a box this
/// device has follows the box; a pointer uses its page place, or the
/// fractions an older server sends. A box this device does not have yet is
/// shown by its pointer place rather than guessed at.
Offset? presencePlace(Presence p, Map<String, Block> blocks, Size? page) {
  final b = p.box == null ? null : blocks[p.box];
  if (p.isCaret && b != null) return Offset(b.x + p.bx!, b.y + p.by!);
  if (p.px != null && p.py != null) return Offset(p.px!, p.py!);
  if (page == null) return null;
  return Offset(p.x * page.width, p.y * page.height);
}

/// One person's colour: the token of one of the eight section hues, picked
/// from their name so it is the same on every device and every page.
String personHue(String key) {
  var h = 0x811c9dc5;
  for (final c in key.codeUnits) {
    h = ((h ^ c) * 0x01000193) & 0xffffffff;
  }
  return sectionPalette[h % sectionPalette.length].token;
}

/// One person's mark, ready to paint.
class PresenceMark {
  const PresenceMark(
      {required this.at, required this.color, this.caretHeight, this.name});

  /// In page units.
  final Offset at;
  final Color color;

  /// The line's height in page units for a caret; null for a pointer.
  final double? caretHeight;

  /// Shown on the tag while it has not faded; null for no tag.
  final String? name;
}

class PresencePainter extends CustomPainter {
  PresencePainter({
    required this.controller,
    required this.marks,
    required this.tagText,
    required this.outline,
  }) : super(repaint: controller);

  final CanvasController controller;
  final List<PresenceMark> marks;
  final Color tagText;
  final Color outline;

  @override
  void paint(Canvas canvas, Size size) {
    for (final m in marks) {
      final at = controller.pageToScreen(m.at);
      final fill = Paint()..color = m.color;
      Offset tagAt;
      if (m.caretHeight != null) {
        final h = (m.caretHeight! * controller.scale).clamp(8.0, 200.0);
        canvas.drawRect(Rect.fromLTWH(at.dx - 1, at.dy, 2, h), fill);
        tagAt = at.translate(-1, -2);
        _tag(canvas, m, tagAt, above: true);
      } else {
        // A small arrow, the shape of a pointer, outlined so it reads on
        // any page colour.
        final path = Path()
          ..moveTo(at.dx, at.dy)
          ..lineTo(at.dx, at.dy + 14)
          ..lineTo(at.dx + 3.6, at.dy + 10.6)
          ..lineTo(at.dx + 6.4, at.dy + 16.4)
          ..lineTo(at.dx + 8.6, at.dy + 15.4)
          ..lineTo(at.dx + 5.9, at.dy + 9.8)
          ..lineTo(at.dx + 10.6, at.dy + 9.8)
          ..close();
        canvas.drawPath(
            path,
            Paint()
              ..color = outline
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..strokeJoin = StrokeJoin.round);
        canvas.drawPath(path, fill);
        _tag(canvas, m, at.translate(11, 15), above: false);
      }
    }
  }

  void _tag(Canvas canvas, PresenceMark m, Offset at, {required bool above}) {
    final name = m.name;
    if (name == null) return;
    final tp = TextPainter(
      text: TextSpan(
          text: name,
          style: OnoteType.caption
              .copyWith(color: tagText, fontWeight: FontWeight.w600)),
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: 160);
    const padX = 4.0, padY = 1.0;
    final w = tp.width + padX * 2, h = tp.height + padY * 2;
    final rect = above
        ? Rect.fromLTWH(at.dx, at.dy - h, w, h)
        : Rect.fromLTWH(at.dx, at.dy, w, h);
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(3)),
        Paint()..color = m.color);
    tp.paint(canvas, rect.topLeft + const Offset(padX, padY));
    tp.dispose();
  }

  @override
  bool shouldRepaint(covariant PresencePainter old) =>
      old.marks != marks || old.tagText != tagText || old.outline != outline;
}
