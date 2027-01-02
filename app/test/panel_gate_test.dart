// The web page that manages a server (docs/server/31), and the part of the app
// that turns it on: signing in by link and by code, what is not offered in a
// browser, and going back to the sign-in when it ends.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/secret_store.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/passkeys.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/sync/server_http.dart';
import 'package:openote/ui/server_browser_section.dart';
import 'package:openote/ui/server_window.dart';
import 'package:openote/viewer/panel_gate.dart';
import 'package:openote/viewer/viewer_mode.dart';

import 'support/app.dart';
import 'support/sqlite.dart';
import 'support/wait.dart';

const _org = '11111111-2222-3333-4444-555555555555';

/// A server that answers from a table, and keeps what it was asked.
class _Fake implements ServerHttp {
  final asked = <(String, Map<String, dynamic>)>[];

  /// The word of a passkey, as each call carried it.
  final passkeys = <String>[];

  /// Answers by `METHOD path`, over the ordinary ones.
  final answers = <String, (int, Map<String, dynamic>)>{};

  @override
  String get platform => 'web';
  @override
  bool get hasSockets => false;
  @override
  Future<HttpAnswer> send(String method, Uri url, Map<String, String> headers,
      List<int> body, Duration timeout) async {
    final key = '$method ${url.path}';
    if (headers['Openote-Passkey'] case final w?) passkeys.add(w);
    asked.add((
      key,
      body.isEmpty
          ? const {}
          : (jsonDecode(utf8.decode(body)) as Map).cast<String, dynamic>()
    ));
    final (status, j) = answers[key] ??
        switch (key) {
          'GET /.well-known/openote' => (
              200,
              {'org': _org, 'name': 'Riverside', 'kind': 'organisation'}
            ),
          'POST /api/v1/join' => (
              200,
              {'request': _org, 'state': 'approved', 'as': 'Alex'}
            ),
          'POST /api/v1/session/challenge' => (200, {'nonce': 'n'}),
          'POST /api/v1/session' => (
              200,
              {
                'token': 't',
                'expires': DateTime.now().millisecondsSinceEpoch + 3600000,
                'person': {'id': 'p', 'name': 'Alex', 'role': 'admin'},
                'org': {'id': _org, 'name': 'Riverside'},
              }
            ),
          _ => (200, <String, dynamic>{'items': <Object>[]}),
        };
    return (
      status: status,
      headers: const <String, String>{},
      body: Uint8List.fromList(utf8.encode(jsonEncode(j)))
    );
  }

  @override
  Future<LiveChannel> openLive(
          Uri url, List<String> protocols, Map<String, String> headers) =>
      throw StateError('not used');
  @override
  void close() {}

  Iterable<Map<String, dynamic>> bodies(String key) =>
      asked.where((a) => a.$1 == key).map((a) => a.$2);
}

class _Keys implements Passkeys {
  /// Each challenge a passkey was asked for.
  final used = <String>[];
  bool cancel = false;
  @override
  bool ready = true;
  @override
  Future<Map<String, String>> use(String challenge, List<String> ids) async {
    if (cancel) throw PasskeyNotUsed();
    used.add(challenge);
    return {'id': 'k', 'authData': 'a', 'clientData': 'c', 'signature': 's'};
  }

  @override
  Future<Map<String, String>> make(Map<String, dynamic> start) async =>
      {'authData': 'a', 'clientData': 'c', 'publicKey': 'p'};
}

void main() {
  var haveSqlite = false;
  setUpAll(() => haveSqlite = initSqliteForTests());
  late Directory tmp;
  late AppState app;
  late _Fake http;

  Future<void> start(WidgetTester tester,
      {String? token, Passkeys? passkeys}) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tmp = Directory.systemTemp.createTempSync('onote_panel_');
    SecretStore.debugBackend = {};
    inServerPanel = true;
    http = _Fake();
    await tester.runAsync(() async {
      app = AppState(await Repository.openAt(tmp));
    });
    addTearDown(() {
      inServerPanel = false;
      SecretStore.debugBackend = null;
      app.dispose();
      try {
        tmp.deleteSync(recursive: true);
      } on FileSystemException {
        /* the workspace may still be letting go on Windows */
      }
    });
    await tester.pumpWidget(testApp(PanelGate(
        app: app,
        address: 'https://notes.example',
        token: token,
        passkeys: passkeys,
        browser: 'Firefox',
        clientFor: (o) => ServerClient(o, http: http))));
    await pumpUntil(
        tester,
        () => token == null
            ? find.byType(TextField).evaluate().isNotEmpty
            : find.text('Riverside').evaluate().isNotEmpty,
        what: 'the page to be ready');
    await tester.pumpAndSettle();
  }

  L l(WidgetTester t) => L.of(t.element(find.byType(Scaffold).first));

  testWidgets('the link signs in, fills the page and offers no notebook',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(tester, token: 'a' * 43);
    final join = http.bodies('POST /api/v1/join').single;
    expect(join['panel'], true);
    expect(join['token'], 'a' * 43);
    expect(join.containsKey('code'), false);
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Riverside'), findsOneWidget);
    await tester.tap(find.text(l(tester).nbTitle).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text(l(tester).serverAddMenu));
    await tester.pumpAndSettle();
    expect(find.text(l(tester).nbmNewEmpty), findsNothing);
    expect(find.text(l(tester).serverJoinTitle), findsNothing);
    expect(find.text(l(tester).serverNewCollection), findsOneWidget);
  });

  testWidgets('a code signs in, and each sign-in is a new device',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(tester);
    for (var i = 0; i < 2; i++) {
      await tester.enterText(find.byType(TextField), 'ABCD-EFGH');
      await tester.pump();
      await tester.tap(find.text(l(tester).serverOffsiteSignIn));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l(tester).serverSignOut));
      await tester.pumpAndSettle();
      expect(find.text(l(tester).panelEnded), findsOneWidget);
    }
    expect(http.bodies('DELETE /api/v1/me/panel'), hasLength(2));
    final joins = http.bodies('POST /api/v1/join').toList();
    expect({for (final j in joins) j['device']}, hasLength(2));
    expect({for (final j in joins) j['publicKey']}, hasLength(2));
    expect(ServerAccount.all(app.workspacePath), isEmpty);
  });

  testWidgets('a page the server has signed out goes back to the sign-in',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(tester, token: 'a' * 43);
    http.answers['GET /api/v1/org/people'] =
        (403, {'error': 'device_revoked', 'reason': 'panel_ended'});
    await tester.tap(find.text(l(tester).sharePeople).first);
    await tester.pumpAndSettle();
    expect(find.text(l(tester).panelEnded), findsOneWidget);
    expect(find.text('Riverside'), findsNothing);
  });

  testWidgets('says why it cannot sign in', (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(tester);
    Future<void> attempt(Map<String, dynamic> body, int status) async {
      http.answers['POST /api/v1/join'] = (status, body);
      await tester.enterText(find.byType(TextField), 'ABCD-EFGH');
      await tester.pump();
      await tester.tap(find.text(l(tester).serverOffsiteSignIn));
      await tester.pumpAndSettle();
    }

    await attempt({'error': 'forbidden', 'reason': 'panel_off'}, 403);
    expect(find.text(l(tester).panelOff), findsOneWidget);
    await attempt({'error': 'forbidden', 'reason': 'not_admin'}, 403);
    expect(find.text(l(tester).panelNotAdmin), findsOneWidget);
    await attempt({'error': 'code_closed', 'reason': 'closed'}, 409);
    expect(find.text(l(tester).panelCodeWrong), findsOneWidget);
  });

  testWidgets('in the app: nothing for a server that cannot, else the switch',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(tester, token: 'a' * 43);
    final a = ServerAccount.all(app.workspacePath).single;
    inServerPanel = false;
    Future<void> show(Map<String, dynamic> answer) =>
        tester.pumpWidget(testApp(Scaffold(
            body: ServerBrowserSection(
                key: UniqueKey(), account: a, debugAnswer: answer))));

    await show({'can': false, 'allowed': false, 'items': <Object>[]});
    expect(find.byType(Switch), findsNothing);
    await show({'can': true, 'allowed': false, 'items': <Object>[]});
    expect(tester.widget<Switch>(find.byType(Switch)).value, false);
    expect(find.text(l(tester).commonOpen), findsNothing);
    await show({
      'can': true,
      'allowed': true,
      'items': [
        {'device': 'd', 'person': 'p', 'name': 'Alex', 'label': 'Firefox'}
      ]
    });
    expect(find.text(l(tester).commonOpen), findsOneWidget);
    expect(find.text('Firefox'), findsOneWidget);
    expect(find.text(l(tester).serverSignOut), findsOneWidget);
  });

  testWidgets('a passkey signs in, and its word goes with a big change',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final keys = _Keys();
    await start(tester, passkeys: keys);
    await tester.tap(find.text(l(tester).passkeyUse));
    await tester.pumpAndSettle();
    expect(http.bodies('POST /api/v1/join').single['passkey'],
        {'id': 'k', 'authData': 'a', 'clientData': 'c', 'signature': 's'});
    expect(keys.used, ['n']);
    final a = ServerAccount.all(app.workspacePath).single
      ..client = ServerClient('https://notes.example', http: http)
      ..passkeys = keys;
    http.answers['PATCH /api/v1/org/settings'] = (
      403,
      {
        'error': 'forbidden',
        'reason': 'passkey_required',
        'challenge': 'for-this',
        'passkeys': ['k']
      }
    );
    // Once, never round and round when the server will not have it.
    await expectLater(
        a.manage('PATCH', '/api/v1/org/settings', body: {'devices.max': 3}),
        throwsA(isA<ServerProblem>()));
    expect(keys.used, ['n', 'for-this']);
    expect(http.bodies('PATCH /api/v1/org/settings'), hasLength(2));
    expect(http.passkeys, ['k.a.c.s']);
    keys.cancel = true;
    await expectLater(
        a.manage('PATCH', '/api/v1/org/settings', body: {'devices.max': 3}),
        throwsA(isA<ServerProblem>()
            .having((e) => e.code, 'code', 'passkey_not_used')));
    expect(http.bodies('PATCH /api/v1/org/settings'), hasLength(3));
  });

  testWidgets('Account adds a passkey in the browser, and says when it cannot',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(tester, token: 'a' * 43, passkeys: _Keys());
    http.answers['GET /api/v1/org/panels'] = (
      200,
      {
        'can': true,
        'allowed': true,
        'items': [
          {'device': 'd', 'person': 'p', 'label': 'Firefox', 'this': true},
          {'device': 'e', 'person': 'q', 'label': 'Somebody else'},
        ],
        'passkeys': <Object>[],
      }
    );
    await tester.tap(find.text(l(tester).serverPageAccount).first);
    await tester.pumpAndSettle();
    expect(find.text('Somebody else'), findsNothing);
    await tester.tap(find.text(l(tester).passkeyAdd));
    await tester.pumpAndSettle();
    expect(http.bodies('POST /api/v1/me/passkeys').single, {
      'authData': 'a',
      'clientData': 'c',
      'publicKey': 'p',
      'label': 'Firefox'
    });
    http.answers['POST /api/v1/me/passkeys'] = (
      403,
      {
        'error': 'forbidden',
        'reason': 'passkey_required',
        'passkeys': <Object>[]
      }
    );
    await tester.tap(find.text(l(tester).passkeyAdd));
    await tester.pumpAndSettle();
    expect(find.text(l(tester).passkeyNeedsCode), findsOneWidget);
  });

  const settings = 'PATCH /api/v1/org/settings';
  Future<ServerAccount> needing(WidgetTester tester, Passkeys? keys) async {
    await start(tester, token: 'a' * 43, passkeys: keys);
    http.answers[settings] = (
      403,
      {
        'error': 'forbidden',
        'reason': 'passkey_required',
        'passkeys': <Object>[]
      }
    );
    return tester.widget<ServerWindow>(find.byType(ServerWindow)).account;
  }

  /// What a big change came to: null when it went through.
  Future<ServerProblem? Function()> change(
      WidgetTester tester, ServerAccount a) async {
    ServerProblem? problem = ServerProblem('still_waiting');
    a.manage('PATCH', '/api/v1/org/settings', body: const {}).then<void>(
        (_) => problem = null,
        onError: (Object e) => problem = e as ServerProblem);
    await tester.pumpAndSettle();
    return () => problem;
  }

  testWidgets('the first big change offers a passkey, then goes through',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final a = await needing(tester, _Keys());
    final first = await change(tester, a);
    expect(find.text(l(tester).passkeyOffer), findsOneWidget);
    await tester.tap(find.text(l(tester).commonCancel));
    await tester.pumpAndSettle();
    expect(first()?.extra['reason'], 'passkey_required');
    expect(http.bodies('POST /api/v1/me/passkeys'), isEmpty);

    final second = await change(tester, a);
    http.answers.remove(settings);
    await tester.tap(find.widgetWithText(FilledButton, l(tester).passkeyAdd));
    await tester.pumpAndSettle();
    expect(http.bodies('POST /api/v1/me/passkeys'), hasLength(1));
    expect(second(), isNull);
  });

  testWidgets('where passkeys cannot work it says to use the app',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final a = await needing(tester, null);
    final done = await change(tester, a);
    expect(done()?.extra['reason'], 'app_only');
    expect(find.byType(AlertDialog), findsNothing);
    http.answers['GET /api/v1/org/panels'] = (
      200,
      {
        'can': true,
        'allowed': true,
        'items': <Object>[],
        'passkeys': <Object>[]
      }
    );
    await tester.tap(find.text(l(tester).serverPageAccount).first);
    await tester.pumpAndSettle();
    expect(find.text(l(tester).passkeysNotHere), findsOneWidget);
    expect(find.text(l(tester).passkeyAdd), findsNothing);
  });

  testWidgets('a browser that wants a fresh press is given a button',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    final keys = _Keys()..ready = false;
    await start(tester, passkeys: keys);
    await tester.tap(find.text(l(tester).passkeyUse));
    await tester.pumpAndSettle();
    expect(keys.used, isEmpty);
    await tester.tap(find.text(l(tester).commonCancel));
    await tester.pumpAndSettle();
    expect(find.text(l(tester).passkeySignInNot), findsOneWidget);
    await tester.tap(find.text(l(tester).passkeyUse));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, l(tester).passkeyUse));
    await tester.pumpAndSettle();
    expect(keys.used, ['n']);
    expect(http.bodies('POST /api/v1/join'), hasLength(1));
  });

  testWidgets('every page fits a small phone, in German and with larger words',
      (tester) async {
    if (!haveSqlite) return markTestSkipped('sqlite unavailable');
    await start(tester, token: 'a' * 43, passkeys: _Keys());
    tester.view.physicalSize = const Size(320, 568);
    tester.platformDispatcher
      ..textScaleFactorTestValue = 1.3
      ..localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    http.answers['GET /api/v1/org/panels'] = (
      200,
      {
        'can': true,
        'allowed': true,
        'items': [
          {'device': 'd', 'person': 'p', 'label': 'Firefox', 'this': true},
        ],
        'passkeys': [
          {'id': 'k', 'person': 'p', 'name': 'Alex', 'label': 'Firefox'},
        ],
      }
    );
    await tester.pumpAndSettle();
    final pages = find.byType(ChoiceChip);
    final count = pages.evaluate().length;
    expect(count, greaterThan(4));
    for (var i = 0; i < count; i++) {
      await tester.tap(pages.at(i));
      await tester.pumpAndSettle();
      // Words or buttons that do not fit are an exception by themselves.
      expect(tester.takeException(), isNull, reason: 'page $i');
    }
  });
}
