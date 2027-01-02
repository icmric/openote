/// **The pen's size: less, a dot, a number you can type, more.**
///
/// The size used to be one button that opened a menu, and the menu opened a
/// slider for anything the presets missed (issue #56: "too basic, and the menu
/// to change size is kinda unnecessary"). Now the row itself holds it: a
/// minus, the dot the pen will put down, the size as a field that can be typed
/// into, a ▾ that offers the presets, and a plus. Nothing opens a second
/// window.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/l10n.dart';
import '../state/app_state.dart';
import '../theme/tokens.dart';
import 'command_bar.dart' show kPenSizeMax, snapPenSize;
import 'command_button.dart';

/// How wide the control lays out: two steps, the dot, the field with its ▾
/// (137 drawn; the row's names stay on at a 1366 window with this).
const double kPenSizeWidth = 140;

/// The smallest the pen goes.
const double _kPenSizeMin = 0.5;

class PenSizeButton extends StatefulWidget {
  const PenSizeButton({
    super.key,
    required this.app,
    required this.sizes,
    required this.label,
  });

  final AppState app;

  /// The presets, in order. Passed in rather than imported so the one list in
  /// `command_bar.dart` stays the only one.
  final List<double> sizes;

  /// How a size reads: "2" rather than "2.0".
  final String Function(double) label;

  @override
  State<PenSizeButton> createState() => _PenSizeButtonState();
}

class _PenSizeButtonState extends State<PenSizeButton> {
  late final TextEditingController _text;
  final FocusNode _focus = FocusNode();

  double get _size => widget.app.penSize;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(text: widget.label(_size));
    _focus.addListener(() {
      if (!_focus.hasFocus) _commit();
    });
  }

  @override
  void didUpdateWidget(PenSizeButton old) {
    super.didUpdateWidget(old);
    // A size set elsewhere (a preset, a step) shows here, unless it is being typed.
    if (!_focus.hasFocus) _text.text = widget.label(_size);
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _set(double v) {
    final next = snapPenSize(v.clamp(_kPenSizeMin, kPenSizeMax));
    widget.app.penSize = next;
    _text.text = widget.label(next);
    widget.app.refresh();
  }

  /// What was typed, if it is a size; otherwise the size goes back.
  void _commit() {
    final v = double.tryParse(_text.text.trim().replaceAll(',', '.'));
    if (v == null) {
      _text.text = widget.label(_size);
      return;
    }
    _set(v);
  }

  /// A dot of diameter [v], clamped so the thinnest is still visible.
  Widget _dot(BuildContext context, double v, {required bool on}) {
    final scheme = Theme.of(context).colorScheme;
    final d = (v * 2.2).clamp(4.0, 18.0);
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on ? scheme.primary.withValues(alpha: .14) : null,
      ),
      child: Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? scheme.primary : context.surfaces.textSecondary,
        ),
      ),
    );
  }

  Future<void> _presets(BuildContext context) async {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final at = box.localToGlobal(box.size.bottomLeft(Offset.zero));
    final picked = await showMenu<double>(
      context: context,
      position: RelativeRect.fromLTRB(at.dx, at.dy, at.dx, at.dy),
      items: [
        for (final v in widget.sizes)
          PopupMenuItem<double>(
            value: v,
            height: 36,
            child: Row(children: [
              _dot(context, v, on: _size == v),
              const SizedBox(width: 8),
              Text(widget.label(v), style: OnoteType.ui),
            ]),
          ),
      ],
    );
    if (picked != null) _set(picked);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final s = context.surfaces;
    final names = RibbonNames.of(context);
    final side = names ? 28.0 : 26.0;
    final controls = Row(mainAxisSize: MainAxisSize.min, children: [
      CommandIcon(
          icon: Icons.remove,
          tooltip: l.barPenThinner,
          size: side,
          onPressed: _size > _kPenSizeMin ? () => _set(_size - 0.5) : null),
      SizedBox(
          width: 22,
          height: 22,
          child: FittedBox(child: _dot(context, _size, on: false))),
      const SizedBox(width: 2),
      Container(
        height: side,
        decoration: BoxDecoration(
          border: Border.all(color: s.border),
          borderRadius: OnoteRadius.mdAll,
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
            width: 34,
            child: TextField(
              controller: _text,
              focusNode: _focus,
              textAlign: TextAlign.center,
              style: OnoteType.ui,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: const InputDecoration(
                isDense: true,
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(vertical: 6),
              ),
              onSubmitted: (_) => _commit(),
            ),
          ),
          Container(width: 1, height: side - 10, color: s.border),
          Tooltip(
            message: l.drawSize,
            child: InkWell(
              mouseCursor: SystemMouseCursors.click,
              borderRadius:
                  const BorderRadius.horizontal(right: Radius.circular(6)),
              onTap: () => _presets(context),
              child: SizedBox(
                  width: 20,
                  height: side,
                  child: const Icon(Icons.arrow_drop_down, size: OnoteIcon.md)),
            ),
          ),
        ]),
      ),
      CommandIcon(
          icon: Icons.add,
          tooltip: l.barPenThicker,
          size: side,
          onPressed: _size < kPenSizeMax ? () => _set(_size + 0.5) : null),
    ]);
    if (!names) return Center(child: controls);
    return Column(mainAxisSize: MainAxisSize.min, children: [
      controls,
      const SizedBox(height: 2),
      Text(l.drawSize,
          maxLines: 1, style: kCommandNameStyle.copyWith(color: s.textPrimary)),
    ]);
  }
}
