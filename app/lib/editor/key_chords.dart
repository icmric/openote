import 'package:flutter/services.dart';

/// **Is this key press a Ctrl (or Cmd) shortcut, or is it typing?**
///
/// Ask this instead of reading `isControlPressed || isMetaPressed` directly
/// in a key handler.
///
/// Windows has no AltGr of its own: it reports AltGr as Left Ctrl held with
/// Right Alt, and Flutter passes that on as it is (the engine's
/// `keyboard_manager.cc` says so). The key itself arrives as its plain,
/// unshifted self, so on a German keyboard AltGr+ß (`\`) is "Ctrl+Alt+ß",
/// on a French one AltGr+2 (`~`) is "Ctrl+Alt+2", and on a Hungarian one
/// AltGr+X (`#`) is "Ctrl+Alt+X". A handler that only asked "is Ctrl held?"
/// took all of these for shortcuts: the maths field dropped every AltGr
/// character, a text box tagged the line instead of typing `~` or `@`, and
/// Hungarian `#` in an equation was Ctrl+X, which cut it (issue #57).
///
/// What tells them apart is the character. A real Ctrl chord on Windows
/// produces a control code (Ctrl+Z is U+001A) or nothing, and Ctrl+Alt on a
/// layout without AltGr produces nothing. A printable character with both
/// Ctrl and Alt held is AltGr typing, so it is not a shortcut.
///
/// macOS has no such problem: its AltGr is Option, which never counts as
/// Ctrl or Cmd. Linux reports AltGr as its own key (`altGraph`).
bool isShortcutChord(KeyEvent e) {
  final hw = HardwareKeyboard.instance;
  if (!hw.isControlPressed && !hw.isMetaPressed) return false;
  return !isAltGrTyping(e);
}

/// True when Ctrl and Alt are held together and the key still produced a
/// printable character: AltGr on Windows (see [isShortcutChord]).
bool isAltGrTyping(KeyEvent e) {
  final hw = HardwareKeyboard.instance;
  if (!hw.isControlPressed || !hw.isAltPressed || hw.isMetaPressed) {
    return false;
  }
  final c = e.character;
  if (c == null || c.isEmpty) return false;
  return c.runes.every((r) => r > 0x20 && r != 0x7f);
}
