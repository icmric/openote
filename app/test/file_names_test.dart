// File names made from titles must be writable on every system.
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/export/md_common.dart';

void main() {
  test('a long title is not cut through the middle of an emoji', () {
    // 119 letters, then an emoji whose two halves straddle the 120 cut.
    final title = '${'a' * 119}😀 and more';
    final name = safeFilename(title);
    expect(name, 'a' * 119);
    final last = name.codeUnitAt(name.length - 1);
    expect((last & 0xFC00) == 0xD800, isFalse, reason: 'no lone half');
  });

  test('an emoji that fits whole is kept', () {
    final title = '${'a' * 118}😀 and more';
    expect(safeFilename(title), '${'a' * 118}😀');
  });

  test('characters Windows forbids, and its device names, are refused', () {
    expect(safeFilename('a:b*c?'), 'a b c');
    expect(safeFilename('CON'), 'untitled');
    expect(safeFilename('notes. '), 'notes');
  });
}
