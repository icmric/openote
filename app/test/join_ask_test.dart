// People asking to join a notebook this person shares, shown as a card
// (style guide §7k): which requests from the server become cards. A saved
// account in a temp folder only; no server is called.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

import 'package:openote/model/models.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_sharing.dart';

const _org = '0198f3c2-0000-7000-8000-00000000e001';
const _nb = '0198f3c2-0000-7000-8000-00000000b001';

void main() {
  late Directory ws;
  late ServerAccount account;

  setUp(() {
    ws = Directory.systemTemp.createTempSync('onote_join_ask_');
    final d = Directory(p.join(ws.path, 'servers', _org))
      ..createSync(recursive: true);
    File(p.join(d.path, 'account.json')).writeAsStringSync(jsonEncode({
      'origin': 'https://notes.example.workers.dev',
      'org': _org,
      'device': '0198f3c2-0000-7000-8000-00000000d001',
      'name': 'Eric',
      'state': 'approved',
      'kind': 'personal',
    }));
    account = ServerAccount.all(ws.path).single;
  });
  tearDown(() => ws.deleteSync(recursive: true));

  test('only a notebook request for a notebook this device has becomes a card',
      () {
    final recipes = NotebookRef(id: 'local-1', file: 'x', title: 'Recipes');
    final here = {'$_org/$_nb': recipes};
    final asks = joinAsksIn(account, {
      'items': [
        {
          'id': 'r1', 'scope': 'notebook', 'notebook': _nb, 'level': 'write',
          'name': 'Kim Ng', 'created': 1797000000000,
        },
        // Another notebook, not on this device: no name to show.
        {
          'id': 'r2', 'scope': 'notebook', 'notebook': 'other', 'level': 'read',
          'name': 'Jo', 'created': 1797000000000,
        },
        // A class's request is for the class tools, not this card.
        {'id': 'r3', 'scope': 'space', 'space': 's', 'name': 'Al'},
        'not a request',
      ],
    }, here);
    expect(asks, hasLength(1));
    final a = asks.single;
    expect(a.title, 'Recipes');
    expect(a.localId, 'local-1');
    expect(a.notebook, _nb);
    expect(a.request.name, 'Kim Ng');
    expect(a.request.level, 'write');
    expect(joinAsksIn(account, 'nonsense', here), isEmpty);
    expect(joinAsksIn(account, {'items': null}, here), isEmpty);
  });
}
