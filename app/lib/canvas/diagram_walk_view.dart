/// Stepping through a diagram: everything but the way taken fades, and a card
/// at the foot of the page says where it has got to and offers the ways on.
///
/// The card stays in one place, so going on is pressing the same button again.
/// One way on is one button; a choice is a button for each, and none of them is
/// picked for anybody (owner, 24 Dec).
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../markdown/md_render.dart' show MarkdownView;
import '../model/diagram_walk.dart';
import '../model/flow_look.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/page_stats.dart' show plainTextOf;
import '../state/app_state.dart';
import '../theme/tokens.dart';
import '../ui/keyboard_map.dart' show keysIn;
import 'canvas_controller.dart';
import 'flow_view.dart';

class DiagramWalkView extends StatefulWidget {
  const DiagramWalkView(
      {super.key, required this.app, required this.controller});
  final AppState app;
  final CanvasController controller;

  @override
  State<DiagramWalkView> createState() => _DiagramWalkViewState();
}

class _DiagramWalkViewState extends State<DiagramWalkView> {
  final _focus = FocusNode(debugLabel: 'diagram walk');
  final _card = GlobalKey();

  AppState get app => widget.app;
  CanvasController get c => widget.controller;

  @override
  void initState() {
    super.initState();
    app.diagramWalk.addListener(_moved);
    if (app.diagramWalk.value != null) _moved();
  }

  @override
  void dispose() {
    app.diagramWalk.removeListener(_moved);
    _focus.dispose();
    super.dispose();
  }

  /// A new step: the keys go to the card, and the shape comes into view.
  void _moved() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final walk = app.diagramWalk.value;
      if (!mounted || walk == null) return;
      _focus.requestFocus();
      final b = app.blockById(walk.at);
      if (b == null) return;
      final card = _card.currentContext?.size?.height ?? 0;
      final clear = Rect.fromLTRB(
              0, 0, c.viewport.width, c.viewport.height - card - 24)
          .deflate(12);
      final r = _onScreen(app.blockRect(b));
      if (r.left >= clear.left &&
          r.right <= clear.right &&
          r.top >= clear.top &&
          r.bottom <= clear.bottom) {
        return;
      }
      // To the middle of the page that shows, which is above the card.
      c.glideTo(app.blockRect(b).center + Offset(0, card / 2 / c.scale));
    });
  }

  Rect _onScreen(Rect r) =>
      Rect.fromPoints(c.pageToScreen(r.topLeft), c.pageToScreen(r.bottomRight));

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: Listenable.merge([app, app.diagramWalk]),
      builder: (context, _) {
        final was = app.diagramWalk.value;
        if (was == null) return const SizedBox.shrink();
        final walk = was.page == app.pageId ? was.on(app.blocks) : null;
        if (!identical(walk, was)) {
          // Another page, or something it went by was deleted.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (app.diagramWalk.value == was) app.diagramWalk.value = walk;
          });
        }
        if (walk == null) return const SizedBox.shrink();
        return Stack(children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _veil(context, walk)),
            ),
          ),
          Positioned(
            left: 12,
            right: 12,
            bottom: 16,
            child: Center(child: _cardFor(context, walk)),
          ),
        ]);
      });

  _VeilPainter _veil(BuildContext context, DiagramWalk walk) {
    final primary = Theme.of(context).colorScheme.primary;
    final been = Path();
    for (final id in {for (final s in walk.steps) s.$2}) {
      final b = app.blockById(id)!;
      been.addPath(
          FlowLook.of(b).outline(app.blockRect(b).inflate(1)),
          Offset.zero);
    }
    final at = app.blockById(walk.at)!;
    return _VeilPainter(
      matrix: Matrix4.identity()
        ..translateByDouble(c.offset.dx, c.offset.dy, 0, 1)
        ..scaleByDouble(c.scale, c.scale, 1, 1),
      veil: context.surfaces.canvas.withValues(alpha: .68),
      been: been,
      at: FlowLook.of(at).outline(app.blockRect(at)),
      ring: flowHue(context, at) ?? primary,
      arrows: [
        for (final id in {for (final s in walk.steps) s.$1})
          if (id != null)
            flowArrow(context, app.blockById(id)!,
                app.flow.pathOf(app.blockById(id)!),
                selected: true)
      ],
    );
  }

  void _go(WayOn way) =>
      app.diagramWalk.value = app.diagramWalk.value?.along(way);

  KeyEventResult _onKey(KeyEvent e, DiagramWalk walk, List<WayOn> ways) {
    if (e is! KeyDownEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final one = ways.length == 1;
    if (one &&
        (k == LogicalKeyboardKey.arrowRight ||
            k == LogicalKeyboardKey.arrowDown ||
            // On a button of the card, these press that button.
            _focus.hasPrimaryFocus &&
                (k == LogicalKeyboardKey.enter ||
                    k == LogicalKeyboardKey.space))) {
      _go(ways.single);
    } else if (walk.back != null &&
        (k == LogicalKeyboardKey.backspace ||
            ways.length < 2 &&
                (k == LogicalKeyboardKey.arrowLeft ||
                    k == LogicalKeyboardKey.arrowUp))) {
      app.diagramWalk.value = walk.back;
    } else {
      // At a choice the arrow keys go from button to button, as in any window.
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  /// What a way on is called: the words on its arrow, or else where it goes.
  static String _nameOf(L l, WayOn way) {
    String first(Block b) => plainTextOf('${b.content['text'] ?? ''}').split('\n').first.trim();
    final on = first(way.arrow);
    if (on.isNotEmpty) return on;
    final to = first(way.to);
    return to.isNotEmpty ? to : flowShapeName(l, FlowShape.ofBlock(way.to));
  }

  Widget _cardFor(BuildContext context, DiagramWalk walk) {
    final l = L.of(context);
    final s = context.surfaces;
    final b = app.blockById(walk.at)!;
    final ways = waysOn(app.blocks, walk.at);
    final words = '${b.content['text'] ?? ''}'.trim();
    return Focus(
      focusNode: _focus,
      onKeyEvent: (_, e) => _onKey(e, walk, ways),
      child: Listener(
        onPointerDown: (e) => app.claimedPointers.add(e.pointer),
        child: Material(
          key: _card,
          elevation: 3,
          color: s.raised,
          shape: RoundedRectangleBorder(
              borderRadius: OnoteRadius.lgAll,
              side: BorderSide(color: s.border)),
          child: ConstrainedBox(
            constraints: BoxConstraints(
                minWidth: math.min(300, c.viewport.width - 24), maxWidth: 440),
            child: IntrinsicWidth(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(6, 6, 6, 12),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, size: 18),
                      tooltip: l.commonBack,
                      onPressed: walk.back == null
                          ? null
                          : () => app.diagramWalk.value = walk.back,
                    ),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                              minHeight: 40,
                              maxHeight: math.max(60, c.viewport.height * .3)),
                          child: Center(
                            heightFactor: 1,
                            child: SingleChildScrollView(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 4, vertical: 8),
                              child: words.isEmpty
                                  ? Text(flowShapeName(l, FlowShape.ofBlock(b)),
                                      style: TextStyle(color: s.textSecondary))
                                  : MarkdownView(
                                      text: words,
                                      align: TextAlign.center,
                                      baseStyle: TextStyle(
                                          fontSize: 16,
                                          height: 1.35,
                                          fontWeight: FontWeight.w600,
                                          color: s.textPrimary)),
                            ),
                          ),
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 18),
                      tooltip: keysIn(l, '${l.commonClose} (Esc)'),
                      onPressed: () => app.diagramWalk.value = null,
                    ),
                  ]),
                  const SizedBox(height: 6),
                  if (ways.length == 1)
                    Tooltip(
                      message: _nameOf(l, ways.single),
                      child: FilledButton(
                        onPressed: () => _go(ways.single),
                        child: Icon(Icons.arrow_forward,
                            size: 20, semanticLabel: l.commonNext),
                      ),
                    )
                  else if (ways.isEmpty)
                    Tooltip(
                      message: l.flowWalkAgain,
                      child: OutlinedButton(
                        onPressed: walk.steps.length < 2
                            ? null
                            : () => app.diagramWalk.value = walk.again,
                        child: Icon(Icons.replay,
                            size: 18, semanticLabel: l.flowWalkAgain),
                      ),
                    )
                  else
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final w in ways)
                          OutlinedButton(
                            onPressed: () => _go(w),
                            child: Text(_nameOf(l, w),
                                maxLines: 2, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                    ),
                ]),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The fade over the page, with the way taken cut out of it.
class _VeilPainter extends CustomPainter {
  _VeilPainter(
      {required this.matrix,
      required this.veil,
      required this.been,
      required this.at,
      required this.ring,
      required this.arrows});
  final Matrix4 matrix;
  final Color veil, ring;
  final Path been, at;
  final List<FlowArrow> arrows;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    final page = (Path()..addRect(Offset.zero & size));
    canvas.drawPath(
        Path.combine(
            PathOperation.difference, page, been.transform(matrix.storage)),
        Paint()..color = veil);
    canvas.transform(matrix.storage);
    FlowArrowPainter(arrows).paint(canvas, size);
    canvas
      ..drawPath(
          at,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 4
            ..strokeJoin = StrokeJoin.round
            ..color = ring)
      ..restore();
  }

  @override
  bool shouldRepaint(_VeilPainter old) => true;
}
