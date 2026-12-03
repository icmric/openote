// The hanging-indent pass runs on every keystroke in a block. It must cost
// about the same per list item however long the list is (cluster 7).
//
// A timing would be flaky, so the pass counts its own steps (spans visited,
// keys probed) and the test compares a list four times as long: a linear pass
// costs about four times as much, a pass that rescans everything per item
// costs about sixteen times.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/editor/live_markdown_controller.dart';

const _style = TextStyle(fontSize: 15, height: 1.5, letterSpacing: 0.25);

String _list(int items) => [
      for (var i = 0; i < items; i++)
        '- item $i alpha bravo charlie delta echo foxtrot golf hotel india juliet',
    ].join('\n');

Future<int> _steps(WidgetTester t, int items) async {
  final c = LiveMarkdownController(text: _list(items), dark: false)
    ..layoutWidth = 200;
  late BuildContext ctx;
  await t.pumpWidget(MaterialApp(
      home: Builder(builder: (context) {
    ctx = context;
    return const SizedBox();
  })));
  LiveMarkdownController.debugHangSteps = 0;
  c.buildTextSpan(context: ctx, style: _style, withComposing: false);
  return LiveMarkdownController.debugHangSteps;
}

void main() {
  testWidgets('the indent pass grows linearly with the number of items',
      (t) async {
    final small = await _steps(t, 100);
    final large = await _steps(t, 400);
    expect(small, greaterThan(0), reason: 'precondition: the pass ran');
    // Linear is 4x; leave room for the log factor. Quadratic is 16x.
    expect(large / small, lessThan(7),
        reason: '100 items cost $small steps, 400 cost $large');
  });
}
