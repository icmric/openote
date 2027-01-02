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
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/ui/server_window.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

class _Account implements ServerAccount {
  _Account(this.requests, {this.isAdmin = true});
  List<Map<String, Object?>> requests;
  final calls = <String>[];

  @override
  final bool isAdmin;
  @override
  String get origin => 'http://127.0.0.1:1';
  @override
  String get orgName => 'Home';
  @override
  String get kind => 'personal';
  @override
  String? get role => isAdmin ? 'admin' : 'member';
  @override
  String get name => 'Alex';
  @override
  List<Map<String, dynamic>> get spaces => const [];
  @override
  String get org => 'org-w';
  @override
  String get person => 'p1';
  @override
  String get device => 'd1';
  @override
  bool get mayAddNotebooks => true;
  @override
  bool get hasRoles => false;
  @override
  void keepSpaces(List<Map<String, dynamic>> spaces) {}
  @override
  bool may(String permission) => isAdmin;
  @override
  Future<List<Map<String, dynamic>>> discoverable() async => const [];
  @override
  Future<ServerSession> ensureSession({int Function()? now, bool again = false}) async => _session;
  @override
  Future<Map<String, dynamic>> manage(String method, String path,
      {Object? body, Duration timeout = const Duration(seconds: 60)}) async {
    calls.add('$method $path');
    if (method == 'POST') {
      requests = [
        for (final r in requests)
          if (!path.contains('/${r['id']}/')) r
      ];
    }
    return path == '/api/v1/org/requests' ? {'items': requests} : {};
  }

  @override
  dynamic noSuchMethod(Invocation i) => super.noSuchMethod(i);
}

final _session = ServerSession({
  'token': 't',
  'notebooks': [
    {'id': 'n1', 'title': 'Physics', 'level': 'manage'}
  ]
});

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

  Future<L> open(WidgetTester t, _Account a,
      [ServerWindowPage page = ServerWindowPage.account]) async {
    t.view.physicalSize = const Size(1280, 860);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final tmp = Directory.systemTemp.createTempSync('onote_waiting_');
    late AppState app;
    await t.runAsync(() async => app = AppState(await Repository.openAt(tmp)));
    addTearDown(() {
      app.dispose();
      tmp.deleteSync(recursive: true);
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
    final a = _Account([_forNotebook]);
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
    final l = await open(t, _Account([_forServer]));
    await t.tap(find.text(l.serverWaitingOpen));
    await t.pumpAndSettle();
    expect(find.text('Kim'), findsOneWidget);
    expect(find.text(l.shareLetIn), findsOneWidget);
  });

  testWidgets('both kinds: each page tells of the one it does not show',
      (t) async {
    final l = await open(
        t, _Account([_forNotebook, _forServer]), ServerWindowPage.notebooks);
    expect(find.text('Sam'), findsOneWidget);
    expect(find.text('Kim'), findsNothing);
    await t.tap(find.text(l.serverWaitingOpen));
    await t.pumpAndSettle();
    expect(find.text('Kim'), findsOneWidget);
    expect(find.text('Sam'), findsNothing);
    expect(find.text(l.serverWaitingOpen), findsOneWidget);
  });

  testWidgets('an owner who is not an admin is told of theirs too', (t) async {
    final l = await open(t, _Account([_forNotebook], isAdmin: false));
    await t.tap(find.text(l.serverWaitingOpen));
    await t.pumpAndSettle();
    expect(find.text('Sam'), findsOneWidget);
  });
}
