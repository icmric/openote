/// Drawing flowcharts: a shape round its words, and the arrows between shapes.
///
/// The page and a window onto a page both draw with these, so a chart is the
/// same chart in either. What a shape looks like and where an arrow runs is
/// `model/flowchart.dart`'s business; this only puts ink to it.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../editor/onote_text_editor.dart';
import '../editor/text_block_view.dart';
import '../l10n/l10n.dart';
import '../markdown/md_render.dart' show MarkdownView;
import '../model/flowchart.dart';
import '../model/models.dart';
import '../state/app_state.dart';
import '../theme/section_palette.dart';
import '../theme/tokens.dart';
import '../ui/color_picker.dart' show onoteColorFromHex;

/// The weight of a shape's outline and an arrow's line.
const double kFlowLine = 1.6;

/// The colour a shape or an arrow has been given: one of the app's eight, by
/// name, or one of somebody's own. Null for none.
Color? flowHue(BuildContext context, Block b) {
  final v = b.content['color'];
  if (v is! String || v.isEmpty) return null;
  return onoteColorFromHex(v) ?? sectionColorIn(context, v);
}

/// A coloured shape's fill: a tint of its colour over the page, so the words
/// in it stay the page's own.
Color flowFill(Color hue, Color page) =>
    Color.alphaBlend(hue.withValues(alpha: .14), page);

// ── A shape ──────────────────────────────────────────────────────────────

/// A shape and what is written in it. [child] is the words; without it they
/// are drawn to be read only.
class FlowShapeView extends StatelessWidget {
  const FlowShapeView(
      {super.key, required this.block, required this.child, this.onHeight});

  final Block block;
  final Widget child;

  /// The words need the shape this tall. Told after the frame, and only while
  /// the block says less.
  final ValueChanged<double>? onHeight;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final hue = flowHue(context, block);
    final kind = FlowShape.ofBlock(block);
    return _FlowShapeBox(
      kind: kind,
      width: block.w,
      minHeight: block.h ?? kind.size.height,
      stored: block.h,
      line: hue ?? s.textSecondary,
      fill: hue == null ? s.canvas : flowFill(hue, s.canvas),
      onHeight: onHeight,
      child: child,
    );
  }
}

class _FlowShapeBox extends SingleChildRenderObjectWidget {
  const _FlowShapeBox({
    required this.kind,
    required this.width,
    required this.minHeight,
    required this.stored,
    required this.line,
    required this.fill,
    required this.onHeight,
    required super.child,
  });
  final FlowShape kind;
  final double width, minHeight;
  final double? stored;
  final Color line, fill;
  final ValueChanged<double>? onHeight;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFlowShape(this);

  @override
  void updateRenderObject(BuildContext context, _RenderFlowShape r) =>
      r.take(this);
}

class _RenderFlowShape extends RenderShiftedBox {
  _RenderFlowShape(this._w) : super(null);
  _FlowShapeBox _w;

  void take(_FlowShapeBox w) {
    final was = _w;
    _w = w;
    if (was.kind != w.kind ||
        was.width != w.width ||
        was.minHeight != w.minHeight ||
        was.stored != w.stored) {
      markNeedsLayout();
    } else if (was.line != w.line || was.fill != w.fill) {
      markNeedsPaint();
    }
  }

  Size _sizeFor(double textHeight) => Size(
      _w.width, math.max(_w.minHeight, flowHeightFor(_w.kind, textHeight)));

  BoxConstraints get _words =>
      BoxConstraints.tightFor(width: flowTextWidth(_w.kind, _w.width));

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints
      .constrain(_sizeFor(child?.getDryLayout(_words).height ?? 0));

  @override
  void performLayout() {
    final c = child!;
    c.layout(_words, parentUsesSize: true);
    size = constraints.constrain(_sizeFor(c.size.height));
    (c.parentData! as BoxParentData).offset = Offset(
        (size.width - c.size.width) / 2,
        flowTextFromTop(_w.kind)
            ? 7
            : (size.height - c.size.height) / 2 +
                flowTextShift(_w.kind, size.width, size.height));
    final tell = _w.onHeight, stored = _w.stored, need = size.height;
    if (tell != null && (stored == null || need > stored + .5)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) tell(need);
      });
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final r = (offset & size).deflate(kFlowLine / 2);
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = kFlowLine
      ..strokeJoin = StrokeJoin.round
      ..color = _w.line;
    final outline = flowOutline(_w.kind, r);
    if (!flowIsHollow(_w.kind)) {
      context.canvas.drawPath(outline, Paint()..color = _w.fill);
    }
    if (flowHasOutline(_w.kind)) context.canvas.drawPath(outline, pen);
    final inner = flowInnerLines(_w.kind, r);
    if (inner != null) context.canvas.drawPath(inner, pen);
    super.paint(context, offset);
  }

  /// A frame is pressed by its edge or its name: what is in it is on top of
  /// it, or behind it.
  @override
  bool hitTestSelf(Offset position) =>
      _w.kind != FlowShape.frame ||
      position.dy < 30 ||
      !(Offset.zero & size).deflate(9).contains(position);
}

/// A shape's icon, for the menus: the shape itself, small.
class FlowShapeIcon extends StatelessWidget {
  const FlowShapeIcon(this.kind, {super.key, this.size = 20});
  final FlowShape kind;
  final double size;

  @override
  Widget build(BuildContext context) => CustomPaint(
      size: Size.square(size),
      painter: _ShapeIconPainter(
          kind, IconTheme.of(context).color ?? context.surfaces.textPrimary));
}

class _ShapeIconPainter extends CustomPainter {
  _ShapeIconPainter(this.kind, this.color);
  final FlowShape kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 24);
    final r = switch (kind) {
      FlowShape.start => const Rect.fromLTWH(2, 6, 20, 12),
      FlowShape.decision => const Rect.fromLTWH(2, 3, 20, 18),
      FlowShape.io => const Rect.fromLTWH(2, 5.5, 20, 13),
      FlowShape.document => const Rect.fromLTWH(3, 4, 18, 17),
      FlowShape.data => const Rect.fromLTWH(4, 3, 16, 18),
      FlowShape.jump => const Rect.fromLTWH(3, 3, 18, 18),
      FlowShape.ellipse => const Rect.fromLTWH(1.5, 5, 21, 14),
      FlowShape.entity => const Rect.fromLTWH(3, 4, 18, 16),
      FlowShape.words => const Rect.fromLTWH(4, 4, 16, 16),
      FlowShape.frame => const Rect.fromLTWH(2.5, 3.5, 19, 17),
      FlowShape.step || FlowShape.sub => const Rect.fromLTWH(2.5, 5, 19, 14),
    };
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round;
    if (kind == FlowShape.words) {
      // A T.
      canvas.drawPath(
          Path()
            ..addPolygon(const [
              Offset(5, 8), Offset(5, 5), Offset(19, 5), Offset(19, 8), //
            ], false)
            ..moveTo(12, 5)
            ..lineTo(12, 19)
            ..moveTo(9, 19)
            ..lineTo(15, 19),
          pen);
      return;
    }
    if (kind == FlowShape.frame) {
      canvas.drawLine(const Offset(6, 8), const Offset(13, 8), pen);
    }
    canvas.drawPath(flowOutline(kind, r), pen);
    final inner = flowInnerLines(kind, r);
    if (inner != null) canvas.drawPath(inner, pen);
  }

  @override
  bool shouldRepaint(_ShapeIconPainter old) =>
      old.kind != kind || old.color != color;
}

// ── Arrows ───────────────────────────────────────────────────────────────

/// The style of words on an arrow, and in a shape: [TextBlockView]'s own.
TextStyle flowTextStyle(BuildContext context, Block b) =>
    TextBlockView.baseStyle(b,
        dark: false, ink: context.surfaces.textPrimary);

/// The box an arrow's words sit in, in page units.
double _labelWidth(Block c, TextStyle style, {required bool editing}) {
  final text = '${c.content['text'] ?? ''}';
  var w = 0.0;
  for (final line in text.split('\n')) {
    w = math.max(w, OnoteEditors.active.measureIntrinsicWidth(line, style));
  }
  // Room for the caret, and for the letter being typed.
  return (w + kCentredInset.horizontal + (editing ? 14 : 2)).clamp(24.0, 220.0);
}

/// Where the words on [c] are, for a press on them. Null without any.
Rect? flowLabelRect(BuildContext context, Block c, FlowPath path) {
  final text = '${c.content['text'] ?? ''}';
  if (text.trim().isEmpty) return null;
  final style = flowTextStyle(context, c);
  final w = _labelWidth(c, style, editing: false);
  final lines = text.split('\n').fold(
      0,
      (n, l) =>
          n +
          math.max(
              1,
              (OnoteEditors.active.measureIntrinsicWidth(l, style) / w)
                  .ceil()));
  return Rect.fromCenter(
      center: path.middle,
      width: w + 12,
      height: lines * style.fontSize! * style.height! + 4);
}

/// The arrow at [at] on the page in front of [app]: on its line, near enough,
/// or on its words. The last drawn wins, as it does to the eye.
Block? flowArrowAt(
    BuildContext context, AppState app, Offset at, double scale) {
  final reach = 7 / scale;
  for (final c in app.blocks.reversed) {
    if (c.type != BlockType.connector) continue;
    final path = app.flow.pathOf(c);
    // The words are at most as wide as [_labelWidth] lets them be.
    if (!path.bounds.inflate(120).contains(at)) continue;
    if (path.distanceTo(at) <= reach ||
        (flowLabelRect(context, c, path)?.contains(at) ?? false)) {
      return c;
    }
  }
  return null;
}

/// Paints [arrows] in page coordinates.
class FlowArrowPainter extends CustomPainter {
  FlowArrowPainter(this.arrows, {this.hit});
  final List<FlowArrow> arrows;

  /// Whether a press at a point is on one of them. Given where they can be
  /// pressed, so the pointer shows a hand there and nowhere else.
  final bool Function(Offset)? hit;

  @override
  bool hitTest(Offset position) => hit?.call(position) ?? false;

  @override
  void paint(Canvas canvas, Size size) {
    for (final a in arrows) {
      final pen = Paint()
        ..color = a.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = a.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;
      final line = a.path.line(a.heads);
      canvas.drawPath(a.dashed ? _dashes(line) : line, pen);
      final prongs = a.path.headLines(a.heads);
      if (prongs != null) canvas.drawPath(prongs, pen);
      if (a.heads != FlowHeads.none) {
        canvas.drawPath(a.path.headShapes(a.heads), Paint()..color = a.color);
      }
    }
  }

  static Path _dashes(Path line) {
    final out = Path();
    for (final m in line.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 11) {
        out.addPath(m.extractPath(d, math.min(d + 6, m.length)), Offset.zero);
      }
    }
    return out;
  }

  @override
  bool shouldRepaint(FlowArrowPainter old) {
    if (old.arrows.length != arrows.length) return true;
    for (var i = 0; i < arrows.length; i++) {
      if (old.arrows[i] != arrows[i]) return true;
    }
    return false;
  }
}

/// One arrow, ready to paint. A record's equality is what [FlowArrowPainter]
/// repaints by, and a path is kept while nothing moves (see [FlowScene]).
typedef FlowArrow = ({
  FlowPath path,
  FlowHeads heads,
  bool dashed,
  Color color,
  double width,
});

FlowArrow flowArrow(BuildContext context, Block c, FlowPath path,
        {bool selected = false}) =>
    (
      path: path,
      heads: FlowHeads.of(c.content['heads']),
      dashed: c.content['dash'] == true,
      color: selected
          ? Theme.of(context).colorScheme.primary
          : flowHue(context, c) ?? context.surfaces.textSecondary,
      width: selected ? 2.2 : kFlowLine,
    );

/// Every arrow on a page and the words on them, under the shapes.
///
/// It follows a drag by itself ([AppState.dragOffset]): the arrows are drawn
/// to where the shapes are now, and the page is not rebuilt for it.
class FlowLayer extends StatefulWidget {
  const FlowLayer(
      {super.key,
      required this.app,
      required this.blocks,
      required this.visible,
      this.scale = 1,
      this.live = true});
  final AppState app;
  final List<Block> blocks;

  /// The part of the page on screen. An arrow outside it is not drawn.
  final Rect visible;

  /// The page's zoom: an arrow is as easy to press zoomed out as in.
  final double scale;

  /// False in a window onto a page: nothing there is chosen, dragged or typed
  /// in.
  final bool live;

  @override
  State<FlowLayer> createState() => _FlowLayerState();
}

class _FlowLayerState extends State<FlowLayer> {
  FlowScene? _scene;

  AppState get app => widget.app;

  Offset _shift(Block b) => widget.live && app.movesWithDrag(b)
      ? app.dragOffset.value
      : Offset.zero;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
      listenable: app.dragOffset, builder: (context, _) => _layer(context));

  Widget _layer(BuildContext context) {
    final scene = _scene = FlowScene.of(
        widget.blocks, (b) => flowRectOf(b).shift(_shift(b)),
        was: _scene);
    final arrows = <FlowArrow>[];
    final labels = <Widget>[];
    for (final c in widget.blocks) {
      if (c.type != BlockType.connector) continue;
      final path = scene.pathOf(c, _shift(c));
      final editing = widget.live && app.editingBlockId == c.id;
      if (!editing && !path.bounds.overlaps(widget.visible)) continue;
      arrows.add(flowArrow(context, c, path,
          selected: widget.live && app.selectedIds.contains(c.id)));
      labels.add(_label(context, c, path, editing: editing));
    }
    return Stack(clipBehavior: Clip.none, children: [
      Positioned.fill(
        child: MouseRegion(
          cursor: SystemMouseCursors.click,
          hitTestBehavior: HitTestBehavior.deferToChild,
          child: CustomPaint(
              painter: FlowArrowPainter(arrows,
                  hit: !widget.live || app.inkToolInHand
                      ? null
                      : (at) =>
                          flowArrowAt(context, app, at, widget.scale) != null)),
        ),
      ),
      ...labels,
    ]);
  }

  Widget _label(BuildContext context, Block c, FlowPath path,
      {required bool editing}) {
    final empty = '${c.content['text'] ?? ''}'.trim().isEmpty;
    final Widget words;
    if (empty && !editing) {
      // Still there for a screen reader, which cannot see the line.
      words = const SizedBox(width: 24, height: 16);
    } else {
      words = Container(
        width: _labelWidth(c, flowTextStyle(context, c), editing: editing) + 12,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
            color: context.surfaces.canvas,
            borderRadius: BorderRadius.circular(OnoteRadius.sm)),
        child: widget.live
            ? TextBlockView(block: c, app: app)
            : flowWords(context, c),
      );
    }
    return Positioned(
      key: ValueKey('${c.id}#label'),
      left: path.middle.dx,
      top: path.middle.dy,
      child: FractionalTranslation(
        translation: const Offset(-.5, -.5),
        child: IgnorePointer(
          ignoring: !editing,
          child: Listener(
            onPointerDown: (e) => app.claimedPointers.add(e.pointer),
            child: Semantics(
                container: true,
                label: flowArrowLabel(L.of(context), c, widget.blocks),
                child: words),
          ),
        ),
      ),
    );
  }
}

/// The words of a shape or an arrow where they can only be read.
Widget flowWords(BuildContext context, Block b,
        [Uint8List? Function(String src)? picture]) =>
    Padding(
      padding: kCentredInset,
      child: MarkdownView(
          text: '${b.content['text'] ?? ''}',
          baseStyle: flowTextStyle(context, b),
          imageResolver: picture,
          centred: !flowTextFromTop(FlowShape.ofBlock(b))),
    );

/// What a screen reader says for a shape: what it is, then what is in it.
String flowShapeLabel(L l, Block b) {
  final name = flowShapeName(l, FlowShape.ofBlock(b));
  final text = '${b.content['text'] ?? ''}'.trim();
  return text.isEmpty ? name : l.a11yFlowShape(name, text);
}

/// And for an arrow: what it joins.
String flowArrowLabel(L l, Block c, Iterable<Block> page) {
  String end(FlowEnd e) {
    for (final b in page) {
      if (b.id == e.id) return flowShapeLabel(l, b);
    }
    return l.a11yFlowNothing;
  }

  return l.a11yFlowArrow(end(flowFrom(c)), end(flowTo(c)));
}

String flowShapeName(L l, FlowShape s) => switch (s) {
      FlowShape.start => l.flowStart,
      FlowShape.step => l.flowStep,
      FlowShape.decision => l.flowDecision,
      FlowShape.io => l.flowInput,
      FlowShape.document => l.flowDocument,
      FlowShape.data => l.flowData,
      FlowShape.sub => l.flowSub,
      FlowShape.jump => l.flowJump,
      FlowShape.ellipse => l.flowEllipse,
      FlowShape.entity => l.flowEntity,
      FlowShape.words => l.flowWords,
      FlowShape.frame => l.flowFrame,
    };
