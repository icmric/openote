// Typing the way the operating system does: one key at a time, each one put
// where the SYSTEM thinks the caret is.
//
// `testTextInput.enterText` hands the whole text to whoever is connected, so it
// cannot see a field that takes the keyboard away between two keys. The
// system's text input keeps its own copy of the text, updated only by what the
// app sends it (`TextInput.setClient`, `TextInput.setEditingState`), and
// inserts each key into that copy. This does the same, and counts how often the
// keyboard changed hands while it typed.
//
// Run it under `TargetPlatformVariant.only(TargetPlatform.macOS)` to see what a
// Mac sees: Flutter treats a read-only field differently there (see
// `_readOnlyKeepsKeyboard` in live_markdown_engine.dart).
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class SystemTyping {
  SystemTyping(this.t);

  final WidgetTester t;

  /// The system's copy of the text, as the app last told it.
  TextEditingValue _system = TextEditingValue.empty;

  /// How often the keyboard was given to a field since [start].
  int reconnects = 0;

  /// Take the system's copy from what was sent so far, and start counting.
  void start() {
    _read();
    reconnects = 0;
  }

  void _read() {
    for (final c in t.testTextInput.log) {
      if (c.method == 'TextInput.setClient') reconnects++;
      if (c.method == 'TextInput.setEditingState') {
        _system = TextEditingValue.fromJSON(
            (c.arguments as Map).cast<String, dynamic>());
      }
    }
    t.testTextInput.log.clear();
  }

  /// Type [text] one character at a time, letting the app run [between] keys.
  Future<void> type(String text, Future<void> Function() between) async {
    for (final ch in text.split('')) {
      _read();
      final at = _system.selection.isValid
          ? _system.selection
          : TextSelection.collapsed(offset: _system.text.length);
      _system = TextEditingValue(
          text: _system.text.replaceRange(at.start, at.end, ch),
          selection: TextSelection.collapsed(offset: at.start + 1));
      t.testTextInput.updateEditingValue(_system);
      await between();
    }
    _read();
  }
}
