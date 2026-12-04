@Timeout(Duration(minutes: 4))
library;

// Two app devices syncing a notebook through a REAL Openote Server running on
// this machine (step 7e of docs/server/13-app-sync-plan.md). Skipped unless
// a fresh local server is given:
//
//   cd server/packages/host-cloudflare
//   npx wrangler dev --port 8788 --persist-to <empty temp folder> \
//     --var SETUP_TOKEN:e2e-setup-token-not-secret --var SESSION_KEY:k1:<43 base64url chars>
//   ONOTE_TEST_SERVER=http://127.0.0.1:8788 \
//     ONOTE_TEST_SETUP=e2e-setup-token-not-secret flutter test test/server_e2e_test.dart
//
// Temp workspaces only, a test key store, a local server with throwaway data.
// Never a real notebook, a cloud folder or a real Cloudflare account.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:openote/core/secret_store.dart';
import 'package:openote/model/models.dart';
import 'package:openote/state/app_state.dart';
import 'package:openote/store/repository.dart';
import 'package:openote/sync/server_account.dart';
import 'package:openote/sync/server_bridge.dart';
import 'package:openote/sync/server_inbox.dart';

import 'support/sqlite.dart';

final _server = Platform.environment['ONOTE_TEST_SERVER'];
final _setup = Platform.environment['ONOTE_TEST_SETUP'];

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

Future<void> _until(bool Function() ok, {int seconds = 30}) async {
  for (var i = 0; i < seconds * 10 && !ok(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 100)); // sleep-ok: waiting on a real server
  }
  expect(ok(), isTrue);
}

void main() {
  final skip = _server == null || _setup == null
      ? 'needs ONOTE_TEST_SERVER and ONOTE_TEST_SETUP (a fresh local server)'
      : null;
  late Directory root;
  setUpAll(() {
    initSqliteForTests();
    SecretStore.debugBackend = {};
  });
  tearDownAll(() => SecretStore.debugBackend = null);
  setUp(() => root = Directory.systemTemp.createTempSync('onote_e2e_'));
  tearDown(() {
    try {
      root.deleteSync(recursive: true);
    } catch (_) {}
  });

  final repos = <String, Repository>{};
  Future<AppState> device(String name) async {
    final dir = Directory('${root.path}/$name')..createSync();
    final repo = repos[name] = await Repository.openAt(dir);
    final app = AppState(repo)..spellCheckEnabled = false;
    addTearDown(() {
      app.cancelPendingSave();
      app.dispose();
    });
    return app;
  }

  test('set up, join and approve, then a page, its words and a picture go '
      'from one device to the other live, and back', () async {
    // The server is set up; its first admin joins from device A.
    final setup = await _post('/setup', {
      'code': _setup,
      'kind': 'school',
      'name': 'Riverside',
      'timeZone': 'Australia/Sydney',
      'updatesTime': '00:00',
      'adminName': 'Alex',
      'recoveryCode': 'ABCDEFGHJKMNPQRSTUVWXYZ2',
      'saved': true,
    });
    final a = await device('A');
    final accA = await a.joinServer(
        address: _server!, code: setup['code'] as String, name: 'Alex');
    expect(accA.state, JoinState.approved);

    // A makes a class; B asks to join it with the class code, A approves.
    final space = await accA.manage('POST', '/api/v1/spaces',
        body: {'name': 'Physics', 'color': 'teal', 'layout': 'class'});
    final code = (space['code'] as Map)['short'] as String;
    final b = await device('B');
    final accB = await b.joinServer(address: _server!, code: code, name: 'Sam');
    expect(accB.state, JoinState.pending);
    expect(accB.device, isNot(accA.device));
    final pending = await accA.manage('GET', '/api/v1/org/requests');
    final req = (pending['items'] as List).single as Map;
    expect(req['name'], 'Sam');
    await accA.manage('POST', '/api/v1/org/requests/${req['id']}/approve', body: {});
    expect(await accB.waitForAnswer(), JoinState.approved);

    // Both bring their notebooks in: the class's shared notebook is one.
    expect(await a.addServerNotebooks(accA), greaterThanOrEqualTo(1));
    expect(await b.addServerNotebooks(accB), greaterThanOrEqualTo(1));
    String shared(String who, AppState app) => repos[who]!
        .notebooks
        .firstWhere((n) =>
            app.isServerNotebook(n.id) &&
            ServerNotebookState.load(n.logDir!).kind == 'shared')
        .id;
    final nbA = shared('A', a);
    final nbB = shared('B', b);

    // A writes a page with words and a picture.
    await a.selectNotebook(nbA);
    await b.selectNotebook(nbB);
    await a.addSection(nameIt: false);
    final pageId = a.pageId!;
    a.renameNode(pageId, 'Waves');
    final bytes = Uint8List.fromList(List<int>.generate(4000, (i) => (i * 7) % 251));
    final hash = repos['A']!.putBlob(nbA, bytes, 'image/png');
    a.blocks = [
      Block(id: 't1', type: BlockType.text, x: 0, y: 0, content: {'text': 'big O'}),
      Block(id: 'i1', type: BlockType.image, x: 0, y: 100,
          content: {'hash': hash, 'mime': 'image/png'}),
    ];
    a.markDirty();
    await a.flushSave();
    await _until(() => a.serverLinkState(nbA) == ServerLinkState.connected);
    await a.pushFolderNow(nbA);

    // B gets it live: the page, the words, and the picture on demand.
    await _until(() {
      b.reloadNodes();
      return b.nodes.any((n) => n.id == pageId && n.title == 'Waves');
    });
    await b.selectPage(pageId);
    expect(b.blocks.firstWhere((x) => x.id == 't1').content['text'], 'big O');
    b.blob(hash); // asks for it in the background
    await _until(() => b.blob(hash) != null);
    expect(b.blob(hash), bytes);

    // And back: B changes the words, A sees it.
    b.blocks = [
      for (final x in b.blocks)
        x.id == 't1'
            ? Block(id: 't1', type: BlockType.text, x: 0, y: 0,
                content: {'text': 'big O, small o'})
            : x
    ];
    b.markDirty();
    await b.flushSave();
    await b.pushFolderNow(nbB);
    await _until(() {
      final t = repos['A']!.readPage(nbA, pageId).blocks;
      return t.any((x) => x.content['text'] == 'big O, small o');
    });
    expect(a.serverProblem(nbA), isNull);
    expect(b.serverProblem(nbB), isNull);
  }, skip: skip);
}
