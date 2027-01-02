// Who is waiting, in the server's window (style guide §7h-3): the line and its
// See who button must lead to a page where that very request can be answered.
// People who asked to join the server or a team are on People; someone who
// asked for one notebook is on Notebooks, not on People.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/server_window.dart';

import 'support/app.dart';
import 'support/fake_server_account.dart';
import 'support/sqlite.dart';

const _requests = '/api/v1/org/requests';

/// A personal server with one notebook; someone answered is no longer waiting.
FakeServerAccount _account(List<Map<String, Object?>> waiting,
    {bool isAdmin = true}) {
  final answers = <String, Map<String, dynamic>>{
    _requests: {'items': waiting}
  };
  return FakeServerAccount(isAdmin: isAdmin, answers: answers, notebooks: const [
    {'id': 'n1', 'title': 'Physics', 'level': 'manage'}
  ])
    ..onSend = (_, path) => answers[_requests] = {
          'items': [
            for (final r in waiting)
              if (!path.contains('/${r['id']}/')) r
          ]
        };
}

const _forNotebook = {
  'id': 'r1',
  'scope': 'notebook',
  'notebook': 'n1',
  'level': 'read',
  'name': 'Sam',
  'platform': 'windows',
  'created': 1797000000000,
};
const _forServer = {
  'id': 'r2',
  'scope': 'staff',
  'name': 'Kim',
  'platform': 'windows',
  'created': 1797000000000,
};

void main() {
  setUpAll(initSqliteForTests);

  Future<L> open(WidgetTester t, FakeServerAccount a,
      [ServerWindowPage page = ServerWindowPage.account]) async {
    t.view.physicalSize = const Size(1280, 860);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final tmp = Directory.systemTemp.createTempSync('onote_waiting_');
    late AppState app;
    await t.runAsync(() async => app = AppState(await Repository.openAt(tmp)));
    addTearDown(() {
      app.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } on FileSystemException {
        /* the workspace may still be letting go on Windows */
      }
    });
    await t.pumpWidget(testApp(
        Scaffold(body: ServerWindow(app: app, account: a, page: page))));
    await t.pumpAndSettle();
    // The app's own saves, which the window starts.
    await t.pump(const Duration(seconds: 4));
    return L.of(t.element(find.byType(ServerWindow)));
  }

  testWidgets('someone who asked for a notebook is answered where See who leads',
      (t) async {
    final a = _account([_forNotebook]);
    final l = await open(t, a);
    expect(find.text(l.serverWaitingStrip(1)), findsOneWidget);
    await t.tap(find.text(l.serverWaitingOpen));
    await t.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);
    expect(find.textContaining('Physics'), findsWidgets);
    await t.tap(find.text(l.shareLetIn));
    await t.pumpAndSettle();
    expect(a.calls, contains('POST /api/v1/org/requests/r1/approve'));
    expect(find.text('Sam'), findsNothing);
    expect(find.text(l.serverWaitingStrip(1)), findsNothing);
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('someone who asked to join the server is answered on People',
      (t) async {
    final l = await open(t, _account([_forServer]));
    await t.tap(find.text(l.serverWaitingOpen));
    await t.pumpAndSettle();
    expect(find.text('Kim'), findsOneWidget);
    expect(find.text(l.shareLetIn), findsOneWidget);
  });

  testWidgets('both kinds: each page tells of the one it does not show',
      (t) async {
    final l = await open(
        t, _account([_forNotebook, _forServer]), ServerWindowPage.notebooks);
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Kim'), findsNothing);
    await t.tap(find.text(l.serverWaitingOpen));
    await t.pumpAndSettle();
    expect(find.text('Kim'), findsOneWidget);
    expect(find.text('Sam'), findsNothing);
    expect(find.text(l.serverWaitingOpen), findsOneWidget);
  });

  testWidgets('an owner who is not an admin is told of theirs too', (t) async {
    final l = await open(t, _account([_forNotebook], isAdmin: false));
    await t.tap(find.text(l.serverWaitingOpen));
    await t.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);
  });

  testWidgets(
      'someone paused may try again and gets in once let back; a removed device is not told to',
      (t) async {
    final paused = _account(const [])..refuses = 'person_suspended';
    final l = await open(t, paused, ServerWindowPage.notebooks);
    expect(find.text(l.serverErrPaused), findsOneWidget);
    paused.refuses = null;
    await t.tap(find.text(l.serverTryAgain));
    await t.pumpAndSettle();
    expect(find.text(l.serverErrPaused), findsNothing);
    expect(find.text('Physics'), findsOneWidget);
    await t.pump(const Duration(seconds: 4));

    await t.pumpWidget(const SizedBox());
    await open(t, _account(const [])..refuses = 'device_revoked',
        ServerWindowPage.notebooks);
    expect(find.text(l.serverErrDeviceOut), findsOneWidget);
    expect(find.text(l.serverTryAgain), findsNothing);
  });
}
