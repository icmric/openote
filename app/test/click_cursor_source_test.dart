// **A hand-built button shows the hand.**
//
// `click_cursor_test.dart` covers every control the THEME can reach. A bare
// `InkWell` or `InkResponse` is out of its reach: it takes no theme for its
// pointer, and its default is `WidgetStateMouseCursor.adaptiveClickable`,
// which is the plain arrow on Windows, macOS and Linux. So every one written
// without `mouseCursor:` was a control that looked dead under the pointer, and
// the owner kept finding them one at a time (most recently the flashcard's
// pencil, tick and Question / Answer switch).
//
// The fix is to say it at each one, or better to use `IconTap`, which does;
// this fails the build when one is written without it.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every `InkWell(` / `InkResponse(` call in [source], as (line, arguments).
Iterable<(int, String)> inkCalls(String source) sync* {
  for (final m in RegExp(r'\b(InkWell|InkResponse)\(').allMatches(source)) {
    var i = m.end, depth = 1;
    while (depth > 0 && i < source.length) {
      final c = source[i];
      if (c == '(') depth++;
      if (c == ')') depth--;
      i++;
    }
    final line = '\n'.allMatches(source.substring(0, m.start)).length + 1;
    yield (line, source.substring(m.end, i));
  }
}

void main() {
  test('every InkWell and InkResponse in lib/ says which pointer it shows', () {
    final missing = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final (line, args) in inkCalls(src)) {
        if (!args.contains('mouseCursor')) missing.add('${f.path}:$line');
      }
    }
    expect(missing, isEmpty,
        reason: 'Add `mouseCursor: WidgetStateMouseCursor.clickable` (or use '
            'IconTap). Without it the control shows the plain arrow on a '
            'desktop and does not look pressable.');
  });

  test('the scan finds a call with no pointer, and passes one with it', () {
    const without = 'InkWell(onTap: f, child: Text("a"))';
    const withIt = 'InkWell(mouseCursor: c, onTap: f, child: Text("a"))';
    expect(inkCalls(without).single.$2, isNot(contains('mouseCursor')));
    expect(inkCalls(withIt).single.$2, contains('mouseCursor'));
  });
}
