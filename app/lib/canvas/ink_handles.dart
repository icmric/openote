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

/// How far the frame is drawn outside the strokes' bounds (screen px). The
/// same number the canvas paints its dashed frame with.
const double kInkFrameOutline = 4;

/// A side shorter than this (screen px) shows no side handle, and under it
/// the rotate handle is not offered either.
const double kInkRoomForMore = 80;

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
  double _turn = 0;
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

  Rect _frame(List<Block> blocks) {
    final r = blocks
        .map(app.blockRect)
        .reduce((a, b) => a.expandToInclude(b));
    return Rect.fromPoints(c.pageToScreen(r.topLeft), c.pageToScreen(r.bottomRight))
        .inflate(kInkFrameOutline);
  }

  void _begin(List<Block> blocks) {
    app.pushUndo();
    app.setResizing(blocks.first.id);
    _session = InkTransformSession(app, blocks);
    _grabbed = Offset.zero;
    final f = _frame(blocks);
    _shown = (
      sideW: f.width >= kInkRoomForMore,
      sideH: f.height >= kInkRoomForMore,
      rotate: f.width >= kInkRoomForMore || f.height >= kInkRoomForMore,
    );
  }

  void _finish() {
    if (_session == null) return;
    _session = null;
    _shown = null;
    app.setResizing(null);
    app.markDirty();
    setState(() {
      _turning = false;
      _turnFrom = null;
      _turn = 0;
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
    final delta = _grabbed / c.scale;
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
    s.apply(scale.map);
    setState(() {});
  }

  Offset _local(Offset global) =>
      (context.findRenderObject()! as RenderBox).globalToLocal(global);

  void _turnStart(DragStartDetails d, List<Block> blocks) {
    _begin(blocks);
    setState(() {
      _turning = true;
      _turnFrom = _local(d.globalPosition);
      _turn = 0;
    });
  }

  void _turnUpdate(DragUpdateDetails d) {
    final s = _session, from = _turnFrom;
    if (s == null || from == null) return;
    final centreScreen = c.pageToScreen(s.start.center);
    final t = turnBetween(centreScreen, from, _local(d.globalPosition),
        snap: _shift);
    s.apply(turnAbout(s.start.center, t));
    setState(() => _turn = t);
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
    final f = _frame(blocks);
    final shown = _shown ??
        (
          sideW: f.width >= kInkRoomForMore,
          sideH: f.height >= kInkRoomForMore,
          rotate: f.width >= kInkRoomForMore || f.height >= kInkRoomForMore,
        );
    // A tiny selection still gets handles that can be told apart.
    final g = Rect.fromCenter(
        center: f.center,
        width: math.max(f.width, 28),
        height: math.max(f.height, 28));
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
      // Above the frame, or below it when there is no room above.
      final above = g.top - _kRotateGap >= 4;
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
      if (_turning) {
        // The angle, as it happens: digits only.
        final deg = (_turn * 180 / math.pi).round();
        children.add(Positioned(
          key: const ValueKey('ink-handle-angle'),
          left: cx + 14,
          top: cy - 10,
          child: IgnorePointer(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: primary,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text('$deg°',
                  style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onPrimary)),
            ),
          ),
        ));
      }
    }
    return Stack(clipBehavior: Clip.none, children: children);
  }
}
