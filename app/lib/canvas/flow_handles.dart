/// What stands round a chosen piece of a flowchart: a shape's frame, its four
/// corners and the + on each side; an arrow's two ends. And the small bar of
/// choices for it.
///
/// Screen-sized at every zoom, over the page rather than in it, as the handles
/// on a drawing are ([InkSelectionHandles]).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show HardwareKeyboard;

import '../l10n/l10n.dart';
import '../model/flow_look.dart';
import '../model/flow_parts.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/number_line.dart' show LineScale;
import '../model/ray_measures.dart' show kMeasure;
import '../state/app_state.dart';
import '../state/diagram_blocks.dart' show wholeIds;
import '../state/diagram_follow.dart';
import '../state/flow_magnet.dart';
import '../state/flowchart_ops.dart';
import '../state/number_line_ops.dart';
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

const double _kGrip = 28;

/// Held to put something exactly where the pointer has it.
bool get flowFreeHeld =>
    HardwareKeyboard.instance.isControlPressed ||
    HardwareKeyboard.instance.isMetaPressed;

/// How far a + has to be dragged before letting go of it means "here".
const double _kFarEnough = 24;

/// How near the dot an arrow can be joined at has to be to take it, on the
/// screen, and how far off the dots begin to show, on the page: about three
/// shapes.
const double _kDockReach = 20, _kDockSeen = 460, _kDock = 7;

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

  /// The dot on [over] it has been taken to. Null for anywhere on it.
  FlowEnd? dock;
}

class _FlowHandlesState extends State<FlowHandles>
    with SingleTickerProviderStateMixin {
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
  Rect? _sizing, _sizedFrom;

  AppState get app => widget.app;
  CanvasController get c => widget.controller;

  Offset _page(Offset global) => c.screenToPage(
      (context.findRenderObject()! as RenderBox).globalToLocal(global));

  Rect _onScreen(Rect page) =>
      Rect.fromPoints(c.pageToScreen(page.topLeft), c.pageToScreen(page.bottomRight));

  /// Every dot an arrow could be taken to now, and which it has been: not on
  /// the shape its other end is on.
  List<({Offset at, FlowEnd end})> _docks() {
    final p = _byHand;
    if (p == null) return const [];
    final not = _fixedEnd(p);
    return [
      for (final b in app.blocks)
        if (b.type == BlockType.shape &&
            b.id != not &&
            (app.blockRect(b).center - p.at).distance < _kDockSeen + 400)
          for (final d in flowDocks(b, app.blockRect(b)))
            if ((d.at - p.at).distance < _kDockSeen) d
    ];
  }

  /// The shape the end of [p] that stays put is on.
  String? _fixedEnd(_Pull p) {
    final arrow = p.arrow == true ? app.blockById(p.id) : null;
    return arrow == null
        ? p.id
        : (p.start ? flowTo(arrow) : flowFrom(arrow)).id;
  }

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
      listenable: Listenable.merge([app, app.dragOffset, app.flowJoin, _glide]),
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
    final whole = _wholeOf(chosen);
    // All of a diagram is one thing.
    final all = whole != null && whole.every(app.selectedIds.contains);
    final frames = [
      if (all)
        _onScreen(_round(whole)).inflate(kFlowFrameGap + 4)
      else
        for (final b in chosen)
          if (b.type == BlockType.shape)
            _onScreen(_glided(b, one)).inflate(kFlowFrameGap)
    ];
    final busy = app.draggingBlock;
    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(
              painter: _FramePainter(frames, primary,
                  target: _targetPath(),
                  docks: [
                    for (final d in _docks())
                      (
                        at: c.pageToScreen(d.at),
                        near: 1 - (d.at - _byHand!.at).distance / _kDockSeen,
                        on: identical(d.end.id, _byHand!.dock?.id) &&
                            d.end.on == _byHand!.dock?.on &&
                            d.end.side == _byHand!.dock?.side,
                      ),
                  ],
                  ground: context.surfaces.canvas)),
        ),
      ),
      if (_pull != null || _drop != null)
        Positioned.fill(child: IgnorePointer(child: _preview(context))),
      if (one != null && !busy && !one.locked)
        if (one.type == BlockType.shape)
          ..._shapeHandles(context, one, frames.single, primary)
        else
          ..._arrowEnds(context, one, primary),
      if (whole != null && _pull == null && _drop == null) _grip(context, whole, primary),
      if (_drop != null) _picker(context),
    ]);
  }

  // ── All of it ──────────────────────────────────────────────────────────

  (String, Set<String>?)? _wholeWas;

  /// The ids of the whole diagram [chosen] is in. Null where that is only one
  /// shape.
  Set<String>? _wholeOf(List<Block> chosen) {
    final key = '${chosen.map((b) => b.id).join(' ')} ${app.blocks.length} '
        '${app.docRevision}';
    if (_wholeWas?.$1 == key) return _wholeWas!.$2;
    final ids = wholeIds(app.blocks, chosen);
    final shapes = app.blocks
        .where((b) => b.type == BlockType.shape && ids.contains(b.id))
        .take(2)
        .length;
    final out = shapes < 2 ? null : ids;
    // Not in the middle of a drag: what it touches changes nothing until then.
    _wholeWas = (key, out);
    return out;
  }

  Rect _round(Set<String> ids) {
    Rect? out;
    for (final b in app.blocks) {
      if (!ids.contains(b.id)) continue;
      final r = app
          .blockRect(b)
          .shift(app.movesWithDrag(b) ? app.dragOffset.value : Offset.zero);
      out = out?.expandToInclude(r) ?? r;
    }
    return out!;
  }

  /// At the top left of a diagram while any of it is chosen: press it for all
  /// of the diagram, drag it to move all of it.
  Widget _grip(BuildContext context, Set<String> whole, Color primary) {
    final at = _onScreen(_round(whole)).topLeft, vp = c.viewport;
    final all = whole.every(app.selectedIds.contains);
    return Positioned(
      key: const ValueKey('flow-grip'),
      left: (at.dx - _kGrip - 12).clamp(4.0, math.max(4.0, vp.width - _kGrip - 4)).toDouble(),
      top: (at.dy - _kGrip - 12).clamp(4.0, math.max(4.0, vp.height - _kGrip - 4)).toDouble(),
      width: _kGrip,
      height: _kGrip,
      child: Listener(
        onPointerDown: (e) => app.claimedPointers.add(e.pointer),
        child: Tooltip(
          message: L.of(context).flowMoveAll,
          child: MouseRegion(
            cursor: SystemMouseCursors.move,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              supportedDevices: kHandleDevices,
              onTap: () => app.selectMany(whole),
              onPanStart: (_) {
                app
                  ..selectMany(whole)
                  ..pushUndo()
                  ..setDragging(true);
              },
              onPanUpdate: (d) {
                app
                  ..snapOverride = flowFreeHeld
                  ..moveSelectedBy(d.delta.dx / c.scale, d.delta.dy / c.scale)
                  ..updateAlignGuides(c.scale);
              },
              onPanEnd: (_) => _gripDone(),
              onPanCancel: _gripDone,
              child: Container(
                decoration: BoxDecoration(
                  color: all ? primary : context.surfaces.raised,
                  border: Border.all(color: primary, width: 1.5),
                  borderRadius: OnoteRadius.mdAll,
                ),
                child: Icon(Icons.open_with,
                    size: OnoteIcon.md,
                    color: all ? Theme.of(context).colorScheme.onPrimary : primary),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _gripDone() {
    if (!app.draggingBlock) return;
    app
      ..snapOverride = flowFreeHeld
      ..applyAlignSnap()
      ..settleSelected()
      ..snapOverride = false
      ..setDragging(false);
  }

  // ── A frame that goes with its shape ───────────────────────────────────

  (String, Rect)? _framed;
  Size? _glideFrom;

  /// Where [b]'s frame is: on its way, just after the shape has changed size
  /// without going anywhere, as it does when one kind is changed for another.
  Rect _glided(Block b, Block? one) {
    final r = app.blockRect(b)
        .shift(app.movesWithDrag(b) ? app.dragOffset.value : Offset.zero);
    if (b.id != one?.id) return r;
    final was = _framed;
    _framed = (b.id, r);
    if (was != null &&
        was.$1 == b.id &&
        was.$2.topLeft == r.topLeft &&
        was.$2.size != r.size &&
        _sizing == null) {
      _glideFrom = _glideFrom == null
          ? was.$2.size
          : Size.lerp(_glideFrom, was.$2.size, _glideT)!;
      final d = OnoteMotion.of(context, OnoteMotion.standard);
      if (d == Duration.zero) {
        _glideFrom = null;
      } else {
        _glide
          ..duration = d
          ..value = 0;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) _glide.forward(from: 0);
        });
      }
    } else if (was == null || was.$2 != r) {
      _glideFrom = null;
    }
    final from = _glideFrom;
    if (from == null || _glideT >= 1) return r;
    return r.topLeft & Size.lerp(from, r.size, _glideT)!;
  }

  late final AnimationController _glide;

  @override
  void initState() {
    super.initState();
    _glide = AnimationController(vsync: this);
  }

  double get _glideT => OnoteMotion.curve.transform(_glide.value);

  @override
  void dispose() {
    _glide.dispose();
    super.dispose();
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
      for (final side in app.sidesOf(b))
        // Not under the menu the last one left open, nor behind its own arrow.
        if (_drop == null || _drop!.side == side)
          _plus(context, b, side, frame, primary, used: used.contains(side)),
      if (lineRole(b) == 'axis') ..._lineEnds(b, frame, primary),
      if (const {'object', 'image'}.contains(b.content['ray']))
        _tip(b, frame, primary)
      // One of these is as big as it is.
      else if (lineRole(b) == null)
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
                _sizing = _sizedFrom = app.blockRect(b);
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

  /// The tip of an arrow in a ray diagram, to pull taller or shorter. It stays
  /// where it stands.
  Widget _tip(Block b, Rect frame, Color primary) {
    final down = app.rayPointsDown(b);
    return Positioned(
      key: const ValueKey('ray-tip'),
      left: frame.center.dx - 16,
      top: (down ? frame.bottom : frame.top) - 11,
      width: 32,
      height: 22,
      child: Listener(
        onPointerDown: (e) => app.claimedPointers.add(e.pointer),
        child: ResizeHandle(
          shape: HandleShape.pillWide,
          color: primary,
          cursor: SystemMouseCursors.resizeUpDown,
          onPanStart: (_) {
            app.pushUndo();
            app.setResizing(b.id);
            _tall = app.blockRect(b).height;
          },
          onPanUpdate: (d) {
            final now = app.blockById(b.id);
            if (now == null) return;
            _tall += d.delta.dy / c.scale * (down ? 1 : -1);
            app.setRayHeight(now, _tall, free: flowFreeHeld);
          },
          onPanEnd: () => app.setResizing(null),
        ),
      ),
    );
  }

  double _tall = 0;

  /// The two ends of a number line: taken along, it has more numbers or fewer.
  List<Widget> _lineEnds(Block axis, Rect frame, Color primary) => [
        for (final left in const [true, false])
          Positioned(
            key: ValueKey('line-end-${left ? 'left' : 'right'}'),
            left: (left ? frame.left : frame.right) - 9,
            top: frame.top,
            width: 18,
            height: frame.height,
            child: Listener(
              onPointerDown: (e) => app.claimedPointers.add(e.pointer),
              child: ResizeHandle(
                shape: HandleShape.pillTall,
                color: primary,
                cursor: SystemMouseCursors.resizeLeftRight,
                onPanStart: (_) {
                  app.pushUndo();
                  app.setResizing(axis.id);
                  _lineBy = 0;
                },
                onPanUpdate: (d) => _lineTo(axis.id, d.delta.dx / c.scale, left),
                onPanEnd: () => app.setResizing(null),
              ),
            ),
          ),
      ];

  double _lineBy = 0;

  void _lineTo(String id, double by, bool left) {
    final axis = app.blockById(id), scale = axis == null ? null : LineScale.of(axis);
    if (scale == null) return;
    _lineBy += left ? -by : by;
    final gap = axis!.w / (scale.count + 1), more = (_lineBy / gap).round();
    if (more == 0) return;
    final (a, b) = app.growNumberLine(axis, left: left ? more : 0, right: left ? 0 : more);
    _lineBy -= (a + b) * gap;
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
    var w = to.width, h = to.height;
    final was = _sizedFrom!.size, part = FlowPart.of(b);
    // Near enough to the size it was, larger or smaller all over, and it is.
    // A symbol always is.
    final grown = (w * was.width + h * was.height) /
        (was.width * was.width + was.height * was.height);
    final scaled = Size(was.width * grown, was.height * grown);
    final near = Offset(scaled.width - w, scaled.height - h).distance <=
        kFlowPull * 1.2 / c.scale;
    if (part != null && part.isSymbol && !kOptics.contains(part) ||
        !flowFreeHeld && (near || HardwareKeyboard.instance.isShiftPressed)) {
      final least = part?.isSymbol ?? false ? 14.0 : 28.0;
      final k = math.max(grown, least / was.shortestSide);
      w = was.width * k;
      h = was.height * k;
    } else if (!flowFreeHeld) {
      // Or an arrow of its made straight by it.
      final r = Rect.fromLTWH(
          left ? to.right - w : to.left, top ? to.bottom - h : to.top, w, h);
      final pull = flowPull(
          r,
          flowStraightens(app.blocks, (i) => i == id, (i) {
            final o = app.blockById(i);
            return i == id ? r : o == null ? null : app.blockRect(o);
          }),
          const [],
          c.scale);
      // Its middle moves half as far as its edge does.
      w += pull.by.dx * 2 * (left ? -1 : 1);
      h += pull.by.dy * 2 * (top ? -1 : 1);
    }
    if (part == null || !part.isSymbol) {
      w = math.max(40, w);
      h = math.max(28, h);
    }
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
      p.dock = null;
      var best = _kDockReach / c.scale;
      for (final d in _docks()) {
        final far = (d.at - p.at).distance;
        if (far < best) {
          best = far;
          p.dock = d.end;
        }
      }
      p.over = p.dock?.id ?? _shapeAt(p.at, _fixedEnd(p))?.id;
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
      app.moveFlowEnd(from, start: p.start, to: to, on: p.dock, at: p.at);
      return;
    }
    if (to != null) {
      app.connectFlow(from, p.side!, to, on: p.dock);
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
        : FlowSpot.on(FlowShape.ofBlock(over), app.blockRect(over),
            p?.dock?.side, p?.dock?.on);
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
              halo: null,
            )
          ]),
        ),
      ),
    );
  }

  /// Which shape goes where the arrow was let go.
  Widget _picker(BuildContext context) {
    final d = _drop!, l = L.of(context);
    final from = app.blockById(d.from);
    var parts = from == null ? const <FlowPart>[] : partsFor(from);
    // One of something there is only one of is followed by any of the others.
    if (parts.isEmpty) parts = const [FlowPart.step, FlowPart.start, FlowPart.words];
    final choices = FlowChoices('shape', l.flowShape, columns: flowColumns(parts.length), [
      for (final p in parts)
        FlowChoice(flowPartName(l, p, from == null ? null : diagramKindOf(from)),
            FlowPartIcon(p), () => _place(d, p)),
    ]);
    final w = choices.columns * kFlowChoiceWidth + 8;
    final h = (parts.length / choices.columns).ceil() * kFlowChoiceHeight + 8;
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
          child: FlowPanel(child: FlowChoiceGrid(choices)),
        ),
      ),
    );
  }

  void _place(({String from, FlowSide side, Offset at}) d, FlowPart part) {
    setState(() => _drop = null);
    final from = app.blockById(d.from);
    if (from == null) return;
    // The point let go of is where the arrow arrives, so the shape goes on
    // from there, the way the arrow was heading.
    final r = app.blockRect(from), by = d.at - r.center;
    final size = part.sizeAt();
    final along = by.dx.abs() / r.width > by.dy.abs() / r.height
        ? Offset(by.dx.sign, 0)
        : Offset(0, by.dy.sign);
    app.addFlowShape(from, d.side,
        part: part,
        centre: d.at +
            Offset(along.dx * size.width / 2, along.dy * size.height / 2));
  }

  // ── An arrow ───────────────────────────────────────────────────────────

  List<Widget> _arrowEnds(BuildContext context, Block arrow, Color primary) {
    // A distance goes from what it is of to what it is to.
    if ('${arrow.content['ray']}'.startsWith(kMeasure)) return const [];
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
  _FramePainter(this.frames, this.color,
      {this.target, this.docks = const [], required this.ground});
  final List<Rect> frames;
  final Color color;

  /// The shape an arrow would join if it were let go now.
  final Path? target;

  /// Where it could be joined, larger the nearer it is: from nothing, at 0, to
  /// whole at 1.
  final List<({Offset at, double near, bool on})> docks;
  final Color ground;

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
    for (final d in docks) {
      final near = Curves.easeIn.transform(d.near.clamp(0, 1));
      final r = d.on ? _kDock + 2 : _kDock * near;
      if (r < .6) continue;
      canvas
        ..drawCircle(d.at, r, Paint()..color = d.on ? color : ground)
        ..drawCircle(
            d.at,
            r,
            Paint()
              ..color = color.withValues(alpha: .35 + .65 * near)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => true;
}
