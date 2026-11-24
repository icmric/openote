/// An icon button with **no tooltip**: for the controls everybody already knows
/// (undo, redo, zoom, close), where a bubble that appears after you stop on one
/// is clutter rather than help.
///
/// It is not unlabelled: the words are the label a screen reader reads, which is
/// all a tooltip was ever doing for someone who cannot see the icon. Anything
/// whose icon is not self-evident should keep its tooltip and use `IconButton`.
library;

import 'package:flutter/material.dart';

import '../theme/tokens.dart';

class IconTap extends StatelessWidget {
  const IconTap({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.size = 16,
    this.width = 30,
    this.height = 28,
    this.color,
    this.selected = false,
  });

  final IconData icon;

  /// Read out by a screen reader; never shown.
  final String label;
  final VoidCallback? onPressed;
  final double size;
  final double width;
  final double height;
  final Color? color;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onPressed != null;
    final base = color ?? IconTheme.of(context).color ?? scheme.onSurface;
    return Semantics(
      label: label,
      button: true,
      enabled: enabled,
      selected: selected,
      excludeSemantics: true,
      child: SizedBox(
        width: width,
        height: height,
        // **It says it is a button before it is pressed**: the hand pointer,
        // and a faint rounded box under the icon while the pointer is on it
        // (the same shape and tint an `IconButton` has, style guide §3.7).
        // Without the box, a bare glyph on a card or a panel gives no sign
        // that it can be pressed at all.
        child: InkWell(
          mouseCursor: enabled
              ? WidgetStateMouseCursor.clickable
              : SystemMouseCursors.basic,
          borderRadius: OnoteRadius.mdAll,
          // The glyph's own colour, which is usually a quiet grey: at the
          // plain hover strength that vanishes on white, so the next step up.
          hoverColor: base.withValues(alpha: OnoteAlpha.selected),
          splashFactory: NoSplash.splashFactory,
          onTap: onPressed,
          child: Center(
            child: Icon(icon,
                size: size,
                color: enabled
                    ? (selected ? scheme.primary : base)
                    : base.withValues(alpha: .38)),
          ),
        ),
      ),
    );
  }
}
