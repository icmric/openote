// Messages send people to Notebooks ▸ Advanced to connect GitHub, so the
// button has to be there whatever git is doing. It used to show only for a
// notebook with git on and no repository yet.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/secret_store.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/notebook_manager.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());
  setUp(() => SecretStore.debugBackend = <String, String>{});
  tearDown(() => SecretStore.debugBackend = null);

  late Repository repo;

  Future<AppState> newApp(WidgetTester tester) async {
    late AppState app;
    final tmp = Directory.systemTemp.createTempSync('onote_ghconnect_');
    addTearDown(() {
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    await tester.runAsync(() async {
      repo = await Repository.openAt(tmp);
      final nb = await repo.createNotebook('Notes');
      app = AppState(repo)..notebookId = nb.id;
      app.reloadNodes();
      await app.selectPage(
          app.nodes.where((n) => n.kind == NodeKind.page).first.id);
    });
    // Answered here so the section does not go looking for git itself.
    app.gitAvailable = true;
    return app;
  }

  Future<void> openAdvanced(WidgetTester tester, AppState app) async {
    tester.view.physicalSize = const Size(1280, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(testApp(Scaffold(
      body: Builder(
        builder: (context) => TextButton(
          onPressed: () =>
              showNotebookManager(context, app, focusId: app.notebookId),
          child: const Text('open'),
        ),
      ),
    )));
    await tester.tap(find.text('open'));
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 450));
  }

  testWidgets('Connect GitHub is there with git off', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await newApp(tester);
    await openAdvanced(tester, app);
    expect(find.text('Connect GitHub'), findsOneWidget);
    expect(find.text('Sign out'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('and for a notebook that already has a repository',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await newApp(tester);
    app.debugSetGitSetting(
        app.notebookId!, 'https://github.com/you/notes.git');
    await openAdvanced(tester, app);
    expect(find.text('Connect GitHub'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('signed in, it comes back only when GitHub refuses the token',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final app = await newApp(tester);
    // An account as a restart finds it: the name in the settings, the token
    // in the password store. Widget tests answer no web request.
    SecretStore.debugBackend!['github'] = 'ghp_test';
    repo.setSetting('github', {'login': 'someone'});
    app.reloadGit();
    expect(app.githubConnected, isTrue);
    app.debugSetGitSetting(
        app.notebookId!, 'https://github.com/you/notes.git');
    await openAdvanced(tester, app);
    expect(find.text('Connect GitHub'), findsNothing);
    expect(find.textContaining('Signed in as someone.'), findsOneWidget);

    app.githubRejected = true;
    await tester.tap(find.text('Advanced')); // shut
    await tester.pumpAndSettle();
    await tester.tap(find.text('Advanced'));
    await tester.pumpAndSettle();
    expect(find.text('Connect GitHub'), findsOneWidget);

    await tester.ensureVisible(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 450));
    expect(app.githubConnected, isFalse);
    expect(app.githubRejected, isFalse);
    expect(find.text('Sign out'), findsNothing);
    expect(find.text('Connect GitHub'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
