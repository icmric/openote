import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';

/// The picker's own hex convention, decoded: `RRGGBB` (opaque) or `RRGGBBAA`.
/// Public because everything that STORES a picked colour needs the same
/// reading of it when it draws — a second parser is a second convention.
Color? onoteColorFromHex(String? hex) {
  if (hex == null) return null;
  final h = hex.replaceFirst('#', '');
  final v = int.tryParse(h, radix: 16);
  if (v == null) return null;
  if (h.length == 6) return Color(0xFF000000 | v);
  if (h.length == 8) return Color(((v & 0xFF) << 24) | (v >> 8));
  return null;
}

/// The same convention the other way: `RRGGBB`, or `RRGGBBAA` when the
/// colour is not opaque (a colour kept from before the picker lost its
/// transparency slider still round-trips).
String onoteHexOf(Color c) {
  final a = (c.a * 255).round(), r = (c.r * 255).round();
  final g = (c.g * 255).round(), b = (c.b * 255).round();
  String two(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();
  return a == 255
      ? '${two(r)}${two(g)}${two(b)}'
      : '${two(r)}${two(g)}${two(b)}${two(a)}';
}

/// **What the colour is for**, which decides the panel's first row and how
/// the colour being made is previewed (style guide §7a.3).
enum ColourFor {
  /// Text colour: Automatic first, the pen colours suggested, previewed as
  /// letters in the colour.
  text,

  /// A highlight on text: No highlight first, the highlighter colours
  /// suggested, previewed as a band behind the letters.
  highlight,

  /// The pen's ink: Automatic first, the pen colours suggested.
  pen,

  /// The highlighter's ink: the highlighter colours suggested.
  highlighter,

  /// A box's background: No background first, the highlighter colours
  /// suggested, previewed as a band.
  background,
}

/// What the picker hands back for the first row's choice. The pen already
/// stores `auto` for "whatever contrasts with what this is drawn on".
const kColourAuto = 'auto';

/// What the picker hands back for *No highlight* and *No background*.
const kColourNone = 'none';

/// The rectangle of [context]'s widget on screen, to hang the panel under.
Rect? anchorRectOf(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// **The colour picker** (style guide §7a.3): a panel that drops under the
/// button that opened it, or a sheet from the bottom on a narrow window.
///
/// Returns a hex string (`RRGGBB`, see [onoteColorFromHex]), [kColourAuto],
/// [kColourNone], or null when it was closed without a choice.
///
/// One click on a swatch is the choice and closes the panel (the owner: no
/// staging, it is easily undone). *More colours* opens a wheel in place; with
/// it open a swatch is a starting point, and a second click on the same one
/// uses it. **Use** colours the selection AND keeps the colour in *My
/// colours* (the owner, 30 Nov: *"we should assume that whenever a user sets
/// a colour and saves it that they also want to use it then"*).
///
/// [title] names what the colour is for, for a screen reader: the panel has
/// no heading, because the button it hangs from already says it.
Future<String?> showOnoteColorPicker(BuildContext context, AppState app,
    {String? initial,
    String? title,
    ColourFor kind = ColourFor.text,
    Rect? anchor}) {
  final size = MediaQuery.sizeOf(context);
  final label = title ?? L.of(context).barTextColour;
  if (size.width < 600) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: ColourPanel(
            app: app,
            kind: kind,
            initial: initial,
            label: label,
            large: true,
            onDone: (v) => Navigator.pop(ctx, v)),
      ),
    );
  }
  return showGeneralDialog<String>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 90),
    pageBuilder: (ctx, _, __) => CustomSingleChildLayout(
      delegate: _HangUnder(anchor),
      child: Material(
        type: MaterialType.card,
        elevation: 8,
        color: ctx.surfaces.chrome,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: ctx.surfaces.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: size.height - 24),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: ColourPanel(
                app: app,
                kind: kind,
                initial: initial,
                label: label,
                onDone: (v) => Navigator.pop(ctx, v)),
          ),
        ),
      ),
    ),
    transitionBuilder: (_, a, __, child) =>
        FadeTransition(opacity: a, child: child),
  );
}

/// Under the anchor, its left edge on the anchor's, kept on screen; in the
/// middle when there is nothing to hang from (a right-click menu's item has
/// gone by the time the panel opens).
class _HangUnder extends SingleChildLayoutDelegate {
  _HangUnder(this.anchor);
  final Rect? anchor;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) =>
      BoxConstraints.loose(Size(c.maxWidth - 16, c.maxHeight - 16));

  @override
  Offset getPositionForChild(Size size, Size child) {
    final a = anchor;
    if (a == null) {
      return Offset(
          (size.width - child.width) / 2, (size.height - child.height) / 2);
    }
    var x = a.left;
    var y = a.bottom + 4;
    if (x + child.width > size.width - 8) x = size.width - 8 - child.width;
    if (y + child.height > size.height - 8) {
      // No room below: above the anchor, or as low as it goes.
      y = math.max(8, a.top - 4 - child.height);
    }
    return Offset(math.max(8, x), y);
  }

  @override
  bool shouldRelayout(_HangUnder old) => old.anchor != anchor;
}

/// The ten hues of the grid, round the wheel.
const _gridHues = <double>[0, 25, 48, 90, 140, 175, 210, 240, 275, 320];

/// The grid: each hue pale (suits a highlight), full, and dark (suits text),
/// then the greys. Pale for a highlight and dark for text, and nobody has
/// to know that.
final List<List<Color>> _grid = [
  for (final (s, l) in const [(.78, .86), (.62, .50), (.58, .30)])
    [for (final h in _gridHues) HSLColor.fromAHSL(1, h, s, l).toColor()],
  OnoteColors.pickerGreys,
];

/// The panel itself: the first row, Suggested, the grid, My colours, and
/// More colours. Public so the tests can pump it on its own.
class ColourPanel extends StatefulWidget {
  const ColourPanel({
    super.key,
    required this.app,
    required this.kind,
    required this.onDone,
    required this.label,
    this.initial,
    this.large = false,
  });

  final AppState app;
  final ColourFor kind;
  final String? initial;
  final String label;

  /// The phone's sheet: bigger swatches and wheel.
  final bool large;
  final ValueChanged<String> onDone;

  @override
  State<ColourPanel> createState() => _ColourPanelState();
}

class _ColourPanelState extends State<ColourPanel>
    with SingleTickerProviderStateMixin {
  /// The colour chosen: what Use applies.
  late HSVColor _hsv;

  /// **A swatch or a typed code glides there; a drag does not.** The owner:
  /// *"lerp between the colours and slider positions when swapping between
  /// colours. Needs to be super quick ... maybe 150ms ish"*. The knob, the
  /// brightness thumb and the preview move from [_from] to [_hsv]; a drag
  /// jumps, because a hand on the knob must not lag behind it.
  late HSVColor _from;
  late final AnimationController _glide;

  /// What the wheel, the slider and the preview show right now.
  HSVColor get _view {
    final t = Curves.easeOutCubic.transform(_glide.value);
    if (t >= 1) return _hsv;
    // The short way round the wheel: red to pink goes through magenta, not
    // through green.
    var dh = _hsv.hue - _from.hue;
    if (dh > 180) dh -= 360;
    if (dh < -180) dh += 360;
    return HSVColor.fromAHSV(
      1,
      (_from.hue + dh * t + 360) % 360,
      _from.saturation + (_hsv.saturation - _from.saturation) * t,
      _from.value + (_hsv.value - _from.value) * t,
    );
  }

  /// Move to [to]: gliding for a swatch or a code, at once for a drag.
  void _moveTo(HSVColor to, {bool glide = false}) {
    if (glide && _mixer) {
      _from = _view;
      _hsv = to;
      _glide.forward(from: 0);
    } else {
      _hsv = to;
      _from = to;
      _glide.value = 1;
    }
  }

  late double _alpha;
  bool _mixer = false;
  late final TextEditingController _hex;

  Color? get _initial => onoteColorFromHex(widget.initial);

  @override
  void initState() {
    super.initState();
    final c = _initial ?? OnoteColors.danger;
    _hsv = HSVColor.fromColor(c.withValues(alpha: 1));
    _from = _hsv;
    _glide = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 150), value: 1);
    _alpha = c.a;
    _hex = TextEditingController(text: onoteHexOf(c));
  }

  @override
  void dispose() {
    _hex.dispose();
    _glide.dispose();
    super.dispose();
  }

  Color get _made => _hsv.toColor().withValues(alpha: _alpha);

  double get _cell => widget.large ? 26 : 22;

  bool get _band =>
      widget.kind == ColourFor.highlight ||
      widget.kind == ColourFor.highlighter ||
      widget.kind == ColourFor.background;

  List<Color> get _suggested => switch (widget.kind) {
        ColourFor.text ||
        ColourFor.pen =>
          OnoteColors.penColors.skip(1).toList(),
        _ => OnoteColors.highlighterColors,
      };

  void _load(Color c) => setState(() {
        _moveTo(HSVColor.fromColor(c.withValues(alpha: 1)), glide: true);
        _alpha = c.a;
        _hex.text = onoteHexOf(c);
      });

  /// A swatch: the choice, or with the wheel open, a starting point that a
  /// second click on the same swatch uses.
  void _pick(Color c) {
    if (!_mixer || _made.toARGB32() == c.toARGB32()) {
      widget.onDone(onoteHexOf(c));
      return;
    }
    _load(c);
  }

  void _use() {
    final hex = onoteHexOf(_made);
    widget.app.rememberCustomColor(hex);
    widget.onDone(hex);
  }

  /// The colour just removed and where it was, for the Undo line under My
  /// colours. In the panel, not a toast: a toast sits behind the panel, where
  /// clicking its Undo would only close the panel.
  (String, int)? _removed;

  void _remove(String hex) {
    final at = widget.app.forgetCustomColor(hex);
    if (at < 0) return;
    setState(() => _removed = (hex, at));
  }

  void _undoRemove() {
    final r = _removed;
    if (r == null) return;
    widget.app.restoreCustomColor(r.$1, r.$2);
    setState(() => _removed = null);
  }

  bool _isCurrent(Color c) {
    final now = _mixer ? _made : _initial;
    return now != null && now.toARGB32() == c.toARGB32();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    Widget caption(String text) => Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(text,
              style: OnoteType.caption.copyWith(
                  fontWeight: FontWeight.w600, color: s.textSecondary)),
        );
    Widget row(List<Widget> cells) =>
        Wrap(spacing: 4, runSpacing: 4, children: cells);
    Widget swatch(Color c) => _Swatch(
        colour: c,
        size: _cell,
        selected: _isCurrent(c),
        label: '#${onoteHexOf(c)}',
        onTap: () => _pick(c));

    final mine = [
      for (final hex in widget.app.customColors)
        if (onoteColorFromHex(hex) case final c?) (hex, c),
    ];

    return Semantics(
      label: widget.label,
      container: true,
      child: SizedBox(
        width: _cell * 10 + 4 * 9 + (widget.large ? 0 : 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_firstRow(l) case final first?) first,
            caption(widget.kind == ColourFor.highlighter ||
                    widget.kind == ColourFor.highlight
                ? l.drawHighlighter
                : l.colourSuggested),
            row([for (final c in _suggested) swatch(c)]),
            caption(l.colourGrid),
            for (final line in _grid)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: row([for (final c in line) swatch(c)]),
              ),
            caption(l.colourMine),
            row([
              for (final (hex, c) in mine)
                _MineSwatch(
                    colour: c,
                    size: _cell,
                    selected: _isCurrent(c),
                    label: '#$hex',
                    removeLabel: l.colourRemove,
                    removeTip: l.colourRemoveTip,
                    onTap: () => _pick(c),
                    onRemove: () => _remove(hex)),
              _AddSwatch(
                size: _cell,
                lit: _mixer,
                tooltip: l.colourMineAdd,
                onTap: () => setState(() => _mixer = true),
              ),
            ]),
            if (_removed != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(children: [
                  Expanded(
                    child: Text(l.colourRemoved,
                        style:
                            OnoteType.caption.copyWith(color: s.textSecondary)),
                  ),
                  TextButton(onPressed: _undoRemove, child: Text(l.navUndo)),
                ]),
              ),
            const SizedBox(height: 10),
            _MoreRow(
              open: _mixer,
              label: l.colourMore,
              onTap: () => setState(() => _mixer = !_mixer),
            ),
            if (_mixer) ...[
              const SizedBox(height: 10),
              _mixerBody(l, s),
            ],
          ],
        ),
      ),
    );
  }

  /// Automatic, No highlight or No background: the way back, first.
  Widget? _firstRow(L l) {
    final (String? text, bool auto) = switch (widget.kind) {
      ColourFor.text || ColourFor.pen => (l.colourAutomatic, true),
      ColourFor.highlight => (l.colourNoHighlight, false),
      ColourFor.background => (l.colourNoBackground, false),
      ColourFor.highlighter => (null, false),
    };
    if (text == null) return null;
    final current = auto
        ? widget.initial == kColourAuto
        : widget.kind == ColourFor.background && widget.initial == null;
    final row = InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      borderRadius: BorderRadius.circular(6),
      onTap: () => widget.onDone(auto ? kColourAuto : kColourNone),
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        decoration: BoxDecoration(
          color: current
              ? context.surfaces.textPrimary.withValues(alpha: .07)
              : null,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Row(children: [
          SizedBox(
            width: 22,
            height: 22,
            child: CustomPaint(painter: _FirstRowMark(auto: auto)),
          ),
          const SizedBox(width: 8),
          Expanded(child: Text(text)),
          if (current)
            Icon(Icons.check,
                size: 16, color: Theme.of(context).colorScheme.primary),
        ]),
      ),
    );
    // What Automatic means is a tooltip: the line beside it was clipped in
    // every language longer than English.
    return auto ? Tooltip(message: l.colourAutomaticTip, child: row) : row;
  }

  Widget _mixerBody(L l, OnoteSurfaces s) => AnimatedBuilder(
      animation: _glide, builder: (context, _) => _mixerFrame(l, s));

  Widget _mixerFrame(L l, OnoteSurfaces s) {
    final wheel = widget.large ? 180.0 : 150.0;
    final view = _view;
    final shown = view.toColor().withValues(alpha: _alpha);
    // The colour itself, beside the letters: on a dark page, dark text is
    // hard to judge from the letters alone.
    final chip = Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        color: shown,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: s.border),
      ),
    );
    final preview = Container(
      height: 56,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: s.canvas,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: s.border),
      ),
      alignment: Alignment.centerLeft,
      child: Row(children: [
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: _band
                ? Container(
                    color: shown,
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                        'Aa', // stays-english: a sample of letters, not a word
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: s.textPrimary)),
                  )
                : Text('Aa', // stays-english: a sample of letters, not a word
                    style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w600,
                        color: shown)),
          ),
        ),
        chip,
      ]),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _Wheel(
            size: wheel,
            hsv: view,
            label: l.colourWheel,
            onChanged: (hue, sat) => setState(() {
              _moveTo(_hsv.withHue(hue).withSaturation(sat));
              _hex.text = onoteHexOf(_made);
            }),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                preview,
                const SizedBox(height: 10),
                TextField(
                  controller: _hex,
                  style: OnoteType.small.copyWith(
                      fontFamily: 'JetBrains Mono',
                      fontFamilyFallback: onoteFontFallback),
                  decoration: const InputDecoration(
                    isDense: true,
                    // stays-english: a hex code is written the same in every language
                    prefixText: '# ',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) {
                    final c = onoteColorFromHex(v.trim());
                    if (c != null) {
                      setState(() {
                        _moveTo(HSVColor.fromColor(c.withValues(alpha: 1)),
                            glide: true);
                        _alpha = c.a;
                      });
                    }
                  },
                  onSubmitted: (_) => _use(),
                ),
              ],
            ),
          ),
        ]),
        const SizedBox(height: 10),
        Text(l.colourBrightness,
            style: OnoteType.caption.copyWith(color: s.textSecondary)),
        const SizedBox(height: 4),
        _Brightness(
          hsv: view,
          label: l.colourBrightness,
          onChanged: (v) => setState(() {
            _moveTo(_hsv.withValue(v));
            _hex.text = onoteHexOf(_made);
          }),
        ),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: Text(l.colourKept,
                style: OnoteType.caption.copyWith(color: s.textSecondary)),
          ),
          FilledButton(onPressed: _use, child: Text(l.colourUse)),
        ]),
      ],
    );
  }
}

/// Half dark and half light for Automatic, which is decided when the text is
/// drawn; a slash for None.
class _FirstRowMark extends CustomPainter {
  _FirstRowMark({required this.auto});
  final bool auto;

  @override
  void paint(Canvas canvas, Size size) {
    final r =
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(5));
    canvas.save();
    canvas.clipRRect(r);
    if (auto) {
      canvas.drawRect(Offset.zero & size, Paint()..color = OnoteColors.moon0);
      canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(size.width, 0)
            ..lineTo(0, size.height)
            ..close(),
          Paint()..color = OnoteColors.graphite900);
    } else {
      canvas.drawLine(
          Offset(size.width - 3, 3),
          Offset(3, size.height - 3),
          Paint()
            ..color = OnoteColors.danger
            ..strokeWidth = 2);
    }
    canvas.restore();
    canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = OnoteColors.paper300);
  }

  @override
  bool shouldRepaint(_FirstRowMark old) => old.auto != auto;
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    required this.colour,
    required this.size,
    required this.selected,
    required this.label,
    required this.onTap,
  });
  final Color colour;
  final double size;
  final bool selected;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        button: true,
        selected: selected,
        child: InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          borderRadius: BorderRadius.circular(5),
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: colour,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                  color: selected
                      ? Theme.of(context).colorScheme.primary
                      : OnoteColors.paper300,
                  width: selected ? 2 : 1),
            ),
          ),
        ),
      );
}

/// One of the person's own colours: a small × on its corner on hover, and
/// *Remove* on a right-click or a long press.
class _MineSwatch extends StatefulWidget {
  const _MineSwatch({
    required this.colour,
    required this.size,
    required this.selected,
    required this.label,
    required this.removeLabel,
    required this.removeTip,
    required this.onTap,
    required this.onRemove,
  });
  final Color colour;
  final double size;
  final bool selected;
  final String label;
  final String removeLabel;
  final String removeTip;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  State<_MineSwatch> createState() => _MineSwatchState();
}

class _MineSwatchState extends State<_MineSwatch> {
  bool _hover = false;

  Future<void> _menu(Offset at) async {
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final picked = await showMenu<bool>(
      context: context,
      position: RelativeRect.fromRect(
          at & const Size(1, 1), Offset.zero & overlay.size),
      items: [
        PopupMenuItem(value: true, child: Text(widget.removeLabel)),
      ],
    );
    if (picked == true) widget.onRemove();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onSecondaryTapUp: (d) => _menu(d.globalPosition),
        onLongPressStart: (d) => _menu(d.globalPosition),
        child: Stack(clipBehavior: Clip.none, children: [
          _Swatch(
              colour: widget.colour,
              size: widget.size,
              selected: widget.selected,
              label: widget.label,
              onTap: widget.onTap),
          if (_hover)
            Positioned(
              top: -6,
              right: -6,
              child: Tooltip(
                message: widget.removeTip,
                child: InkWell(
                  mouseCursor: WidgetStateMouseCursor.clickable,
                  customBorder: const CircleBorder(),
                  onTap: widget.onRemove,
                  child: Container(
                    width: 15,
                    height: 15,
                    decoration: BoxDecoration(
                        color: s.textPrimary, shape: BoxShape.circle),
                    child: Icon(Icons.close, size: 11, color: s.chrome),
                  ),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

/// The dashed + at the end of My colours: the other way into the wheel, so
/// the way to make a colour shows before there are any.
class _AddSwatch extends StatelessWidget {
  const _AddSwatch({
    required this.size,
    required this.lit,
    required this.tooltip,
    required this.onTap,
  });
  final double size;
  final bool lit;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final s = context.surfaces;
    final c = lit ? Theme.of(context).colorScheme.primary : s.textSecondary;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        mouseCursor: WidgetStateMouseCursor.clickable,
        borderRadius: BorderRadius.circular(5),
        onTap: onTap,
        child: CustomPaint(
          painter: _Dashed(colour: c),
          child: SizedBox(
              width: size,
              height: size,
              child: Icon(Icons.add, size: size * .6, color: c)),
        ),
      ),
    );
  }
}

class _Dashed extends CustomPainter {
  _Dashed({required this.colour});
  final Color colour;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = colour
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final r = RRect.fromRectAndRadius(
        (Offset.zero & size).deflate(.5), const Radius.circular(5));
    for (final m in (Path()..addRRect(r)).computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 5) {
        canvas.drawPath(m.extractPath(d, math.min(d + 2.5, m.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_Dashed old) => old.colour != colour;
}

/// The bordered row that opens the wheel.
class _MoreRow extends StatelessWidget {
  const _MoreRow(
      {required this.open, required this.label, required this.onTap});
  final bool open;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      mouseCursor: WidgetStateMouseCursor.clickable,
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
              color: open ? scheme.primary : context.surfaces.border),
        ),
        child: Row(children: [
          const Icon(Icons.palette_outlined, size: 17),
          const SizedBox(width: 8),
          Expanded(
              child: Text(label,
                  style: const TextStyle(fontWeight: FontWeight.w600))),
          Icon(open ? Icons.expand_less : Icons.expand_more, size: 18),
        ]),
      ),
    );
  }
}

/// **The wheel**: round the edge is the colour, the middle is paler; a drag
/// anywhere on it moves the knob there.
class _Wheel extends StatelessWidget {
  const _Wheel({
    required this.size,
    required this.hsv,
    required this.label,
    required this.onChanged,
  });
  final double size;
  final HSVColor hsv;
  final String label;
  final void Function(double hue, double saturation) onChanged;

  void _at(Offset p) {
    final r = size / 2;
    final d = p - Offset(r, r);
    final hue = (math.atan2(d.dy, d.dx) * 180 / math.pi + 360) % 360;
    onChanged(hue, (d.distance / r).clamp(0.0, 1.0));
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        slider: true,
        child: MouseRegion(
          cursor: SystemMouseCursors.precise,
          child: GestureDetector(
            onPanDown: (d) => _at(d.localPosition),
            onPanUpdate: (d) => _at(d.localPosition),
            child: CustomPaint(
                size: Size.square(size), painter: _WheelPainter(hsv)),
          ),
        ),
      );
}

class _WheelPainter extends CustomPainter {
  _WheelPainter(this.hsv);
  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = SweepGradient(colors: [
            for (var h = 0; h <= 360; h += 60)
              HSVColor.fromAHSV(1, h % 360 * 1.0, 1, 1).toColor(),
          ]).createShader(rect));
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(colors: [
            Colors.white,
            Colors.white.withValues(alpha: 0),
          ]).createShader(rect));
    final a = hsv.hue * math.pi / 180;
    final k = c + Offset(math.cos(a), math.sin(a)) * (hsv.saturation * r);
    canvas.drawCircle(k, 8, Paint()..color = hsv.withValue(1).toColor());
    canvas.drawCircle(
        k,
        8,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white);
    canvas.drawCircle(
        k,
        9.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = OnoteColors.graphite900.withValues(alpha: .5));
  }

  @override
  bool shouldRepaint(_WheelPainter old) => old.hsv != hsv;
}

/// One slider, from black to the wheel's colour at full brightness.
class _Brightness extends StatelessWidget {
  const _Brightness(
      {required this.hsv, required this.label, required this.onChanged});
  final HSVColor hsv;
  final String label;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        slider: true,
        value: '${(hsv.value * 100).round()}%',
        child: LayoutBuilder(builder: (context, c) {
          void at(double x) => onChanged((x / c.maxWidth).clamp(0.0, 1.0));
          return MouseRegion(
            cursor: WidgetStateMouseCursor.clickable.resolve({}),
            child: GestureDetector(
              onHorizontalDragDown: (d) => at(d.localPosition.dx),
              onHorizontalDragUpdate: (d) => at(d.localPosition.dx),
              child: CustomPaint(
                size: Size(c.maxWidth, 20),
                painter: _BrightnessPainter(hsv),
              ),
            ),
          );
        }),
      );
}

class _BrightnessPainter extends CustomPainter {
  _BrightnessPainter(this.hsv);
  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final track = RRect.fromLTRBR(
        0, 3, size.width, size.height - 3, const Radius.circular(7));
    canvas.drawRRect(
        track,
        Paint()
          ..shader = LinearGradient(colors: [
            Colors.black,
            hsv.withValue(1).toColor(),
          ]).createShader(track.outerRect));
    final x = hsv.value * size.width;
    final k = Offset(x.clamp(10, size.width - 10), size.height / 2);
    canvas.drawCircle(k, 9, Paint()..color = hsv.toColor());
    canvas.drawCircle(
        k,
        9,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white);
  }

  @override
  bool shouldRepaint(_BrightnessPainter old) => old.hsv != hsv;
}
