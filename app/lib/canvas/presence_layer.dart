import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../model/models.dart';
import '../state/app_state.dart';
import '../sync/server_presence.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import 'canvas_controller.dart';

/// **Other people on the page** (style guide §7m): each one's pointer, or,
/// while they write in a box, that box outlined in their colour and their
/// caret in it, with their name on a small tag that opens when it helps.
///
/// Drawn over the page in screen space, so a caret and a tag stay the same
/// size at any zoom. It takes no pointer events, and it repaints from
/// [AppState.presenceTick], the view and the local pointer alone, so someone
/// else moving never rebuilds the page. A frame clock runs only while
/// something glides or a tag opens or closes.
class PresenceLayer extends StatefulWidget {
  const PresenceLayer({super.key, required this.app, required this.controller});
  final AppState app;
  final CanvasController controller;

  /// How long a name tag stays open when someone starts writing after
  /// [quietBefore] without writing (Eric, 20 Dec: "about 20s", "2-3 seconds").
  static const tagOnTyping = Duration(milliseconds: 2500);
  static const quietBefore = Duration(seconds: 20);

  /// How long a tag takes to open or close.
  static const tagMotion = Duration(milliseconds: 180);

  /// How quickly a pointer glides to where it was last seen: the time it
  /// takes to cover about two thirds of the way. Updates come up to ten a
  /// second, so this smooths the steps without trailing behind.
  static const glide = Duration(milliseconds: 150);

  @override
  State<PresenceLayer> createState() => _PresenceLayerState();
}

/// What the layer remembers about one person between frames.
class _Seen {
  _Seen(this.shown);

  /// Where the mark is drawn now, in page units: gliding towards the place
  /// the person was last seen.
  Offset shown;

  /// How open the name tag is, 0 to 1.
  double tag = 0;

  /// The tag is open for a moment because they started writing after a
  /// quiet spell; [shut] closes it. A timer rather than a time to compare,
  /// so it keeps to the app's clock.
  bool openForWriting = false;
  Timer? shut;

  /// When this person last moved their caret.
  DateTime? wrote;

  /// Was a caret last time: a change between caret and pointer jumps.
  bool caret = false;
}

class _PresenceLayerState extends State<PresenceLayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_frame);
  final Map<String, _Seen> _seen = {};
  Duration? _lastFrame;

  /// The places others are at now, as of the last change.
  List<_Target> _targets = const [];

  @override
  void initState() {
    super.initState();
    widget.app.presenceTick.addListener(_changed);
    widget.controller.pointerMoved.addListener(_hover);
  }

  @override
  void didUpdateWidget(PresenceLayer old) {
    super.didUpdateWidget(old);
    if (old.app != widget.app) {
      old.app.presenceTick.removeListener(_changed);
      widget.app.presenceTick.addListener(_changed);
    }
    if (old.controller != widget.controller) {
      old.controller.pointerMoved.removeListener(_hover);
      widget.controller.pointerMoved.addListener(_hover);
    }
  }

  @override
  void dispose() {
    for (final s in _seen.values) {
      s.shut?.cancel();
    }
    _ticker.dispose();
    widget.app.presenceTick.removeListener(_changed);
    widget.controller.pointerMoved.removeListener(_hover);
    super.dispose();
  }

  void _changed() => _wake();

  /// The local pointer moved: a tag under it may open or close.
  void _hover() => _wake();

  void _wake() {
    if (!mounted) return;
    setState(() {});
    if (!_ticker.isActive) {
      _lastFrame = null;
      _ticker.start();
    }
  }

  void _frame(Duration elapsed) {
    final dt = _lastFrame == null
        ? 1 / 60
        : (elapsed - _lastFrame!).inMicroseconds / 1e6;
    _lastFrame = elapsed;
    if (!mounted) return;
    final hover = widget.controller.pointerMoved.value;
    var moving = false;
    final pull = 1 - math.exp(-dt / (PresenceLayer.glide.inMicroseconds / 1e6));
    final step = dt / (PresenceLayer.tagMotion.inMicroseconds / 1e6);
    for (final t in _targets) {
      final s = _seen[t.device];
      if (s == null) continue;
      if (t.caret) {
        s.shown = t.at; // a caret keeps up with the letters, never trails
      } else {
        final d = t.at - s.shown;
        if (d.distance * widget.controller.scale < 0.3) {
          s.shown = t.at;
        } else {
          s.shown += d * pull;
          moving = true;
        }
      }
      final goal = _tagGoal(t, s, hover);
      if (s.tag != goal) {
        s.tag = goal > s.tag
            ? math.min(1, s.tag + step)
            : math.max(0, s.tag - step);
        moving = true;
      }
    }
    setState(() {});
    if (!moving) _ticker.stop();
  }

  /// Someone's caret moved at [at]. Writing again after a quiet spell, or
  /// for the first time here: the tag says who, for a moment.
  void _wrote(_Seen s, DateTime at) {
    final last = s.wrote;
    s.wrote = at;
    if (last != null && at.difference(last) < PresenceLayer.quietBefore) {
      return;
    }
    s.openForWriting = true;
    s.shut?.cancel();
    s.shut = Timer(PresenceLayer.tagOnTyping, () {
      s.openForWriting = false;
      _wake();
    });
    SchedulerBinding.instance.addPostFrameCallback((_) => _wake());
  }

  /// 1 when [t]'s tag should be open: its person just started writing, or
  /// the local pointer is over their mark.
  double _tagGoal(_Target t, _Seen s, Offset? hover) =>
      s.openForWriting || (hover != null && _hovers(t, s, hover)) ? 1.0 : 0.0;

  /// Nothing left to move for [t]: it is where it was seen and its tag is
  /// as open as it should be.
  bool _settled(_Target t) {
    final s = _seen[t.device]!;
    return (t.caret || s.shown == t.at) &&
        s.tag == _tagGoal(t, s, widget.controller.pointerMoved.value);
  }

  /// Whether the local pointer, at [screen], is over this person's mark: the
  /// pointer arrow, the caret, or the box they are writing in.
  bool _hovers(_Target t, _Seen s, Offset screen) {
    final c = widget.controller;
    final at = c.pageToScreen(s.shown);
    if (t.box != null) {
      final r = Rect.fromPoints(
          c.pageToScreen(t.box!.topLeft), c.pageToScreen(t.box!.bottomRight));
      if (r.inflate(_outlineGap).contains(screen)) return true;
    }
    final mark = t.caret
        ? Rect.fromLTWH(at.dx - 4, at.dy, 8, t.caretHeight! * c.scale)
        : Rect.fromLTWH(at.dx, at.dy, 11, 17);
    return mark.inflate(6).contains(screen);
  }

  @override
  Widget build(BuildContext context) {
    final others = widget.app.othersOnPage();
    final blocks = {for (final b in widget.app.blocks) b.id: b};
    final size = widget.controller.pageSize;
    final targets = <_Target>[];
    for (final p in others) {
      final at = presencePlace(p, blocks, size);
      if (at == null) continue;
      final b = p.isCaret ? blocks[p.box] : null;
      final caret = b != null;
      final box = b == null
          ? null
          : b.type.isFlow
              ? widget.app.blockRect(b)
              : Rect.fromLTWH(b.x, b.y, b.w,
                  widget.app.renderSizes[b.id]?.height ?? b.h ?? 40);
      targets.add(_Target(p, at, caret: caret, box: box));
      final s = _seen.putIfAbsent(p.device, () => _Seen(at));
      // Arriving, or changing between a caret and a pointer: no glide.
      if (s.caret != caret) s.shown = at;
      s.caret = caret;
      if (caret) _wrote(s, p.at);
      // They moved their pointer while the caret shows: both are drawn, and
      // the pointer goes when they write again.
      if (caret && p.hasPointerWithCaret) {
        final pat = Offset(p.px!, p.py!);
        final pt = _Target(p, pat, caret: false, pointer: true);
        targets.add(pt);
        _seen.putIfAbsent(pt.device, () => _Seen(pat));
      }
    }
    _seen.removeWhere((d, s) {
      final gone = !targets.any((t) => t.device == d);
      if (gone) s.shut?.cancel();
      return gone;
    });
    _targets = targets;
    // The frame clock reads these targets; one that changed after its last
    // tick must keep it running.
    if (!_ticker.isActive && targets.any((t) => !_settled(t))) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _wake());
    }
    if (targets.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: CustomPaint(
        size: Size.infinite,
        painter: PresencePainter(
          controller: widget.controller,
          marks: [
            for (final t in targets)
              PresenceMark(
                at: _seen[t.device]!.shown,
                caretHeight: t.caretHeight,
                box: t.box,
                color: sectionColorIn(context, personHue(t.key)),
                name: t.name,
                tag: _seen[t.device]!.tag,
              ),
          ],
          tagText: context.surfaces.canvas,
          outline: context.surfaces.canvas,
        ),
      ),
    );
  }
}

/// How far outside a box's content its outline runs, in screen pixels: about
/// where the box's own frame is drawn.
const double _outlineGap = 6;

/// Where one person is now, ready for a frame.
class _Target {
  _Target(Presence p, this.at,
      {required this.caret, this.box, bool pointer = false})
      // A pointer shown beside the same person's caret is its own mark.
      : device = pointer ? '${p.device}#pointer' : p.device,
        key = p.name ?? p.device,
        name = p.name,
        caretHeight = caret ? (p.h ?? 18) : null;

  final String device;
  final String key;
  final String? name;
  final Offset at;
  final bool caret;
  final double? caretHeight;

  /// The box they are writing in, in page units.
  final Rect? box;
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
  const PresenceMark({
    required this.at,
    required this.color,
    this.caretHeight,
    this.box,
    this.name,
    this.tag = 0,
  });

  /// In page units.
  final Offset at;
  final Color color;

  /// The line's height in page units for a caret; null for a pointer.
  final double? caretHeight;

  /// The box they write in, outlined in their colour; page units.
  final Rect? box;

  final String? name;

  /// How open the name tag is, 0 (shut) to 1.
  final double tag;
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
      if (m.box case final box?) {
        final r = Rect.fromPoints(controller.pageToScreen(box.topLeft),
                controller.pageToScreen(box.bottomRight))
            .inflate(_outlineGap);
        canvas.drawRRect(
            RRect.fromRectAndRadius(r, const Radius.circular(12)),
            Paint()
              ..color = m.color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2);
      }
      if (m.caretHeight != null) {
        final h = (m.caretHeight! * controller.scale).clamp(8.0, 200.0);
        canvas.drawRect(Rect.fromLTWH(at.dx - 1, at.dy, 2, h), fill);
        _tag(canvas, m, at.translate(-1, -2), above: true);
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

  /// The name tag, opened by [PresenceMark.tag]: it grows from its corner by
  /// the mark and fades in, and closes the same way back.
  void _tag(Canvas canvas, PresenceMark m, Offset at, {required bool above}) {
    final name = m.name;
    final t = Curves.easeInOut.transform(m.tag.clamp(0.0, 1.0));
    if (name == null || t <= 0) return;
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
    final fullW = tp.width + padX * 2, h = tp.height + padY * 2;
    final w = math.max(h, fullW * t);
    final rect = above
        ? Rect.fromLTWH(at.dx, at.dy - h, w, h)
        : Rect.fromLTWH(at.dx, at.dy, w, h);
    // The layer's own alpha fades the whole tag; its colour is not drawn.
    canvas.saveLayer(
        rect.inflate(1), Paint()..color = m.color.withValues(alpha: t));
    final rr = RRect.fromRectAndRadius(rect, const Radius.circular(3));
    canvas.drawRRect(rr, Paint()..color = m.color);
    canvas.clipRRect(rr);
    tp.paint(canvas, rect.topLeft + const Offset(padX, padY));
    canvas.restore();
    tp.dispose();
  }

  @override
  bool shouldRepaint(covariant PresencePainter old) => true;
}
