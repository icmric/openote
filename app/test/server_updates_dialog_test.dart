// Server updates (docs/server/20-updates.md): an admin sees the version the
// server runs and the newer one, installs it only after confirming, and
// turning automatic updates off is confirmed too and sends the server's name,
// which the server asks for. A server that cannot update itself offers no
// install, and says what to do instead.

import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openote/sync/server_client.dart' show ServerProblem;
import 'package:openote/ui/onote_dialog.dart' show InPage;

import 'package:openote/l10n/l10n.dart';
import 'package:openote/ui/server_updates_dialog.dart';

import 'support/app.dart';

Map<String, dynamic> answer(
        {String? ready,
        String phase = 'idle',
        String? blocked,
        bool auto = true,
        String? released,
        String version = '0.2.0',
        int? checkedAt = 1}) =>
    {
      'auto': auto,
      'time': '03:00',
      'version': version,
      'available': ready == null
          ? null
          : {
              'version': ready,
              'urgent': false,
              'notes': '',
              if (released != null) 'released': released,
            },
      'history': [],
      'state': {
        'phase': phase,
        'to': phase == 'idle' ? null : ready,
        'checkedAt': checkedAt
      },
      'canInstall': blocked,
    };

/// The server version this app carries.
final carried =
    (jsonDecode(File('assets/server/openote-server.json').readAsStringSync())
        as Map<String, dynamic>)['version'] as String;

void main() {
  late List<(String, String, Object?)> calls;
  late List<Map<String, dynamic>> answers;

  Future<Map<String, dynamic>> call(String m, String p, {Object? body}) async {
    calls.add((m, p, body));
    return answers.isEmpty ? answer() : answers.removeAt(0);
  }

  Future<L> open(WidgetTester tester) async {
    await tester.pumpWidget(testApp(Scaffold(
        body: ServerUpdatesDialog(
            orgName: 'Riverside High School',
            origin: 'https://notes.example',
            call: call))));
    await tester.pumpAndSettle();
    return L.of(tester.element(find.byType(ServerUpdatesDialog)));
  }

  setUp(() {
    calls = [];
    answers = [];
  });

  testWidgets('a newer version installs only after confirming', (tester) async {
    answers = [
      answer(ready: '0.3.0'),
      answer(ready: '0.3.0', phase: 'installing'),
    ];
    final l = await open(tester);
    expect(find.text(l.serverUpdatesVersion('0.2.0')), findsOneWidget);
    expect(find.text(l.serverUpdatesReady('0.3.0')), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, l.updateNow));
    await tester.pumpAndSettle();
    expect(find.text(l.serverUpdatesInstallTitle('0.3.0')), findsOneWidget);
    expect(calls.map((c) => c.$1), ['GET'], reason: 'nothing sent yet');

    // The confirm dialog's own Update now.
    await tester.tap(find.widgetWithText(FilledButton, l.updateNow).last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(calls.last.$1, 'POST');
    expect(calls.last.$2, '/api/v1/org/updates/install');
    expect(find.text(l.serverUpdatesInstalling('0.3.0')), findsOneWidget);
    expect(find.widgetWithText(FilledButton, l.updateNow), findsNothing);
    // Stop asking again before the test ends.
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
      'opening looks for an update by itself: one Update button at most',
      (tester) async {
    answers = [answer(), answer(ready: '0.3.0')];
    final l = await open(tester);
    expect(calls.map((c) => '${c.$1} ${c.$2}'),
        ['GET /api/v1/org/updates', 'POST /api/v1/org/updates/check']);
    expect(find.widgetWithText(FilledButton, l.updateNow), findsOneWidget);
    expect(
        find.widgetWithText(TextButton, l.settingsCheckUpdates), findsNothing);
  });

  testWidgets('says when the ready version came out, only when it is known',
      (tester) async {
    final day = DateTime.now().subtract(const Duration(days: 3));
    final iso = '${day.year}-${day.month.toString().padLeft(2, '0')}-'
        '${day.day.toString().padLeft(2, '0')}';
    answers = [answer(ready: '0.3.0', released: iso)];
    final l = await open(tester);
    expect(find.textContaining(l.serverUpdatesReleased('', 3).split('(').last),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox());

    answers = [answer(ready: '0.3.0')];
    await open(tester);
    expect(find.textContaining(l.serverUpdatesReleased('', 3).split('(').last),
        findsNothing,
        reason: 'an old release says nothing, and nothing is guessed');
  });

  testWidgets('turning automatic updates off is confirmed and sends the name',
      (tester) async {
    final l = await open(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text(l.serverUpdatesAutoOffTitle), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, l.serverUpdatesAutoOff));
    await tester.pumpAndSettle();
    expect(calls.last.$1, 'PATCH');
    expect(calls.last.$3, {'auto': false, 'confirm': 'Riverside High School'});
  });

  testWidgets('turning them back on needs no confirming', (tester) async {
    // Opening asks, then looks for an update by itself.
    answers = [answer(auto: false), answer(auto: false)];
    final l = await open(tester);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(find.text(l.serverUpdatesAutoOffTitle), findsNothing);
    expect(calls.last.$3, {'auto': true});
  });

  testWidgets('a server set up before updates says to set it up again',
      (tester) async {
    answers = [answer(ready: '0.3.0', blocked: 'set_up_again')];
    final l = await open(tester);
    expect(find.text(l.serverUpdatesSetUpAgain), findsOneWidget);
    expect(find.widgetWithText(FilledButton, l.updateNow), findsNothing);
    expect(
        tester
            .widget<TextButton>(
                find.widgetWithText(TextButton, l.settingsCheckUpdates))
            .onPressed,
        isNull);
  });

  testWidgets('a server that cannot update itself says so', (tester) async {
    answers = [answer(ready: '0.3.0', blocked: 'not_supervised')];
    final l = await open(tester);
    expect(find.text(l.serverUpdatesCannot), findsOneWidget);
    expect(find.widgetWithText(FilledButton, l.updateNow), findsNothing);
  });

  testWidgets(
      'a Cloudflare server with no web viewer offers to add it, and a server that has one does not',
      (tester) async {
    for (final has in [false, true]) {
      await tester.pumpWidget(testApp(Scaffold(
          body: ServerUpdatesDialog(
              key: ValueKey(has),
              orgName: 'Eric',
              origin: 'https://notes.eric.workers.dev',
              call: call,
              onSetUpAgain: () {},
              debugViewer: has))));
      await tester.pumpAndSettle();
      final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
      expect(find.text(l.serverNoViewer), has ? findsNothing : findsOneWidget);
      expect(find.text(l.serverAddViewer), has ? findsNothing : findsOneWidget);
    }
  });

  testWidgets(
      'a server made by sign-in on its own domain, already on the app\'s version '
      'and with no web viewer, offers to add it, and the button starts that',
      (tester) async {
    var pressed = 0;
    answers = [answer(blocked: 'no_key', version: '1.1.2')];
    await tester.pumpWidget(testApp(Scaffold(
        body: InPage(
            child: ServerUpdatesDialog(
                orgName: 'Eric',
                origin: 'https://signin-test.example.com',
                call: call,
                onSetUpAgain: () => pressed++,
                debugViewer: false)))));
    await tester.pumpAndSettle();
    final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    expect(find.text(l.serverNoViewer), findsOneWidget);
    await tester.tap(find.text(l.serverAddViewer));
    await tester.pumpAndSettle();
    expect(pressed, 1);
  });

  testWidgets(
      'a Cloudflare server that holds no access is updated by signing in, on '
      'its own domain too, and a Docker server is not offered that',
      (tester) async {
    for (final (origin, blocked, offered) in [
      ('https://notes.school.example', 'no_key', true),
      ('https://notes.eric.workers.dev', 'no_key', true),
      ('https://notes.school.example', 'not_supervised', false),
    ]) {
      var pressed = 0;
      answers = [answer(blocked: blocked)];
      await tester.pumpWidget(testApp(Scaffold(
          body: InPage(
              child: ServerUpdatesDialog(
                  key: ValueKey('$origin$blocked'),
                  orgName: 'Eric',
                  origin: origin,
                  call: call,
                  onSetUpAgain: () => pressed++,
                  debugViewer: true)))));
      await tester.pumpAndSettle();
      final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
      final button =
          find.widgetWithText(FilledButton, l.serverUpdateSignInButton);
      expect(button, offered ? findsOneWidget : findsNothing);
      if (offered) {
        expect(find.text(l.serverUpdatesSignIn), findsOneWidget);
        await tester.tap(button);
        expect(pressed, 1);
      }
    }
  });

  Future<L> openCf(WidgetTester tester, String origin, VoidCallback again,
      {Future<Map<String, dynamic>> Function(String, String, {Object? body})?
          with_}) async {
    await tester.pumpWidget(testApp(Scaffold(
        body: InPage(
            child: ServerUpdatesDialog(
                key: UniqueKey(),
                orgName: 'Eric',
                origin: origin,
                call: with_ ?? call,
                onSetUpAgain: again,
                debugViewer: true)))));
    await tester.pumpAndSettle();
    return L.of(tester.element(find.byType(ServerUpdatesDialog)));
  }

  testWidgets(
      'a Cloudflare server behind the version this app carries is offered the '
      'app\'s own, even when it says it is up to date', (tester) async {
    answers = [answer(version: '1.1.3'), answer(version: '1.1.3')];
    var pressed = 0;
    final l =
        await openCf(tester, 'https://notes.eric.workers.dev', () => pressed++);
    expect(find.text(l.serverUpdatesUpToDate), findsNothing);
    expect(find.text(l.serverUpdatesReady(carried)), findsOneWidget);
    await tester
        .tap(find.widgetWithText(FilledButton, l.serverUpdateSignInButton));
    expect(pressed, 1);
  });

  testWidgets('the same version or a newer one is never offered the app\'s',
      (tester) async {
    for (final v in [carried, '99.0.0']) {
      answers = [answer(version: v), answer(version: v)];
      final l = await openCf(tester, 'https://notes.eric.workers.dev', () {});
      expect(find.widgetWithText(FilledButton, l.serverUpdateSignInButton),
          findsNothing,
          reason: v);
      expect(find.text(l.serverUpdatesUpToDate), findsOneWidget, reason: v);
    }
  });

  testWidgets(
      'a server that could not check is not called up to date, and says what '
      'it answered', (tester) async {
    Future<Map<String, dynamic>> failing(String m, String p,
        {Object? body}) async {
      if (m == 'POST') {
        throw ServerProblem('busy',
            status: 429,
            extra: {'retryAfter': 60, 'why': 'offline', 'error': 'busy'});
      }
      return answer(checkedAt: null);
    }

    final l = await openCf(tester, 'https://notes.school.example', () {},
        with_: failing);
    expect(find.text(l.serverUpdatesUpToDate), findsNothing);
    expect(find.text(l.serverUpdatesCheckFailed), findsOneWidget);
    // The technical line is there for support, one tap away, not in the way.
    expect(find.textContaining('status 429'), findsNothing);
    await tester.tap(find.text(l.commonDetails));
    await tester.pumpAndSettle();
    expect(find.textContaining('status 429'), findsOneWidget);
    expect(find.textContaining('offline'), findsOneWidget);
  });

  testWidgets(
      'a server that says it is Cloudflare is offered the app\'s version on any '
      'address, and one that says it has no viewer is offered to add it',
      (tester) async {
    Map<String, dynamic> mine() => {
          ...answer(version: '1.1.1'),
          'platform': 'cloudflare',
          'viewer': false,
        };
    answers = [mine(), mine()];
    final l = await openCf(tester, 'https://notes.school.example', () {});
    expect(find.widgetWithText(FilledButton, l.serverUpdateSignInButton),
        findsOneWidget);
    expect(find.text(l.serverNoViewer), findsOneWidget);
    // A Docker server is never offered Cloudflare.
    answers = [
      {...answer(version: '1.1.1'), 'platform': 'docker', 'viewer': true},
      {...answer(version: '1.1.1'), 'platform': 'docker', 'viewer': true},
    ];
    await openCf(tester, 'https://notes.school.example', () {});
    expect(find.widgetWithText(FilledButton, l.serverUpdateSignInButton),
        findsNothing);
  });
}
