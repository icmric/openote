import 'dart:convert';
import 'dart:io';
// Sign in with Google or Microsoft, on the app's side (docs/server/21, S-S1 to
// S-S3): what the app asks the server, what each answer means to the person,
// and the two windows. The browser round trip itself is the server's, tested
// there against a stand-in provider. No network here.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/secret_store.dart';
import 'package:openote/l10n/l10n.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart';
import 'package:openote/ui/join_server_dialog.dart';
import 'package:openote/ui/server_calls.dart' show ManageCall;
import 'package:openote/ui/server_signin_dialog.dart';
import 'package:openote/ui/server_window_pages.dart' show PageRow;

import 'support/app.dart';

const _org = '11111111-2222-3333-4444-555555555555';

/// A server that offers Google, starts a sign-in, and answers the app's asking in turn.
class _Offers extends ServerClient {
  _Offers(super.origin, this.polls, {this.provider = 'google'});
  final List<Object> polls;
  final String? provider;
  final starts = <ServerIdentity>[];
  final ports = <int>[];
  final secrets = <String?>[];
  @override
  Future<Map<String, dynamic>> discover() async =>
      {'org': _org, 'name': 'Riverside'};
  @override
  Future<Map<String, dynamic>> signinOptions() async =>
      {'provider': provider, 'required': false};
  @override
  Future<Map<String, dynamic>> signinStart(ServerIdentity as,
      {String? label, int? port}) async {
    starts.add(as);
    ports.add(port ?? 0);
    return {
      'id': 'a1',
      'url': 'https://idp.example/authorize?x=1',
      'expires': 1
    };
  }

  @override
  Future<Map<String, dynamic>> signinPoll(String id, ServerIdentity as,
      {String? secret}) async {
    secrets.add(secret);
    final next = polls.removeAt(0);
    if (next is ServerProblem) throw next;
    return next as Map<String, dynamic>;
  }
}

void main() {
  setUp(() => SecretStore.debugBackend = {});
  tearDown(() => SecretStore.debugBackend = null);

  test(
      'a browser page that comes back from the provider asks with the secret in '
      'its address, using the key it made before it left', () async {
    SecretStore.debugBackend = {ServerAccount.keyName(_org): 'A' * 43};
    final server = _Offers('https://notes.example', [
      {'state': 'waiting'},
      {'state': 'done', 'code': '482916', 'as': 'Amy'},
    ]);
    final si = await ServerAccount.resumeWebSignIn(
        address: 'notes.example',
        device: 'dev-1',
        org: _org,
        attempt: 'a1',
        secret: 'S3CRET',
        clientFor: (_) => server);
    expect((await si.poll()).state, 'waiting');
    final done = await si.poll();
    expect((done.state, done.code, done.as), ('done', '482916', 'Amy'));
    expect(server.secrets, ['S3CRET', 'S3CRET']);
    // Nothing was begun again.
    expect(server.starts, isEmpty);
  });

  test('without the key it made before it left, a page cannot go on', () async {
    await expectLater(
        ServerAccount.resumeWebSignIn(
            address: 'notes.example',
            device: 'dev-1',
            org: _org,
            attempt: 'a1',
            secret: 'S',
            clientFor: (o) => _Offers(o, [])),
        throwsA(isA<ServerProblem>()));
  });

  test(
      'the server says which sign-in it offers, and a server that cannot be asked offers none',
      () async {
    expect(
        await ServerAccount.signInProvider('notes.example',
            clientFor: (o) => _Offers(o, [])),
        'google');
    expect(
        await ServerAccount.signInProvider('notes.example',
            clientFor: (o) => _Offers(o, [], provider: 'microsoft')),
        'microsoft');
    expect(
        await ServerAccount.signInProvider('notes.example',
            clientFor: (o) => _Offers(o, [], provider: null)),
        isNull);
    expect(await ServerAccount.signInProvider('not an address'), isNull);
  });

  test(
      'starting makes this device its key for the server, once, and asking follows what the server says',
      () async {
    late _Offers c;
    final s = await ServerAccount.beginSignIn(
        address: 'https://notes.example',
        device: 'dev-1',
        label: 'Room 4',
        clientFor: (o) => c = _Offers(o, [
              {'state': 'waiting'},
              ServerProblem('offline'),
              {'state': 'done', 'code': 'K7MPQ2XH', 'as': 'Amy'},
              {'state': 'failed', 'reason': 'wrong_domain'},
              {'state': 'surprise'},
            ]));
    expect(s.url, startsWith('https://idp.example/'));
    expect(s.origin, 'https://notes.example');
    expect(SecretStore.read(ServerAccount.keyName(_org)), isNotNull);
    expect(c.starts.single.device, 'dev-1');

    expect((await s.poll()).state, 'waiting');
    expect((await s.poll()).state, 'waiting',
        reason: 'a server that cannot be reached for a moment is only waiting');
    final done = await s.poll();
    expect((done.state, done.code, done.as), ('done', 'K7MPQ2XH', 'Amy'));
    final failed = await s.poll();
    expect((failed.state, failed.reason), ('failed', 'wrong_domain'));
    expect((await s.poll()).state, 'waiting',
        reason: 'an answer it does not know is never taken as a yes');

    // A second sign-in uses the same key.
    final seed = SecretStore.read(ServerAccount.keyName(_org));
    await ServerAccount.beginSignIn(
        address: 'https://notes.example',
        device: 'dev-1',
        clientFor: (o) => _Offers(o, []));
    expect(SecretStore.read(ServerAccount.keyName(_org)), seed);
  });

  test(
      'the end of a sign-in comes back to this device only: the browser brings a secret to a loopback address, and asking shows it',
      () async {
    late _Offers c;
    final s = await ServerAccount.beginSignIn(
        address: 'https://notes.example',
        device: 'dev-2',
        clientFor: (o) => c = _Offers(o, [
              {'state': 'waiting'},
              {'state': 'done', 'code': 'K7MPQ2XH', 'as': 'Amy'},
            ]));
    expect(c.ports.single, greaterThan(1023));
    await s.poll();
    expect(c.secrets.last, isNull, reason: 'nothing has come back yet');

    // The person's browser, sent here by the server after they pressed Let it in.
    final sock = await Socket.connect('127.0.0.1', c.ports.single);
    sock.write('GET /signin?secret=abc123 HTTP/1.0\r\nHost: x\r\n\r\n');
    final reply =
        utf8.decode(await sock.fold<List<int>>([], (a, b) => a..addAll(b)));
    await sock.close();
    expect(reply, contains(' 303 '));
    expect(reply.toLowerCase(),
        contains('location: https://notes.example/auth/done'));

    final done = await s.poll();
    expect(c.secrets.last, 'abc123');
    expect(done.state, 'done');
    // Once it is over the listener is closed.
    await s.close();
    await expectLater(Socket.connect('127.0.0.1', c.ports.single),
        throwsA(isA<SocketException>()));
  });

  test('every way a sign-in can end has its own words in every language',
      () async {
    const reasons = [
      'wrong_domain',
      'no_account',
      'not_verified',
      'taken',
      'cancelled',
      'expired',
      'provider'
    ];
    for (final locale in kOnoteLocales) {
      final l = await L.delegate.load(locale);
      final seen = <String>{};
      for (final r in reasons) {
        final t = signInFailedText(l, r);
        expect(t, isNotEmpty, reason: '$locale $r');
        expect(t.contains('_'), isFalse, reason: '$locale $r');
        seen.add(t);
      }
      expect(seen.length, reasons.length,
          reason: '$locale: each reason says its own thing');
      expect(
          serverProblemText(
              l,
              ServerProblem('forbidden',
                  extra: {'reason': 'sign_in_required'})),
          l.serverErrSignInRequired);
      expect(serverProblemText(l, ServerProblem('forbidden')),
          isNot(l.serverErrSignInRequired));
    }
  });

  group('the settings window', () {
    late List<(String, String, Object?)> calls;
    late Map<String, dynamic> answer;
    Future<Map<String, dynamic>> call(String m, String p,
        {Object? body}) async {
      calls.add((m, p, body));
      return answer;
    }

    Map<String, dynamic> cfg(
            {String? provider,
            List<Map<String, String>> linked = const [],
            bool required = false}) =>
        {
          'provider': provider,
          'tenant': '',
          'clientId': provider == null ? '' : 'client-1',
          'hasSecret': provider != null,
          'domains': provider == null ? <String>[] : ['school.example'],
          'required': required,
          'redirect': 'https://notes.example/auth/callback',
          'linked': linked,
        };

    Future<L> open(WidgetTester t, {required bool admin}) async {
      t.view.physicalSize = const Size(1200, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(testApp(Scaffold(
          body: ServerSignInDialog(
              origin: 'https://notes.example', isAdmin: admin, call: call))));
      await t.pumpAndSettle();
      return L.of(t.element(find.byType(ServerSignInDialog)));
    }

    /// The same with a server of the test's own.
    Future<void> openWith(WidgetTester t, ManageCall server) async {
      t.view.physicalSize = const Size(1200, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(testApp(Scaffold(
          body: ServerSignInDialog(
              origin: 'https://notes.example', isAdmin: true, call: server))));
      await t.pumpAndSettle();
    }

    setUp(() => calls = []);

    /// Opens the window a row of the page leads to.
    Future<void> openRow(WidgetTester t, L l, String title) async {
      await t.tap(find.descendant(
          of: find.widgetWithText(PageRow, title),
          matching: find.text(l.commonOpen)));
      await t.pumpAndSettle();
    }

    testWidgets(
        'an admin names their organisation\'s own sign-in: address, client id and the domains that join',
        (t) async {
      answer = cfg();
      final l = await open(t, admin: true);
      expect(find.text(l.serverSignInCustomHelp), findsNothing,
          reason: 'the technical part is inside');
      await t.tap(find.descendant(
          of: find.widgetWithText(PageRow, l.serverSignInCustomTitle),
          matching: find.text(l.commonOpen)));
      await t.pumpAndSettle();
      await t.enterText(find.widgetWithText(TextField, l.serverSignInIssuer),
          'https://login.riverside.example/oauth');
      await t.enterText(
          find.widgetWithText(TextField, l.serverSignInCustomClient), 'abc');
      await t.enterText(
          find.widgetWithText(TextField, l.serverSignInCustomDomains),
          'riverside.example, staff.riverside.example');
      await t.pump();
      answer = {
        'issuer': 'https://login.riverside.example/oauth',
        'clientId': 'abc',
        'domains': ['riverside.example', 'staff.riverside.example'],
      };
      await t.tap(find.descendant(
          of: find.byType(AlertDialog).last,
          matching: find.text(l.serverSignInSave)));
      await t.pumpAndSettle();
      final put = calls.lastWhere((c) => c.$2 == '/api/v1/org/sign-in/custom' && c.$1 == 'PUT');
      expect(put.$3, {
        'issuer': 'https://login.riverside.example/oauth',
        'clientId': 'abc',
        'domains': ['riverside.example', 'staff.riverside.example'],
      });
      expect(find.text('riverside.example, staff.riverside.example'),
          findsOneWidget,
          reason: 'the row says whose people may join');
    });

    testWidgets(
        'organisations added stay when the window is closed with Escape and opened again',
        (t) async {
      var saved = <Map<String, String>>[];
      await openWith(t, (method, path, {Object? body}) async {
        if (method == 'PUT') {
          saved = [
            for (final o in (body as Map)['orgs'] as List)
              (o as Map).cast<String, String>()
          ];
        }
        return path.endsWith('/orgs') ? {'orgs': saved} : cfg();
      });
      final l = L.of(t.element(find.byType(ServerSignInDialog)));
      Future<void> add(String id) async {
        await openRow(t, l, l.serverSignInOrgs);
        await t.tap(find.text(l.serverSignInOrgsById));
        await t.pumpAndSettle();
        await t.enterText(
            find.widgetWithText(TextField, l.serverSignInOrgsIdLabel), id);
        await t.pump();
        await t.tap(find.text(l.serverSignInOrgsAddId));
        await t.pumpAndSettle();
        await t.sendKeyEvent(LogicalKeyboardKey.escape);
        await t.pumpAndSettle();
      }

      await add('first.example');
      await add('second.example');
      expect([for (final o in saved) o['tenant']],
          ['first.example', 'second.example']);
    });

    testWidgets(
        'organisations that could not be read are not taken for none',
        (t) async {
      await openWith(t, (method, path, {Object? body}) async {
        if (path.endsWith('/orgs')) throw ServerProblem('offline');
        return cfg();
      });
      final l = L.of(t.element(find.byType(ServerSignInDialog)));
      // Every change sends the whole list, so there is nothing to open yet.
      expect(find.widgetWithText(PageRow, l.serverSignInOrgs), findsNothing);
      expect(find.text(l.serverSignInOrgsNone), findsNothing);
    });

    testWidgets(
        'their own sign-in turns off after asking, and only when it is set up',
        (t) async {
      const on = {
        'issuer': 'https://login.riverside.example/oauth',
        'clientId': 'abc',
        'domains': ['riverside.example'],
      };
      answer = {...cfg(), ...on};
      final l = await open(t, admin: true);
      final row = find.widgetWithText(PageRow, l.serverSignInCustomTitle);
      Future<void> openIt() async {
        await t.tap(
            find.descendant(of: row, matching: find.text(l.commonOpen)));
        await t.pumpAndSettle();
      }

      Finder inTop(String text) => find.descendant(
          of: find.byType(AlertDialog).last, matching: find.text(text));
      Iterable<(String, String, Object?)> deletes() =>
          calls.where((c) => c.$1 == 'DELETE');

      await openIt();
      await t.tap(inTop(l.serverSignInTurnOff));
      await t.pumpAndSettle();
      expect(find.text(l.serverSignInCustomOffBody), findsOneWidget);
      await t.tap(inTop(l.commonCancel));
      await t.pumpAndSettle();
      expect(deletes(), isEmpty, reason: 'nothing happens before the answer');

      await t.tap(inTop(l.serverSignInTurnOff));
      await t.pumpAndSettle();
      answer = {'issuer': '', 'clientId': '', 'domains': <String>[]};
      await t.tap(find.descendant(
          of: find.byType(AlertDialog).last,
          matching: find.widgetWithText(FilledButton, l.serverSignInTurnOff)));
      await t.pumpAndSettle();
      expect(deletes().single.$2, '/api/v1/org/sign-in/custom');
      expect(
          find.descendant(
              of: row, matching: find.text(l.serverSignInCustomHint)),
          findsOneWidget,
          reason: 'the row no longer names whose people may join');

      await openIt();
      expect(inTop(l.serverSignInTurnOff), findsNothing,
          reason: 'nothing to turn off now');
    });

    testWidgets(
        'an admin adds their own organisation by signing in, with no ID typed',
        (t) async {
      answer = {
        ...cfg(),
        'id': 'attempt-1',
        'nonce': 'server-nonce',
        'orgs': [
          {'tenant': '11111111-2222-4333-8444-555555555555', 'label': 'riverside.test'}
        ],
      };
      t.view.physicalSize = const Size(1200, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      String? nonce;
      await t.pumpWidget(testApp(Scaffold(
          body: ServerSignInDialog(
              origin: 'https://notes.example',
              isAdmin: true,
              call: call,
              debugSignIn: (n) async {
                nonce = n;
                return 'signed.token.here';
              }))));
      await t.pumpAndSettle();
      final l = L.of(t.element(find.byType(ServerSignInDialog)));
      await openRow(t, l, l.serverSignInOrgs);
      await t.tap(find.text(l.serverSignInOrgsAdd));
      await t.pumpAndSettle();
      expect(nonce, 'server-nonce');
      final verify = calls.lastWhere((c) => c.$2.endsWith('/orgs/verify'));
      expect(verify.$3, {'id': 'attempt-1', 'idToken': 'signed.token.here'});
      final add = calls.lastWhere((c) => c.$2.endsWith('/orgs/add'));
      expect(add.$3, {'id': 'attempt-1'});
      expect(find.text('riverside.test'), findsWidgets);
    });

    testWidgets(
        'a new admin\'s organisation goes to the other admins, and the page says so',
        (t) async {
      answer = {...cfg(), 'id': 'attempt-1', 'nonce': 'n'};
      t.view.physicalSize = const Size(1200, 1600);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      await t.pumpWidget(testApp(Scaffold(
          body: ServerSignInDialog(
              origin: 'https://notes.example',
              isAdmin: true,
              // As the app's own client says it when the server keeps a request.
              call: (m, p, {body}) async => p.endsWith('/orgs/add')
                  ? throw ServerProblem('needs_approval', status: 202)
                  : call(m, p, body: body),
              debugSignIn: (_) async => 'signed.token.here'))));
      await t.pumpAndSettle();
      final l = L.of(t.element(find.byType(ServerSignInDialog)));
      await openRow(t, l, l.serverSignInOrgs);
      await t.tap(find.text(l.serverSignInOrgsAdd));
      await t.pumpAndSettle();
      expect(find.text(l.serverErrNeedsApproval), findsOneWidget);
    });

    testWidgets(
        'an admin adds an organisation by its ID, with a name if they like, and removes it again',
        (t) async {
      answer = {
        ...cfg(),
        'orgs': [
          {'tenant': '11111111-2222-4333-8444-555555555555', 'label': 'Riverside High'},
        ],
      };
      final l = await open(t, admin: true);
      expect(find.byType(TextField), findsNothing,
          reason: 'the boxes stay inside the window');
      await openRow(t, l, l.serverSignInOrgs);
      expect(find.text('Riverside High'), findsWidgets);
      expect(find.widgetWithText(TextField, l.serverSignInOrgsIdLabel),
          findsNothing,
          reason: 'typing an ID is behind Add by ID');
      await t.tap(find.text(l.serverSignInOrgsById));
      await t.pumpAndSettle();
      await t.enterText(
          find.widgetWithText(TextField, l.serverSignInOrgsIdLabel),
          '99999999-8888-4777-8666-555555555555');
      await t.pump();
      answer = {
        ...cfg(),
        'orgs': [
          {'tenant': '11111111-2222-4333-8444-555555555555', 'label': 'Riverside High'},
          {'tenant': '99999999-8888-4777-8666-555555555555'},
        ],
      };
      await t.tap(find.widgetWithText(OutlinedButton, l.serverSignInOrgsAddId));
      await t.pumpAndSettle();
      final put = calls.lastWhere((c) => c.$1 == 'PUT');
      expect(put.$2, '/api/v1/org/sign-in/orgs');
      expect(put.$3, {
        'provider': 'microsoft',
        'orgs': [
          {'tenant': '11111111-2222-4333-8444-555555555555', 'label': 'Riverside High'},
          {'tenant': '99999999-8888-4777-8666-555555555555'},
        ],
      });
      // Removing one sends the list without it.
      answer = {
        ...cfg(),
        'orgs': [
          {'tenant': '99999999-8888-4777-8666-555555555555'},
        ],
      };
      await t.tap(find.text(l.serverSignInOrgsRemove).first);
      await t.pumpAndSettle();
      expect((calls.last.$3 as Map)['orgs'], [
        {'tenant': '99999999-8888-4777-8666-555555555555'},
      ]);
      // Done: the page row names what is left.
      await t.tap(find.widgetWithText(TextButton, l.commonDone).last);
      await t.pumpAndSettle();
      expect(find.text('99999999-8888-4777-8666-555555555555'), findsOneWidget);
    });

    testWidgets(
        'someone who is not an admin sees that it is not set up, and has nothing to change',
        (t) async {
      answer = cfg();
      final l = await open(t, admin: false);
      expect(find.text(l.serverSignInNotSetUp), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(find.text(l.serverSignInSave), findsNothing);
    });

    testWidgets(
        'an admin saves what was typed, and the saved secret is kept by leaving it empty',
        (t) async {
      answer = cfg();
      final l = await open(t, admin: true);
      expect(find.text(l.serverSignInRedirect), findsNothing,
          reason: 'the app\'s boxes are inside their own window');
      expect(find.text(l.serverSignInAppOff), findsOneWidget);
      await openRow(t, l, l.serverSignInApp);
      expect(find.text(l.serverSignInRedirect), findsOneWidget);
      expect(find.text('https://notes.example/auth/callback'), findsOneWidget);
      // Nothing can be saved without a client ID and a secret.
      expect(
          t
              .widget<FilledButton>(
                  find.widgetWithText(FilledButton, l.serverSignInSave))
              .onPressed,
          isNull);
      await t.enterText(
          find.widgetWithText(TextField, l.serverSignInClientId), ' client-1 ');
      await t.enterText(
          find.widgetWithText(TextField, l.serverSignInSecret), 's3cret');
      await t.enterText(find.widgetWithText(TextField, l.serverSignInDomains),
          'School.example, @other.example');
      answer = cfg(provider: 'google');
      await t.tap(find.widgetWithText(FilledButton, l.serverSignInSave));
      await t.pumpAndSettle();
      expect(calls.last.$1, 'PUT');
      expect(calls.last.$3, {
        'provider': 'google',
        'clientId': 'client-1',
        'clientSecret': 's3cret',
        'domains': ['School.example', '@other.example'],
        'required': false,
      });

      // Saved: the window closes and the row names it. Opened again, the
      // secret is not shown, and leaving it out keeps it.
      expect(find.text(l.serverSignInRedirect), findsNothing);
      await openRow(t, l, l.serverSignInApp);
      expect(find.text(l.serverSignInSecretSaved), findsOneWidget);
      await t.tap(find.byType(Switch));
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(FilledButton, l.serverSignInSave));
      await t.pumpAndSettle();
      expect((calls.last.$3 as Map).containsKey('clientSecret'), isFalse);
      expect((calls.last.$3 as Map)['required'], true);
    });

    testWidgets('Microsoft needs its directory, and turning it off asks first',
        (t) async {
      answer = cfg();
      final l = await open(t, admin: true);
      await openRow(t, l, l.serverSignInApp);
      await t.tap(find.text('Microsoft'));
      await t.pumpAndSettle();
      await t.enterText(
          find.widgetWithText(TextField, l.serverSignInClientId), 'c');
      await t.enterText(
          find.widgetWithText(TextField, l.serverSignInSecret), 's');
      expect(
          t
              .widget<FilledButton>(
                  find.widgetWithText(FilledButton, l.serverSignInSave))
              .onPressed,
          isNull);
      await t.enterText(find.widgetWithText(TextField, l.serverSignInTenant),
          'school.example');
      await t.pumpAndSettle();
      expect(
          t
              .widget<FilledButton>(
                  find.widgetWithText(FilledButton, l.serverSignInSave))
              .onPressed,
          isNotNull);

      answer = cfg(provider: 'google');
      await t.pumpWidget(const SizedBox());
      await open(t, admin: true);
      await openRow(t, l, l.serverSignInApp);
      calls.clear();
      await t.tap(find.widgetWithText(TextButton, l.serverSignInTurnOff));
      await t.pumpAndSettle();
      expect(calls, isEmpty,
          reason: 'nothing is sent before the person confirms');
      expect(find.text(l.serverSignInTurnOffBody), findsOneWidget);
      answer = cfg();
      await t.tap(find.widgetWithText(FilledButton, l.serverSignInTurnOff));
      await t.pumpAndSettle();
      expect(calls.single.$1, 'DELETE');
    });

    testWidgets('anyone can see their linked account, and unlink it',
        (t) async {
      answer = cfg(provider: 'google', linked: [
        {'provider': 'google', 'email': 'amy@school.example'}
      ]);
      final l = await open(t, admin: false);
      expect(find.text(l.serverSignInLinked('amy@school.example')),
          findsOneWidget);
      answer = cfg(provider: 'google');
      await t.tap(find.widgetWithText(TextButton, l.serverSignInUnlink));
      await t.pumpAndSettle();
      expect(calls.last.$1, 'DELETE');
      expect(calls.last.$2, '/api/v1/me/sign-in/google');
      expect(find.text(l.serverSignInNotLinked), findsOneWidget);
    });
  });
}
