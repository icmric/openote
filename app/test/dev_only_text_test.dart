// What is for developers only cannot reach a release build: the "Reinstall
// this version (development build)" button on the server updates page is
// shown only while `devViewerCommand()` says so, and that says nothing in a
// release. Read from the source, since a test never runs as a release.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the development-only reinstall button is gated on a non-release build',
      () {
    final dialog = File('lib/ui/server_updates_dialog.dart').readAsStringSync();
    final at = dialog.indexOf("'Reinstall this version (development build)'");
    expect(at, greaterThan(0));
    final before = dialog.substring(0, at);
    final gate = before.lastIndexOf('devViewerCommand() != null');
    expect(gate, greaterThan(0));
    expect(at - gate, lessThan(700),
        reason: 'the button must sit directly behind the development check');

    final bundle = File('lib/sync/viewer_bundle.dart').readAsStringSync();
    expect(
        RegExp(r'String\? devViewerCommand\(\) => kReleaseMode\s*(//[^\n]*\n\s*)?\? null')
            .hasMatch(bundle),
        isTrue,
        reason: 'devViewerCommand must be null in a release build');

    // Nothing else in the app shows the words.
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (f.path.endsWith('server_updates_dialog.dart')) continue;
      expect(f.readAsStringSync(), isNot(contains('development build)')),
          reason: f.path);
    }
  });
}
