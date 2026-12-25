/// What stands round a chosen piece of a flowchart: a shape's frame, its four
/// corners and the + on each side; an arrow's two ends. And the small bar of
/// choices for it.
///
/// Screen-sized at every zoom, over the page rather than in it, as the handles
/// on a drawing are ([InkSelectionHandles]).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../state/flowchart_ops.dart';
import '../theme/tokens.dart';
import '../ui/flow_choices.dart';
import '../ui/keyboard_map.dart' show keysIn;
import 'canvas_controller.dart';
import 'flow_view.dart';
import 'resize_handle.dart';

/// How far the frame stands off the shape, and the + off that (screen px).
const double kFlowFrameGap = 6;
const double kFlowPlusGap = 24;
const double _kPlus = 20;

/// Room the bar above a shape leaves for the + there.
const double kFlowBarGap = kFlowPlusGap + _kPlus / 2 + 8;

/// How far a + has to be dragged before letting go of it means "here".
const double _kFarEnough = 24;

class FlowHandles extends StatefulWidget {
  const FlowHandles({super.key, required this.app, required this.controller});
  final AppState app;
  final CanvasController controller;

  @override
  State<FlowHandles> createState() => _FlowHandlesState();
}

/// An arrow being drawn: out of a + ([side]), or an end of one already there
/// ([arrow]) on its way somewhere else.
class _Pull {
  _Pull({required this.id, this.side, this.arrow, this.start = false});

  /// The shape it comes from or, for [arrow], the arrow.
  final String id;
  final FlowSide? side;
  final bool? arrow;
  final bool start;
  Offset at = Offset.zero; // page
  String? over;
}

class _FlowHandlesState extends State<FlowHandles> {
  _Pull? _byHand;
  set _pull(_Pull? p) => _byHand = p;

  /// The arrow being drawn, by hand or by keyboard ([AppState.flowJoin]).
  _Pull? get _pull {
    if (_byHand != null) return _byHand;
    final j = app.flowJoin.value;
    final to = j == null ? null : app.blockById(j.to);
    if (to == null || app.blockById(j!.from) == null) return null;
    return _Pull(id: j.from)
      ..over = to.id
      ..at = app.blockRect(to).center;
  }

  /// Let go over empty page: where the next shape goes once one is picked.
  ({String from, FlowSide side, Offset at})? _drop;

  FlowSide? _hover;
  Rect? _sizing;

  AppState get app => widget.app;
  CanvasController get c => widget.controller;

  Offset _page(Offset global) => c.screenToPage(
      (context.findRenderObject()! as RenderBox).globalToLocal(global));

  Rect _onScreen(Rect page) =>
      Rect.fromPoints(c.pageToScreen(page.topLeft), c.pageToScreen(page.bottomRight));

  /// The shape under [at], but never [not].
  Block? _shapeAt(Offset at, String? not) {
    Block? best;
    for (final b in app.blocks) {
      if (b.type == BlockType.shape &&
          b.id != not &&
          (best == null || b.z >= best.z) &&
          app.blockRect(b).inflate(8 / c.scale).contains(at)) {
        best = b;
      }
    }
    return best;
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([app, app.dragOffset, app.flowJoin]),
      builder: (context, _) => _all(context));

  Widget _all(BuildContext context) {
    if (app.inkToolInHand || c.viewport == Size.zero) {
      return const SizedBox.shrink();
    }
    final chosen = [
      for (final b in app.blocks)
        if (app.selectedIds.contains(b.id) && b.type.isFlow) b
    ];
    final one = chosen.length == 1 && app.selectedIds.length == 1
        ? chosen.single
        : null;
    if (_drop != null && _drop!.from != one?.id) _drop = null;
    if (chosen.isEmpty) return const SizedBox.shrink();

    final primary = Theme.of(context).colorScheme.primary;
    final frames = [
      for (final b in chosen)
        if (b.type == BlockType.shape)
          _onScreen(app
                  .blockRect(b)
                  .shift(app.movesWithDrag(b) ? app.dragOffset.value : Offset.zero))
              .inflate(kFlowFrameGap)
    ];
    final busy = app.draggingBlock;
    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(
              painter: _FramePainter(frames, primary, target: _targetPath())),
        ),
      ),
      if (_pull != null || _drop != null)
        Positioned.fill(child: IgnorePointer(child: _preview(context))),
      if (one != null && !busy && !one.locked)
        if (one.type == BlockType.shape)
          ..._shapeHandles(context, one, frames.single, primary)
        else
          ..._arrowEnds(context, one, primary),
      if (_drop != null) _picker(context),
    ]);
  }

  Path? _targetPath() {
    final b = _pull?.over == null ? null : app.blockById(_pull!.over!);
    if (b == null) return null;
    return FlowLook.of(b).outline(_onScreen(app.blockRect(b)).inflate(5));
  }

  // ── A shape ────────────────────────────────────────────────────────────

  List<Widget> _shapeHandles(
      BuildContext context, Block b, Rect frame, Color primary) {
    final used = app.flow.usedSides(b.id, app.blocks);
    return [
      for (final side in FlowSide.values)
        // Not under the menu the last one left open, nor behind its own arrow.
        if (_drop == null || _drop!.side == side)
          _plus(context, b, side, frame, primary, used: used.contains(side)),
      for (final (left, top) in const [
        (true, true),
        (false, true),
        (true, false),
        (false, false),
      ])
        Positioned(
          left: (left ? frame.left : frame.right) - 7,
          top: (top ? frame.top : frame.bottom) - 7,
          width: 14,
          height: 14,
          child: Listener(
            onPointerDown: (e) => app.claimedPointers.add(e.pointer),
            child: ResizeHandle(
              shape: HandleShape.corner,
              color: primary,
              cursor: left == top
                  ? SystemMouseCursors.resizeUpLeftDownRight
                  : SystemMouseCursors.resizeUpRightDownLeft,
              onPanStart: (_) {
                app.pushUndo();
                app.setResizing(b.id);
                _sizing = app.blockRect(b);
              },
              onPanUpdate: (d) => _size(b.id, d.delta / c.scale, left, top),
              onPanEnd: () {
                _sizing = null;
                app.setResizing(null);
              },
            ),
          ),
        ),
    ];
  }

  void _size(String id, Offset by, bool left, bool top) {
    final r = _sizing, b = app.blockById(id);
    if (r == null || b == null) return;
    final to = Rect.fromLTRB(
        left ? r.left + by.dx : r.left,
        top ? r.top + by.dy : r.top,
        left ? r.right : r.right + by.dx,
        top ? r.bottom : r.bottom + by.dy);
    _sizing = to; // what the pointer asks for, kept even past the smallest
    final w = math.max(40.0, to.width), h = math.max(28.0, to.height);
    b
      ..x = left ? to.right - w : to.left
      ..y = top ? to.bottom - h : to.top
      ..w = w
      ..h = h;
    app.updateBlock(b);
  }

  Widget _plus(BuildContext context, Block b, FlowSide side, Rect frame,
      Color primary,
      {required bool used}) {
    final edge = switch (side) {
      FlowSide.top => frame.topCenter,
      FlowSide.right => frame.centerRight,
      FlowSide.bottom => frame.bottomCenter,
      FlowSide.left => frame.centerLeft,
    };
    final at = edge + side.out * (kFlowPlusGap - kFlowFrameGap);
    final hot = _hover == side || _pull?.side == side;
    // A side with an arrow already on it shows its + when pointed at: another
    // way out is sometimes wanted, and usually not.
    final shown = !used || hot;
    final l = L.of(context);
    final keys = keysIn(l, switch (side) {
      FlowSide.top => '↑',
      FlowSide.right => '→',
      FlowSide.bottom => '↓',
      FlowSide.left => '←',
    });
    return Positioned(
      key: ValueKey('flow-plus-${side.name}'),
      left: at.dx - _kPlus / 2 - 4,
      top: at.dy - _kPlus / 2 - 4,
      width: _kPlus + 8,
      height: _kPlus + 8,
      child: Listener(
        onPointerDown: (e) => app.claimedPointers.add(e.pointer),
        child: Tooltip(
          message: l.flowAdd(keys),
          child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hover = side),
              onExit: (_) => setState(() {
                if (_hover == side) _hover = null;
              }),
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                supportedDevices: kHandleDevices,
                onTap: () {
                  final now = app.blockById(b.id);
                  if (now != null) app.addFlowShape(now, side);
                },
                onPanStart: (d) => setState(() {
                  _drop = null;
                  _pull = _Pull(id: b.id, side: side)
                    ..at = _page(d.globalPosition);
                }),
                onPanUpdate: _pullTo,
                onPanEnd: (_) => _letGo(),
                onPanCancel: () => setState(() => _pull = null),
                child: AnimatedOpacity(
                  opacity: shown ? 1 : 0,
                  duration: OnoteMotion.standard,
                  child: Center(
                    child: Container(
                      width: _kPlus,
                      height: _kPlus,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: hot ? primary : context.surfaces.canvas,
                        border: Border.all(color: primary, width: 1.5),
                      ),
                      child: Icon(Icons.add,
                          size: OnoteIcon.sm,
                          color: hot
                              ? Theme.of(context).colorScheme.onPrimary
                              : primary),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    );
  }

  // ── Pulling an arrow ───────────────────────────────────────────────────

  void _pullTo(DragUpdateDetails d) {
    final p = _pull;
    if (p == null) return;
    setState(() {
      p.at = _page(d.globalPosition);
      final arrow = p.arrow == true ? app.blockById(p.id) : null;
      p.over = _shapeAt(
              p.at,
              arrow == null
                  ? p.id
                  : (p.start ? flowTo(arrow) : flowFrom(arrow)).id)
          ?.id;
    });
  }

  void _letGo() {
    final p = _pull;
    setState(() => _pull = null);
    // By id, afresh: another device may have changed either while it was held.
    final from = p == null ? null : app.blockById(p.id);
    if (p == null || from == null) return;
    final to = p.over == null ? null : app.blockById(p.over!);
    if (p.arrow == true) {
      app.moveFlowEnd(from, start: p.start, to: to, at: p.at);
      return;
    }
    if (to != null) {
      app.connectFlow(from, p.side!, to);
      return;
    }
    final edge = flowAnchor(FlowShape.ofBlock(from), app.blockRect(from), p.side!);
    if ((p.at - edge).distance * c.scale < _kFarEnough) return;
    setState(() => _drop = (from: from.id, side: p.side!, at: p.at));
  }

  /// The arrow as it would be if it were let go now.
  Widget _preview(BuildContext context) {
    final p = _pull, d = _drop;
    final Offset at = p?.at ?? d!.at;
    final arrow = p?.arrow == true ? app.blockById(p!.id) : null;
    final scene = app.flow;
    final over = p?.over == null ? null : app.blockById(p!.over!);
    final free = over == null
        ? FlowSpot.at(at)
        : FlowSpot.on(FlowShape.ofBlock(over), app.blockRect(over));
    final FlowPath path;
    if (arrow != null) {
      final other = scene.spotOf(p!.start ? flowTo(arrow) : flowFrom(arrow));
      final route = FlowRoute.of(arrow.content['route']);
      path = p.start
          ? flowRoute(free, other, route)
          : flowRoute(other, free, route);
    } else {
      final from = app.blockById(p?.id ?? d!.from);
      if (from == null) return const SizedBox.shrink();
      path = flowRoute(
          FlowSpot.on(FlowShape.ofBlock(from), app.blockRect(from),
              p == null ? d!.side : p.side),
          free,
          FlowRoute.elbow);
    }
    return ClipRect(
      child: Transform(
        transform: c.matrix,
        child: CustomPaint(
          size: Size.infinite,
          painter: FlowArrowPainter([
            (
              path: path,
              tips: FlowTips.of(arrow?.content),
              dash: arrow == null ? null : ArrowLook.of(arrow).dash,
              color: Theme.of(context).colorScheme.primary,
              under: context.surfaces.canvas,
              radius: null,
              width: 2.2 / c.scale,
            )
          ]),
        ),
      ),
    );
  }

  /// Which shape goes where the arrow was let go.
  Widget _picker(BuildContext context) {
    final d = _drop!;
    final w = FlowShape.values.length * kFlowChoiceWidth + 8;
    const h = kFlowChoiceHeight + 8;
    final at = c.pageToScreen(d.at);
    final vp = c.viewport;
    final below = at.dy + 14 + h < vp.height;
    return Positioned(
      left: (at.dx - w / 2).clamp(2.0, math.max(2.0, vp.width - w - 2)).toDouble(),
      top: below ? at.dy + 14 : math.max(2.0, at.dy - 14 - h),
      child: TapRegion(
        onTapOutside: (_) => setState(() => _drop = null),
        child: Listener(
          onPointerDown: (e) => app.claimedPointers.add(e.pointer),
          child: FlowPanel(
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              for (final kind in FlowShape.values)
                FlowChoiceButton(
                  label: flowShapeName(L.of(context), kind),
                  icon: FlowShapeIcon(kind),
                  onPressed: () => _place(d, kind),
                ),
            ]),
          ),
        ),
      ),
    );
  }

  void _place(({String from, FlowSide side, Offset at}) d, FlowShape kind) {
    setState(() => _drop = null);
    final from = app.blockById(d.from);
    if (from == null) return;
    // The point let go of is where the arrow arrives, so the shape goes on
    // from there, the way the arrow was heading.
    final r = app.blockRect(from), by = d.at - r.center;
    final along = by.dx.abs() / r.width > by.dy.abs() / r.height
        ? Offset(by.dx.sign, 0)
        : Offset(0, by.dy.sign);
    app.addFlowShape(from, d.side,
        kind: kind,
        centre: d.at +
            Offset(along.dx * kind.size.width / 2,
                along.dy * kind.size.height / 2));
  }

  // ── An arrow ───────────────────────────────────────────────────────────

  List<Widget> _arrowEnds(BuildContext context, Block arrow, Color primary) {
    final path = app.flow.pathOf(arrow);
    return [
      for (final start in const [true, false])
        () {
          // Back along the line a little, clear of the head and the shape.
          final tip = start ? path.start : path.end;
          final back = start ? path.startDirection : path.endDirection;
          final at = c.pageToScreen(tip) - back * 6;
          return Positioned(
            key: ValueKey('flow-end-${start ? 'from' : 'to'}'),
            left: at.dx - 10,
            top: at.dy - 10,
            width: 20,
            height: 20,
            child: Listener(
              onPointerDown: (e) => app.claimedPointers.add(e.pointer),
              child: MouseRegion(
                cursor: SystemMouseCursors.grab,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  supportedDevices: kHandleDevices,
                  onPanStart: (d) => setState(() => _pull =
                      _Pull(id: arrow.id, arrow: true, start: start)
                        ..at = _page(d.globalPosition)),
                  onPanUpdate: _pullTo,
                  onPanEnd: (_) => _letGo(),
                  onPanCancel: () => setState(() => _pull = null),
                  child: Center(
                    child: Container(
                      width: 12,
                      height: 12,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: context.surfaces.canvas,
                        border: Border.all(color: primary, width: 2),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }(),
    ];
  }
}

class _FramePainter extends CustomPainter {
  _FramePainter(this.frames, this.color, {this.target});
  final List<Rect> frames;
  final Color color;

  /// The shape an arrow would join if it were let go now.
  final Path? target;

  @override
  void paint(Canvas canvas, Size size) {
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = kFlowLine;
    for (final r in frames) {
      canvas.drawRRect(
          RRect.fromRectAndRadius(r, const Radius.circular(OnoteRadius.md)),
          pen);
    }
    final t = target;
    if (t != null) {
      canvas
        ..drawPath(t, Paint()..color = color.withValues(alpha: .13))
        ..drawPath(t, pen..strokeWidth = 2);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => true;
}
