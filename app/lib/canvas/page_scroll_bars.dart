/// **The page's scroll bars**: one down the right edge, one along the bottom.
///
/// Wheel, drag and pinch still move the page. These are for position: where
/// this is in a long or wide page, and all of it within one drag (style guide
/// §8.1). Each shows only when the page is larger than the window that way at
/// the current zoom.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import 'canvas_controller.dart';

/// Both bars, over the canvas. Rebuilt by the canvas on every pan and zoom.
class PageScrollBars extends StatelessWidget {
  const PageScrollBars(
      {super.key, required this.controller, required this.onClaim});

  final CanvasController controller;

  /// Told of every pointer that lands on a bar, so that the page beneath
  /// leaves it alone: a drag on the bar would otherwise draw a selection box
  /// on the page as well.
  final void Function(int pointer) onClaim;

  @override
  Widget build(BuildContext context) {
    final page = controller.pageSize, view = controller.viewport;
    if (page == null || view == Size.zero) return const SizedBox.shrink();
    // Zoomed in on near its end, the page can be further along than its own
    // size, and the bar still says so and leads back.
    final tall = math.max(
        page.height * controller.scale, view.height - controller.offset.dy);
    final wide = math.max(
        page.width * controller.scale, view.width - controller.offset.dx);
    final down = _overflows(tall, view.height);
    final across = _overflows(wide, view.width);
    // With both on show, each stops where the other starts.
    final corner = down && across ? _Bar.thickness : 0.0;
    return Stack(children: [
      if (down)
        Positioned(
          top: 0,
          right: 0,
          bottom: corner,
          width: _Bar.thickness,
          child: _Bar(
            key: const ValueKey('page-scroll-down'),
            axis: Axis.vertical,
            length: view.height - corner,
            seen: view.height,
            content: tall,
            offset: -controller.offset.dy,
            onScroll: (d) => controller.panBy(Offset(0, -d)),
            onClaim: onClaim,
          ),
        ),
      if (across)
        Positioned(
          left: 0,
          right: corner,
          bottom: 0,
          height: _Bar.thickness,
          child: _Bar(
            key: const ValueKey('page-scroll-across'),
            axis: Axis.horizontal,
            length: view.width - corner,
            seen: view.width,
            content: wide,
            offset: -controller.offset.dx,
            onScroll: (d) => controller.panBy(Offset(-d, 0)),
            onClaim: onClaim,
          ),
        ),
    ]);
  }

  static bool _overflows(double content, double seen) => content - seen > 1;
}

/// One bar: a track to click or drag, and the thumb that says where the page
/// is.
class _Bar extends StatefulWidget {
  const _Bar({
    super.key,
    required this.axis,
    required this.length,
    required this.seen,
    required this.content,
    required this.offset,
    required this.onScroll,
    required this.onClaim,
  });

  /// As wide as every other app's scroll bar already is.
  static const double thickness = 12;

  final Axis axis;

  /// How long the bar itself is, on screen.
  final double length;

  /// How much of the page the window shows, and how much there is, in the
  /// same direction and at the current zoom.
  final double seen, content;

  /// How far the page is scrolled.
  final double offset;

  /// Scroll by this much, in screen pixels.
  final void Function(double delta) onScroll;
  final void Function(int pointer) onClaim;

  @override
  State<_Bar> createState() => _BarState();
}

class _BarState extends State<_Bar> {
  static const double _margin = 4, _minThumb = 48;

  bool _hover = false, _drag = false;

  @override
  Widget build(BuildContext context) {
    final b = widget;
    final across = b.axis == Axis.horizontal;
    final track = b.length - _margin * 2;
    if (track <= _minThumb) return const SizedBox.shrink();
    final hidden = b.content - b.seen;
    final thumb =
        math.max(_minThumb, math.min(track, track * b.seen / b.content));
    // How far the thumb can travel.
    final range = track - thumb;
    if (range <= 0) return const SizedBox.shrink();
    final at = _margin + (b.offset / hidden).clamp(0.0, 1.0) * range;

    void jumpTo(Offset p) {
      final along = across ? p.dx : p.dy;
      final to = ((along - _margin - thumb / 2) / range).clamp(0.0, 1.0);
      b.onScroll(to * hidden - b.offset);
    }

    void dragging(bool on) => setState(() => _drag = on);
    void dragBy(DragUpdateDetails d) =>
        b.onScroll((d.primaryDelta ?? 0) * hidden / range);

    final s = context.surfaces;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Listener(
        onPointerDown: (e) => b.onClaim(e.pointer),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => jumpTo(d.localPosition),
          onVerticalDragStart: across ? null : (_) => dragging(true),
          onVerticalDragUpdate: across ? null : dragBy,
          onVerticalDragEnd: across ? null : (_) => dragging(false),
          onVerticalDragCancel: across ? null : () => dragging(false),
          onHorizontalDragStart: across ? (_) => dragging(true) : null,
          onHorizontalDragUpdate: across ? dragBy : null,
          onHorizontalDragEnd: across ? (_) => dragging(false) : null,
          onHorizontalDragCancel: across ? () => dragging(false) : null,
          child: Stack(children: [
            Positioned.fill(
              child: ColoredBox(
                color:
                    s.border.withValues(alpha: _drag || _hover ? .55 : .35),
              ),
            ),
            // Brighter under the mouse and in the app's colour while held, so
            // that taking the pointer looks like taking the pointer.
            Positioned(
              left: across ? at : 2,
              top: across ? 2 : at,
              width: across ? thumb : 8,
              height: across ? 8 : thumb,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _drag
                      ? Theme.of(context).colorScheme.primary
                      : s.textSecondary.withValues(alpha: _hover ? .85 : .55),
                  borderRadius: OnoteRadius.smAll,
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
