import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme/onote_theme.dart';
import '../theme/tokens.dart';
import 'onote_dialog.dart';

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

/// Full colour picker per Style Guide §7a.3: preset palette grid →
/// recent/custom row → custom area (hue slider + saturation/value field +
/// RGBA sliders + hex). Returns an RRGGBB or RRGGBBAA hex string, or null.
/// [title] names what the colour is FOR. The dialog used to say "Text
/// colour" whichever caller opened it, so choosing "Background colour…" on a
/// box put up a window headed "Text colour" — one of the two callers was
/// always contradicting the menu item that opened it.
///
/// [allowAuto] offers **Automatic** and returns the string `'auto'` for it —
/// the sentinel the pen already uses for "whatever contrasts with what this
/// is drawn on". Only for callers that have a default to go back to: a box's
/// background has "Remove background" in its own menu instead.
Future<String?> showOnoteColorPicker(BuildContext context, AppState app,
    {String? initial, String? title, bool allowAuto = false}) {
  return showOnoteDialog<String>(
    context: context,
    builder: (ctx) => _ColorPickerDialog(
        app: app,
        initial: initial,
        title: title ?? L.of(context).barTextColour,
        allowAuto: allowAuto),
  );
}

// 10 hues × 5 shades, OneNote-style standard grid.
const _baseHues = <double>[0, 25, 48, 90, 140, 175, 210, 240, 275, 320];

class _ColorPickerDialog extends StatefulWidget {
  const _ColorPickerDialog(
      {required this.app,
      this.initial,
      required this.title,
      this.allowAuto = false});
  final AppState app;
  final String? initial;

  /// Whether to offer Automatic. See [showOnoteColorPicker].
  final bool allowAuto;

  /// What the colour is FOR, so the heading agrees with the menu item that
  /// opened it.
  final String title;

  @override
  State<_ColorPickerDialog> createState() => _ColorPickerDialogState();
}

class _ColorPickerDialogState extends State<_ColorPickerDialog> {
  late HSVColor _hsv;
  bool _customOpen = false;
  late final TextEditingController _hex;

  @override
  void initState() {
    super.initState();
    final c = _parse(widget.initial) ?? const Color(0xFFC63838);
    _hsv = HSVColor.fromColor(c);
    _hex = TextEditingController(text: _toHex(c));
  }

  @override
  void dispose() {
    _hex.dispose();
    super.dispose();
  }

  static Color? _parse(String? hex) {
    if (hex == null) return null;
    final h = hex.replaceFirst('#', '');
    final v = int.tryParse(h, radix: 16);
    if (v == null) return null;
    if (h.length == 6) return Color(0xFF000000 | v);
    if (h.length == 8) return Color(((v & 0xFF) << 24) | (v >> 8));
    return null;
  }

  static String _toHex(Color c) {
    final a = (c.a * 255).round(), r = (c.r * 255).round();
    final g = (c.g * 255).round(), b = (c.b * 255).round();
    String two(int v) => v.toRadixString(16).padLeft(2, '0').toUpperCase();
    return a == 255 ? '${two(r)}${two(g)}${two(b)}' : '${two(r)}${two(g)}${two(b)}${two(a)}';
  }

  Color get _color => _hsv.toColor();

  void _setColor(Color c) {
    setState(() {
      _hsv = HSVColor.fromColor(c);
      _hex.text = _toHex(c);
    });
  }

  void _done() => _apply(_color);

  void _apply(Color c) {
    final hex = _toHex(c);
    widget.app.rememberCustomColor(hex);
    Navigator.pop(context, hex);
  }

  /// **A swatch is a choice, not a proposal.**
  ///
  /// The owner: *"i dont like that i have to click the colour and then apply,
  /// id like to just click the colour and then have it automatically apply.
  /// There isnt a preview and its easily undone so in my view no need to
  /// stage the change."* Quite right — the dialog shows the colour on a
  /// swatch and nothing else, so the second click bought nothing and cost one
  /// per colour change.
  ///
  /// The mixer is the exception, and it is the owner's too: *"unless they have
  /// already expanded the 'mix your own colour' menu, in which case it should
  /// set the colour in there but not automatically close the dialouge box
  /// (unless they then click the same box again while its still selected, in
  /// which case close and apply it)."* Someone who has opened the mixer is
  /// using the swatches as starting points to adjust, so closing on the first
  /// one would throw away the thing they opened it for — and clicking the
  /// same one twice is an unambiguous "no, that one".
  void _pick(Color c) {
    if (!_customOpen || _color.toARGB32() == c.toARGB32()) {
      _apply(c);
      return;
    }
    _setColor(c);
  }

  @override
  Widget build(BuildContext context) {
    Widget swatch(Color c, {double size = 24}) => InkWell(
          mouseCursor: WidgetStateMouseCursor.clickable,
          onTap: () => _pick(c),
          borderRadius: BorderRadius.circular(4),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: c,
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                  color: _color.toARGB32() == c.toARGB32()
                      ? Theme.of(context).colorScheme.primary
                      : OnoteColors.paper300,
                  width: _color.toARGB32() == c.toARGB32() ? 2 : 1),
            ),
          ),
        );

    return AlertDialog(
      title: Text(widget.title),
      content: SizedBox(
        width: 340,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // **Automatic first, because it is the way back.** A colour is
              // easy to find and "no colour" was not findable at all: the
              // owner, on the colour picker, *"its not imedietley clear how
              // to set it to the auto colour"*. Top left is where the eye
              // starts and where OneNote keeps it too.
              if (widget.allowAuto) ...[
                InkWell(
                  mouseCursor: WidgetStateMouseCursor.clickable,
                  borderRadius: BorderRadius.circular(6),
                  onTap: () => Navigator.pop(context, 'auto'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 6),
                    child: Row(children: [
                      // Half light, half dark: the swatch cannot show one
                      // colour, because the point of it is that the colour is
                      // decided when the text is drawn.
                      Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: OnoteColors.paper300),
                          gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                OnoteColors.graphite900,
                                OnoteColors.moon0
                              ],
                              stops: [0.5, 0.5]),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // What Automatic means is a tooltip: the line beside it
                      // was clipped in every language longer than English.
                      Expanded(
                        child: Tooltip(
                          message: L.of(context).colourAutomaticTip,
                          child: Text(L.of(context).colourAutomatic),
                        ),
                      ),
                    ]),
                  ),
                ),
                const SizedBox(height: 6),
              ],
              // Theme + standard grid
              Wrap(spacing: 5, runSpacing: 5, children: [
                for (final c in OnoteColors.penColors) swatch(c),
                swatch(Colors.white),
                swatch(Colors.black),
                swatch(OnoteColors.graphite500),
                swatch(OnoteColors.brass400),
              ]),
              const SizedBox(height: 8),
              for (final shade in const [0.95, 0.75, 0.55, 0.35])
                Padding(
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Wrap(spacing: 5, children: [
                    for (final h in _baseHues)
                      swatch(HSVColor.fromAHSV(1, h, shade < 0.6 ? 1 : .85,
                              shade)
                          .toColor()),
                  ]),
                ),
              if (widget.app.customColors.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(L.of(context).colourRecent.toUpperCase(),
                    style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .6,
                        color: context.surfaces.textSecondary)),
                const SizedBox(height: 4),
                Wrap(spacing: 5, children: [
                  for (final hex in widget.app.customColors)
                    if (_parse(hex) != null) swatch(_parse(hex)!),
                ]),
              ],
              const SizedBox(height: 10),
              // **The way to any colour at all, said so it reads as one.**
              //
              // The owner: *"the 'custom colour' option does need to be more
              // clear"*. It was a bare text button in the same grey as the
              // labels around it, wearing a chevron that could as easily have
              // meant "show more swatches" — so the one control here that
              // reaches every colour looked like the least important thing on
              // the dialog. It is now a bordered row the width of the grid,
              // with the wheel icon everything else uses for this, a sentence
              // that says what it does, and the colour you are on shown on the
              // end so the row is also the answer to "what have I got".
              InkWell(
                mouseCursor: WidgetStateMouseCursor.clickable,
                borderRadius: BorderRadius.circular(8),
                onTap: () => setState(() => _customOpen = !_customOpen),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                        color: Theme.of(context).colorScheme.outline),
                  ),
                  child: Row(children: [
                    // A spectrum, not the eyedropper: `colorize` already
                    // means "take the colour off something on screen", which
                    // is the toolbar button next door and a different act.
                    const Icon(Icons.gradient, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(L.of(context).colourCustom,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                    ),
                    Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: _color,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: OnoteColors.paper300),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                        _customOpen
                            ? Icons.expand_less
                            : Icons.expand_more,
                        size: 18),
                  ]),
                ),
              ),
              if (_customOpen) const SizedBox(height: 10),
              if (_customOpen) ...[
                // Saturation/value field
                SizedBox(
                  height: 140,
                  child: LayoutBuilder(builder: (ctx2, cons) {
                    return GestureDetector(
                      onPanDown: (d) => _svAt(d.localPosition, cons.biggest),
                      onPanUpdate: (d) => _svAt(d.localPosition, cons.biggest),
                      child: CustomPaint(
                        size: cons.biggest,
                        painter: _SVPainter(_hsv),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 8),
                // Hue slider
                _slider('H', _hsv.hue, 360,
                    (v) => setState(() {
                          _hsv = _hsv.withHue(v);
                          _hex.text = _toHex(_color);
                        })),
                _slider('R', _color.r * 255, 255,
                    (v) => _setColor(_color.withValues(red: v / 255))),
                _slider('G', _color.g * 255, 255,
                    (v) => _setColor(_color.withValues(green: v / 255))),
                _slider('B', _color.b * 255, 255,
                    (v) => _setColor(_color.withValues(blue: v / 255))),
                _slider('A', _color.a * 255, 255,
                    (v) => _setColor(_color.withValues(alpha: v / 255))),
                Row(children: [
                  // stays-english: a hex code is written the same in every language
                  const Text('Hex  #', style: TextStyle(fontSize: 12)),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      controller: _hex,
                      style: const TextStyle(
                          fontSize: 13, fontFamily: 'JetBrains Mono', fontFamilyFallback: onoteFontFallback),
                      decoration: const InputDecoration(
                          isDense: true, border: UnderlineInputBorder()),
                      onSubmitted: (v) {
                        final c = _parse(v);
                        if (c != null) _setColor(c);
                      },
                    ),
                  ),
                  const Spacer(),
                  Container(
                      width: 40,
                      height: 24,
                      decoration: BoxDecoration(
                          color: _color,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: OnoteColors.paper300))),
                ]),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(L.of(context).commonCancel)),
        // Still here with the mixer shut, where every swatch applies on the
        // click: it is the way to keep the colour you arrived with, and a
        // button that appears and disappears is worse than one that is
        // sometimes redundant.
        FilledButton(
            onPressed: _done, child: Text(L.of(context).commonApply)),
      ],
    );
  }

  void _svAt(Offset pos, Size size) {
    setState(() {
      _hsv = _hsv
          .withSaturation((pos.dx / size.width).clamp(0, 1))
          .withValue((1 - pos.dy / size.height).clamp(0, 1));
      _hex.text = _toHex(_color);
    });
  }

  Widget _slider(String label, double value, double max,
      void Function(double) onChanged) {
    return Row(children: [
      SizedBox(
          width: 14,
          child: Text(label, style: const TextStyle(fontSize: 12))),
      Expanded(
        child: Slider(
            value: value.clamp(0, max), max: max, onChanged: onChanged),
      ),
      SizedBox(
          width: 30,
          child: Text(value.round().toString(),
              style: const TextStyle(fontSize: 11))),
    ]);
  }
}

/// Saturation (x) × value (y) field at the current hue.
class _SVPainter extends CustomPainter {
  _SVPainter(this.hsv);
  final HSVColor hsv;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    // Horizontal: white → pure hue
    canvas.drawRect(
        rect,
        Paint()
          ..shader = LinearGradient(colors: [
            Colors.white,
            HSVColor.fromAHSV(1, hsv.hue, 1, 1).toColor()
          ]).createShader(rect));
    // Vertical: transparent → black
    canvas.drawRect(
        rect,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black])
              .createShader(rect));
    // Cursor
    final pos = Offset(hsv.saturation * size.width, (1 - hsv.value) * size.height);
    canvas.drawCircle(
        pos,
        7,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Colors.white);
    canvas.drawCircle(
        pos,
        8.5,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.black54);
  }

  @override
  bool shouldRepaint(covariant _SVPainter old) => old.hsv != hsv;
}
