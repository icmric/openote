// The language files hold what the app shows and nothing else: a text no code
// uses is translated seven times for nobody, and a text written twice has one
// of its two wordings silently ignored.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The top-level keys of an .arb file, in order, as they are written.
List<String> keysIn(String arb) => [
      for (final m in RegExp(r'^  "([^"]+)":', multiLine: true).allMatches(arb))
        m.group(1)!
    ];

List<String> twice(List<String> keys) {
  final seen = <String>{};
  return [for (final k in keys) if (!seen.add(k)) k];
}

void main() {
  final files = [
    for (final f in Directory('lib/l10n').listSync())
      if (f is File && f.path.endsWith('.arb')) f
  ];

  test('no text is written twice in a language file', () {
    expect(files, hasLength(7));
    for (final f in files) {
      final text = f.readAsStringSync();
      final keys = keysIn(text);
      expect(keys.toSet(), (jsonDecode(text) as Map).keys.toSet(),
          reason: 'the scan reads ${f.path} wrongly');
      expect(twice(keys), isEmpty, reason: f.path);
    }
    expect(twice(['a', 'b', 'a']), ['a']);
  });

  test('every text is used by some code', () {
    final used = <String>{};
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.replaceAll(r'\', '/').contains('/l10n/gen/')) continue;
      used.addAll(RegExp(r'\w+')
          .allMatches(f.readAsStringSync())
          .map((m) => m.group(0)!));
    }
    final en = jsonDecode(File('lib/l10n/app_en.arb').readAsStringSync()) as Map;
    expect([
      for (final k in en.keys.cast<String>())
        if (!k.startsWith('@') && !used.contains(k)) k
    ], isEmpty, reason: 'remove these from all seven files');
  });
}
