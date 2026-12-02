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

  // `PopupMenuButton(child: …)` builds an InkWell the app cannot give a pointer
  // to (the themed pointer is for the menu's ROWS), so a word count, "Add
  // date" and "Page background" all showed the arrow while looking pressable.
  // The `icon:` form is an IconButton, which the theme does reach.
  test('every PopupMenuButton built from a child shows the hand', () {
    final missing = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final src = f.readAsStringSync();
      for (final m in RegExp(r'\bPopupMenuButton<[^>]*>\(').allMatches(src)) {
        var i = m.end, depth = 1;
        while (depth > 0 && i < src.length) {
          if (src[i] == '(') depth++;
          if (src[i] == ')') depth--;
          i++;
        }
        final args = src.substring(m.end, i);
        if (RegExp(r'\bicon:').hasMatch(args)) continue;
        if (!args.contains('ClickCursor') && !args.contains('MouseRegion')) {
          final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
          missing.add('${f.path}:$line');
        }
      }
    }
    expect(missing, isEmpty,
        reason: 'Wrap the child in ClickCursor (lib/ui/click_cursor.dart).');
  });

  test('the scan finds a call with no pointer, and passes one with it', () {
    const without = 'InkWell(onTap: f, child: Text("a"))';
    const withIt = 'InkWell(mouseCursor: c, onTap: f, child: Text("a"))';
    expect(inkCalls(without).single.$2, isNot(contains('mouseCursor')));
    expect(inkCalls(withIt).single.$2, contains('mouseCursor'));
  });
}
