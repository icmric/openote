import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../core/key_alone.dart';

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
  // A Mac types with Option alone, so Control+Option is always a chord there,
  // even when macOS reports a character for it.
  if (defaultTargetPlatform == TargetPlatform.macOS) return false;
  final hw = HardwareKeyboard.instance;
  if (!hw.isControlPressed || !hw.isAltPressed || hw.isMetaPressed) {
    return false;
  }
  final c = e.character;
  if (c == null || c.isEmpty) return false;
  return c.runes.every((r) => r > 0x20 && r != 0x7f);
}

/// **The Alt chords (Alt+= for an equation, Alt+X for a character code) on
/// a Mac are Ctrl+Alt.**
///
/// On a Mac, Option is how characters are typed: Option+= is `≠` and Option+X
/// is `≈` on a US Mac, and most other layouts put `@`, `[` or `\` there. A
/// plain Option chord would take those away, so there the same chords need
/// Ctrl (Control or Cmd, as every Ctrl chord in the app accepts) as well.
/// Control+Option+= is also PowerPoint for Mac's equation key, and
/// Cmd+Option+X is LibreOffice's character-code key on a Mac.
bool get altChordsNeedCtrl => defaultTargetPlatform == TargetPlatform.macOS;

/// The modifier part of an Alt chord as the shortcut list writes it:
/// `Alt` or, on a Mac, `Ctrl+Alt` (see [altChordsNeedCtrl]).
String get altChordModifiers =>
    altChordsNeedCtrl ? 'Ctrl+Alt' : 'Alt'; // stays-english: key names, swapped by keysIn

/// True when the held modifiers make an Alt chord on this platform: Alt
/// alone, or Ctrl+Alt on a Mac. Never AltGr typing.
bool isAltChord(KeyEvent e) {
  final hw = HardwareKeyboard.instance;
  if (!hw.isAltPressed) return false;
  final ctrl = hw.isControlPressed || hw.isMetaPressed;
  if (altChordsNeedCtrl) return ctrl;
  return !ctrl;
}

/// **Is [e] the key that types [char] on this keyboard?** For a chord named
/// by its character, like Ctrl+/ for the shortcut list.
///
/// Flutter names a key by where it sits on a US keyboard, but `/` is
/// Shift+7 on a German keyboard and Shift+: on a French one. So the key
/// counts when it is [key], when the event carries [char], or when Windows
/// says this key, with the Shift held now, types [char]. A character only
/// reached with AltGr stays out of reach: AltGr is Ctrl+Alt on Windows, and
/// that chord is the person typing, not a shortcut.
bool keyTypes(KeyEvent e, LogicalKeyboardKey key, String char) =>
    e.logicalKey == key ||
    e.character == char ||
    chordKeyAlone(e) == char;

/// What a key types on its own; [characterOfKeyAlone] unless a test says
/// otherwise.
@visibleForTesting
String? Function(KeyEvent e) chordKeyAlone = characterOfKeyAlone;
