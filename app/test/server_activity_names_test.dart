// The Activity list says who an entry was about in a school of any size. The
// people list comes a hundred at a time, so the log itself has to say.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:openote/ui/server_activity_dialog.dart';

import 'support/app.dart';
import 'support/fake_server_account.dart';

class _Account extends FakeServerAccount {
  _Account(this._dir, {super.answers}) : super(kind: 'organisation');
  final Directory _dir;
  @override
  Directory get dir => _dir;
  @override
  String? get orgKey => null;
}

void main() {
  testWidgets('someone past the first hundred people is named', (t) async {
    final tmp = Directory.systemTemp.createTempSync('onote_activity_');
    addTearDown(() => tmp.deleteSync(recursive: true));
    final a = _Account(tmp, answers: {
      '/api/v1/org/audit?limit=100': {
        'items': [
          {
            'id': 7,
            'at': 1797000000000,
            'actor': 'p1',
            'actorName': 'Alex',
            'names': {'p2000': 'Zoe Zhang'},
            'action': 'person.suspend',
            'target': 'person:p2000',
            'detail': const <String, dynamic>{},
          }
        ],
      },
      '/api/v1/org/people': {
        'items': [
          for (var i = 0; i < 100; i++) {'id': 'p$i', 'name': 'Person $i'}
        ],
        'next': 'p99',
      },
    });
    await t.pumpWidget(testApp(Scaffold(body: ServerActivityDialog(a))));
    await t.pumpAndSettle();
    expect(find.textContaining('Zoe Zhang'), findsOneWidget);
    expect(a.calls, isNot(contains('GET /api/v1/org/people')));
  });
}
