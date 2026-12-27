@Timeout(Duration(minutes: 12))
library;

// The web viewer against a REAL Openote Server on this machine (docs/server/27).
// Skipped unless a fresh local server is given, like server_e2e_test.dart:
//
//   OPENOTE_ADDRESS=http://127.0.0.1:8791 OPENOTE_PORT=8791 OPENOTE_DATA=<empty temp folder> \
//     OPENOTE_PROCESSES=1 OPENOTE_SELF_UPDATE=off OPENOTE_WEB=<the built viewer> \
//     node server/packages/host-node/dist/openote-server.mjs
//   ONOTE_TEST_SERVER=http://127.0.0.1:8791 ONOTE_TEST_SETUP=<code from its log> \
//   ONOTE_VIEWER_DIR=<empty temp folder> ONOTE_VIEWER_PAGES=5 \
//     flutter test test/viewer_e2e_test.dart
//
// It sets the server up as "Personal", makes a notebook with the given number of
// pages, opens it to browsers, writes its share code to `<dir>/code.txt`, and
// then lets in whoever asks (as the owner would) until `<dir>/done` appears. A
// browser script does the asking. Temp folders and a throwaway server only.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/secret_store.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_bridge.dart' show ServerLinkState;

import 'support/sqlite.dart';

final _server = Platform.environment['ONOTE_TEST_SERVER'];
final _setup = Platform.environment['ONOTE_TEST_SETUP'];
final _dir = Platform.environment['ONOTE_VIEWER_DIR'];
final _pages = int.tryParse(Platform.environment['ONOTE_VIEWER_PAGES'] ?? '') ?? 5;
final _blocks = int.tryParse(Platform.environment['ONOTE_VIEWER_BLOCKS'] ?? '') ?? 3;

Future<Map<String, dynamic>> _post(String path, Object body) async {
  final c = HttpClient();
  try {
    final r = await c.postUrl(Uri.parse('$_server$path'));
    r.headers
      ..contentType = ContentType.json
      ..set('Accept', 'application/json');
    r.write(jsonEncode(body));
    final res = await r.close();
    final text = await utf8.decodeStream(res);
    expect(res.statusCode, inInclusiveRange(200, 299), reason: text);
    return jsonDecode(text) as Map<String, dynamic>;
  } finally {
    c.close();
  }
}

Future<void> _until(bool Function() ok, {int seconds = 120}) async {
  for (var i = 0; i < seconds * 10 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100)); // sleep-ok: waiting on a real server
  }
  expect(ok(), isTrue);
}

void main() {
  final skip = _server == null || _setup == null || _dir == null
      ? 'needs ONOTE_TEST_SERVER, ONOTE_TEST_SETUP and ONOTE_VIEWER_DIR (a fresh local server)'
      : null;
  setUpAll(() {
    initSqliteForTests();
    SecretStore.debugBackend = {};
  });
  tearDownAll(() => SecretStore.debugBackend = null);

  test('a notebook with pages is opened to browsers, and whoever asks is let in', () async {
    final root = Directory.systemTemp.createTempSync('onote_viewer_');
    addTearDown(() => root.deleteSync(recursive: true));
    final setup = await _post('/setup', {
      'code': _setup,
      'kind': 'personal',
      'name': "Alex's notebooks",
      'timeZone': 'Australia/Sydney',
      'updatesTime': '00:00',
      'adminName': 'Alex',
      'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
      'saved': true,
    });
    final repo = await Repository.openAt(Directory('${root.path}/A')..createSync());
    final a = AppState(repo)..spellCheckEnabled = false;
    addTearDown(() {
      a.cancelPendingSave();
      a.dispose();
    });
    final acc = await a.joinServer(address: _server!, code: setup['code'] as String, name: 'Alex');
    expect(acc.state, JoinState.approved);

    const id = '11111111-2222-4333-8444-555555555555';
    final made = await acc.manage('POST', '/api/v1/notebooks', body: {'id': id, 'title': 'Calculus', 'kind': 'personal'});
    expect(made, isNotNull);
    expect(await a.addServerNotebook(acc, id), isTrue);
    final nb = repo.notebooks.firstWhere((n) => a.isServerNotebook(n.id)).id;
    await a.selectNotebook(nb);
    await _until(() => a.serverLinkState(nb) == ServerLinkState.connected);

    for (var p = 0; p < _pages; p++) {
      await a.addSection(nameIt: false);
      final pageId = a.pageId!;
      a.renameNode(pageId, 'Page ${p + 1}');
      a.blocks = [
        for (var b = 0; b < _blocks; b++)
          Block(id: 't$b', type: BlockType.text, x: 0, y: b * 60.0, content: {'text': 'Page ${p + 1}, line ${b + 1}: the derivative of x squared is 2x.'}),
      ];
      a.markDirty();
      await a.flushSave();
    }
    await a.pushFolderNow(nb);

    final share = await acc.manage('POST', '/api/v1/notebooks/$id/codes', body: {'level': 'read', 'mode': 'approve'});
    final on = await acc.manage('PUT', '/api/v1/notebooks/$id/web', body: {'on': true});
    expect((on['web'] as Map)['on'], true);
    File('$_dir/code.txt').writeAsStringSync(share['short'] as String);

    // Let in whoever asks, until told to stop.
    final done = File('$_dir/done');
    for (var i = 0; i < 6000 && !done.existsSync(); i++) {
      final pending = await acc.manage('GET', '/api/v1/org/requests');
      for (final r in (pending['items'] as List).cast<Map>()) {
        await acc.manage('POST', '/api/v1/org/requests/${r['id']}/approve', body: {});
        File('$_dir/approved.txt').writeAsStringSync('${DateTime.now().millisecondsSinceEpoch}');
      }
      await Future<void>.delayed(const Duration(milliseconds: 200)); // sleep-ok: waiting on a real browser
    }
  }, skip: skip, timeout: const Timeout(Duration(minutes: 12)));
}
