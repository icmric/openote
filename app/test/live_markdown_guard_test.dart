// The editor keeps an inline object (a table, a card) whole when an edit would
// eat part of its reference (_guardObjects), and takes nothing else with it.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/live_markdown_controller.dart';

const _ref = '![2x2 table](onote://atom/t1)';

TextEditingValue _caret(String text, int at) =>
    TextEditingValue(text: text, selection: TextSelection.collapsed(offset: at));

LiveMarkdownController _on(String text) =>
    LiveMarkdownController(text: text, dark: false);

void main() {
  test('deleting a reference followed by an exclamation mark keeps the mark (#91)',
      () {
    final c = _on('A$_ref!B');
    // The whole reference removed, as Backspace after it does.
    c.value = _caret('A!B', 1);
    expect(c.text, 'A!B');
  });

  test('a run of exclamation marks after the reference is left alone (#91)', () {
    final c = _on('A$_ref!!!B');
    c.value = _caret('A!!!B', 1);
    expect(c.text, 'A!!!B');
  });

  test('an exclamation mark before the reference is left alone (#91)', () {
    final c = _on('A!$_ref!B');
    c.value = _caret('A!!B', 2);
    expect(c.text, 'A!!B');
  });

  test('two references with a mark between: removing one keeps the mark', () {
    final c = _on('$_ref!![9x9 table](onote://atom/t2)');
    c.value = _caret('![9x9 table](onote://atom/t2)', 0);
    expect(c.text, '![9x9 table](onote://atom/t2)');
  });

  test('an edit that cuts into a reference still takes the whole object', () {
    final c = _on('A$_ref B');
    // One character from the middle of the reference.
    final cut = 'A${_ref.replaceRange(10, 11, '')} B';
    c.value = _caret(cut, 11);
    expect(c.text, 'A B', reason: 'half a reference is worse than none');
  });

  test('typing inside a reference lands after it', () {
    final c = _on('A$_ref B');
    final typed = 'A${_ref.replaceRange(10, 10, 'x')} B';
    c.value = _caret(typed, 12);
    expect(c.text, 'A${_ref}x B');
  });
}
