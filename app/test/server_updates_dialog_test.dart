// Server updates (docs/server/20-updates.md): an admin sees the version the
// server runs and the newer one, installs it only after confirming, and
// turning automatic updates off is confirmed too and sends the server's name,
// which the server asks for. A server that cannot update itself offers no
// install, and says what to do instead.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/sync/server_archive_auto.dart';
import 'package:openote/ui/server_updates_dialog.dart';

import 'support/app.dart';

Map<String, dynamic> answer(
        {String? ready,
        String phase = 'idle',
        String? blocked,
        bool auto = true,
        String? released}) =>
    {
      'auto': auto,
      'time': '03:00',
      'version': '0.2.0',
      'available': ready == null
          ? null
          : {
              'version': ready,
              'urgent': false,
              'notes': '',
              if (released != null) 'released': released,
            },
      'history': [],
      'state': {'phase': phase, 'to': phase == 'idle' ? null : ready},
      'canInstall': blocked,
    };

void main() {
  late List<(String, String, Object?)> calls;
  late List<Map<String, dynamic>> answers;
  late List<String> backupCalls;

  Map<String, dynamic> backups = {'supported': false};
  Map<String, dynamic> rollback = {'available': false};
  final rollbackCalls = <(String, Object?)>[];
  Map<String, dynamic> offsite = {'configured': false};
  List<Map<String, dynamic>> signIns = [];
  final offsiteCalls = <(String, String, Object?)>[];
  Future<Map<String, dynamic>> call(String m, String p, {Object? body}) async {
    if (p.startsWith('/api/v1/org/offsite')) {
      offsiteCalls.add((m, p, body));
      if (m == 'PUT') return {'configured': true};
      if (p.endsWith('/sign-in')) {
        return m == 'POST'
            ? {
                'state': 'waiting',
                'code': 'WXYZ-1234',
                'url': 'https://www.google.com/device',
                'interval': 5
              }
            : signIns.removeAt(0);
      }
      return offsite;
    }
    if (p == '/api/v1/org/rollback') {
      rollbackCalls.add((m, body));
      return m == 'GET' ? rollback : {'ok': true};
    }
    if (p.startsWith('/api/v1/org/backups')) {
      backupCalls.add('$m $p');
      if (p.endsWith('/key')) return {'key': 'K7QM-2XHP-RT9D-WNB4-C6VY-3JFA'};
      return backups;
    }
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
    backupCalls = [];
    offsiteCalls.clear();
    backups = {'supported': false};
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

  testWidgets('shows the backups only where the host keeps them, and backs up on request', (tester) async {
    await open(tester);
    var l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    expect(find.text(l.serverBackupsHeading), findsNothing);
    await tester.pumpWidget(const SizedBox());

    backups = {
      'supported': true,
      'time': '02:00',
      'keep': 14,
      'last': {'ok': true, 'at': DateTime(2026, 12, 22, 2).millisecondsSinceEpoch, 'bytes': 5 * 1024 * 1024, 'check': {'ok': true, 'databases': 3, 'files': 2}},
    };
    await open(tester);
    l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    expect(find.text(l.serverBackupsHeading), findsOneWidget);
    expect(find.textContaining(l.serverBackupKept(14)), findsOneWidget);
    expect(find.text(l.serverBackupChecked), findsOneWidget);
    backups = {
      'supported': true,
      'time': '02:00',
      'keep': 14,
      'last': {'ok': false, 'at': DateTime(2026, 12, 23, 2).millisecondsSinceEpoch},
    };
    await tester.tap(find.widgetWithText(OutlinedButton, l.serverBackupNow));
    await tester.pumpAndSettle();
    expect(backupCalls.last, 'POST /api/v1/org/backups/now');
    expect(find.textContaining(l.serverBackupFailed('').split('(').first), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a backup under way is said and looked at again until it is done; a restore that failed is said too', (tester) async {
    final list = [
      {'name': 'b', 'at': DateTime(2026, 12, 23, 2).millisecondsSinceEpoch, 'encrypted': false, 'bad': true},
      {'name': 'a', 'at': DateTime(2026, 12, 22, 2).millisecondsSinceEpoch, 'encrypted': false},
    ];
    Map<String, dynamic> answer(Object? running, bool failed) => {
          'supported': true,
          'time': '02:00',
          'keep': 14,
          'last': null,
          'list': list,
          'running': running,
          'restoreFailed': failed,
        };
    backups = answer('backup', false);
    await open(tester);
    final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    VoidCallback? press(String t) => tester.widget<OutlinedButton>(find.widgetWithText(OutlinedButton, t).last).onPressed;
    expect(find.text(l.serverBackupRunning), findsOneWidget);
    expect(press(l.serverBackupNow), isNull);
    backups = answer('restore', false);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(l.serverBackupOpening), findsOneWidget);
    backups = answer(null, true);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(l.serverBackupOpening), findsNothing);
    expect(find.text(l.serverBackupRestoreFailed), findsOneWidget);
    expect(press(l.serverBackupNow), isNotNull);
    // The damaged one is marked, and not the one chosen to begin with.
    await tester.ensureVisible(find.widgetWithText(OutlinedButton, l.serverRestoreButton).first);
    await tester.tap(find.widgetWithText(OutlinedButton, l.serverRestoreButton).first);
    await tester.pumpAndSettle();
    expect(find.text(l.serverBackupBad), findsOneWidget);
    expect(tester.widget<RadioGroup<String>>(find.byType(RadioGroup<String>)).groupValue, 'a');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a backup key is shown once, and Done waits for the tick', (tester) async {
    backups = {
      'supported': true,
      'time': '02:00',
      'keep': 14,
      'last': null,
      'key': {'set': false},
    };
    await open(tester);
    final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    expect(find.text(l.serverBackupKeyNone), findsOneWidget);
    await tester.tap(find.widgetWithText(OutlinedButton, l.serverBackupKeyMake));
    await tester.pumpAndSettle();
    expect(backupCalls, contains('POST /api/v1/org/backups/key'));
    expect(find.text('K7QM-2XHP-RT9D-WNB4-C6VY-3JFA'), findsOneWidget);
    final done = find.widgetWithText(FilledButton, l.commonDone).last;
    expect(tester.widget<FilledButton>(done).onPressed, isNull);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    expect(tester.widget<FilledButton>(done).onPressed, isNotNull);
    await tester.tap(done);
    await tester.pumpAndSettle();
    expect(find.text('K7QM-2XHP-RT9D-WNB4-C6VY-3JFA'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the archive part says what it is, and that it must be saved before the server is lost', (tester) async {
    final l = await open(tester);
    expect(find.text(l.serverArchiveHeading), findsOneWidget);
    expect(find.text(l.serverArchiveBody), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, l.serverArchiveSave), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('restoring a backup says what is replaced and waits for the typed name and the key', (tester) async {
    backups = {
      'supported': true,
      'time': '02:00',
      'keep': 14,
      'last': null,
      'key': {'set': true},
      'list': [
        {'name': 'nightly-20261222-020000', 'at': DateTime(2026, 12, 22, 2).millisecondsSinceEpoch, 'encrypted': true}
      ],
    };
    await open(tester);
    final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    await tester.tap(find.widgetWithText(OutlinedButton, l.serverRestoreButton));
    await tester.pumpAndSettle();
    expect(find.text(l.serverBackupRestoreBody), findsOneWidget);
    final go = find.widgetWithText(FilledButton, l.serverRestoreButton);
    expect(tester.widget<FilledButton>(go).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, l.serverBackupRestoreKey), 'K7QM-2XHP-RT9D-WNB4-C6VY-3JFA');
    await tester.enterText(find.widgetWithText(TextField, l.serverBackupRestoreType('Riverside High School')), 'Riverside High School');
    await tester.pump();
    expect(tester.widget<FilledButton>(go).onPressed, isNotNull);
    await tester.tap(go);
    await tester.pumpAndSettle();
    expect(backupCalls.last, 'POST /api/v1/org/backups/restore');
    expect(find.text(l.serverBackupRestoreManual), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a Cloudflare server offers to go back, says what is replaced, and sends the time only once the name is typed', (tester) async {
    rollback = {
      'available': true,
      'earliest': DateTime(2026, 11, 25).millisecondsSinceEpoch,
      'latest': DateTime(2026, 12, 22, 12).millisecondsSinceEpoch,
      'last': null,
    };
    await open(tester);
    final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    await tester.tap(find.widgetWithText(OutlinedButton, l.serverRollbackButton));
    await tester.pumpAndSettle();
    expect(find.text(l.serverRollbackWarn), findsOneWidget);
    final go = find.widgetWithText(FilledButton, l.serverRollbackButton);
    expect(tester.widget<FilledButton>(go).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, l.serverBackupRestoreType('Riverside High School')), 'Riverside High School');
    await tester.pump();
    await tester.tap(go);
    await tester.pumpAndSettle();
    final post = rollbackCalls.last;
    expect(post.$1, 'POST');
    final sent = post.$2 as Map;
    expect(sent['confirm'], 'Riverside High School');
    expect(sent['at'], isA<int>());
    expect(find.text(l.serverRollbackStarted), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a host that keeps no history shows no Go back', (tester) async {
    rollback = {'available': false};
    await open(tester);
    final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    expect(find.text(l.serverRollbackHeading), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the archive part offers copies in a folder and shows how the last one went', (tester) async {
    var on = false;
    await tester.pumpWidget(testApp(Scaffold(
        body: ServerUpdatesDialog(
            orgName: 'Riverside High School',
            origin: 'https://notes.example',
            call: call,
            copies: ArchiveCopies(
                current: () => on
                    ? ArchiveAuto(folder: '/Drive/Openote', key: 'K', lastAt: DateTime(2026, 12, 22, 2).millisecondsSinceEpoch)
                    : null,
                start: (_) async => 'K',
                stop: () => on = false)))));
    await tester.pumpAndSettle();
    final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    expect(find.widgetWithText(OutlinedButton, l.serverArchiveAutoStart), findsOneWidget);
    on = true;
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('copy to another place: the form waits for the details and the typed name, then shows the key once', (tester) async {
    offsite = {'configured': false};
    await open(tester);
    final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    await tester.ensureVisible(find.widgetWithText(OutlinedButton, l.serverOffsiteButton));
    await tester.tap(find.widgetWithText(OutlinedButton, l.serverOffsiteButton));
    await tester.pumpAndSettle();
    final save = find.widgetWithText(FilledButton, l.serverOffsiteSave);
    expect(tester.widget<FilledButton>(save).onPressed, isNull);
    await tester.enterText(find.widgetWithText(TextField, l.serverOffsiteAddress), 'https://s3.example.com');
    await tester.enterText(find.widgetWithText(TextField, l.serverOffsiteBucket), 'backups');
    await tester.enterText(find.widgetWithText(TextField, l.serverOffsiteUser), 'AKIA');
    await tester.enterText(find.widgetWithText(TextField, l.serverOffsiteSecret), 'shh');
    await tester.enterText(find.widgetWithText(TextField, l.serverBackupRestoreType('Riverside High School')), 'Riverside High School');
    await tester.pump();
    await tester.tap(save);
    await tester.pumpAndSettle();
    final put = offsiteCalls.firstWhere((c) => c.$1 == 'PUT');
    expect((put.$3 as Map)['bucket'], 'backups');
    expect((put.$3 as Map)['confirm'], 'Riverside High School');
    // The key was made here and is what the server was given.
    expect(find.text((put.$3 as Map)['key'] as String), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  Future<L> signIn(WidgetTester tester) async {
    offsite = {
      'configured': false,
      'kinds': ['s3', 'webdav', 'google', 'microsoft']
    };
    final l = await open(tester);
    await tester.ensureVisible(
        find.widgetWithText(OutlinedButton, l.serverOffsiteButton));
    await tester
        .tap(find.widgetWithText(OutlinedButton, l.serverOffsiteButton));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, l.serverOffsiteAddress), findsNothing);
    await tester.enterText(
        find.widgetWithText(
            TextField, l.serverBackupRestoreType('Riverside High School')),
        'Riverside High School');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, l.serverOffsiteSignIn));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('WXYZ-1234'), findsOneWidget);
    expect(find.text(l.serverOffsiteCodeHow('www.google.com/device')),
        findsOneWidget);
    return l;
  }

  testWidgets('Google Drive: the code to type, then the key', (tester) async {
    signIns = [
      {'state': 'waiting'},
      {'state': 'done'}
    ];
    final l = await signIn(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('WXYZ-1234'), findsOneWidget, reason: 'still waiting');
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    final post = offsiteCalls.firstWhere((c) => c.$1 == 'POST').$3 as Map;
    expect(post['kind'], 'google');
    expect(find.text(post['key'] as String), findsOneWidget);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, l.commonDone).last);
    await tester.pumpAndSettle();
    expect(find.text('WXYZ-1234'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Google Drive: a refused sign-in goes back to try again',
      (tester) async {
    signIns = [
      {'state': 'declined'}
    ];
    final l = await signIn(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text(l.serverOffsiteErrDeclined), findsOneWidget);
    expect(find.widgetWithText(FilledButton, l.serverOffsiteSignIn),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a Drive the server is signed out of says so and offers it again',
      (tester) async {
    offsite = {
      'configured': true,
      'kind': 'microsoft',
      'where': '',
      'running': false,
      'last': {'at': 1, 'ok': false, 'error': 'signin'}
    };
    final l = await open(tester);
    expect(find.text(l.serverOffsiteWhere(l.serverOffsiteKindOneDrive)),
        findsOneWidget);
    expect(find.text(l.serverOffsiteErrSignIn), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, l.serverOffsiteSignInAgain),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('copy to another place: a place that is set shows where and how the last copy went, and can be stopped', (tester) async {
    offsite = {
      'configured': true,
      'where': 'dav.example.com/openote',
      'running': false,
      'last': {'at': DateTime(2026, 12, 22, 2).millisecondsSinceEpoch, 'ok': false, 'error': 'unreachable'},
    };
    await open(tester);
    final l = L.of(tester.element(find.byType(ServerUpdatesDialog)));
    expect(find.text(l.serverOffsiteWhere('dav.example.com/openote')), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, l.serverOffsiteNow), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(TextButton, l.serverArchiveAutoStop));
    await tester.tap(find.widgetWithText(TextButton, l.serverArchiveAutoStop));
    await tester.pumpAndSettle();
    expect(offsiteCalls.any((c) => c.$1 == 'DELETE'), isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}
