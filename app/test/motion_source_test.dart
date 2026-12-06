// Every animation in the app takes its duration from OnoteMotion (style guide
// §10), so similar things move alike and reduced motion is honoured in one
// place. A bare `duration: Duration(milliseconds: …)` in lib/ui fails this.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('no animation in lib/ui names its own millisecond duration', () {
    // Not animations of chrome: a content animation that is meant to be slow.
    const allowed = {'review_panel.dart'};
    final re = RegExp(
        r'(transitionDuration|[^a-zA-Z]duration|turnDuration): *(const )?Duration\(\s*milliseconds');
    final bad = <String>[];
    for (final f in Directory('lib/ui').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (allowed.any(f.path.endsWith)) continue;
      final src = f.readAsStringSync();
      for (final m in re.allMatches(src)) {
        final line = '\n'.allMatches(src.substring(0, m.start)).length + 1;
        bad.add('${f.path}:$line');
      }
    }
    expect(bad, isEmpty,
        reason: 'use OnoteMotion.micro/standard/large through '
            'OnoteMotion.of(context, …): $bad');
  });
}
