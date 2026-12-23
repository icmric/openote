// Email alerts (docs/server/25): a known mailbox is asked only for its
// address and an app password; any other for its server too, never guessed;
// the kept password is not asked again for the same mailbox and always is for
// another; and what the server refuses is said in words.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/l10n/l10n.dart';
import 'package:openote/sync/server_client.dart' show ServerProblem;
import 'package:openote/ui/server_mail_dialog.dart';

import 'support/app.dart';

void main() {
  late List<(String, String, Object?)> calls;
  Map<String, dynamic> now = {'configured': false};
  ServerProblem? refuse;

  setUp(() {
    calls = [];
    now = {'configured': false};
    refuse = null;
  });

  Future<Map<String, dynamic>> call(String m, String p, {Object? body}) async {
    calls.add((m, p, body));
    if (m != 'GET' && refuse != null) throw refuse!;
    return now;
  }

  Future<L> open(WidgetTester t) async {
    await t.pumpWidget(testApp(Scaffold(body: ServerMailDialog(call))));
    await t.pumpAndSettle();
    return L.of(t.element(find.byType(ServerMailDialog)));
  }

  Finder field(String label) => find.widgetWithText(TextField, label);
  bool canSave(WidgetTester t) =>
      t.widget<FilledButton>(find.byType(FilledButton)).onPressed != null;

  test('knows the usual mailboxes and guesses at no other', () {
    expect(mailServerFor('Me@Gmail.com '), 'smtp.gmail.com:465');
    expect(mailServerFor('me@icloud.com'), 'smtp.mail.me.com:587');
    expect(mailServerFor('it@school.example'), isNull);
    expect(mailServerFor('me@notgmail.com'), isNull);
    expect(parseMailServer(' smtp.a.example '), (host: 'smtp.a.example', port: 465));
    expect(parseMailServer('smtp.a.example:587'), (host: 'smtp.a.example', port: 587));
    for (final bad in ['', 'https://a.example', 'a.example/x', 'a:b', 'a b']) {
      expect(parseMailServer(bad), isNull, reason: bad);
    }
  });

  testWidgets('a known mailbox: an address and an app password are enough',
      (t) async {
    final l = await open(t);
    expect(canSave(t), isFalse);
    await t.enterText(field(l.serverMailAddress), 'me@gmail.com');
    await t.pump();
    expect(field(l.serverMailServer), findsNothing);
    expect(find.text(l.serverMailPasswordHint), findsOneWidget);
    await t.enterText(field(l.serverMailPassword), 'abcd efgh ijkl mnop');
    await t.pump();
    await t.tap(find.text(l.serverOffsiteSave));
    await t.pumpAndSettle();
    expect(calls.last.$1, 'PUT');
    expect(calls.last.$3, {
      'address': 'me@gmail.com',
      'host': 'smtp.gmail.com',
      'port': 465,
      'user': 'me@gmail.com',
      'secret': 'abcdefghijklmnop',
      'to': ['me@gmail.com'],
      'lang': 'en',
    });
  });

  testWidgets('any other mailbox is asked for its server; several recipients',
      (t) async {
    final l = await open(t);
    await t.enterText(field(l.serverMailAddress), 'it@school.example');
    await t.pump();
    await t.enterText(field(l.serverMailPassword), 'a b');
    await t.pump();
    expect(canSave(t), isFalse);
    await t.enterText(field(l.serverMailServer), 'smtp.school.example:587');
    await t.enterText(field(l.serverMailTo), 'a@school.example, b@school.example');
    await t.pump();
    await t.tap(find.text(l.serverOffsiteSave));
    await t.pumpAndSettle();
    expect(calls.last.$3, containsPair('host', 'smtp.school.example'));
    expect(calls.last.$3, containsPair('port', 587));
    expect(calls.last.$3, containsPair('secret', 'a b')); // sent as typed
    expect(calls.last.$3, containsPair('to', ['a@school.example', 'b@school.example']));
  });

  testWidgets('says what the mail server refused, and stays open', (t) async {
    final l = await open(t);
    await t.enterText(field(l.serverMailAddress), 'me@gmail.com');
    await t.enterText(field(l.serverMailPassword), 'x');
    await t.pump();
    for (final (why, text) in [
      ('refused', l.serverMailErrRefused),
      ('unreachable', l.serverMailErrReach),
      ('insecure', l.serverMailErrInsecure),
      ('recipient', l.serverMailErrTo),
    ]) {
      refuse = ServerProblem('bad_request', status: 400, extra: {'why': why});
      await t.tap(find.text(l.serverOffsiteSave));
      await t.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
    }
  });

  testWidgets('already on: shows a failure, keeps the password for the same '
      'mailbox only, and turns off', (t) async {
    now = {
      'configured': true, 'address': 'it@school.example',
      'host': 'smtp.school.example', 'port': 587, 'user': 'it',
      'to': ['a@school.example'],
      'last': {'at': 1797000000000, 'ok': false, 'error': 'refused'},
    };
    final l = await open(t);
    expect(find.textContaining('could not be sent'), findsOneWidget);
    expect(find.text(l.serverMailPasswordKept), findsOneWidget);
    expect(canSave(t), isTrue);
    await t.enterText(field(l.serverMailServer), 'smtp.other.example:587');
    await t.pump();
    expect(canSave(t), isFalse); // another server: the password is typed again
    await t.tap(find.text(l.serverMailOff));
    await t.pumpAndSettle();
    expect('${calls.last.$1} ${calls.last.$2}', 'DELETE /api/v1/org/mail');
  });
}
