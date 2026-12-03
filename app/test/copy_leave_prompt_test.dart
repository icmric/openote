// Closing the window while a video is copying in asks first.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/ui/media_link_dialog.dart';

import 'support/app.dart';

void main() {
  Future<Future<bool>> ask(WidgetTester t) async {
    late Future<bool> answer;
    await t.pumpWidget(testApp(Builder(
      builder: (context) => TextButton(
          onPressed: () => answer = askStopCopyingToClose(context),
          child: const Text('go')),
    )));
    await t.tap(find.text('go'));
    await t.pumpAndSettle();
    return answer;
  }

  testWidgets('keeping the copy is the default', (t) async {
    final answer = await ask(t);
    expect(find.text('Still copying a video'), findsOneWidget);
    await t.tap(find.text('Keep copying'));
    await t.pumpAndSettle();
    expect(await answer, isFalse);
  });

  testWidgets('Stop and close says yes', (t) async {
    final answer = await ask(t);
    await t.tap(find.text('Stop and close'));
    await t.pumpAndSettle();
    expect(await answer, isTrue);
  });

  testWidgets('Escape keeps copying', (t) async {
    final answer = await ask(t);
    await t.sendKeyEvent(LogicalKeyboardKey.escape);
    await t.pumpAndSettle();
    expect(await answer, isFalse);
  });
}
