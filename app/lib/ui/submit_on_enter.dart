/// Enter in a window's text box presses its main button, when that button
/// can be pressed (every required box is filled in).
///
/// One helper for every window, so they all behave the same:
///
/// * Only the plain main button is pressed: a `FilledButton` with no style of
///   its own. A tonal button, an outlined one, a quiet one and a red one
///   (anything that deletes) are never pressed by Enter.
/// * Only from a single-line text box. A box that takes several lines keeps
///   Enter for a new line, and a focused button keeps Enter for itself.
/// * Not while text is still being composed with an input method (Chinese,
///   Japanese, Korean): that Enter belongs to the input method.
/// * Not with Shift, Ctrl, Alt or the system key held.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class SubmitOnEnter extends StatelessWidget {
  const SubmitOnEnter({super.key, required this.onSubmit, required this.child});

  /// What Enter does; null while the main button cannot be pressed.
  final VoidCallback? onSubmit;
  final Widget child;

  /// The press of the main button in [actions], or null when there is none or
  /// it cannot be pressed now. The last plain `FilledButton` is the main one.
  /// Needs the [context] to tell a tonal button from a plain one.
  static VoidCallback? mainOf(BuildContext context, Iterable<Widget> actions) {
    VoidCallback? found;
    var any = false;
    final primary = Theme.of(context).colorScheme.primary;
    for (final a in actions) {
      // The plain filled one: no style of its own, and the ordinary filled
      // colour (a tonal button has no style either, but another colour).
      if (a is FilledButton &&
          a.style == null &&
          a.defaultStyleOf(context).backgroundColor?.resolve({}) == primary) {
        any = true;
        found = a.onPressed;
      }
    }
    return any ? found : null;
  }

  @override
  Widget build(BuildContext context) => Focus(
        canRequestFocus: false,
        skipTraversal: true,
        onKeyEvent: (node, event) {
          final go = onSubmit;
          if (go == null || event is! KeyDownEvent) return KeyEventResult.ignored;
          if (event.logicalKey != LogicalKeyboardKey.enter &&
              event.logicalKey != LogicalKeyboardKey.numpadEnter) {
            return KeyEventResult.ignored;
          }
          final k = HardwareKeyboard.instance;
          if (k.isShiftPressed ||
              k.isControlPressed ||
              k.isAltPressed ||
              k.isMetaPressed) {
            return KeyEventResult.ignored;
          }
          final text = FocusManager.instance.primaryFocus?.context
              ?.findAncestorStateOfType<EditableTextState>();
          if (text == null || text.widget.maxLines != 1) {
            return KeyEventResult.ignored;
          }
          final composing = text.textEditingValue.composing;
          if (composing.isValid && !composing.isCollapsed) {
            return KeyEventResult.ignored;
          }
          go();
          return KeyEventResult.handled;
        },
        child: child,
      );
}
