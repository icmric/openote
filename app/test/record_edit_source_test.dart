// sync-core-rework.md D1: the save path and every batch write record what the
// user changed (`SyncRecorder.recordEdit`), never "make the log say this page"
// (`SyncRecorder.page`), which diffs against the replay and so reads another
// device's work the container has not been given as the user removing it
// (#60, #62). `page` stays for tests only.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('nothing in lib/ calls SyncRecorder.page', () {
    // The recorder's receivers as lib/ names them: `rec`, `recorder`, `r`,
    // `_recorderFor(nb)`, each possibly null-aware.
    final call = RegExp(
        r'\b(rec|recorder|r|_recorderFor\([^)]*\)|warmRecorder\([^)]*\))[!?]?\??\s*\.page\(');
    final hits = <String>[];
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      final lines = f.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        final line = lines[i];
        if (line.trimLeft().startsWith('//')) continue;
        if (call.hasMatch(line)) hits.add('${f.path}:${i + 1}: ${line.trim()}');
      }
    }
    expect(hits, isEmpty,
        reason: 'use recordEdit with what the caller saw as the before');
  });

  test('SyncRecorder.page is marked for tests only', () {
    final src = File('lib/sync/sync_recorder.dart').readAsStringSync();
    expect(
        RegExp(r'@visibleForTesting\s+void page\(').hasMatch(src), isTrue);
  });
}
