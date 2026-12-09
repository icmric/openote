/// The resize grips, drawn once for boxes and for drawings.
///
/// A box and a selection of ink show the same handles: a 14 px rounded square
/// on a corner, a 28 by 10 pill on a side, solid, in the colour the caller
/// gives. This file owns that look and the way it is grabbed (the whole strip
/// the caller gives it, not only the painted part), so the two cannot drift.
/// Where a handle sits is the caller's business.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Trackpad two-finger scrolls arrive as PointerPanZoom events, which drag
/// recognizers would otherwise claim: hovering a handle and scrolling must pan
/// the CANVAS, never resize. A physical trackpad click-drag reports as a mouse
/// pointer, so deliberate drags still work with the trackpad excluded here.
const Set<PointerDeviceKind> kHandleDevices = {
  PointerDeviceKind.mouse,
  PointerDeviceKind.touch,
  PointerDeviceKind.stylus,
  PointerDeviceKind.invertedStylus,
};

enum HandleShape {
  /// 14 by 14, on a corner.
  corner,

  /// 28 wide by 10 tall, on a top or bottom side.
  pillWide,

  /// 10 wide by 28 tall, on a left or right side.
  pillTall,
}

class ResizeHandle extends StatelessWidget {
  const ResizeHandle({
    super.key,
    required this.shape,
    required this.color,
    required this.cursor,
    required this.onPanStart,
    required this.onPanUpdate,
    required this.onPanEnd,
    this.onEnter,
    this.onExit,
  });

  final HandleShape shape;
  final Color color;
  final MouseCursor cursor;
  final GestureDragStartCallback onPanStart;
  final GestureDragUpdateCallback onPanUpdate;
  final VoidCallback onPanEnd;
  final VoidCallback? onEnter;
  final VoidCallback? onExit;

  @override
  Widget build(BuildContext context) {
    final corner = shape == HandleShape.corner;
    final pill = Container(
      width: switch (shape) {
        HandleShape.corner => 14.0,
        HandleShape.pillWide => 28.0,
        HandleShape.pillTall => 10.0,
      },
      height: switch (shape) {
        HandleShape.corner => 14.0,
        HandleShape.pillWide => 10.0,
        HandleShape.pillTall => 28.0,
      },
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(corner ? 3 : 5),
      ),
    );
    return MouseRegion(
      cursor: cursor,
      onEnter: onEnter == null ? null : (_) => onEnter!(),
      onExit: onExit == null ? null : (_) => onExit!(),
      child: GestureDetector(
        // A side is grabbable along its whole strip, not only over the pill:
        // the default deferToChild hit-tests only where a child painted, so
        // the cursor changed across the whole edge while the drag worked on
        // the 10 by 28 handle alone. A corner is its own square.
        behavior: corner ? HitTestBehavior.deferToChild : HitTestBehavior.opaque,
        supportedDevices: kHandleDevices,
        onPanStart: onPanStart,
        onPanUpdate: onPanUpdate,
        onPanEnd: (_) => onPanEnd(),
        onPanCancel: onPanEnd,
        child: corner ? pill : Center(child: pill),
      ),
    );
  }
}
