// The join code box in Join with a code (style guide §7j): capitals by
// themselves, the hyphen added after the fourth character, no marks let in,
// and Next stays off until the code is whole and in the 4-4 form. A code
// missing or adding a character is never sent, so nobody is told a right
// code is wrong because of how it was typed.

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/ui/join_server_dialog.dart';
import 'package:openote/ui/server_notebooks.dart';
import 'package:openote/sync/device_code.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_client.dart' show ServerProblem;

import 'support/app.dart';
import 'support/sqlite.dart';

/// Types [text] one character at a time through the formatter, as a
/// keyboard would, and returns what the box shows.
TextEditingValue typeInto(String text, [TextEditingValue? start]) {
  const f = JoinCodeFormatter();
  var v = start ?? TextEditingValue.empty;
  for (final ch in text.split('')) {
    final at = v.selection.isValid ? v.selection.extentOffset : v.text.length;
    final next = v.text.replaceRange(at, at, ch);
    v = f.formatEditUpdate(
        v,
        TextEditingValue(
            text: next, selection: TextSelection.collapsed(offset: at + 1)));
  }
  return v;
}

/// One backspace at the cursor.
TextEditingValue backspace(TextEditingValue v) {
  final at = v.selection.extentOffset;
  if (at == 0) return v;
  return const JoinCodeFormatter().formatEditUpdate(
      v,
      TextEditingValue(
          text: v.text.replaceRange(at - 1, at, ''),
          selection: TextSelection.collapsed(offset: at - 1)));
}

void main() {
  group('as it is typed', () {
    test('capitals by themselves, and the spacing added', () {
      expect(typeInto('7hm').text, '7HM');
      expect(typeInto('7hmv').text, '7HM-V');
      expect(typeInto('7hmv').selection.extentOffset, 5);
      expect(typeInto('k7q4xh9tp').text, 'K7Q-4XH-9TP');
      expect(typeInto('k7q-4xh-9tp').text, 'K7Q-4XH-9TP');
      expect(typeInto('k7q-4xh-9tp').selection.extentOffset, 11);
      expect(typeInto('4829').text, '482 9');
      expect(typeInto('482916').text, '482 916');
      expect(typeInto('482 916').text, '482 916');
      expect(typeInto('4829167').text, '482 9167');
      // An older code has its dash after the fourth, and only typed.
      expect(typeInto('7hmv-').text, '7HMV-');
      expect(typeInto('7hmv-q2kd').text, '7HMV-Q2KD');
      expect(typeInto('4829-qktm').text, '4829-QKTM');
      expect(typeInto('7hmvq2kd').text, '7HM-VQ2-KD');
    });

    test('spaces and other marks are not let in', () {
      expect(typeInto('7h m!v@q#2 k.d').text, '7HMV-Q2KD');
      expect(typeInto('é7HMV').text, '7HM-V');
    });

    test('backspace takes the last character, or a typed dash, away', () {
      var v = typeInto('7hmv');
      v = backspace(v);
      expect(v.text, '7HM');
      v = typeInto('v-', v);
      expect(v.text, '7HMV-');
      v = backspace(v);
      expect(v.text, '7HM-V');
    });

    test('the dash of an older code can be added at the end', () {
      var v = typeInto('7hmvq2kd');
      expect(joinCodeProblem(v.text), JoinCodeProblem.short);
      expect(joinCodeReady(v.text), isFalse);
      v = typeInto('-',
          v.copyWith(selection: const TextSelection.collapsed(offset: 5)));
      expect(v.text, '7HMV-Q2KD');
      expect(joinCodeReady(v.text), isTrue);
    });

    test('however a device\'s code is typed over, no part of it is ready', () {
      // Eight letters of it would go to the server, which may see three.
      final r = Random(11);
      const f = JoinCodeFormatter();
      for (var i = 0; i < 4000; i++) {
        final code = DeviceCode9.make(r);
        var v = i.isEven
            ? typeInto(code.shown.replaceAll('-', '').substring(0, r.nextInt(10)))
            : f.formatEditUpdate(TextEditingValue.empty,
                TextEditingValue(text: code.shown.substring(r.nextInt(4), 7 + r.nextInt(5))));
        for (var step = 0; step < 12; step++) {
          final from = r.nextInt(v.text.length + 1);
          final to = r.nextInt(3) == 0
              ? from
              : (from + r.nextInt(4)).clamp(0, v.text.length);
          final put = r.nextInt(2) == 0
              ? ''
              : code.shown.replaceAll('-', '')[r.nextInt(9)];
          v = f.formatEditUpdate(
              v,
              TextEditingValue(
                  text: v.text.replaceRange(from, to, put),
                  selection:
                      TextSelection.collapsed(offset: from + put.length)));
          if (joinCodeReady(v.text) && DeviceCode9.parse(v.text) == null) {
            expect(v.text, matches(RegExp(r'^[\d ]+$')));
          }
        }
      }
    });

    test('an older code pasted in any form comes out in the 4-4 form', () {
      const f = JoinCodeFormatter();
      for (final pasted in [
        '7HMV Q2KD',
        ' 7hmv-q2kd ',
        '7HMV–Q2KD'
      ]) {
        final v = f.formatEditUpdate(
            TextEditingValue.empty,
            TextEditingValue(
                text: pasted,
                selection: TextSelection.collapsed(offset: pasted.length)));
        expect(v.text, '7HMV-Q2KD', reason: pasted);
      }
    });

    test('a whole copied invite is left for the paste handler to split', () {
      const invite = 'Join “Notes” in Openote. Server address: '
          'https://notes.example.workers.dev Join code: 7HMV-Q2KD';
      final v = const JoinCodeFormatter().formatEditUpdate(
          TextEditingValue.empty, const TextEditingValue(text: invite));
      expect(v.text, invite);
    });

    test('extra characters and letters no code uses are kept, so they show',
        () {
      expect(typeInto('7hmvq2kdxa').text, '7HM-VQ2-KDXA');
      expect(typeInto('7hmv-q2ko').text, '7HMV-Q2KO');
    });

    test('editing in the middle keeps the cursor where it was', () {
      final v = const JoinCodeFormatter().formatEditUpdate(
          const TextEditingValue(
              text: '7HMV-Q2KD', selection: TextSelection.collapsed(offset: 2)),
          const TextEditingValue(
              text: '7HxMV-Q2KD',
              selection: TextSelection.collapsed(offset: 3)));
      expect(v.text, '7HX-MVQ-2KD');
      expect(v.selection.extentOffset, 4); // past the dash, to type on
    });
  });

  group('ready, and what is wrong', () {
    test('only a whole 4-4 code with letters and numbers codes use is ready',
        () {
      expect(joinCodeReady('7HMV-Q2KD'), isTrue);
      expect(joinCodeReady('482 916'), isTrue);
      expect(joinCodeReady('482916'), isFalse); // the box always adds the space
      expect(joinCodeReady('482 91'), isFalse);
      expect(joinCodeReady('482 9167'), isTrue);
      expect(joinCodeReady('482 9166'), isFalse);
      expect(joinCodeProblem('482 9167'), isNull);
      expect(joinCodeProblem('482 9166'), JoinCodeProblem.mistyped);
      expect(joinCodeProblem('482 91670'), JoinCodeProblem.tooLong);
      for (final notYet in [
        '',
        '7HMV',
        '7HMV-',
        '7HMV-Q2K',
        '7HMV-Q2KDX',
        '7HMVQ2KD', // no hyphen: the box always adds it
        '7HMV-Q2KO', // O is never in a code
        '7HMV-Q2K1',
        '7HMV-Q2KL',
        '7HMV-Q2KI',
        '7HMV-Q2K0',
        '7HMV-Q2K!',
        '7hmv-q2kd', // the box makes capitals before this is asked
      ]) {
        expect(joinCodeReady(notYet), isFalse, reason: notYet);
      }
    });

    test('a letter no code uses, or too many, is named; a short code is not',
        () {
      expect(joinCodeProblem(''), isNull);
      expect(joinCodeProblem('7HMV-'), isNull);
      expect(joinCodeProblem('7HMV-Q2KD'), isNull);
      expect(joinCodeProblem('7HMV-Q'), isNull);
      expect(joinCodeProblem('7HMO'), JoinCodeProblem.badLetters);
      expect(joinCodeProblem('7HMV-Q2K0'), JoinCodeProblem.badLetters);
      expect(joinCodeProblem('7HMV-Q2KDXA'), JoinCodeProblem.tooLong);
      expect(joinCodeProblem('7HM-VQ2-KDX'), JoinCodeProblem.mistyped);
      expect(joinCodeProblem('401 106'), isNull); // 0 and 1 are fine in digits
    });

    test('both messages are in every language', () async {
      for (final locale in kOnoteLocales) {
        final l = await L.delegate.load(locale);
        expect(l.serverCodeBadLetters, isNotEmpty, reason: '$locale');
        expect(l.serverCodeTooLong, isNotEmpty, reason: '$locale');
        if (locale.languageCode != 'en') {
          final en = await L.delegate.load(const Locale('en'));
          expect(l.serverCodeBadLetters, isNot(en.serverCodeBadLetters),
              reason: '$locale');
          expect(l.serverCodeTooLong, isNot(en.serverCodeTooLong),
              reason: '$locale');
        }
      }
    });
  });

  group('in the dialog', () {
    var haveSqlite = false;
    setUpAll(() => haveSqlite = initSqliteForTests());

    Future<AppState> newApp(WidgetTester tester,
        {AppState Function(Repository) make = AppState.new}) async {
      late AppState app;
      late Repository repo;
      final tmp = Directory.systemTemp.createTempSync('onote_join_code_');
      addTearDown(() {
        repo.dispose();
        try {
          tmp.deleteSync(recursive: true);
        } catch (_) {}
      });
      await tester.runAsync(() async {
        repo = await Repository.openAt(tmp);
        final nb = await repo.createNotebook('Join');
        app = make(repo)..notebookId = nb.id;
        app.reloadNodes();
        await app.selectPage(
            app.nodes.where((n) => n.kind == NodeKind.page).first.id);
      });
      return app;
    }

    testWidgets('Next stays off until the code is whole and valid',
        (tester) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await newApp(tester);
      await tester
          .pumpWidget(testApp(Scaffold(body: JoinServerDialog(app: app))));
      await tester.pumpAndSettle();

      final l = L.of(tester.element(find.byType(JoinServerDialog)));
      FilledButton next() => tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, l.commonNext));
      final fields = find.byKey(const ValueKey('join-address'));
      final code = find.byKey(const ValueKey('join-code'));

      await tester.enterText(fields, 'https://notes.example');
      await tester.pump();
      expect(next().onPressed, isNull, reason: 'no code yet');

      await tester.enterText(code, '7hmv');
      await tester.pump();
      expect(find.text('7HM-V'), findsOneWidget);
      expect(next().onPressed, isNull, reason: 'half a code');

      await tester.enterText(code, '7hmvq2kd');
      await tester.pump();
      expect(find.text(l.serverCodeShort), findsOneWidget);
      expect(next().onPressed, isNull, reason: 'part of a device code?');

      await tester.enterText(code, '');
      await tester.enterText(code, '7hmv-q2kd');
      await tester.pump();
      expect(find.text('7HMV-Q2KD'), findsOneWidget);
      expect(next().onPressed, isNotNull, reason: 'a whole code');

      await tester.enterText(code, '7hmvq2kdxa');
      await tester.pump();
      expect(next().onPressed, isNull, reason: 'one too many');
      expect(find.text(l.serverCodeTooLong), findsOneWidget);

      await tester.enterText(code, '7hmvq2ko');
      await tester.pump();
      expect(next().onPressed, isNull, reason: 'O is never in a code');
      expect(find.text(l.serverCodeBadLetters), findsOneWidget);

      await tester.enterText(code, '');
      await tester.enterText(code, '7hmv q2kd ');
      await tester.pump();
      expect(find.text('7HMV-Q2KD'), findsOneWidget,
          reason: 'the space and the mark are not let in');
      expect(next().onPressed, isNotNull);
    });

    testWidgets(
        'a code goes only to the server chosen for it, and not before the '
        'last digit', (tester) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await newApp(tester, make: _AskedApp.new) as _AskedApp;
      for (final (org, name) in [('org-a', 'Home'), ('org-b', 'School')]) {
        File('${app.workspacePath}/servers/$org/account.json')
          ..createSync(recursive: true)
          ..writeAsStringSync(jsonEncode({
            'origin': 'https://$org.example',
            'org': org,
            'orgName': name,
            'kind': 'personal',
            'device': 'd',
            'name': 'Eric',
            'state': 'declined',
          }));
      }
      await tester.pumpWidget(testApp(Scaffold(
          body: JoinServerDialog(app: app, debugProvider: 'google'))));
      await tester.pumpAndSettle();
      final l = L.of(tester.element(find.byType(JoinServerDialog)));
      FilledButton next() => tester.widget<FilledButton>(
          find.widgetWithText(FilledButton, l.commonNext));
      final code = find.byKey(const ValueKey('join-code'));
      final address = find.byKey(const ValueKey('join-address'));
      const good = '4829167';

      expect(address, findsNothing);
      expect(code, findsNothing, reason: 'the server is chosen first');
      expect(next().onPressed, isNull);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(code).focusNode!.hasFocus, isTrue);
      await tester.enterText(code, '482 91');
      await tester.tap(find.text('School'));
      await tester.pumpAndSettle();
      expect(find.byType(ServerNotebookList), findsNothing,
          reason: 'not signed in there');
      expect(app.asked, isEmpty, reason: 'a wrong tap sends nothing');
      await tester.enterText(code, '482916');
      await tester.pumpAndSettle();
      expect(app.asked, isEmpty, reason: 'one digit to come');
      await tester.enterText(code, good);
      await tester.pumpAndSettle();
      expect(app.asked, ['https://org-b.example']);

      await tester.tap(find.text(l.serverOtherServer));
      await tester.pumpAndSettle();
      expect(next().onPressed, isNull, reason: 'no address yet');
      expect(tester.widget<TextField>(address).focusNode!.hasFocus, isTrue);
      await tester.enterText(address, 'new.example');
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(l.commonNext));
      if (app.asked.length == 1) {
        await tester.tap(find.text(l.commonNext));
        await tester.pumpAndSettle();
      }
      expect(app.asked.last, 'new.example');
      expect(app.asked, isNot(contains('https://org-a.example')));
    });

    testWidgets(
        'a server this device is on also lists its notebooks, got with one '
        'press and no code', (tester) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await newApp(tester, make: _AskedApp.new) as _AskedApp;
      File('${app.workspacePath}/servers/org-a/account.json')
        ..createSync(recursive: true)
        ..writeAsStringSync(jsonEncode({
          'origin': 'https://org-a.example',
          'org': 'org-a',
          'orgName': 'Home',
          'kind': 'personal',
          'device': 'd',
          'name': 'Eric',
          'state': 'approved',
        }));
      await tester.pumpWidget(testApp(Scaffold(
          body: JoinServerDialog(
              app: app,
              debugProvider: 'google',
              debugNotebooks: const (
            mine: [
              ServerNotebook(
                  id: 'h', title: 'Recipes', level: 'manage', here: true),
              ServerNotebook(id: 'a', title: 'Holidays', level: 'write'),
            ],
            toJoin: [
              ServerNotebook(id: 'j', title: 'Book club', joinLevel: 'read')
            ]
          )))));
      await tester.pumpAndSettle();
      final l = L.of(tester.element(find.byType(JoinServerDialog)));
      expect(find.text('Holidays'), findsNothing);

      await tester.tap(find.text('Home'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('join-code')), findsOneWidget);
      double y(String t) => tester.getTopLeft(find.text(t)).dy;
      expect(y('Holidays') < y('Book club'), isTrue);
      expect(y('Book club') < y('Recipes'), isTrue, reason: 'here already');
      expect(find.text(l.serverAsk), findsOneWidget);
      expect(find.text(l.serverSignInGoogle), findsNothing,
          reason: 'signed in already');

      expect(find.text(l.commonCancel), findsOneWidget);
      await tester.ensureVisible(find.text(l.serverAddToDevice));
      await tester.tap(find.text(l.serverAddToDevice));
      await tester.pumpAndSettle();
      expect(app.added, ['a']);
      expect(app.asked, isEmpty, reason: 'no code was sent');
      expect(find.text(l.commonClose), findsOneWidget);

      // The app asks an approved server who is waiting, until it is closed.
      await tester.pumpWidget(const SizedBox());
      app.dispose();
      await tester.pumpAndSettle(const Duration(seconds: 5));
    });

    testWidgets(
        'a share code says how to add your own device instead; a device '
        'code does not', (tester) async {
      if (!haveSqlite) return markTestSkipped('sqlite unavailable');
      final app = await newApp(tester);
      ServerLookup lookup(String scope) =>
          ServerLookup.fromAnswer('https://notes.example', {
            'scope': scope,
            'org': 'Home',
            'open': true,
            'mode': scope == 'notebook' ? 'approve' : 'open',
            if (scope == 'notebook') 'level': 'read',
            if (scope == 'notebook')
              'notebook': {'title': 'Uni notes', 'owner': 'Eric'},
            if (scope == 'device') 'as': 'Eric',
          });
      await tester.pumpWidget(testApp(Scaffold(
          body: JoinServerDialog(app: app, debugFound: lookup('notebook')))));
      await tester.pumpAndSettle();
      final l = L.of(tester.element(find.byType(JoinServerDialog)));
      expect(find.text(l.serverOwnNotebookHint), findsOneWidget);

      await tester.pumpWidget(testApp(Scaffold(
          key: UniqueKey(),
          body: JoinServerDialog(app: app, debugFound: lookup('device')))));
      await tester.pumpAndSettle();
      expect(find.text(l.serverOwnNotebookHint), findsNothing);
    });
  });
}

/// Notes which server each code is sent to, and knows none of them.
class _AskedApp extends AppState {
  _AskedApp(super.repo);
  final asked = <String>[];
  final added = <String>[];

  @override
  Future<bool> addServerNotebook(ServerAccount account, String serverId) async {
    added.add(serverId);
    return true;
  }

  @override
  Future<void> refreshJoinAsks() async {}

  @override
  Future<ServerLookup> lookupServerCode(String address, String code,
      {String? token}) async {
    asked.add(address);
    throw ServerProblem('not_found');
  }
}
