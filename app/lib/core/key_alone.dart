/// What a key types on its own, asked of Windows.
///
/// Needed for one case: a **dead key** that does not combine with the key
/// after it. On a German or French keyboard `^` waits for the next key; `^`
/// then `2` types `^2`. Windows reports that as the `2` key carrying `^`, and
/// the `2` itself only as text input (Flutter's own Windows tests,
/// `DeadKeyThatDoesNotCombine`, show exactly this). A field that reads key
/// presses and not text input, like the maths field, never sees the `2`, so
/// it asks Windows what that key types on its own.
///
/// Off Windows this answers null, and callers do without.
///
/// **Not verified on a real German or French keyboard.** The event sequence
/// is the engine's own test; the Win32 call is documented, and asked not to
/// disturb the keyboard's dead-key state (`ToUnicodeEx` flag 4).
library;

import 'package:flutter/services.dart';

import 'key_alone_native.dart' if (dart.library.js_interop) 'key_alone_web.dart';

/// The text [e]'s key types with the modifiers held now and no dead key
/// before it, or null if that cannot be known here.
String? characterOfKeyAlone(KeyEvent e) => platformCharacterOfKeyAlone(e);
