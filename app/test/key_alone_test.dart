// `characterOfKeyAlone` asks Windows what a key types on its own (for the
// maths field's dead-key echo). Off Windows it must answer null; on Windows
// it must answer one printable character for an ordinary key, whatever the
// layout of the machine running the test.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/core/key_alone.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const two = KeyDownEvent(
    physicalKey: PhysicalKeyboardKey.digit2,
    logicalKey: LogicalKeyboardKey.digit2,
    character: '^',
    timeStamp: Duration.zero,
  );

  test('off Windows, nothing is guessed', () {
    if (Platform.isWindows) return;
    expect(characterOfKeyAlone(two), isNull);
  });

  test('on Windows, the 2 key types one character of its own', () {
    if (!Platform.isWindows) return;
    final c = characterOfKeyAlone(two);
    expect(c, isNotNull);
    expect(c!.runes.length, 1);
    expect(c, isNot('^'), reason: 'its own character, not the echo it carried');
  });

  test('a key Windows has no character for answers null', () {
    const f5 = KeyDownEvent(
      physicalKey: PhysicalKeyboardKey.f5,
      logicalKey: LogicalKeyboardKey.f5,
      timeStamp: Duration.zero,
    );
    expect(characterOfKeyAlone(f5), isNull);
  });
}
