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

class IconTap extends StatefulWidget {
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
    this.turns = 0,
    this.turnDuration = OnoteMotion.standard,
  });

  /// How far the glyph is turned, animated when it changes: a fold caret is
  /// one `chevron_right` turned a quarter when open, so it swings with the
  /// fold instead of swapping. Only the glyph turns, never the hover box.
  final double turns;
  final Duration turnDuration;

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
  State<IconTap> createState() => _IconTapState();
}

class _IconTapState extends State<IconTap> {
  bool _hover = false;
  bool _focus = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null;
    final base =
        widget.color ?? IconTheme.of(context).color ?? scheme.onSurface;
    return Semantics(
      label: widget.label,
      button: true,
      enabled: enabled,
      selected: widget.selected,
      excludeSemantics: true,
      // **It says it is a button before it is pressed**: the hand pointer,
      // and a faint rounded box under the icon while the pointer is on it
      // (the shape and tint an `IconButton` has, style guide §3.7).
      //
      // The box is drawn HERE, not as ink. An `InkWell` paints its hover on
      // the nearest `Material` behind it, and anything opaque in between (a
      // flashcard's white face) covers it, which is how the card's pencil
      // got the hand pointer and no box.
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor:
            enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        // Hover is tracked below, by the mouse itself: the detector reports it
        // only in its "traditional" highlight mode, which a touch switches off.
        onShowFocusHighlight: (v) => setState(() => _focus = v),
        // Enter and Space press it, as they did when it was an InkWell.
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) => widget.onPressed?.call()),
        },
        child: MouseRegion(
         onEnter: (_) => setState(() => _hover = true),
         onExit: (_) => setState(() => _hover = false),
         child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onPressed,
          child: AnimatedContainer(
            duration: OnoteMotion.of(context, OnoteMotion.micro),
            width: widget.width,
            height: widget.height,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: OnoteRadius.mdAll,
              // The glyph's own colour, which is usually a quiet grey: at the
              // plain hover strength that vanishes on white, so the next step.
              color: enabled && (_hover || _focus)
                  ? base.withValues(alpha: OnoteAlpha.selected)
                  : base.withValues(alpha: 0),
              // The keyboard's ring (style guide §7a.2), never the hover's.
              border: Border.all(
                  color: enabled && _focus
                      ? scheme.primary
                      : scheme.primary.withValues(alpha: 0),
                  width: 2),
            ),
            child: AnimatedRotation(
              turns: widget.turns,
              duration: OnoteMotion.of(context, widget.turnDuration),
              curve: Curves.easeInOutCubic,
              child: Icon(widget.icon,
                  size: widget.size,
                  color: enabled
                      ? (widget.selected ? scheme.primary : base)
                      : base.withValues(alpha: .38)),
            ),
          ),
         ),
        ),
      ),
    );
  }
}
