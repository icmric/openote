// Enter in the name box of New notebook presses Create, once there is a name,
// and keeps the layout that was picked.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/ui/new_notebook_dialog.dart';

import 'support/app.dart';

void main() {
  testWidgets('Enter creates the notebook with the chosen layout',
      (tester) async {
    NewNotebookChoice? got;
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async => got = await promptNewNotebook(context),
          child: const Text('open'),
        ),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // No name yet: Enter does nothing.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('layout-class')), findsOneWidget);
    expect(got, isNull);

    await tester.tap(find.byKey(const ValueKey('layout-class')));
    await tester.enterText(find.byType(TextField), 'Physics');
    await tester.pump();
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(got?.title, 'Physics');
    expect(got?.layout.id, 'class');
  });
}
