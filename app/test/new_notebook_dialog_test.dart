// Enter in the name box of New notebook presses Create, once there is a name,
// and keeps the layout that was picked.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/new_notebook_dialog.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  setUpAll(initSqliteForTests);

  testWidgets('Enter creates the notebook with the chosen layout',
      (tester) async {
    NewNotebookChoice? got;
    late Directory tmp;
    late Repository repo;
    await tester.runAsync(() async {
      tmp = Directory.systemTemp.createTempSync('onote_newnb_');
      repo = await Repository.openAt(tmp);
    });
    final app = AppState(repo);
    addTearDown(() {
      app.dispose();
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    tester.view.physicalSize = const Size(1280, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () async => got = await promptNewNotebook(context, app),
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
