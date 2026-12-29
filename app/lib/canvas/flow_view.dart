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
import '../model/block_metrics.dart' show kFlowLabelWidth;
import '../model/drawing.dart' show Dash;
import '../model/diagram_kinds.dart' show DiagramKind;
import '../model/flow_look.dart';
import '../model/flow_parts.dart';
import '../model/flowchart.dart';
import '../model/models.dart';
import '../model/ray_measures.dart' show drawnRoundBy;
import '../model/drawing.dart' show Tint;
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'drawing_view.dart' show dashed, tintsIn;
import 'flow_morph.dart';

/// The colour a shape or an arrow has been given: one of the app's eight, by
/// name, or one of somebody's own. Null for none.
Color? flowHue(BuildContext context, Block b) {
  final v = b.content['color'];
  return v is String && v.isNotEmpty
      ? flowTint(context, v, exact: b.content['exact'] == true)
      : null;
}

/// A tint as it is drawn on the page. One of somebody's own that would be lost
/// on a dark page, such as navy, is drawn as much lighter as it was darker,
/// unless it is [exact]: over something that has not changed with the page.
Color flowTint(BuildContext context, String tint, {bool exact = false}) {
  final c = tintsIn(context)(tint);
  if (exact || !isOwnTint(tint)) return c;
  final page = context.surfaces.canvas.computeLuminance();
  if (page > .4 || (c.computeLuminance() + .05) / (page + .05) >= 2.4) return c;
  final h = HSLColor.fromColor(c);
  return h.withLightness(math.max(.6, 1 - h.lightness)).toColor();
}

/// The colour that lights [b] up where a diagram is stepped through or run:
/// its own, the more colourful of its outline and its filling, so a pale
/// filling still counts and so does a coloured one with a black outline. Made
/// darker or lighter until it stands out from the page. Null for one with no
/// colour, only black, white or grey.
Color? flowGlow(BuildContext context, Block b) {
  final String? line, fill;
  if (b.type == BlockType.connector) {
    line = ArrowLook.of(b).line;
    fill = null;
  } else {
    final look = FlowLook.of(b);
    line = look.line;
    fill = look.fill?.tint;
  }
  final tint = tintsIn(context);
  HSVColor? best;
  for (final t in [line, fill]) {
    if (t == null || t == Tint.soft || t == Tint.page || t == Tint.text) continue;
    final c = HSVColor.fromColor(tint(t).withValues(alpha: 1));
    // How far it is from grey, and not only for its lightness.
    if (c.saturation * c.value < .06) continue;
    if (best == null || c.saturation > best.saturation) best = c;
  }
  if (best == null) return null;
  final page = context.surfaces.canvas.computeLuminance();
  final hsl = HSLColor.fromColor(best.toColor());
  // Enough colour to be told apart as a line round it.
  var c = hsl.withSaturation(math.max(hsl.saturation, .45));
  bool clear() {
    final v = c.toColor().computeLuminance();
    return (math.max(v, page) + .05) / (math.min(v, page) + .05) >= 3.2;
  }

  while (!clear() && c.lightness > 0 && c.lightness < 1) {
    c = c.withLightness((c.lightness + (page > .4 ? -.03 : .03)).clamp(0.0, 1.0));
  }
  return c.toColor();
}

/// The colour of the words in a shape or on an arrow.
Color flowInk(BuildContext context, Block b) {
  if (b.type == BlockType.connector) {
    final a = ArrowLook.of(b);
    return flowTint(context, a.text, exact: a.exact || isOwnTint(a.under));
  }
  final look = FlowLook.of(b);
  return flowTint(context, look.text, exact: look.exact);
}

/// Where the lines of a shape's or an arrow's words are.
TextAlign flowAlign(Block b) => b.type == BlockType.connector
    ? TextAlign.center
    : switch (FlowLook.of(b).align) {
        -1 => TextAlign.start,
        1 => TextAlign.right,
        _ => TextAlign.center,
      };

/// A coloured shape's fill: a tint of its colour over the page, so the words
/// in it stay the page's own.
Color flowFill(Color hue, Color page) =>
    Color.alphaBlend(hue.withValues(alpha: .14), page);

// ── A shape ──────────────────────────────────────────────────────────────

/// A shape and what is written in it. [child] is the words; without it they
/// are drawn to be read only.
class FlowShapeView extends StatefulWidget {
  const FlowShapeView(
      {super.key, required this.block, required this.child, this.onHeight});

  final Block block;
  final Widget child;

  /// The words need the shape this tall. Told after the frame, and only while
  /// the block says less.
  final ValueChanged<double>? onHeight;

  @override
  State<FlowShapeView> createState() => _FlowShapeViewState();
}

/// How a shape was drawn, for it to change from.
typedef _Drawn = ({FlowLook look, Rect at, Color line, Color? fill, Color? band});

class _FlowShapeViewState extends State<FlowShapeView>
    with TickerProviderStateMixin {
  AnimationController? _change;
  _Drawn? _now, _from;
  Object? _key;

  @override
  void dispose() {
    _change?.dispose();
    super.dispose();
  }

  /// What it is drawn as. When that changes, it goes from the one to the other
  /// rather than jumping: somebody going through the shapes or the colours can
  /// see what became what.
  void _drawn(_Drawn now) {
    final c = widget.block.content;
    final key = (c['shape'], c['symbol'], c['quarter'], now.line, now.fill, widget.block.id);
    final was = _now;
    _now = now;
    if (_key == key) return;
    final first = _key == null;
    _key = key;
    final d = OnoteMotion.of(context, OnoteMotion.standard);
    if (first || was == null || d == Duration.zero) return;
    _from = was;
    (_change ??= AnimationController(vsync: this))
      ..duration = d
      ..value = 0;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _change?.forward(from: 0);
    });
  }

  @override
  Widget build(BuildContext context) {
    final block = widget.block, child = widget.child, onHeight = widget.onHeight;
    final s = context.surfaces;
    final look = FlowLook.of(block);
    Color tint(String t) => flowTint(context, t, exact: look.exact);
    final fill = look.fill;
    final band = look.bandFill;
    final high = block.h ?? look.kind.size.height;
    final line = tint(look.line);
    final filled = fill == null
        ? null
        : fill.alpha == 1 || fill.clear
            // A filling is what it is, whatever it is on.
            ? tintsIn(context)(fill.tint).withValues(alpha: fill.alpha)
            : flowFill(tint(fill.tint), s.canvas);
    final banded = band == null ? null : tintsIn(context)(band);
    _drawn((
      look: look,
      at: Rect.fromLTWH(block.x, block.y, block.w, high),
      line: line,
      fill: filled,
      band: banded,
    ));
    return _FlowShapeBox(
      look: look,
      said: block.content,
      width: block.w,
      minHeight: high,
      stored: block.h,
      line: line,
      fill: filled,
      band: banded,
      onHeight: onHeight,
      from: _from,
      place: Offset(block.x, block.y),
      change: _change,
      child: look.turned ? RotatedBox(quarterTurns: 3, child: child) : child,
    );
  }
}

class _FlowShapeBox extends SingleChildRenderObjectWidget {
  const _FlowShapeBox({
    required this.look,
    required this.said,
    required this.width,
    required this.minHeight,
    required this.stored,
    required this.line,
    required this.fill,
    required this.band,
    required this.onHeight,
    required this.from,
    required this.place,
    required this.change,
    required super.child,
  });
  final FlowLook look;

  /// What [look] was read from. Never changed in place, so another one is
  /// another look.
  final Map<String, dynamic> said;
  final double width, minHeight;
  final double? stored;
  final Color line;
  final Color? fill, band;
  final ValueChanged<double>? onHeight;

  /// What it was, while [change] is still under way.
  final _Drawn? from;
  final Offset place;
  final Animation<double>? change;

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

  /// From [_FlowShapeBox.from] to how it is, once there has been a change.
  (_Drawn, Size, FlowMorph?)? _morph;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _w.change?.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    _w.change?.removeListener(markNeedsPaint);
    super.detach();
  }

  void take(_FlowShapeBox w) {
    final was = _w;
    _w = w;
    if (was.change != w.change && attached) {
      was.change?.removeListener(markNeedsPaint);
      w.change?.addListener(markNeedsPaint);
    }
    if (!identical(was.said, w.said) ||
        was.width != w.width ||
        was.minHeight != w.minHeight ||
        was.stored != w.stored) {
      markNeedsLayout();
    } else if (was.line != w.line || was.fill != w.fill || was.band != w.band) {
      markNeedsPaint();
    }
  }

  Size _sizeFor(double textHeight) =>
      Size(_w.width, math.max(_w.minHeight, _w.look.heightFor(textHeight)));

  BoxConstraints get _words {
    final room = _w.look.textRoom(Size(_w.width, _w.minHeight));
    return _w.look.turned
        ? BoxConstraints.tightFor(height: room)
        : BoxConstraints.tightFor(width: room);
  }

  @override
  Size computeDryLayout(BoxConstraints constraints) => constraints
      .constrain(_sizeFor(child?.getDryLayout(_words).height ?? 0));

  @override
  void performLayout() {
    final c = child!;
    c.layout(_words, parentUsesSize: true);
    size = constraints.constrain(_sizeFor(c.size.height));
    (c.parentData! as BoxParentData).offset = _w.look.textAt(size, c.size);
    final tell = _w.onHeight, stored = _w.stored, need = size.height;
    if (tell != null && (stored == null || need > stored + .5)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (attached) tell(need);
      });
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final from = _w.from, t = _w.change?.value ?? 1;
    if (from != null && t < 1) {
      _paintBetween(context.canvas, offset, from, OnoteMotion.curve.transform(t));
    } else {
      _morph = null;
      _paintLook(context.canvas, offset & size, _w.look, _w.line, _w.fill, _w.band);
    }
    super.paint(context, offset);
  }

  void _paintBetween(Canvas canvas, Offset offset, _Drawn from, double t) {
    final look = _w.look, now = Offset.zero & size;
    final was = from.at.shift(-_w.place);
    Rect inside(Rect r, FlowLook l) => r.deflate(l.hasOwnPath ? 0 : l.width / 2);
    if (_morph?.$1 != from || _morph!.$2 != size) {
      _morph = (
        from,
        size,
        FlowMorph.between(from.look.outline(inside(was, from.look)),
            look.outline(inside(now, look)))
      );
    }
    canvas
      ..save()
      ..translate(offset.dx, offset.dy);
    void faded(double alpha, VoidCallback paint) {
      canvas.saveLayer(
          was.expandToInclude(now).inflate(40),
          Paint()..color = _w.line.withValues(alpha: alpha));
      paint();
      canvas.restore();
    }

    final shape = _morph!.$3?.at(t);
    if (shape == null) {
      faded(1 - t, () => _paintLook(canvas, was, from.look, from.line, from.fill, from.band));
      faded(t, () => _paintLook(canvas, now, look, _w.line, _w.fill, _w.band));
    } else {
      final fill = Color.lerp(from.fill, _w.fill, t);
      final wide = from.look.width + (look.width - from.look.width) * t;
      if (fill != null) canvas.drawPath(shape, Paint()..color = fill);
      final pen = _pen(wide, Color.lerp(from.line, _w.line, t)!);
      if (wide > 0) canvas.drawPath(dashed(shape, look.dash), pen);
      for (final (l, r, alpha) in [(from.look, was, 1 - 2 * t), (look, now, 2 * t - 1)]) {
        final inner = alpha <= 0 ? null : l.inner(inside(r, l));
        if (inner != null) {
          canvas.drawPath(inner, _pen(wide, pen.color.withValues(alpha: alpha)));
        }
      }
    }
    canvas.restore();
  }

  Paint _pen(double wide, Color color) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = wide
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..color = color;

  void _paintLook(Canvas canvas, Rect box, FlowLook look, Color line,
      Color? fill, Color? band) {
    final wide = look.width;
    final r = box.deflate(look.hasOwnPath ? 0 : wide / 2);
    final outline = look.outline(r);
    if (fill != null) canvas.drawPath(outline, Paint()..color = fill);
    if (band != null) {
      if (look.bandOf(r) case final p?) {
        canvas.drawPath(p, Paint()..color = band);
      }
    }
    if (wide > 0) {
      final pen = _pen(wide, line);
      canvas.drawPath(dashed(outline, look.dash), pen);
      final inner = look.inner(r);
      if (inner != null) canvas.drawPath(inner, pen);
    }
  }

  /// A frame is pressed by its edge or its name: what is in it is on top of
  /// it, or behind it.
  @override
  bool hitTestSelf(Offset position) =>
      !drawnRoundBy(_w.said) && _hitsShape(position);

  bool _hitsShape(Offset position) =>
      _w.look.kind != FlowShape.frame ||
      (_w.look.turned
          ? position.dx < (_w.look.band ?? 30)
          : position.dy < (_w.look.band ?? 30)) ||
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

/// A part of a diagram, small, for the menus.
class FlowPartIcon extends StatelessWidget {
  const FlowPartIcon(this.part, {super.key, this.size = 24});
  final FlowPart part;
  final double size;

  @override
  Widget build(BuildContext context) {
    final outline = part.icon;
    if (outline == null && !part.isSymbol) {
      return FlowShapeIcon(part.kind, size: size);
    }
    return CustomPaint(
        size: Size(size * 1.25, size),
        painter: _PartIconPainter(part, outline,
            IconTheme.of(context).color ?? context.surfaces.textPrimary));
  }
}

class _PartIconPainter extends CustomPainter {
  _PartIconPainter(this.part, this.outline, this.color);
  final FlowPart part;
  final Path? outline;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = outline ?? flowOutline(part.kind, Offset.zero & part.sizeAt());
    // Somebody's own things are as big as each other. A wire's are drawn at the
    // size they have on one, so that a cell is not as big as a lamp.
    final of = part.wired
        ? p.getBounds().expandToInclude(Rect.fromCenter(
            center: p.getBounds().center, width: 40, height: 34))
        : p.getBounds();
    final small = const {
      FlowPart.junction, FlowPart.pointIn, FlowPart.pointOut, FlowPart.pointOn, //
    }.contains(part);
    final room = (Offset.zero & size).deflate(small ? size.height * .28 : 2);
    final by = math.min(room.width / of.width, room.height / of.height);
    canvas
      ..translate(room.center.dx, room.center.dy)
      ..scale(by)
      ..translate(-of.center.dx, -of.center.dy);
    final fill = part.filling('text');
    if (fill['fill'] == 'text' && fill['fillAlpha'] == null) {
      canvas.drawPath(p, Paint()..color = color);
    }
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 / by
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(p, pen);
    if (part == FlowPart.stateEnd) {
      canvas.drawCircle(of.center, of.width * .28, Paint()..color = color);
    }
    if (part == FlowPart.merge) {
      canvas.drawCircle(of.center, of.width * .28, pen);
    }
  }

  @override
  bool shouldRepaint(_PartIconPainter old) =>
      old.part != part || old.color != color;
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
    TextBlockView.baseStyle(b, dark: false, ink: flowInk(context, b));

/// The box an arrow's words sit in, in page units.
double _labelWidth(Block c, TextStyle style, {required bool editing}) {
  final text = '${c.content['text'] ?? ''}';
  var w = 0.0;
  for (final line in text.split('\n')) {
    w = math.max(w, OnoteEditors.active.measureIntrinsicWidth(line, style));
  }
  // Room for the caret, and for the letter being typed.
  return (w + kCentredInset.horizontal + (editing ? 14 : 2)).clamp(editing ? 24.0 : 10.0, kFlowLabelWidth);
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
      center: ArrowLook.of(c).labelAt(path),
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
      final line = a.path.line(a.tips, radius: a.radius);
      if (a.halo case final h?) {
        canvas.drawPath(
            a.path.line(const FlowTips(FlowTip.none, FlowTip.none), radius: a.radius),
            Paint()
              ..color = h
              ..style = PaintingStyle.stroke
              ..strokeWidth = a.width + 9
              ..strokeCap = StrokeCap.round
              ..strokeJoin = StrokeJoin.round);
      }
      canvas.drawPath(dashed(line, a.dash), pen);
      final (:strokes, :fills, :holes) = a.tips.marks(a.path);
      canvas
        ..drawPath(holes, Paint()..color = a.under)
        ..drawPath(strokes, pen)
        ..drawPath(fills, Paint()..color = a.color);
    }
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
  FlowTips tips,
  Dash? dash,
  Color color,
  Color under,
  double width,
  double? radius,

  /// Round it, where it is the one chosen. It keeps its own colour and style,
  /// which are what somebody is choosing.
  Color? halo,
});

FlowArrow flowArrow(BuildContext context, ArrowLook look, FlowPath path,
    {bool selected = false}) {
  return (
    path: path,
    tips: look.tips,
    dash: look.dash,
    color: flowTint(context, look.line, exact: look.exact),
    under: tintsIn(context)(look.under),
    width: look.width,
    radius: look.radius,
    halo: selected
        ? Theme.of(context).colorScheme.primary.withValues(alpha: .26)
        : null,
  );
}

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
      arrows.add(flowArrow(context, scene.lookOf(c), path,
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
    final look = ArrowLook.of(c), at = look.labelAt(path);
    final Widget words;
    if (empty && !editing) {
      // Still there for a screen reader, which cannot see the line.
      words = const SizedBox(width: 24, height: 16);
    } else {
      words = Container(
        width: _labelWidth(c, flowTextStyle(context, c), editing: editing) + 12,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
            color: tintsIn(context)(look.under),
            borderRadius: BorderRadius.circular(OnoteRadius.sm)),
        child: widget.live
            ? TextBlockView(block: c, app: app)
            : flowWords(context, c),
      );
    }
    return Positioned(
      key: ValueKey('${c.id}#label'),
      left: at.dx,
      top: at.dy,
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
      padding: flowAlign(b) == TextAlign.start ? EdgeInsets.zero : kCentredInset,
      child: MarkdownView(
          text: '${b.content['text'] ?? ''}',
          baseStyle: flowTextStyle(context, b),
          imageResolver: picture,
          align: flowAlign(b)),
    );

/// What a screen reader says for a shape: what it is, then what is in it.
String flowShapeLabel(L l, Block b) {
  final name = flowNameOf(l, b);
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

/// What [b] is, in the words of the kind of diagram it is in.
String flowNameOf(L l, Block b) {
  final part = FlowPart.of(b);
  return part == null
      ? flowShapeName(l, FlowShape.ofBlock(b))
      : flowPartName(l, part, diagramKindOf(b));
}

/// What [part] is called in a diagram of a [kind]. A flowchart's shapes each
/// mean something. Anywhere else a box is a box.
String flowPartName(L l, FlowPart part, [DiagramKind? kind]) {
  final box = kind != null && kind != DiagramKind.flowchart && kind != DiagramKind.process;
  return switch (part) {
    FlowPart.step when box => l.partBox,
    FlowPart.words when kind == DiagramKind.logicGates => l.flowInput,
    FlowPart.start when box => l.partRounded,
    FlowPart.jump when box => l.partCircle,
    FlowPart.decision when box && kind != DiagramKind.decisionTree => l.partDiamond,
    FlowPart.cell => l.partCell,
    FlowPart.battery => l.partBattery,
    FlowPart.acSource => l.partAc,
    FlowPart.switchOpen => l.partSwitchOpen,
    FlowPart.switchClosed => l.partSwitchClosed,
    FlowPart.resistor => l.partResistor,
    FlowPart.resistorZigzag => l.partResistorZigzag,
    FlowPart.variableResistor => l.partVariableResistor,
    FlowPart.thermistor => l.partThermistor,
    FlowPart.ldr => l.partLdr,
    FlowPart.lamp => l.partLamp,
    FlowPart.diode => l.partDiode,
    FlowPart.led => l.partLed,
    FlowPart.capacitor => l.partCapacitor,
    FlowPart.inductor => l.partInductor,
    FlowPart.fuse => l.partFuse,
    FlowPart.motor => l.partMotor,
    FlowPart.ammeter => l.partAmmeter,
    FlowPart.voltmeter => l.partVoltmeter,
    FlowPart.ground => l.partGround,
    FlowPart.junction => l.partJunction,
    FlowPart.and => l.partAnd,
    FlowPart.or => l.partOr,
    FlowPart.not => l.partNot,
    FlowPart.nand => l.partNand,
    FlowPart.nor => l.partNor,
    FlowPart.xor => l.partXor,
    FlowPart.xnor => l.partXnor,
    FlowPart.gateIn => l.partGateIn,
    FlowPart.gateOut => l.partGateOut,
    FlowPart.convexLens => l.partConvexLens,
    FlowPart.concaveLens => l.partConcaveLens,
    FlowPart.concaveMirror => l.partConcaveMirror,
    FlowPart.convexMirror => l.partConvexMirror,
    FlowPart.planeMirror => l.partPlaneMirror,
    FlowPart.male => l.partMale,
    FlowPart.maleCarrier => l.partMaleCarrier,
    FlowPart.maleHas => l.partMaleHas,
    FlowPart.female => l.partFemale,
    FlowPart.femaleCarrier => l.partFemaleCarrier,
    FlowPart.femaleHas => l.partFemaleHas,
    FlowPart.pointIn => l.partPointIn,
    FlowPart.pointOut => l.partPointOut,
    FlowPart.pointOn => l.partPointOn,
    FlowPart.commit => l.partCommit,
    FlowPart.merge => l.partMerge,
    FlowPart.stateStart => l.partStateStart,
    FlowPart.stateEnd => l.partStateEnd,
    FlowPart.person => l.partPerson,
    FlowPart.computer => l.partComputer,
    FlowPart.laptop => l.partLaptop,
    FlowPart.phone => l.partPhone,
    FlowPart.printer => l.partPrinter,
    FlowPart.server => l.partServer,
    FlowPart.router => l.partRouter,
    FlowPart.networkSwitch => l.partSwitch,
    FlowPart.firewall => l.partFirewall,
    FlowPart.cloud => l.partCloud,
    FlowPart.start ||
    FlowPart.step ||
    FlowPart.decision ||
    FlowPart.io ||
    FlowPart.document ||
    FlowPart.data ||
    FlowPart.sub ||
    FlowPart.jump ||
    FlowPart.ellipse ||
    FlowPart.entity ||
    FlowPart.words ||
    FlowPart.frame =>
      flowShapeName(l, part.kind),
  };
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
