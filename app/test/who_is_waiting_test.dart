// How an open app finds out that someone is waiting to be let in: it looks at
// one small mark every two minutes, and asks for the lists only when the mark
// says something changed.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';

import 'support/fake_server_account.dart';
import 'support/sqlite.dart';

const _limits = 'GET /api/v1/org/limits';
const _requests = 'GET /api/v1/org/requests';

void main() {
  setUpAll(initSqliteForTests);

  late Directory tmp;
  late AppState app;
  setUp(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    tmp = Directory.systemTemp.createTempSync('onote_who_waits_');
    app = AppState(await Repository.openAt(tmp));
  });
  tearDown(() {
    app.dispose();
    try {
      tmp.deleteSync(recursive: true);
    } on FileSystemException {
      /* the workspace may still be letting go on Windows */
    }
  });

  /// A server this person runs, with a block on it to show.
  FakeServerAccount add() {
    final a = FakeServerAccount(answers: {
      '/api/v1/org/requests': {'items': const []},
      '/api/v1/org/limits': {
        'blocks': [
          {
            'what': 'codes',
            'network': '203.0.113.9',
            'tries': 10,
            'until': 1797003600000,
            'at': 1797000000000,
            'here': false,
            'active': true,
          }
        ],
        'open': const [],
      },
    });
    app.debugServer(a);
    return a;
  }

  List<String> asked(FakeServerAccount a) =>
      [for (final c in a.calls) if (c == _limits || c == _requests) c];

  test('with nothing waiting the lists are never asked for', () async {
    final a = add()..mark = '';
    for (var i = 0; i < 5; i++) {
      await app.refreshJoinAsks();
    }
    expect(asked(a), isEmpty);
    expect(app.blockAlerts, isEmpty);
  });

  test('the lists are asked for once each time the mark changes', () async {
    final a = add()..mark = 'one';
    for (var i = 0; i < 3; i++) {
      await app.refreshJoinAsks();
      expect(app.blockAlerts, hasLength(1), reason: 'the card stays');
    }
    expect(asked(a), [_limits, _requests]);
    a.mark = 'two';
    await app.refreshJoinAsks();
    await app.refreshJoinAsks();
    expect(asked(a), hasLength(4));
    a.mark = '';
    await app.refreshJoinAsks();
    expect(app.blockAlerts, isEmpty);
    a.mark = 'two';
    await app.refreshJoinAsks();
    expect(app.blockAlerts, hasLength(1));
  });

  test('a server from before the mark is asked for its lists every time',
      () async {
    final a = add();
    await app.refreshJoinAsks();
    await app.refreshJoinAsks();
    expect(asked(a), hasLength(4));
    expect(app.blockAlerts, hasLength(1));
  });
}
