// A server that accepts the call and never answers must not leave the server
// window turning for a minute: the list gives up after 20 seconds, says the
// server could not be reached, and offers Try again, which asks again. The
// window stays closable all the while.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/secret_store.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_http.dart';
import 'package:openote/ui/server_window.dart';

import 'support/app.dart';
import 'support/sqlite.dart';

/// A server that takes the connection and says nothing, for as long as the
/// caller is willing to wait.
class _Silent implements ServerHttp {
  int calls = 0;

  @override
  String get platform => 'linux';
  @override
  bool get hasSockets => false;
  @override
  Future<HttpAnswer> send(String method, Uri url, Map<String, String> headers,
      List<int> body, Duration timeout) {
    // The list's own call: the first step of signing in. (The window asks the
    // server for its sign-in offer too, which is not what is being timed.)
    if (url.path.endsWith('/session/challenge')) calls++;
    return Completer<HttpAnswer>().future;
  }

  @override
  Future<LiveChannel> openLive(Uri url, List<String> protocols,
          Map<String, String> headers) =>
      throw StateError('not used');
  @override
  void close() {}
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());

  testWidgets('a silent server: spinner, then the message, then Try again',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final tmp = Directory.systemTemp.createTempSync('onote_silent_');
    late Repository repo;
    late AppState app;
    late ServerAccount account;
    final http = _Silent();
    await tester.runAsync(() async {
      repo = await Repository.openAt(tmp);
      app = AppState(repo);
      File('${app.workspacePath}/servers/org-s/account.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode({
          'origin': 'http://127.0.0.1:19999',
          'org': 'org-s',
          'orgName': 'Silent',
          'kind': 'personal',
          'device': 'dev-s',
          'name': 'Eric',
          'state': 'approved',
          'role': 'member',
        }));
    });
    SecretStore.debugBackend = {
      ServerAccount.keyName('org-s'):
          base64Url.encode(Uint8List.fromList(List.generate(32, (i) => i)))
              .replaceAll('=', ''),
    };
    addTearDown(() {
      SecretStore.debugBackend = null;
      repo.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } catch (_) {}
    });
    account = app.serverAccounts().firstWhere((a) => a.org == 'org-s');
    account.client = ServerClient(account.origin, http: http);

    await tester.pumpWidget(
        testApp(Scaffold(body: ServerWindow(app: app, account: account))));
    await tester.pump(const Duration(milliseconds: 300));
    final l = L.of(tester.element(find.byType(ServerWindow)));

    // Waiting: the spinner shows, the message does not, and the call is out.
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(find.text(l.serverErrOffline), findsNothing);
    final firstCalls = http.calls;
    expect(firstCalls, greaterThan(0));

    // Just under 20 seconds: still waiting.
    await tester.pump(const Duration(seconds: 19));
    expect(find.text(l.serverErrOffline), findsNothing);

    // Past 20 seconds: it says the server could not be reached, with Try again.
    await tester.pump(const Duration(seconds: 2));
    await tester.pump();
    expect(find.text(l.serverErrOffline), findsOneWidget);
    expect(find.text(l.serverTryAgain), findsOneWidget);

    // Try again asks again, and shows the spinner while it waits.
    await tester.tap(find.text(l.serverTryAgain));
    await tester.pump(const Duration(milliseconds: 300));
    expect(http.calls, greaterThan(firstCalls));
    expect(find.byType(CircularProgressIndicator), findsWidgets);
    expect(find.text(l.serverErrOffline), findsNothing);

    // Run the clock out so no timer is left pending.
    await tester.pump(const Duration(seconds: 25));
    await tester.pump();
    expect(find.text(l.serverErrOffline), findsOneWidget);

    // The window closes (Done) while nothing is under way too; and the app's
    // own timers stop with it.
    await tester.pumpWidget(const SizedBox());
    app.dispose();
  });
}
