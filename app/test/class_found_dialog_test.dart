// The class notebook window lists what was found and returns the person's choice.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/onenote/class_notebook.dart';
import 'package:openote/ui/class_found_dialog.dart';

import 'support/app.dart';

void main() {
  testWidgets('shows the students found and answers yes or no', (tester) async {
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final shape = detectClassNotebook(
        ['_Content Library', '_Collaboration Space', '_Teacher Only', 'Sam', 'Jo'])!;
    bool? answer;
    await tester.pumpWidget(testApp(Scaffold(
      body: Builder(
        builder: (c) => TextButton(
            onPressed: () async => answer = await confirmClassNotebook(c, shape),
            child: const Text('open')),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('2 student folders'), findsOneWidget);
    expect(find.text('Sam · Jo'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(answer, false);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import'));
    await tester.pumpAndSettle();
    expect(answer, true);
  });
}
