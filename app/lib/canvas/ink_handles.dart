/// The handles on a selection of drawings: four corners that keep the
/// proportions (Shift: free), a pill on each side that stretches one way, and
/// a round handle above that turns the selection. Alt works from the centre.
///
/// They look and are grabbed exactly as a box's are ([ResizeHandle]). A small
/// selection shows its corners only; the rest appears once there is room, so
/// handles never crowd the writing they are for. No words anywhere: the
/// cursors say what each does, and the turn shows its angle as it happens.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../model/models.dart';
import '../state/app_state.dart';
import 'canvas_controller.dart';
import 'ink_transform.dart';
import 'resize_handle.dart';
import '../theme/tokens.dart';

/// How far the frame is drawn outside the strokes' bounds (screen px). The
/// same number the canvas paints its dashed frame with.
const double kInkFrameOutline = 4;

/// A side shorter than this (screen px) shows no side handle, and under it
/// the rotate handle is not offered either.
const double kInkRoomForMore = 80;

/// Within this many radians of upright (3 degrees) a turn lands on 0, so
/// turning back is a matter of getting close, not of exactness.
const double kUprightSnap = 3 * math.pi / 180;

double _wrapped(double a) {
  while (a > math.pi) {
    a -= 2 * math.pi;
  }
  while (a <= -math.pi) {
    a += 2 * math.pi;
  }
  return a;
}

/// Screen px.
const double _kGrab = 18; // a side strip's thickness, as a box's
const double _kRotateGap = 30;

class InkSelectionHandles extends StatefulWidget {
  const InkSelectionHandles({
    super.key,
    required this.app,
    required this.controller,
    required this.color,
  });

  final AppState app;
  final CanvasController controller;
  final Color color;

  @override
  State<InkSelectionHandles> createState() => _InkSelectionHandlesState();
}

class _InkSelectionHandlesState extends State<InkSelectionHandles> {
  InkTransformSession? _session;
  Offset _grabbed = Offset.zero; // screen, total movement since the grab
  Offset? _turnFrom; // screen point the turn began at
  bool _turning = false;

  /// Which handles are on show, fixed for as long as a drag lasts. A turn or a
  /// resize changes the frame's size under the pointer, and a handle that
  /// appeared or vanished mid-drag shifted its neighbours, which dropped the
  /// drag in progress (Eric: it took two or three tries to turn).
  ({bool sideW, bool sideH, bool rotate})? _shown;

  AppState get app => widget.app;
  CanvasController get c => widget.controller;

  /// The drawings that are selected, if the selection is drawings alone.
  List<Block>? _inkSelection() {
    if (app.selectedIds.isEmpty) return null;
    final out = <Block>[];
    for (final id in app.selectedIds) {
      final b = app.blockById(id);
      if (b == null || b.type != BlockType.ink) return null;
      out.add(b);
    }
    return out;
  }

  /// The frame on screen, upright and about its own centre: the turn is
  /// applied on top of it, as a whole.
  Rect _frame(OrientedFrame o) => Rect.fromCenter(
          center: c.pageToScreen(o.centre),
          width: o.w * c.scale,
          height: o.h * c.scale)
      .inflate(kInkFrameOutline);

  void _begin(List<Block> blocks) {
    app.pushUndo();
    app.setResizing(blocks.first.id);
    _session = InkTransformSession(app, blocks);
    _grabbed = Offset.zero;
    final f = _frame(_session!.frame);
    _shown = (
      sideW: f.width >= kInkRoomForMore,
      sideH: f.height >= kInkRoomForMore,
      rotate: f.width >= kInkRoomForMore || f.height >= kInkRoomForMore,
    );
  }

  void _finish() {
    final session = _session;
    if (session == null) return;
    // A drawing that has been turned keeps its frame only while its parts are
    // together, so the parts are grouped: one click picks them all.
    if (session.blocks.length > 1 &&
        OrientedFrame.of(app, session.blocks).angle != 0 &&
        app.canGroup) {
      app.groupSelected(undo: false);
    }
    _session = null;
    _shown = null;
    app.setResizing(null);
    app.markDirty();
    setState(() {
      _turning = false;
      _turnFrom = null;
    });
  }

  bool get _alt => fromCentreHeld(
      alt: HardwareKeyboard.instance.isAltPressed,
      ctrl: HardwareKeyboard.instance.isControlPressed);
  bool get _shift => HardwareKeyboard.instance.isShiftPressed;

  void _scaleBy(DragUpdateDetails d, int hx, int hy, {required bool corner}) {
    final s = _session;
    if (s == null) return;
    _grabbed += d.delta;
    // The pointer moves on the screen; the frame is measured in its own axes.
    final delta = _rotated(_grabbed, -s.frame.angle) / c.scale;
    final scale = corner
        ? cornerScale(
            start: s.start,
            hx: hx,
            hy: hy,
            delta: delta,
            free: _shift,
            fromCentre: _alt)
        : sideScale(
            start: s.start, hx: hx, hy: hy, delta: delta, fromCentre: _alt);
    s.apply(s.frame.scaleMap(scale), next: s.frame.scaled(scale));
    setState(() {});
  }

  Offset _rotated(Offset d, double a) {
    final cs = math.cos(a), sn = math.sin(a);
    return Offset(d.dx * cs - d.dy * sn, d.dx * sn + d.dy * cs);
  }

  Offset _local(Offset global) =>
      (context.findRenderObject()! as RenderBox).globalToLocal(global);

  void _turnStart(DragStartDetails d, List<Block> blocks) {
    _begin(blocks);
    setState(() {
      _turning = true;
      _turnFrom = _local(d.globalPosition);
    });
  }

  void _turnUpdate(DragUpdateDetails d) {
    final s = _session, from = _turnFrom;
    if (s == null || from == null) return;
    final centreScreen = c.pageToScreen(s.frame.centre);
    var t = turnBetween(centreScreen, from, _local(d.globalPosition));
    // What matters is the angle the drawing ends at, not the size of this
    // drag: it snaps to upright when near it, and to 15 degrees with Shift.
    final a0 = s.frame.angle;
    var total = a0 + t;
    if (_shift) {
      const step = math.pi / 12;
      total = (total / step).round() * step;
    } else if (_wrapped(total).abs() < kUprightSnap) {
      total = 0;
    }
    t = total - a0;
    s.apply(turnAbout(s.frame.centre, t), next: s.frame.turnedBy(t));
    setState(() {});
  }

  Widget _handle(String id, HandleShape shape, MouseCursor cursor, Offset at,
      {required List<Block> blocks,
      required int hx,
      required int hy,
      required bool corner,
      Size? strip}) {
    // A strip is placed by its centre on the frame's line, so the pill sits
    // in the middle of the line, as a box's does.
    final size = strip ?? const Size(14, 14);
    return Positioned(
      key: ValueKey('ink-handle-$id'),
      left: at.dx - size.width / 2,
      top: at.dy - size.height / 2,
      width: size.width,
      height: size.height,
      child: Listener(
        // The canvas's own press handler would otherwise take this pointer.
        onPointerDown: (e) => app.claimedPointers.add(e.pointer),
        child: ResizeHandle(
          shape: shape,
          color: widget.color,
          cursor: cursor,
          onPanStart: (_) => _begin(blocks),
          onPanUpdate: (d) => _scaleBy(d, hx, hy, corner: corner),
          onPanEnd: _finish,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: app,
        builder: (context, _) => _handles(context),
      );

  Widget _handles(BuildContext context) {
    // Never over the pen: it writes across a selection.
    if (app.inkToolInHand || app.draggingBlock) return const SizedBox.shrink();
    final blocks = _inkSelection();
    if (blocks == null || c.viewport == Size.zero) {
      return const SizedBox.shrink();
    }
    final live = OrientedFrame.of(app, blocks);
    final f = _frame(live);
    final shown = _shown ??
        (
          sideW: f.width >= kInkRoomForMore,
          sideH: f.height >= kInkRoomForMore,
          rotate: f.width >= kInkRoomForMore || f.height >= kInkRoomForMore,
        );
    // A tiny selection still gets handles that can be told apart.
    final size = Size(math.max(f.width, 28), math.max(f.height, 28));
    // The handles are laid out upright in a box a little larger than the
    // frame (a child outside its parent cannot be hit), then the whole box is
    // turned with the drawing.
    const pad = 80.0;
    final box = Size(size.width + 2 * pad, size.height + 2 * pad);
    final g = Rect.fromLTWH(pad, pad, size.width, size.height);
    final angle = live.angle;
    final primary = widget.color;
    final children = <Widget>[];

    // Sides first, so a corner is on top where they meet.
    if (shown.sideW) {
      for (final top in [true, false]) {
        final y = top ? g.top : g.bottom;
        children.add(_handle(
            top ? 'top' : 'bottom',
            HandleShape.pillWide,
            SystemMouseCursors.resizeUpDown,
            Offset(g.center.dx, y),
            blocks: blocks,
            hx: 0,
            hy: top ? -1 : 1,
            corner: false,
            strip: Size(math.max(g.width - 28, 28), _kGrab)));
      }
    }
    if (shown.sideH) {
      for (final left in [true, false]) {
        final x = left ? g.left : g.right;
        children.add(_handle(
            left ? 'left' : 'right',
            HandleShape.pillTall,
            SystemMouseCursors.resizeLeftRight,
            Offset(x, g.center.dy),
            blocks: blocks,
            hx: left ? -1 : 1,
            hy: 0,
            corner: false,
            strip: Size(_kGrab, math.max(g.height - 28, 28))));
      }
    }
    for (final left in [true, false]) {
      for (final top in [true, false]) {
        children.add(_handle(
            '${top ? 't' : 'b'}${left ? 'l' : 'r'}',
            HandleShape.corner,
            left == top
                ? SystemMouseCursors.resizeUpLeftDownRight
                : SystemMouseCursors.resizeUpRightDownLeft,
            Offset(left ? g.left : g.right, top ? g.top : g.bottom),
            blocks: blocks,
            hx: left ? -1 : 1,
            hy: top ? -1 : 1,
            corner: true));
      }
    }

    if (shown.rotate) {
      // Above the frame in its own terms, so the handle is always at the
      // drawing's top, however far it is turned. Upright and short of room
      // above, it goes below instead.
      final centreScreen = c.pageToScreen(live.centre);
      final above = angle != 0 || centreScreen.dy - size.height / 2 - _kRotateGap >= 4;
      final cy = above ? g.top - _kRotateGap : g.bottom + _kRotateGap;
      final cx = g.center.dx;
      children.add(Positioned(
        key: const ValueKey('ink-handle-stem'),
        left: cx - 1,
        top: above ? cy : g.bottom,
        width: 2,
        height: _kRotateGap,
        child: IgnorePointer(child: ColoredBox(color: primary)),
      ));
      children.add(Positioned(
        key: const ValueKey('ink-handle-rotate'),
        left: cx - 15,
        top: cy - 15,
        width: 30,
        height: 30,
        child: Listener(
          onPointerDown: (e) => app.claimedPointers.add(e.pointer),
          child: MouseRegion(
            cursor: _turning
                ? SystemMouseCursors.grabbing
                : SystemMouseCursors.grab,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              supportedDevices: kHandleDevices,
              onPanStart: (d) => _turnStart(d, blocks),
              onPanUpdate: _turnUpdate,
              onPanEnd: (_) => _finish(),
              onPanCancel: _finish,
              child: Center(
                child: Container(
                  width: 14,
                  height: 14,
                  decoration:
                      BoxDecoration(color: primary, shape: BoxShape.circle),
                ),
              ),
            ),
          ),
        ),
      ));
      if (_turning || angle != 0) {
        // How far it is turned, in digits, and upright whatever the turn.
        final deg = (angle * 180 / math.pi).round();
        children.add(Positioned(
          key: const ValueKey('ink-handle-angle'),
          left: cx + 14,
          top: cy - 10,
          child: IgnorePointer(
            child: Transform.rotate(
              angle: -angle,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: primary,
                  borderRadius: OnoteRadius.smAll,
                ),
                child: Text('$deg°',
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Theme.of(context).colorScheme.onPrimary)),
              ),
            ),
          ),
        ));
      }
    }
    final centre = c.pageToScreen(live.centre);
    return Stack(clipBehavior: Clip.none, children: [
      Positioned(
        left: centre.dx - box.width / 2,
        top: centre.dy - box.height / 2,
        width: box.width,
        height: box.height,
        child: Transform.rotate(
          angle: angle,
          child: Stack(clipBehavior: Clip.none, children: children),
        ),
      ),
    ]);
  }
}
